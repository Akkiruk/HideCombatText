# Hide Combat Text

Baldur's Gate 3 mod that lets you pick which popup text shows up over people's heads. By default it hides the
floating damage numbers, attack results, condition names and XP popups, and keeps dice rolls and NPC chatter.
Every type has its own checkbox in MCM, and you can limit the hiding to combat or to outside combat.

It also shuts up NPCs who keep repeating the same lines to each other. They say them once while you're nearby and
then stay quiet. Talk to one of them and you'll hear their lines again.

## Categories

- Numbers: damage numbers, XP gained, other floating text (from the game or other mods)
- Attacks and conditions: attack results like Miss, condition names like Prone, the crit d20 flash
- Dice: initiative, saving throws and checks, stealth rolls, and failed perception rolls (switches on the game's own
  Hide Failed Perception Rolls from custom difficulty, so it works on Honour and the rest too)
- NPCs: overhead chatter text, ambient lines only once

Conversations and cutscene subtitles are never touched.

## Requirements

- Script Extender v33 or newer (it updates itself)
- Mod Configuration Menu (optional). Without it the settings live in
  `%LOCALAPPDATA%\Larian Studios\Baldur's Gate 3\Script Extender\HideCombatText\settings.json`

Client side only for the popups, so in multiplayer everyone picks their own. The NPC lines and failed
perception settings are the host's. Safe to add or remove mid-playthrough. The only thing it puts in a save is the
failed perception option if you untick it, so tick it again before removing the mod.

## Building

`sh build.sh` in Git Bash. Needs luac 5.1 and Divine (set `DIVINE` if it's not in the default spot).

MIT licensed.
