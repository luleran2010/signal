<div align="center">

**English** · [简体中文](README.zh-CN.md)

<img src="docs/images/banner.png" alt="SIGNAL: the scavenger on a ruined road at dusk, a relay tower on the horizon" width="100%">

### The war ended the world. Somewhere beyond the ash, a faint signal is calling.

A post-apocalyptic pixel-art action platformer about one scavenger, one walled city, and the last relay tower still standing.

![Godot 4.7](https://img.shields.io/badge/Godot-4.7-478cbf?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/code-GDScript-355570)
![Licence: MIT and CC BY 4.0](https://img.shields.io/badge/licence-MIT%20%2B%20CC%20BY%204.0-5b7a3a)
![Version 0.1.1](https://img.shields.io/badge/version-0.1.1-e8b96e)
![Languages](https://img.shields.io/badge/language-English%20%7C%20简体中文-8a4b3a)

### [⬇ Download for Windows](https://github.com/luleran2010/signal/releases/latest)

[Story](#the-story) · [Features](#features) · [Routes](#the-road-north) · [Controls](#controls) · [Download](#download-and-play) · [Development](#development) · [Licence](#licence)

<img src="docs/images/gameplay.gif" alt="Fighting the flamethrower-wielding Kiln Captain" width="80%">

</div>

## The story

The city of **Haven** holds on behind its wall. You are the one who goes outside it.

Out there are nests of ash rats, hounds that glow before they charge, and the raiders of **the Kiln**, a rival city stripping the ruins for the same technology you need. But the papers you bring home tell of something else: a line of old military relay towers running north, and a name repeated through the static.

**Northlight.**

If one tower still stands, someone might hear you. Get there before the Kiln does.

## Features

- **Fight up close or at range.** Chain a three-hit melee combo, dodge roll through attacks, and find a shotgun and a rifle to join your pistol. Every gun draws on the same scarce ammo.
- **Watch the Geiger counter.** Radiation builds in glowing sludge, reactor water and drone beams. Cures are limited, and a dose taken early, before the meter is half full, also heals you.
- **Come home stronger.** Trade food for treatment at Haven's clinic, and spend salvaged devices at the workshop on better blades, more health, radiation shielding, gun sights and ammo.
- **Piece together what happened.** Recover letters, logs, orders and map fragments, then read them in Haven's archive.
- **Beat four bosses,** each with its own music track.
- **Die without losing your haul.** You wake up back in Haven, battered, with everything you picked up.

<table>
  <tr>
    <td width="50%"><img src="docs/images/haven.png" alt="Haven, the walled city"><br><sub><b>Haven.</b> Clinic, workshop, archive, radio room, and people who notice how far you got.</sub></td>
    <td width="50%"><img src="docs/images/suburbs.png" alt="A glowing hound in the Ash Suburbs"><br><sub><b>Ash Suburbs.</b> When a hound glows, it is about to charge.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/images/plant.png" alt="Conveyor belts and presses in the Old Power Plant"><br><sub><b>Old Power Plant.</b> Conveyor belts, slamming presses and Kiln raiders.</sub></td>
    <td><img src="docs/images/outpost.png" alt="A firefight at the Kiln Outpost"><br><sub><b>Kiln Outpost.</b> Shields in front, rifles behind.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/images/deadzone.png" alt="Sheltering from radioactive rain in the Dead Zone"><br><sub><b>The Dead Zone.</b> Run from shelter to shelter through the storm.</sub></td>
    <td><img src="docs/images/tower.png" alt="Climbing the Relay Tower"><br><sub><b>Relay Tower.</b> The last climb.</sub></td>
  </tr>
</table>

## The road north

Ten levels in three acts. Clear one to open the next, and go back any time for missed intel and supplies.

| Act | Levels |
| :-- | :-- |
| **1** | Outer Wall → Ash Suburbs → Collapsed Highway → Metro Tunnels |
| **2** | Old Power Plant → Flooded Docks → Military Archive → Kiln Outpost |
| **3** | The Dead Zone → Relay Tower |

<table>
  <tr>
    <td width="50%"><img src="docs/images/routes.png" alt="The route map in Haven"></td>
    <td width="50%"><img src="docs/images/workshop.png" alt="The workshop upgrade screen"></td>
  </tr>
</table>

### What stands in the way

<table>
  <tr align="center" valign="bottom">
    <td width="25%"><img src="docs/images/boss_brood_mother.png" alt="Brood Mother"><br><b>Brood Mother</b><br><sub>Metro Tunnels</sub></td>
    <td width="25%"><img src="docs/images/boss_leviathan.png" alt="Leviathan Crane"><br><b>Leviathan Crane</b><br><sub>Flooded Docks</sub></td>
    <td width="25%"><img src="docs/images/boss_kiln_captain.png" alt="Kiln Captain"><br><b>Kiln Captain</b><br><sub>Kiln Outpost</sub></td>
    <td width="25%"><img src="docs/images/boss_kiln_warlord.png" alt="Kiln Warlord"><br><b>Kiln Warlord</b><br><sub>Relay Tower</sub></td>
  </tr>
</table>

## Controls

| Action | Keyboard | Gamepad (Xbox layout) |
| :-- | :-- | :-- |
| Move | <kbd>A</kbd> <kbd>D</kbd> | Left stick or D-pad |
| Aim up / down | Hold <kbd>W</kbd> / <kbd>S</kbd> | Left stick or D-pad |
| Jump | <kbd>Space</kbd> | A |
| Drop through a platform | <kbd>S</kbd> + <kbd>Space</kbd> | Down + A |
| Dodge roll | <kbd>Shift</kbd> | B |
| Melee (press again to combo) | <kbd>J</kbd> | X |
| Shoot | <kbd>K</kbd> | RT |
| Switch gun | <kbd>L</kbd> or <kbd>Tab</kbd> | RB |
| Use a cure | <kbd>Q</kbd> | Y |
| Interact | <kbd>E</kbd> | D-pad up |
| Pause | <kbd>Esc</kbd> | Menu |

Volume, fullscreen and language are under **Settings**, on the title screen and in the pause menu.

## Download and play

**Windows (64-bit)**

1. Download the Windows `.zip` from the [latest release](https://github.com/luleran2010/signal/releases/latest).
2. Extract the whole folder. Keep `Signal.exe` and `Signal.pck` together, because the game needs both.
3. Run `Signal.exe`.

The game isn't code-signed, so Windows may show a SmartScreen warning the first time. If it does, choose **More info**, then **Run anyway**.

> [!NOTE]
> Version 0.1.1 was built before the music was added. To hear the soundtrack, run the game from source for now.

### Run from source

This works on Linux too, and always gives you the newest version:

1. Install [Godot 4.7](https://godotengine.org/download) (the standard build).
2. Clone the repository:
   ```sh
   git clone https://github.com/luleran2010/signal.git
   ```
3. In Godot's project manager, choose **Import** and select `project.godot`.
4. Let the assets import, then press <kbd>F5</kbd>.

Export presets for Windows and Linux are included.

## Development

The whole game can be played from the first gate to the ending. Version 0.1.1 is the current release, and the game is in its polish stage.

| Folder | What is in it |
| :-- | :-- |
| `player/`, `enemies/`, `levels/`, `ui/` | Game scenes and their scripts |
| `components/`, `autoload/` | Shared parts (health, hitboxes, radiation) and global systems (saving, audio, settings) |
| `data/` | Weapons, upgrades, levels and documents as Godot resources |
| `localization/` | All game text, in English and Simplified Chinese |
| `art/`, `audio/` | Finished art, music and sound effects |
| `tools/` | Art, music, sound and level builders, plus automated tests |

The game renders at 320 × 180, and its art uses a custom 32-colour palette. Read [GUIDELINES.md](GUIDELINES.md) before changing anything.

### How the art and audio were made

- **Backgrounds, tiles, buildings and props** were generated with AI in ComfyUI, then reduced to the game's palette.
- **Characters and effects** are drawn pixel by pixel in code, with AI concept images as design reference.
- **Music** was generated with Stable Audio 3 Medium, then trimmed and looped.
- **Sound effects** are synthesized, mostly with Bfxr2's library.

The scripts, prompts and seeds are in [`tools/`](tools).

## Licence

Signal is open source:

- **Code** (scripts, shaders, tools and project configuration): [MIT](LICENSE).
- **Everything creative** (art, music, sound effects, levels, story and game text, and the images in `docs/`): [CC BY 4.0](LICENSE-ASSETS). Credit it as "Signal by Leran Lu", with a link to this repository.
- **Third-party parts** keep their own licences: the fonts in `ui/fonts/` (SIL Open Font License 1.1) and `tools/sfx/bfxrlib.min.js` (MIT and others). See [CREDITS.md](CREDITS.md).

Some art and all music were generated with AI, as described above. The licence covers whatever rights the author holds in them, and copyright in AI-generated work varies by country. Stability AI's terms also don't allow output from its models, which here means the music, to be used to create a new foundational model.

## Credits

Created by **Leran Lu** ([@luleran2010](https://github.com/luleran2010)). Font, audio and tool credits are in [CREDITS.md](CREDITS.md).

<div align="center">
<br>
<i>RELAY 7 STILL STANDING</i>
</div>
