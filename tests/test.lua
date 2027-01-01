local function eq(a, b, m) if a ~= b then error((m or "") .. " expected " .. tostring(b) .. " got " .. tostring(a), 2) end end
local ns, tip = NS, GameTooltip
local function count(name) local n = 0 for _, v in ipairs(NOTIFIED) do if v == name then n = n + 1 end end return n end

-- formula: values produced by the original GearScoreLite 3x04
ITEMS = {
    [1] = { 4, 277, "INVTYPE_HEAD" }, [2] = { 4, 264, "INVTYPE_NECK" }, [3] = { 4, 264, "INVTYPE_SHOULDER" },
    [5] = { 4, 264, "INVTYPE_ROBE" }, [16] = { 5, 284, "INVTYPE_2HWEAPON" }, [17] = { 4, 264, "INVTYPE_2HWEAPON" },
    [18] = { 4, 277, "INVTYPE_RANGED" }, [20] = { 3, 200, "INVTYPE_FINGER" }, [21] = { 7, 1, "INVTYPE_TRINKET" },
    [22] = { 1, 1, "INVTYPE_CHEST" }, [23] = { 1, 1, "INVTYPE_TABARD" }, [24] = { 2, 100, "INVTYPE_WAIST" },
}
local want = {
    [1] = { 520, 531 },
    [2] = { 278, 278 },
    [3] = { 364, 370 },
    [5] = { 484, 494 },
    [16] = { 1375, 1433 },
    [17] = { 948, 988 },
    [18] = { 166, 168 },
    [20] = { 152, 152 },
    [21] = { 136, 136 },
    [22] = { 0, 0 },
    [24] = { 64, 64 },
}
for id, w in pairs(want) do
    local bare, raw = ns.ItemScore(link(id))
    eq(bare, w[1], "item " .. id .. " without enchant") eq(raw, w[2], "item " .. id)
    eq((ns.ItemScore(link(id, 3817))), w[2], "item " .. id .. " enchanted")
end
eq(ns.ItemScore(link(23)), false, "tabard has no score") eq(ns.ItemScore(link(999)), nil, "unknown item")
local before = ITEMCALLS for _ = 1, 50 do ns.ItemScore(link(1)) end eq(ITEMCALLS, before, "item facts are kept")
local set = { [1] = link(1, 1), [2] = link(2), [3] = link(3), [5] = link(5, 1), [16] = link(16, 1), [17] = link(17, 1), [18] = link(18, 1) }
do local s, _, l = ns.GearScore(set, "MAGE") eq(s, 3045) eq(l, 270) end
do local s, _, l = ns.GearScore(set, "HUNTER") eq(s, 2944) eq(l, 270) end

