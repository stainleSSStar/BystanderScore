-- BystanderScore - reading gear, inspecting and the saved scores (WoW 3.3.5a)
--
-- Only one inspect request runs at a time, never in combat and never while an inspect
-- window is open (it would swap the talents shown there). Inspects made by the game or by
-- other addons are read too, so nothing is asked twice.
local ADDON, ns = ...

local GetTime, time, pairs, ipairs, wipe = GetTime, time, pairs, ipairs, wipe
local UnitExists, UnitIsPlayer, UnitIsUnit, UnitName, UnitGUID = UnitExists, UnitIsPlayer, UnitIsUnit, UnitName, UnitGUID
local GetInventoryItemLink, GetInventoryItemTexture = GetInventoryItemLink, GetInventoryItemTexture

local GAP = 1.5                 -- seconds between inspect requests of the group scan
local HOVER_GAP = 0.5           -- the same for hovered players, who go first
local WAIT = 3                  -- how long to wait for the gear of one player
local FRESH = 15                -- hovering again sooner does not inspect again
local GROUP_RESCAN = 300        -- group members are read again after this long
local RETRY = 15                -- after a failed group scan
local KEEP_DAYS = 7             -- how long scores are remembered

ns.defaults = {
    shown = true, locked = false, players = true, items = true, level = true, compare = false, enchant = true,
    autoScan = true, paperdoll = true, minimap = true, minimapAngle = 180, rows = 10, scale = 1, width = 230,
}

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffff3333BystanderScore:|r " .. msg)
end

---------------------------------------------------------------------------
-- Records. store = saved: { s = score, r = score without the enchant penalty,
-- l = item level, c = class, t = time, p = some items were not readable }
---------------------------------------------------------------------------
local db, store, me
local session = {}              -- name -> { links = gear, seen = GetTime() of the last read, retry = ... }

local function fullName(unit)
    local name, realm = UnitName(unit)
    if not name or name == UNKNOWN then return end
    if realm and realm ~= "" then name = name .. "-" .. realm end
    return name
end
ns.FullName = fullName

local function sessionOf(name)
    local s = session[name]
    if not s then
        s = {}
        session[name] = s
    end
    return s
end

function ns.Store() return store end
function ns.Me() return me end
function ns.Get(name) return store[name] end
function ns.Links(name) return session[name] and session[name].links end
function ns.Points(rec) return db.enchant and rec.s or rec.r end

function ns.Remove(name)
    store[name], session[name] = nil, nil
    ns.dirty = true
end

function ns.Clear()
    wipe(store)
    wipe(session)
    ns.UpdateOwn()
end

---------------------------------------------------------------------------
-- Reading gear
---------------------------------------------------------------------------
local loader                    -- hidden tooltip that makes the client load unknown items
local function loadItem(id)
    if not loader then
        loader = CreateFrame("GameTooltip", "BystanderScoreLoader", nil, "GameTooltipTemplate")
    end
    loader:SetOwner(WorldFrame, "ANCHOR_NONE")
    loader:SetHyperlink("item:" .. id)
    loader:Hide()
end

-- Returns the gear links, and the number of items that are worn but not readable yet.
local function readGear(unit, asked)
    local links, missing = {}, 0
    for slot = 1, 18 do
        if slot ~= 4 then
            local link = GetInventoryItemLink(unit, slot)
            local id = link and link:match("item:(%d+)") or not link and GetInventoryItemID and GetInventoryItemID(unit, slot)
            if link and ns.Item(link) ~= nil then
                links[slot] = link
            elseif id or GetInventoryItemTexture(unit, slot) then
                missing = missing + 1
                if id and not asked[id] then
                    asked[id] = true
                    loadItem(id)
                end
            end
        end
    end
    return links, missing
end

local function save(name, class, links, partial)
    local score, raw, level, count = ns.GearScore(links, class)
    if not score or count == 0 then return end
    local s, rec = sessionOf(name), store[name]
    if not rec then
        rec = {}
        store[name] = rec
    elseif partial and not rec.p then
        return                          -- half a set never replaces a full reading
    end
    rec.s, rec.r, rec.l, rec.c, rec.t, rec.p = score, raw, level, class, time(), partial or nil
    s.links, s.seen = links, GetTime()
    ns.dirty = true
    return true
end

---------------------------------------------------------------------------
-- Your own score: recomputed once after a gear change, not once per slot
---------------------------------------------------------------------------
local ownAt, ownAsked, ownTries = nil, {}, 0

function ns.UpdateOwn()
    ownAt, ownTries = GetTime() + 0.2, 0
end

local function readOwn(now)
    ownAt = nil
    local _, class = UnitClass("player")
    local links, missing = readGear("player", ownAsked)
    if missing > 0 and ownTries < 20 then
        ownTries = ownTries + 1
        ownAt = now + 0.5
        return
    end
    if next(links) == nil then store[me] = nil end          -- wearing nothing
    save(me, class, links, missing > 0)
    ns.dirty = true
    if ns.OnScore then ns.OnScore(me) end
end

---------------------------------------------------------------------------
-- Group
---------------------------------------------------------------------------
local group = {}                -- name -> unit

function ns.Group()
    wipe(group)
    local raid = GetNumRaidMembers()
    for i = 1, raid do
        local name = fullName("raid" .. i)
        if name then group[name] = "raid" .. i end
    end
    if raid == 0 then
        for i = 1, GetNumPartyMembers() do
            local name = fullName("party" .. i)
            if name then group[name] = "party" .. i end
        end
        group[me] = "player"
    end
    return group
end

