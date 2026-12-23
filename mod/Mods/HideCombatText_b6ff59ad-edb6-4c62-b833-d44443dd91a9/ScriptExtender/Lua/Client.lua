-- Hides the popup text the game draws over characters: damage numbers, Miss and other attack
-- results, status names, XP, dice roll popups, NPC chatter and the crit flash, each on its own
-- tick. It only hides the game's own UI elements every frame, nothing in the game changes.

-- true means that kind still shows
local DEFAULTS = {
    show_damage = false, show_other_floating = false, show_attack_results = false, show_crit_animation = false,
    show_status_names = false, show_xp = false, show_initiative = true, show_saves = true, show_stealth = true,
    show_chatter = true, hide_when = "Always", npc_lines_once = true, show_failed_rolls = true,
}
local FILE = "HideCombatText/settings.json"

-- overhead message types as the game names them, Default is Miss and the like
local MESSAGE_SETTING = { Default = "show_attack_results", Status = "show_status_names", Experience = "show_xp",
    ExperienceOverflow = "show_xp", DialogueNPC = "show_chatter" }
local ROLL_SETTING = { Initiative = "show_initiative", Sneaking = "show_stealth" }

local chosen = {}
local inCombat = false

local function loadSettings()
    for id, value in pairs(DEFAULTS) do chosen[id] = value end
    if MCM then
        for id in pairs(DEFAULTS) do
            local value = MCM.Get(id)
            if value ~= nil then chosen[id] = value end
        end
        return
    end
    -- no MCM, so a json in the Script Extender folder, written with the defaults the first time
    local ok, saved = pcall(Ext.Json.Parse, Ext.IO.LoadFile(FILE) or "")
    if ok and type(saved) == "table" then
        for id, value in pairs(DEFAULTS) do
            if type(saved[id]) == type(value) then chosen[id] = saved[id] end
        end
    else
        Ext.IO.SaveFile(FILE, Ext.Json.Stringify(DEFAULTS))
    end
end

local function hides(settingId)
    if chosen[settingId] ~= false then return false end
    if chosen.hide_when == "In combat only" then return inCombat end
    if chosen.hide_when == "Outside combat only" then return not inCombat end
    return true
end

local function settingFor(item)
    local kind = tostring(item.Type)
    if kind == "ls.WorldText" then
        return item:GetProperty("Type") == "Damage" and "show_damage" or "show_other_floating"
    elseif kind == "ls.OverheadMessage" then
        return MESSAGE_SETTING[tostring(item:GetProperty("Type"))]
    elseif kind == "ls.OverheadPassiveRoll" then
        return ROLL_SETTING[tostring(item:GetProperty("Type"))] or "show_saves"
    end
end

local function shouldHide(item)
    local settingId = settingFor(item)
    return settingId ~= nil and hides(settingId)
end

local function setVisibility(node, value)
    if node:GetProperty("Visibility") ~= value then node:SetProperty("Visibility", value) end
end

local function findChild(node, typeName, depth)
    for i = 1, node.VisualChildrenCount do
        local child = node:VisualChild(i)
        if tostring(child.Type) == typeName then return child end
        if depth > 1 then
            local found = findChild(child, typeName, depth - 1)
            if found then return found end
        end
    end
end

-- the panel an ItemsControl lays its entries out on, one container per entry
local function entryPanel(control)
    local presenter = findChild(control, "ItemsPresenter", 3)
    return presenter and presenter.VisualChildrenCount > 0 and presenter:VisualChild(1) or nil
end

-- The whole list stays collapsed while nothing in it should show, so a new hidden entry never
-- gets a frame on screen. In a mixed list the hidden entries go one by one. Entries are only
-- ever collapsed, never forced visible, since the game's own styles hide some of them too.
local function syncList(control, items)
    local anyShown = false
    for i = 1, #items do
        if not shouldHide(items[i]) then
            anyShown = true
            break
        end
    end
    setVisibility(control, anyShown and "Visible" or "Collapsed")
    if not anyShown then return end
    local panel = entryPanel(control)
    for i = 1, panel and panel.VisualChildrenCount or 0 do
        local container = panel:VisualChild(i)
        local data = container.DataContext
        if data and shouldHide(data) then setVisibility(container, "Collapsed") end
    end
end

