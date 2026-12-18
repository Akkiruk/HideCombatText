# Hide Combat Text

Baldur's Gate 3 mod that lets you pick which popup text shows up over people's heads. By default it hides the
floating damage numbers, attack results, condition names and XP popups, and keeps dice rolls and NPC chatter.
Every type has its own checkbox in MCM, and you can limit the hiding to combat or to outside combat.

It also shuts up NPCs who keep repeating the same lines to each other. They say them once while you're nearby and
then stay quiet. Talk to one of them and you'll hear their lines again.

## Categories

- Numbers: damage numbers, XP gained, other floating text (from the game or other mods)
- Attacks and conditions: attack results like Miss, condition names like Prone, the crit d20 flash
- Dice: initiative, saving throws and checks, stealth rolls
- NPCs: overhead chatter text, ambient lines only once

Conversations and cutscene subtitles are never touched.

## Requirements

- Script Extender
- Mod Configuration Menu (optional). Without it the settings live in
  `%LOCALAPPDATA%\Larian Studios\Baldur's Gate 3\Script Extender\HideCombatText\settings.json`

Client side only for the popups, so in multiplayer everyone picks their own. The NPC lines setting is the host's.
Safe to add or remove mid-playthrough, it adds nothing to your save.

## Building

`sh build.sh` in Git Bash. Needs luac 5.1 and Divine (set `DIVINE` if it's not in the default spot).

MIT licensed.