function ns.UnitOf(name)
    local unit = group[name]
    if unit and fullName(unit) == name then return unit end
    for _, u in ipairs({ "target", "mouseover", "focus" }) do
        if UnitExists(u) and UnitIsPlayer(u) and fullName(u) == name then return u end
    end
end

---------------------------------------------------------------------------
-- Inspecting
---------------------------------------------------------------------------
local watch                     -- the player whose gear is on its way
local lastRequest = -99
local hoverName                 -- hovered player waiting for a free slot

local function inspectOpen()
    return InspectFrame and InspectFrame:IsShown() or Examiner and Examiner:IsShown()
end

local function finish(ok)
    local w = watch
    watch = nil
    if not ok then sessionOf(w.name).retry = GetTime() + RETRY end
    if ns.OnScore then ns.OnScore(w.name) end
end

local function readWatch(last)
    local w = watch
    if UnitGUID(w.unit) ~= w.guid then
        local unit = ns.UnitOf(w.name)
        if not unit or UnitGUID(unit) ~= w.guid then return finish(w.read) end
        w.unit = unit
    end
    local links, missing = readGear(w.unit, w.asked)
    if missing == 0 or last then
        if save(w.name, w.class, links, missing > 0) then w.read = true end
    end
    if last then
        finish(w.read)
    elseif w.read and ns.OnScore then
        ns.OnScore(w.name)
    end
end

local function onNotify(unit)
    if not store or not unit or not UnitIsPlayer(unit) or UnitIsUnit(unit, "player") then return end
    local name = fullName(unit)
    if not name then return end
    lastRequest = GetTime()
    local _, class = UnitClass(unit)
    watch = { unit = unit, name = name, guid = UnitGUID(unit), class = class, asked = {}, ends = lastRequest + WAIT }
end
hooksecurefunc("NotifyInspect", onNotify)

local function reachable(unit)
    return UnitIsConnected(unit) and UnitIsVisible(unit) and CanInspect(unit) and CheckInteractDistance(unit, 1)
end

local function free(now, gap)
    return now - lastRequest >= gap and not InCombatLockdown() and not inspectOpen()
end

local function inspect(unit)
    NotifyInspect(unit)                 -- onNotify starts the watch
    if watch then readWatch() end       -- worn items are often readable at once
end

-- Called for the hovered player. Returns true when a new reading is under way.
function ns.Want(unit, name)
    hoverName = nil
    local s, now = session[name], GetTime()
    if watch and watch.name == name then return true end
    if s and s.seen and now - s.seen < FRESH then return end
    if InCombatLockdown() or inspectOpen() or not reachable(unit) then return end
    if free(now, HOVER_GAP) then inspect(unit) else hoverName = name end
    return true
end

function ns.Pending(name)
    return hoverName == name or watch ~= nil and watch.name == name
end

function ns.Rescan(name)
    for n, s in pairs(session) do
        if not name or n == name then s.seen, s.retry = nil, nil end
    end
    ns.UpdateOwn()
end

local function scanGroup(now)
    if GetNumRaidMembers() == 0 and GetNumPartyMembers() == 0 then return end
    local best, oldest
    for name, unit in pairs(ns.Group()) do
        if name ~= me then
            local s = session[name]
            local seen = s and s.seen or 0
            if (seen == 0 or now - seen > GROUP_RESCAN) and now >= (s and s.retry or 0)
                and (not oldest or seen < oldest) and reachable(unit) then
                best, oldest = unit, seen
            end
        end
    end
    if best then inspect(best) end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local function login()
    if type(BystanderScoreDB) ~= "table" then BystanderScoreDB = {} end
    db = BystanderScoreDB
    for k, v in pairs(ns.defaults) do
        if db[k] == nil then db[k] = v end
    end
    ns.db = db
    me = UnitName("player")
    db.realms = db.realms or {}
    local realm = GetRealmName()
    db.realms[realm] = db.realms[realm] or {}
    store = db.realms[realm]
    local limit = time() - KEEP_DAYS * 86400
    for name, rec in pairs(store) do
        if (rec.t or 0) < limit then store[name] = nil end
    end
    ns.InitUI()
    ns.InitTooltips()
    ns.UpdateOwn()
    if IsAddOnLoaded("GearScoreLite") or IsAddOnLoaded("GearScore") then
        ns.Print("GearScore is enabled too. Disable it, or tooltips will show the score twice.")
    end
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED",
    "INSPECT_TALENT_READY", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "UNIT_NAME_UPDATE" }) do
    f:RegisterEvent(e)
end
f:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        login()
    elseif not store then
        return
    elseif event == "INSPECT_TALENT_READY" then
        if watch then readWatch() end
        if watch and watch.read then finish(true) end           -- all there, free for the next one
    elseif event == "UNIT_INVENTORY_CHANGED" then
        if unit == "player" then
            ns.UpdateOwn()
        elseif watch and unit and UnitGUID(unit) == watch.guid then
            readWatch()
        end
    elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
        ns.UpdateOwn()
    else
        ns.dirty = true
    end
end)

local acc, scanAcc = 0, 0
f:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + elapsed
    if acc < 0.2 or not store then return end
    scanAcc = scanAcc + acc
    acc = 0
    local now = GetTime()
    if ownAt and now >= ownAt then readOwn(now) end
    if hoverName then
        local unit = ns.UnitOf(hoverName)
        if not unit then
            hoverName = nil
        elseif free(now, HOVER_GAP) then
            hoverName = nil
            if reachable(unit) then inspect(unit) end
        end
    end
    if watch then
        if now >= watch.ends then readWatch(true) elseif not watch.read then readWatch() end
    elseif scanAcc >= 1 then
        scanAcc = 0
        if db.autoScan and free(now, GAP) then scanGroup(now) end
    end
end)
