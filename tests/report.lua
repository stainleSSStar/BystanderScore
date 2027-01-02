local ns = NS
local function eq(actual, expected) assert(actual == expected, tostring(actual) .. " ~= " .. tostring(expected)) end
UNITS.player = { "ME", "Bystander", "MAGE" }
BystanderScoreDB = { autoScan = false }
fire("PLAYER_LOGIN") step(1)
local function record(score, role, first, second, third)
    return { s = score, r = score + 100, l = 200, c = "MAGE", t = time(),
        spec = role and { first, second, third, role = role, name = "Build", icon = "Icon" } or nil }
end
ns.Store().Bystander = record(1560, "dps", 25, 0, 0)
ns.Store().Bystander.spec.off = { 0, 0, 25, role = "healer" }
UNITS.party1, UNITS.party2, UNITS.party3 = { "HEAL", "Healer", "PRIEST" }, { "TANK", "Tank", "WARRIOR" }, { "UNKNOWN", "Unknown", "MAGE" }
ns.Store().Healer = record(2500, "healer", 14, 57, 0)
ns.Store().Tank = record(3500, "tank", 5, 8, 58)
ns.Store().Unknown = record(1200)
PARTY = 3 fire("PARTY_MEMBERS_CHANGED")
local function report(label, limit)
    ns.menu:Hide()
    SlashCmdList.BYSTANDERSCORE("report")
    if limit ~= nil then ns.menu.reportLimit:SetText(tostring(limit)) end
    for _, button in ipairs(ns.menu.items) do
        if button.shown and button.label.text == label then button.scripts.OnClick(button) return end
    end
    error("missing report channel " .. label)
end
local sentAt = {}
local realSend = SendChatMessage
SendChatMessage = function(...)
    sentAt[#sentAt + 1] = GetTime()
    realSend(...)
end
report("Say") eq(#SENT, 1) step(0.5) eq(#SENT, 1) step(4)
eq(#SENT, 4)
eq(SENT[1], "SAY:Tank - TANK - 5/8/58 T - 3500")
eq(SENT[2], "SAY:Healer - HEALER - 14/57/0 H - 2500")
eq(SENT[3], "SAY:Bystander - DPS - 25/0/0 D - 1560")
eq(SENT[4], "SAY:Unknown - ? - ?/?/? ? - 1200")
for index = 2, #sentAt do assert(sentAt[index] - sentAt[index - 1] >= 1) end
-- assigned RDF / group roles override talent-based role in the role column
UNITS.party1.role, UNITS.party2.role, UNITS.party3.role = "healer", "tank", "healer"
UNITS.player.role = "dps"
ns.Store().Healer = record(2500, "dps", 0, 13, 58)
ns.Store().Tank = record(3500, "dps", 57, 14, 0)
SENT = {} report("Say") step(5)
eq(#SENT, 4)
eq(SENT[1], "SAY:Tank - TANK - 57/14/0 D - 3500")
eq(SENT[2], "SAY:Healer - HEALER - 0/13/58 D - 2500")
eq(SENT[3], "SAY:Bystander - DPS - 25/0/0 D - 1560")
eq(SENT[4], "SAY:Unknown - HEALER - ?/?/? ? - 1200")
UNITS.party1.role, UNITS.party2.role, UNITS.party3.role, UNITS.player.role = nil, nil, nil, nil
UNITS.party2.mt = true
SENT = {} report("Say") step(5)
eq(SENT[1], "SAY:Tank - TANK - 57/14/0 D - 3500")
UNITS.party2.mt = nil
ns.Store().Healer = record(2500, "healer", 14, 57, 0)
ns.Store().Tank = record(3500, "tank", 5, 8, 58)
ns.db.spec, ns.db.enchant = false, false
ns.Store().Bystander.p = true
ns.win:Hide()
SENT = {} report("Guild") step(5)
eq(#SENT, 4)
eq(SENT[3], "GUILD:Bystander - DPS - 25/0/0 D - ~1660")
ns.db.enchant = true ns.Store().Bystander.p = nil
RAID = 40
for index = 1, 39 do
    local name = "Raidmember" .. index
    UNITS["raid" .. index] = { "RAID" .. index, name, "MAGE", offline = index == 1 }
    ns.Store()[name] = record(4000 + index, "dps", 57, 3, 11)
end
UNITS.raid40 = UNITS.player
fire("RAID_ROSTER_UPDATE")
SENT = {} sentAt = {} report("Raid") assert(#SENT <= 1) step(45)
eq(#SENT, 40)
for _, message in ipairs(SENT) do
    assert(message:find("^RAID:[^,]+ %- DPS %- %d+/%d+/%d+ D %- %d+$"), message)
end
for index = 2, #sentAt do assert(sentAt[index] - sentAt[index - 1] >= 1) end
ns.win:Show() ns.Refresh()
ns.win.scripts.OnMouseWheel(ns.win, -1)
assert(ns.rows[1].entry.name ~= "Raidmember39")
SENT = {} report("Say", 3) step(4)
eq(ns.db.reportLimit, 3) eq(#SENT, 3)
eq(SENT[1], "SAY:Raidmember39 - DPS - 57/3/11 D - 4039")
eq(SENT[3], "SAY:Raidmember37 - DPS - 57/3/11 D - 4037")
SENT = {} report("Guild") step(4) eq(#SENT, 3)
for _, invalid in ipairs({ "", "abc", "2.5", "-1", "41" }) do
    SENT = {} report("Say", invalid) step(1.2) eq(#SENT, 0) eq(ns.db.reportLimit, 3)
end
ns.menu:Hide() SlashCmdList.BYSTANDERSCORE("report")
eq(ns.menu.reportLimit:GetText(), "3")
ns.menu.reportLimit:SetText("2") ns.menu.reportLimit:SetFocus() step(2)
assert(ns.menu:IsShown())
ns.menu.reportLimit.scripts.OnEnterPressed(ns.menu.reportLimit)
eq(ns.db.reportLimit, 2)
ns.menu.reportLimit:SetFocus() ns.menu.reportLimit:SetText("5")
ns.menu.reportLimit.scripts.OnEscapePressed(ns.menu.reportLimit)
eq(ns.menu.reportLimit:GetText(), "2") eq(ns.db.reportLimit, 2)
ns.menu:Hide() SlashCmdList.BYSTANDERSCORE("options")
assert(not ns.menu.reportLimit:IsShown()) ns.menu:Hide()
INSTTYPE = "pvp"
SENT = {} report("Battleground", 3) step(4) eq(#SENT, 3)
for _, message in ipairs(SENT) do assert(message:find("^BATTLEGROUND:")) end
INSTTYPE = "none"
SENT = {} report("Say", 0) step(45) eq(#SENT, 40)
SENT = {} report("Raid") eq(#SENT, 1) report("Say") eq(#SENT, 1) step(45)
eq(#SENT, 41)
assert(SENT[1]:find("^RAID:"))
for index = 2, #SENT do assert(SENT[index]:find("^SAY:")) end
SENT = {} report("Raid") eq(#SENT, 1)
RAID, PARTY = 0, 0
wipe(ns.Store())
SENT = {} report("Say") step(3) eq(#SENT, 0)
assert(CHAT[#CHAT]:find("no scores to report yet", 1, true))
print("Report OK")
