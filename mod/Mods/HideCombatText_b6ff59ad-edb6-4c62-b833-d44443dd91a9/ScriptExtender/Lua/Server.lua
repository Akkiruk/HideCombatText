-- NPC ambient lines, the ones they keep saying to each other on a loop, play once per NPC.
-- After that a repeat is stopped the moment it starts. Talking to that NPC lets you hear them
-- again. Stopping still sends the game's "dialog ended", so quest scripts waiting on it go on.

local FILE = "HideCombatText/settings.json"
-- a line only counts as heard if someone in the party was this close when it started
local HEAR_RANGE = 30

local enabled = true
-- heard[npc][dialog] = true
local heard = {}

local function loadSetting()
    if MCM then
        enabled = MCM.Get("npc_lines_once") ~= false
        return
    end
    local ok, saved = pcall(Ext.Json.Parse, Ext.IO.LoadFile(FILE) or "")
    enabled = not (ok and type(saved) == "table" and saved.npc_lines_once == false)
end

local function partyNear(npc)
    for _, row in ipairs(Osi.DB_Players:Get(nil)) do
        local distance = Osi.GetDistanceTo(row[1], npc)
        if distance and distance < HEAR_RANGE then return true end
    end
    return false
end

Ext.Osiris.RegisterListener("AutomatedDialogStarted", 2, "after", function(dialog, instance)
    -- party banter and anything else with a player in it is left alone
    if not enabled or Osi.DialogGetNumberOfInvolvedPlayers(instance) > 0 then return end
    -- two-person loops swap who goes first, so every NPC in it counts
    local npcs = {}
    for i = 1, Osi.DialogGetNumberOfInvolvedNPCs(instance) do
        local npc = Osi.DialogGetInvolvedNPC(instance, i)
        if npc then npcs[#npcs + 1] = npc end
    end
    if not npcs[1] then return end
    for _, npc in ipairs(npcs) do
        if heard[npc] and heard[npc][dialog] then
            Osi.DialogRequestStopForDialog(dialog, npc)
            return
        end
    end
    if not partyNear(npcs[1]) then return end
    for _, npc in ipairs(npcs) do
        heard[npc] = heard[npc] or {}
        heard[npc][dialog] = true
    end
end)

Ext.Osiris.RegisterListener("DialogStarted", 2, "after", function(_, instance)
    if Osi.DialogGetNumberOfInvolvedPlayers(instance) == 0 then return end
    -- forget their loops for the other NPCs in them too, or the partner keeps it muted
    local unheard = {}
    for i = 1, Osi.DialogGetNumberOfInvolvedNPCs(instance) do
        local npc = Osi.DialogGetInvolvedNPC(instance, i)
        if npc and heard[npc] then
            for line in pairs(heard[npc]) do unheard[line] = true end
        end
    end
    if not next(unheard) then return end
    for _, lines in pairs(heard) do
        for line in pairs(unheard) do lines[line] = nil end
    end
end)

Ext.Events.SessionLoaded:Subscribe(function()
    loadSetting()
    local mcmEvents = Ext.ModEvents.BG3MCM
    if not mcmEvents then return end
    local function onChange(payload)
        if payload and payload.modUUID == ModuleUUID then loadSetting() end
    end
    mcmEvents.MCM_Setting_Saved:Subscribe(onChange)
    mcmEvents.MCM_Setting_Reset:Subscribe(onChange)
end)
