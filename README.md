# StealthRange

Shows rogues and druids when to stealth in **WoW Forever**, with a light above each hostile mob's nameplate that turns from green to red as you get close.

![A nearby scorpid with a red light and the word STEALTH, and a raptor farther away with a green light](screenshots/stealth-light.png)

## Download and install

1. Go to the [latest release](https://github.com/d3r3kr1988/StealthRange/releases/latest) and download the `StealthRange` zip file listed under **Assets**.
2. Unzip it into your AddOns folder: `World of Warcraft\_forever_\Interface\AddOns`
3. Check that you end up with `AddOns\StealthRange\StealthRange.toc`.
4. Restart the game, or type `/reload` if you are updating.

## How to use it

Turn on enemy nameplates and walk toward a hostile mob while you're out of stealth.

- **Green:** you're well outside the range where it should notice you.
- **Yellow to red:** you're getting close.
- **Red with STEALTH:** stealth now.

## Good to know

- The addon only does something on rogues and druids.
- The range is an estimate based on the mob's level compared with yours. Higher-level mobs notice you from farther away.
- Lights don't show on other players, on neutral mobs, or on mobs already in combat.
- Lights are hidden while you're stealthed or in combat.

## Adjust the warning

If STEALTH shows too late for you, type `/sr pad 5` to get the warning about 5 yards earlier. Use a bigger number for more warning, or `/sr pad 0` to go back to normal. Distances are measured in 5-yard steps, so small changes may not make a difference.

To have the addon suggest a number from your own pulls:

1. Type `/sr calibrate`.
2. Starting more than 40 yards away, walk straight at a single mob that's standing still until it attacks you. Repeat with a few mobs.
3. Type `/sr results` to see the suggested setting.
4. Type `/sr calibrate` again to stop.

## Commands

| Command | What it does |
| --- | --- |
| `/sr` | List the commands in chat |
| `/sr pad 5` | Warn about 5 yards earlier |
| `/sr base 12` | Set the range for a mob of your own level, in yards (12 is the starting value) |
| `/sr calibrate` | Start or stop measuring your pulls |
| `/sr results` | Show your measured pulls and a suggested setting |
| `/sr clear` | Erase your measured pulls |
| `/sr test` | Show the range checks for your target, for reporting a problem |

## Requests and problems

Ask for a feature or report a problem [here](https://github.com/d3r3kr1988/StealthRange/issues/new/choose).
