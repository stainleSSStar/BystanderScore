BystanderScore 1.3.2 - WoW 3.3.5a

PRISM WINDOW THEMES
Pryzmat: Aurora, Pryzmat: Orbity, Pryzmat: Fala: three matching rounded themes
for all eight Bystander addons, including their configuration panels.
Choose the same theme name in each addon. They are the first three choices
after the classic theme. Restart the game after copying the new textures.

INSTALL
Copy the BystanderScore folder to <WoW>\Interface\AddOns\ and restart the game.
Do not rename the folder. Disable GearScoreLite / GearScore, or tooltips will
show the score twice. Type /bscore test to see sample players.

TOOLTIPS
Hover a player or an item to see the GearScore and item level.
GearScore: ...    the gear is still loading, the line fills in by itself
~5210             some items could not be read, the real score is higher
(2h ago)          remembered score, the player cannot be inspected right now

TALENTS
Healer: Holy   14/57/0      role, name of the build and points in the trees
The window shows T, H or D (tank, healer, dps) and the points before the score.
A second talent group is listed under the items of a player.
Talents of others arrive with the inspect, so stay in range for a moment.
Death knights and feral druids count as tanks when they took tank talents.
Hide it in tooltips and the window with "Show talents and role" in the options.
Reports always include known talents and role.

WINDOW
Arrows        Group / Seen Players (last 7 days)
Hover a row   score of every item, * marks a missing enchant
Left click    inspect the player
Right click   scan again, report to group, forget
Drag          title bar moves the window, right edge changes its width

SCORE
Same numbers as GearScoreLite 3x04, which lowers the score of items without an
enchant. Some other versions do not. If you want their numbers, turn off
"Lower score without enchants" in the options.

REPORT
Click Report, enter "Limit (0 = all)", then choose Say for /say or another channel.
The limit accepts 0-40 and is saved. Enter confirms it; Escape restores it.
It starts at position #1 in the group list, regardless of scrolling.
One player per message, for example:
Bystander - DPS - 25/0/0 D - 1560
Role comes from the last read active build: DPS/D, HEALER/H, TANK/T.
Unknown talents: ? - ?/?/? ?. Incomplete gear keeps ~ before the score.
Players without a score are skipped. No average header or item level is sent.
Messages are sent one second apart. Starting a new report replaces pending lines.
The row menu's "Report to group" uses the same format for one player.

COMMANDS
/bscore   /bscore scan   /bscore report   /bscore options   /bscore clear
/bscore test   /bscore reset (window position)
/gs works too when GearScoreLite is disabled.
WINDOW THEMES
Options > Theme cycles 49 window themes: classic steel and red, 25 neon themes and 20 cyber themes.
