# BystanderScore

## Shared prism window themes

Three matching window themes are available in all eight Bystander addons: **Pryzmat: Aurora**, **Pryzmat: Orbity**, **Pryzmat: Fala**. They use rounded multicolor frames, smooth glass panels and matching configuration menus, buttons, inputs and checkboxes.

Choose **Theme** in `/bscore options -> Theme`. The first three clicks after the classic theme select Aurora, Orbity and Fala. There are now 49 window themes; existing choices remain available. Each addon saves its own choice, so select the same name in each to match the suite. Restart the game after replacing the addon folder to load the new textures.

[Preview of all three window themes](docs/prism-windows.png). These previews are rendered from the addon outside the game. Existing gameplay tests and `python tests/test_prism_windows.py` validate the implementation; appearance in the real client still needs checking. `python tools/preview_prism_windows.py` refreshes the preview.

Lightweight GearScore addon for **World of Warcraft 3.3.5a** (build 12340). Same numbers as GearScoreLite, with a group list in the style of [BystanderRec](https://github.com/stainleSSStar/BystanderRec) and [BystanderSpy](https://github.com/stainleSSStar/BystanderSpy).

**[Download the latest release](https://github.com/stainleSSStar/BystanderScore/releases/latest)** / [Usage](BystanderScore/README.txt) / [Lua code](BystanderScore)

![Group window, player and item tooltips, options](docs/preview.png)

*Rendered outside the game from test data.*

> **Status:** the addon passes its tests on a mock of the 3.3.5a API, but it has not been tried in the real client yet. Please report problems in [Issues](https://github.com/stainleSSStar/BystanderScore/issues), ideally with the Lua error text (`/console scriptErrors 1`).

## Install

1. Close the game. Download the file ending in `-3.3.5a.zip` from **Assets** in the release.
2. Extract the `BystanderScore` folder into `Interface/AddOns` in the game directory. When updating, replace the old folder.
3. Check that `Interface/AddOns/BystanderScore/BystanderScore.toc` exists. Do not rename the folder.
4. Disable GearScoreLite and GearScore.
5. In game, type `/bscore test` to see sample players.

If you use **Code -> Download ZIP**, copy only the inner [BystanderScore](BystanderScore) folder into the game.

## Features

- **Tooltips:** GearScore and item level of players and items, HunterScore for hunters, optional comparison with your own score.
- **Talents:** points in the trees (33/2/20), the name of the build and the role: healer, tank or dps. In tooltips, in the window and in the report.
- **Window:** your group sorted by score with the average, and players seen in the last 7 days.
- **Item list:** hover a row to see the score of every item and missing enchants.
- **Character and inspect window:** the score on the model, like GearScoreLite.
- **Report:** one player per line to say, party, raid, battleground or guild: `Bystander - DPS - 25/0/0 D - 1560`. Enter a limit to report the first N positions in the group list, starting at #1; `0` reports everyone.

## Commands

| Command | Action |
| --- | --- |
| `/bscore` | Show or hide the window |
| `/bscore scan` | Read the group again |
| `/bscore report` | Report group scores |
| `/bscore options` | Options |
| `/bscore clear` | Delete remembered scores |
| `/bscore test` | Sample players |
| `/bscore reset` | Reset window position |

## Differences from GearScoreLite

| GearScoreLite | BystanderScore |
| --- | --- |
| Inspects on every mouseover | At most one request per 0.5 s, and none if the score is under 15 s old |
| Reads gear once, so slow gear gives a wrong or missing score | Waits for the gear and updates the open tooltip |
| Some versions replace the talents in an open inspect window | Never sends an inspect while that window is open |
| No scores in combat | Shows remembered scores in combat, without inspecting |
| Recomputes your score for every changed slot | Once per gear change |
| Dozens of global names | Only its frames, saved data and commands |

## Score versions

GearScoreLite 3x04 lowers the score of items without an enchant. Versions 3x03 and 3.1.15 and some later forks do not. BystanderScore follows 3x04. Turn off *Lower score without enchants* for the other numbers.

The average item level treats an heirloom in the off hand like any other item, where GearScoreLite counts it as 0.

## Reports

![Report menu with a player limit](docs/report.png)

Click **Report** (or `/bscore report`), enter **Limit (0 = all)** and choose **Say** for `/say`, or another channel. Enter confirms the limit without sending; choosing a channel also saves it. Escape restores the saved value. The limit accepts whole numbers from 0 to 40 and is remembered between sessions.

Each line has `Nickname - Role - XX/YY/ZZ D/H/T - GearScore`. `Role` uses the player's assigned group role (e.g. Random Dungeon Finder Tank/Healer/DPS or raid Main Tank) when set, falling back to the last read active talent build (`DPS`, `HEALER`, `TANK`). The `D/H/T` marker next to the talent points shows the role of the active talent build itself. Missing talent data appears as `?/?/? ?`; an incomplete gear reading keeps the `~` before its score. The report includes known talents even when their display in tooltips and the window is disabled.

The list is ordered by GearScore, with names breaking ties. A limit of 5 means positions 1-5, even after scrolling; players without a score are skipped. There is no average header or item level in the report. Messages are sent one second apart, also with the window hidden. Starting another report replaces any lines still waiting to be sent. Right-clicking a row and choosing **Report to group** uses the same format for that player.

## Changes in 1.3.1

- Detailed reports with one player per line, active talent points and `D/H/T` role markers.
- A saved 0-40 player limit in the Report menu, always starting at position #1.
- Paced reporting for full 40-player raids, with the same format in every channel and the row menu.

## Changes in 1.1.0

- Talents of inspected players: points, build name and role, including the second talent group.
- New window look: dark steel with a red edge, shared by all Bystander addons.
- The name in the AddOns list is red and gold.

## Changes in 1.0.1

- The item list of a player wearing heirlooms opens again when you hover a row in the window.

## Tests

```
pip install lupa pillow numpy
python tests/run.py
python tools/preview.py
python tools/preview.py --report
```

The expected scores in `tests/test.lua` were produced by GearScoreLite 3x04. The formula is by Mirrikat45.

## Window themes

Options include **Theme**. Clicking cycles through 49 window themes: the classic steel-and-red look,
25 neon themes (Cyan, Pink, Lime, Violet, Amber, Ice, Magenta, Emerald, Turquoise, Lavender,
Sun, Flame and more) and 20 cyber themes (Matrix, Terminal, Glitch, Hologram, VHS, Laser, Chrome,
Neon Noir, Firewall, Darknet, Binary, Arcade, Synthesis, Netrunner, Quantum, Virus, Protocol,
Implant, Surveillance, Pixel). The theme changes window plates, frames, title bars, buttons,
check boxes and the chat prefix color; the choice is saved.
