# BystanderScore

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
- **Report:** group scores to say, party, raid, battleground or guild, several players per line.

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
```

The expected scores in `tests/test.lua` were produced by GearScoreLite 3x04. The formula is by Mirrikat45.

## Window themes

Options include **Theme**. Clicking cycles through 46 window themes: the classic steel-and-red look,
25 neon themes (Cyan, Pink, Lime, Violet, Amber, Ice, Magenta, Emerald, Turquoise, Lavender,
Sun, Flame and more) and 20 cyber themes (Matrix, Terminal, Glitch, Hologram, VHS, Laser, Chrome,
Neon Noir, Firewall, Darknet, Binary, Arcade, Synthesis, Netrunner, Quantum, Virus, Protocol,
Implant, Surveillance, Pixel). The theme changes window plates, frames, title bars, buttons,
check boxes and the chat prefix color; the choice is saved.
