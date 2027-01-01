"""Draws the window without the game: runs the addon on the mock from tests/ and writes docs/preview.png.

    pip install lupa pillow numpy
    python tools/preview.py
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT / "tests"), str(ROOT / "tools")]
from draw import strip  # noqa: E402
from run import start  # noqa: E402

lua = start()
# items and the logged-in player come from the first part of the test
lua.execute((ROOT / "tests" / "test.lua").read_text().split("-- login:")[0])
lua.execute('UNITS = { player = { "ME", "Me", "MAGE", gear = {} } } fire("ADDON_LOADED", "BystanderScore") fire("PLAYER_LOGIN") fire("PLAYER_ENTERING_WORLD") step(1) SlashCmdList.BYSTANDERSCORE("test") step(1) SlashCmdList.BYSTANDERSCORE("options")')
if __name__ == "__main__":
    if "--report" in sys.argv:
        lua.execute('NS.menu:Hide() PARTY = 4 SlashCmdList.BYSTANDERSCORE("report") NS.menu.reportLimit:SetText("5")')
        strip(lua, ["BystanderScoreMenu"], k=3).save(ROOT / "docs" / "report.png", optimize=True)
    else:
        strip(lua, ["BystanderScoreFrame", "BystanderScoreMenu"]).save(ROOT / "docs" / "preview.png", optimize=True)
