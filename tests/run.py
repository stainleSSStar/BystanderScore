"""Runs the addon in Lua 5.1 on a mock of the WoW 3.3.5a API.

    pip install lupa
    python tests/run.py
"""
from pathlib import Path

from lupa.lua51 import LuaRuntime

TESTS = Path(__file__).resolve().parent
ADDON = TESTS.parent / "BystanderScore"
ALLOWED = ["BystanderScoreDB", "SLASH_BYSTANDERSCORE1", "SLASH_BYSTANDERSCORE2", "SLASH_BYSTANDERSCORE3",
           "BystanderScoreFrame", "BystanderScoreMenu", "BystanderScoreMinimapButton", "BystanderScoreLoader", "NS",
           "GameTooltipTextLeft0"] + [f"BystanderScoreLoaderText{s}{i}" for s in ("Left", "Right") for i in range(1, 41)]


def start():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((TESTS / "mock.lua").read_text())
    # Any unexpected global (leak or typo) fails the run.
    lua.execute("""
    function guard(names)
        local allow = {}
        for n in names:gmatch("%S+") do allow[n] = true end
        setmetatable(_G, {
            __newindex = function(t, k, v) if not allow[k] then error("leaked global " .. k, 2) end rawset(t, k, v) end,
            __index = function(_, k) if not allow[k] then error("unknown global " .. tostring(k), 2) end end,
        })
    end""")
    load = lua.eval('function(src, name, ns) local f = assert(loadstring(src, "@" .. name)) NS = ns f("BystanderScore", ns) end')
    lua.globals().guard(" ".join(ALLOWED))
    ns = lua.table()
    for line in (ADDON / "BystanderScore.toc").read_text().splitlines():
        if line.endswith(".lua"):
            load((ADDON / line).read_text(), line, ns)
    return lua


if __name__ == "__main__":
    for name in ("test.lua", "report.lua"):
        start().execute((TESTS / name).read_text())