-- login: own score, once for a burst of events
local function item(slots) local t = {} for s, l in pairs(slots) do t[s] = l end return t end
UNITS = { player = { "ME", "Me", "MAGE", gear = item(set) } }
fire("ADDON_LOADED", "BystanderScore") fire("PLAYER_LOGIN") fire("PLAYER_ENTERING_WORLD") step(1)
local mage, mageRaw = ns.GearScore(set, "MAGE")
eq(ns.Points(ns.Get("Me")), mage) eq(#CHAT, 0) eq(SLASH_BYSTANDERSCORE3, "/gs")
local badge = PaperDollFrame.kids[2] eq(badge.value.text, tostring(mage)) assert(badge.shown)
local calls, real = 0, ns.GearScore
ns.GearScore = function(...) calls = calls + 1 return real(...) end
UNITS.player.gear[2] = nil
for _ = 1, 16 do fire("PLAYER_EQUIPMENT_CHANGED") fire("UNIT_INVENTORY_CHANGED", "player") end
step(1) eq(calls, 1, "one computation per gear swap") ns.GearScore = real
assert(ns.Points(ns.Get("Me")) < mage) eq(badge.value.text, tostring(ns.Points(ns.Get("Me"))))
UNITS.player.gear[2] = link(2) fire("PLAYER_EQUIPMENT_CHANGED") step(1)
tip:SetUnit("player") assert(tip:find("^GearScore: " .. mage)) eq(#NOTIFIED, 0, "never inspects yourself")

-- hovering: gear readable at once
local function player(guid, name, class, gear) return { guid, name, class or "MAGE", gear = gear or item(set) } end
UNITS.mouseover = player("G1", "Quick") tip:SetUnit("mouseover")
local l, r = tip:find("^GearScore") eq(l, "GearScore: " .. mage) eq(r, "(iLevel " .. ns.Get("Quick").l .. ")")
eq(count("Quick"), 1) step(5) tip:SetUnit("mouseover") eq(count("Quick"), 1, "fresh score is not asked again")
step(15) tip:SetUnit("mouseover") eq(count("Quick"), 2, "old score is refreshed") step(4)

-- gear that arrives later updates the open tooltip, with no second line
DELAY = true UNITS.mouseover = player("G2", "Slow") tip:SetUnit("mouseover")
eq((tip:find("^GearScore")), "GearScore: ...") eq(tip.n, 2)
step(1) INSPECTED = "G2" fire("INSPECT_TALENT_READY")
eq((tip:find("^GearScore")), "GearScore: " .. mage) eq(tip.n, 2) DELAY = false

-- items the client has not loaded: ask once, no half score, then the full one
LOADED[1] = true ITEMS[31], ITEMS[1] = ITEMS[1], ITEMS[1] LOADED[31] = true
UNITS.mouseover = player("G3", "Uncached", "MAGE", { [1] = link(31, 1), [2] = link(2) }) step(2) tip:SetUnit("mouseover")
eq((tip:find("^GearScore")), "GearScore: ...") step(1) eq(#ASKED, 1) eq(ASKED[1], 31) assert(not ns.Get("Uncached"))
LOADED = {} step(0.5) eq((tip:find("^GearScore")), "GearScore: " .. real({ [1] = link(31, 1), [2] = link(2) }, "MAGE"))
-- never loaded: marked with ~, and it cannot replace a full reading
LOADED[31] = true ITEMS[32] = ITEMS[1] LOADED[32] = true
UNITS.mouseover = player("G4", "Partial", "MAGE", { [1] = link(32), [2] = link(2) }) step(2) tip:SetUnit("mouseover") step(4)
assert(ns.Get("Partial").p) assert(tip:find("^GearScore: ~"))
local full = ns.Get("Quick").s step(20) UNITS.mouseover = player("G1", "Quick", "MAGE", { [1] = link(32), [2] = link(2) })
tip:SetUnit("mouseover") step(4) eq(ns.Get("Quick").s, full) LOADED = {}

-- quick mouse movement: requests stay apart and the last player wins
step(5) local n0 = #NOTIFIED
for i = 1, 5 do UNITS.mouseover = player("F" .. i, "Fast" .. i) tip:SetUnit("mouseover") end
eq(#NOTIFIED, n0 + 1) step(1) eq(#NOTIFIED, n0 + 2) eq(NOTIFIED[#NOTIFIED], "Fast5") eq((tip:find("^GearScore")), "GearScore: " .. mage)
-- the player walked away before the answer: nobody gets the wrong gear
step(5) DELAY = true UNITS.mouseover = player("H1", "Gone") tip:SetUnit("mouseover")
UNITS.mouseover = { "N1", "Npc", "MAGE", npc = 1 } INSPECTED = "H1" tip:SetUnit("mouseover") step(4)
assert(not ns.Get("Gone") and not ns.Get("Npc")) eq(tip.n, 1)
step(20) UNITS.mouseover = player("H2", "Gone") tip:SetUnit("mouseover") UNITS.mouseover = player("H3", "Next") INSPECTED = "H3" step(4)
assert(not ns.Get("Gone"), "gear of the next player saved under the wrong name") DELAY = false

-- combat, range, enemies: no inspect, remembered score still shown
LOCK = true UNITS.mouseover = player("G1", "Quick") step(20) local n1 = #NOTIFIED tip:SetUnit("mouseover")
eq(#NOTIFIED, n1) assert(tip:find("^GearScore: " .. mage)) UNITS.mouseover = player("X1", "New") tip:SetUnit("mouseover") eq(tip.n, 1) LOCK = false
UNITS.mouseover = player("G1", "Quick") UNITS.mouseover.far = true step(700) tip:SetUnit("mouseover")
eq(#NOTIFIED, n1) assert(tip:find("ago%)")) UNITS.mouseover = player("E1", "Enemy") UNITS.mouseover.enemy = true tip:SetUnit("mouseover") eq(tip.n, 1)
-- unit frames of other addons
UNITS.raid7 = player("G7", "Framed") UNITS.mouseover = nil FOCUSFRAME = { unit = "raid7" } tip.hideunit = true tip:SetUnit("raid7")
assert(tip:find("^GearScore: " .. mage)) tip.hideunit = nil FOCUSFRAME = false UNITS.raid7 = nil

-- inspect window open: hands off, but its data is used
step(5) UNITS.target = player("T1", "Target", "HUNTER") openInspect("target") step(0.5)
local hunter = real(set, "HUNTER") eq(ns.Points(ns.Get("Target")), hunter) eq(InspectPaperDollFrame.kids[2].value.text, tostring(hunter))
step(20) UNITS.mouseover = player("X2", "Other") local n2 = #NOTIFIED tip:SetUnit("mouseover") eq(tip.n, 1) step(3) eq(#NOTIFIED, n2) InspectFrame.shown = false

-- talents: points, name of the build, role, second set
local function build(guid, name, class, talents) TALENTS[guid] = talents step(5) UNITS.mouseover = player(guid, name, class) tip:SetUnit("mouseover") step(0.3) local rec = ns.Get(name) return rec and rec.spec end
do
    local spec = build("S1", "Healer", "PRIEST", { active = 1, { 14, 57, 0 }, { 13, 0, 58 } })
    eq(ns.SpecPoints(spec), "14/57/0") eq(spec.role, "healer") eq(spec.name, "Holy") eq(spec.icon, "icon2") eq(spec.off.role, "dps") eq(ns.SpecPoints(spec.off), "13/0/58")
    local l, r = tip:find("^Holy Priest") assert(l:find("%(healer%)")) eq(r, "14/57/0") eq(tip.n, 3)
    eq(build("S2", "Shadow", "PRIEST", { active = 2, { 14, 57, 0 }, { 13, 0, 58 } }).role, "dps", "the active set counts")
    eq(build("S3", "Deathtank", "DEATHKNIGHT", { active = 1, { 53, 10, 8, ranks = { ["Blade Barrier"] = 5, Anticipation = 5 } } }).role, "tank")
    eq(build("S4", "Deathdps", "DEATHKNIGHT", { active = 1, { 0, 17, 54, ranks = { ["Blade Barrier"] = 5, Toughness = 1 } } }).role, "dps")
    eq(build("S5", "Bear", "DRUID", { active = 1, { 0, 60, 11, ranks = { ["Protector of the Pack"] = 3 } } }).role, "tank")
    eq(build("S6", "Cat", "DRUID", { active = 1, { 0, 55, 16 } }).role, "dps") eq(build("S7", "Tree", "DRUID", { active = 1, { 18, 0, 53 } }).role, "healer")
    eq(build("S8", "Fresh", "PRIEST", { active = 1, { 0, 0, 0 } }), nil, "no points spent") eq(tip.n, 2)
    -- switched off
    ns.db.spec = false step(20) UNITS.mouseover = player("S1", "Healer", "PRIEST") tip:SetUnit("mouseover") eq(tip.n, 2) ns.db.spec = true
    -- two requests under way: the first answer belongs to the first player, not to the one hovered now
    step(5) SILENT = true TALENTS.Q1, TALENTS.Q2 = { active = 1, { 57, 14, 0 } }, { active = 1, { 0, 13, 58 } }
    UNITS.mouseover = player("Q1", "Early", "PRIEST") tip:SetUnit("mouseover") step(0.6) UNITS.mouseover = player("Q2", "Late", "PRIEST") tip:SetUnit("mouseover")
    INSPECTTALENTS = { "Q1", "PRIEST" } fire("INSPECT_TALENT_READY") eq(ns.Get("Late").spec, nil, "talents of another player")
    -- an answer after its time ran out is recognised by the class
    step(5) UNITS.mouseover = player("Q3", "Wrong", "MAGE") tip:SetUnit("mouseover") INSPECTTALENTS = { "Q1", "PRIEST" } fire("INSPECT_TALENT_READY") eq(ns.Get("Wrong").spec, nil) SILENT = false step(5)
    -- your own talents, also after switching
    TALENTS.ME = { active = 1, { 57, 14, 0 }, { 18, 0, 53 } } fire("PLAYER_TALENT_UPDATE") step(0.5) eq(ns.Get("Me").spec.name, "Arcane") TALENTS.ME.active = 2 fire("ACTIVE_TALENT_GROUP_CHANGED") step(0.5) eq(ns.Get("Me").spec.name, "Frost")
end

-- items in tooltips
UNITS.mouseover = nil tip:SetItem(link(1)) eq(tip.n, 2, "one line even when the event fires twice")
eq((tip:find("^GearScore")), "GearScore: " .. want[1][1]) tip:SetItem(link(23)) eq(tip.n, 1)
UNITS.player[3] = "HUNTER" ItemRefTooltip:SetItem(link(18, 1)) assert(ItemRefTooltip:find("^HunterScore: " .. math.floor(want[18][2] * 5.3224))) UNITS.player[3] = "MAGE"

-- window: group view, automatic scan
local function shownRows() local t = {} for _, r in ipairs(ns.rows) do if r.shown then t[#t + 1] = r end end return t end
step(1) eq(#shownRows(), 1) eq(shownRows()[1].left.text, "1. Me")
UNITS.party1, UNITS.party2, UNITS.party3 = player("P1", "Ann", "PRIEST", { [1] = link(1, 1) }), player("P2", "Bob"), player("P3", "Cid")
UNITS.party2.far = true UNITS.party3.offline = true PARTY = 3 fire("PARTY_MEMBERS_CHANGED") step(5)
eq(#shownRows(), 4) eq(count("Ann"), 1) eq(count("Bob"), 0) eq(ns.rows[2].left.text, "2. Ann") eq(ns.rows[3].right.text, "?")
UNITS.party2.far = nil LOCK = true step(5) eq(count("Bob"), 0, "no scan in combat") LOCK = false step(5) eq(count("Bob"), 1)
step(60) eq(count("Ann"), 1) step(300) eq(count("Ann"), 2, "rescanned after five minutes")
assert(ns.win.title.text:find("^Group .*avg"))
-- a failing member does not block the others
DELAY = true ns.Remove("Ann") ns.Remove("Bob") local a, b = count("Ann"), count("Bob") step(9) assert(count("Ann") > a and count("Bob") > b) DELAY = false step(20) assert(ns.Get("Ann") and ns.Get("Bob"))
-- talents in the window; the icon of the previous player does not stay on a reused row
TALENTS.P1 = { active = 1, { 14, 57, 0 }, { 13, 0, 58 } } ns.Rescan("Ann") step(5)
do local n = 0 for _, r in ipairs(ns.rows) do if r.shown and r.entry.name == "Ann" then n = n + 1 eq(r.icon.tex, "icon2") assert(r.spec.text:find("H|r 14/57/0")) r.scripts.OnEnter(r) assert(tip:find("^Holy Priest") and tip:find("^Second: Shadow Priest")) r.scripts.OnLeave(r) elseif r.shown and r.entry.name == "Bob" then n = n + 1 eq(r.icon.tex, nil) eq(r.spec.text, "") end end eq(n, 2) end
-- row tooltip, clicks, menu, report
local row for _, r in ipairs(ns.rows) do if r.shown and r.entry.name == "Ann" then row = r end end
row.scripts.OnEnter(row) assert(tip:find("^GearScore")) assert(tip:find("^Item 1")) row.scripts.OnLeave(row)
row.scripts.OnClick(row, "LeftButton") eq(OPENED[#OPENED], "party1")
-- heirlooms and legendary items: the item list opens and shows them all
do
    local saved = UNITS.party1.gear
    UNITS.party1.gear = { [1] = link(1, 1), [13] = link(21), [16] = link(16, 1) }
    ns.Rescan("Ann") step(5)
    row.scripts.OnEnter(row) assert(tip.shown)
    local _, trinket, n = tip:find("^Item 21") eq(trinket, "136 (1)")
    local c = _G["GameTooltipTextLeft" .. n].tcol eq(c[1], 0.9) eq(c[2], 0.8) eq(c[3], 0.5)
    assert(tip:find("^Item 16") and tip:find("^Item 1$") and tip:find("^Last read"))
    row.scripts.OnLeave(row) UNITS.party1.gear = saved ns.Rescan("Ann") step(5)
end
MOUSEOVERMENU = true row.scripts.OnClick(row, "RightButton") assert(ns.menu.shown)
ns.menu.items[3].scripts.OnClick(ns.menu.items[3]) assert(SENT[1]:find("^PARTY:Ann %- HEALER %- 14/57/0 H %- %d+$"))
SENT = {} SlashCmdList.BYSTANDERSCORE("report") eq(ns.menu.items[1].label.text, "Party") ns.menu.items[1].scripts.OnClick(ns.menu.items[1])
step(4) eq(#SENT, 3) assert(SENT[1]:find("^PARTY:Bob %- %? %- %?/%?/%? %? %- %d+$")) assert(SENT[2]:find("^PARTY:Me %- DPS %- 18/0/53 D %- %d+$")) assert(SENT[3]:find("Ann %- HEALER %- 14/57/0 H"))
RAID = 25 for i = 1, 25 do UNITS["raid" .. i] = i == 25 and UNITS.player or player("R" .. i, "Raidmember" .. i) ns.Store()["Raidmember" .. i] = { s = 5000 + i, r = 5100, l = 250, c = "MAGE", t = time() } end
SENT = {} SlashCmdList.BYSTANDERSCORE("report") ns.menu.items[1].scripts.OnClick(ns.menu.items[1]) step(27) eq(#SENT, 25) for _, message in ipairs(SENT) do assert(message:find("^RAID:.* %- .* %- .* %- ~?%d+$") and not message:find(", ")) end
eq(#shownRows(), 10) ns.win.scripts.OnMouseWheel(ns.win, -1) eq(ns.rows[1].left.text:sub(1, 2), "2.") RAID = 0
-- options: every switch works both ways; the enchant switch changes shown scores at once
SlashCmdList.BYSTANDERSCORE("options") for k = 1, 12 do for _ = 1, 2 do ns.menu.items[k].scripts.OnClick(ns.menu.items[k]) end end
ns.menu.items[5].scripts.OnClick(ns.menu.items[5]) eq(ns.Points(ns.Get("Me")), mageRaw) eq(badge.value.text, tostring(mageRaw)) assert(mageRaw > mage)
tip:SetItem(link(1)) eq((tip:find("^GearScore")), "GearScore: " .. want[1][2]) ns.menu.items[5].scripts.OnClick(ns.menu.items[5])
ns.db.compare = true UNITS.mouseover = player("G1", "Quick", "MAGE", { [1] = link(1, 1) }) step(20) tip:SetUnit("mouseover") assert(tip:find("^Your score: " .. mage))
ns.menu.items[1].scripts.OnClick(ns.menu.items[1]) tip:SetUnit("mouseover") if not ns.db.players then eq(tip.n, 1) end ns.menu:Hide()
-- commands
for _, c in ipairs({ "test", "scan", "reset", "nonsense", "", "" }) do SlashCmdList.BYSTANDERSCORE(c) step(0.5) end
SlashCmdList.BYSTANDERSCORE("test") eq(#shownRows(), 6) SENT = {} SlashCmdList.BYSTANDERSCORE("report") ns.menu.items[1].scripts.OnClick(ns.menu.items[1]) step(4)
for _, s in ipairs(SENT) do assert(not s:find("Test"), "test players are not reported") end
SlashCmdList.BYSTANDERSCORE("clear") PARTY = 0 UNITS = { player = UNITS.player } step(2) local left = 0 for _ in pairs(ns.Store()) do left = left + 1 end eq(left, 1)
-- saved scores older than a week are dropped, GearScoreLite is pointed out
ns.Store().Old = { s = 1, r = 1, l = 1, t = time() - 8 * 86400 } ns.Store().Recent = { s = 1, r = 1, l = 1, t = time() - 86400 }
ADDONS.GearScoreLite = 1 CHAT = {} fire("PLAYER_LOGIN") assert(not ns.Store().Old and ns.Store().Recent) assert(CHAT[1]:find("Disable it"))
print("OK")