-- every widget sits right under ContentRoot, a few single-child levels below the root
local function contentRoot()
    local node = Ext.UI.GetRoot()
    for _ = 1, 4 do
        if not node then return end
        if node:GetProperty("Name") == "ContentRoot" then return node end
        node = node.VisualChildrenCount > 0 and node:VisualChild(1) or nil
    end
end

local function eachWidget(name, fn)
    local widgets = contentRoot()
    for i = 1, widgets and widgets.VisualChildrenCount or 0 do
        local widget = widgets:VisualChild(i)
        if widget:GetProperty("Name") == name then fn(widget) end
    end
end

-- damage numbers and other world text, once normally and once more during the crit camera
local function syncOverlay(overlay)
    local player = overlay.DataContext and overlay.DataContext.CurrentPlayer
    if not player then return end
    local worldText = player.WorldText
    local function walk(node, depth)
        for i = 1, node.VisualChildrenCount do
            local child = node:VisualChild(i)
            local kind = tostring(child.Type)
            if kind == "ItemsControl" then
                syncList(child, worldText)
            elseif child:GetProperty("Name") == "CritCamInfo" then
                -- the game gets told when this animation ends, and a collapsed one never starts,
                -- so let it play see-through
                local opacity = hides("show_crit_animation") and 0 or 1
                if child:GetProperty("Opacity") ~= opacity then child:SetProperty("Opacity", opacity) end
            elseif depth < 8 then
                walk(child, depth + 1)
            end
        end
    end
    walk(overlay, 1)
end

-- Every character with something over its head gets a stack: chatter, messages, a damages list
-- the game no longer fills, the targeting line, dice rolls and death saves, in that order. The
-- controller layout has no damages list. Any other count is someone's UI mod, leave it be.
local STACK_LISTS = {
    [4] = { "Dialogues", "Messages", false, "PassiveRolls" },
    [3] = { "Dialogues", "Messages", "PassiveRolls" },
}

local function syncOverheads(widget)
    local top = findChild(widget, "ItemsControl", 6)
    local panel = top and entryPanel(top)
    for i = 1, panel and panel.VisualChildrenCount or 0 do
        local container = panel:VisualChild(i)
        local entry = container.DataContext
        local overheads = entry and entry.EntityOverheads
        local stack = overheads and findChild(container, "StackPanel", 3)
        if stack then
            local lists = {}
            for c = 1, stack.VisualChildrenCount do
                local child = stack:VisualChild(c)
                if tostring(child.Type) == "ItemsControl" then lists[#lists + 1] = child end
            end
            local names = STACK_LISTS[#lists]
            for n, control in ipairs(names and lists or {}) do
                if names[n] then syncList(control, overheads[names[n]]) end
            end
        end
    end
end

local combatSeenAt = -10000

local function checkCombat()
    local now = Ext.Utils.MonotonicTime()
    for _, entity in ipairs(Ext.Entity.GetAllEntitiesWithComponent("ClientControl")) do
        local participant = entity.CombatParticipant
        if participant and participant.CombatHandle then combatSeenAt = now end
    end
    -- the killing blow's number is still floating when the fight ends, let it finish hidden
    inCombat = now - combatSeenAt < 2500
end

local frame, warned, queued = 0, false, false

local function syncUI()
    queued = false
    -- UI elements come and go between frames, one bad frame shouldn't spam the console
    local ok, err = pcall(function()
        eachWidget("Overlay", syncOverlay)
        eachWidget("OverheadInfo", syncOverheads)
        eachWidget("OverheadInfo_c", syncOverheads)
    end)
    if not ok and not warned then
        warned = true
        Ext.Utils.PrintWarning("[HideCombatText] " .. tostring(err))
    end
end

-- the UI runs on its own thread, touching it straight from Tick can break menus and input
Ext.Events.Tick:Subscribe(function()
    frame = frame + 1
    if frame % 15 == 1 then checkCombat() end
    if not queued then
        queued = true
        Ext.UI.Defer(syncUI)
    end
end)

-- MCM hands out its table only after every mod has loaded, nothing hides before that
Ext.Events.SessionLoaded:Subscribe(function()
    loadSettings()
    local mcmEvents = Ext.ModEvents.BG3MCM
    if not mcmEvents then return end
    local function onChange(payload)
        if payload and payload.modUUID == ModuleUUID then loadSettings() end
    end
    mcmEvents.MCM_Setting_Saved:Subscribe(onChange)
    mcmEvents.MCM_Setting_Reset:Subscribe(onChange)
end)
