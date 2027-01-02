-- BystanderScore - talents: points in the three trees, the name of the build and its role
local ADDON, ns = ...

local ipairs, pairs = ipairs, pairs

-- Role of each tree. "?" = the tree is used for tanking and for damage, TANK tells which.
local ROLES = {
    WARRIOR = { "dps", "dps", "tank" }, PALADIN = { "healer", "tank", "dps" }, HUNTER = { "dps", "dps", "dps" },
    ROGUE = { "dps", "dps", "dps" }, PRIEST = { "healer", "healer", "dps" }, DEATHKNIGHT = { "?", "?", "?" },
    SHAMAN = { "dps", "dps", "healer" }, MAGE = { "dps", "dps", "dps" }, WARLOCK = { "dps", "dps", "dps" },
    DRUID = { "dps", "?", "healer" },
}
-- Talents only tanks take (spell ids, compared by name): how many of them, and at which rank, make a tank.
local TANK = {
    DEATHKNIGHT = { 49182, 49042, 55129, need = 2, rank = 3 },          -- Blade Barrier, Toughness, Anticipation
    DRUID = { 57873, need = 1, rank = 1 },                              -- Protector of the Pack
}
ns.ROLE_COLORS = { healer = { 0.35, 1, 0.45 }, tank = { 0.45, 0.7, 1 }, dps = { 1, 0.5, 0.4 } }

local function isTank(class, inspect, group)
    local rule, found = TANK[class], 0
    local wanted = {}
    for _, id in ipairs(rule) do
        local name = GetSpellInfo(id)
        if name then wanted[name] = true end
    end
    for tab = 1, 3 do
        for i = 1, GetNumTalents(tab, inspect, false) or 0 do
            local name, _, _, _, rank = GetTalentInfo(tab, i, inspect, false, group)
            if name and wanted[name] and (rank or 0) >= rule.rank then found = found + 1 end
        end
    end
    return found >= rule.need
end

local function readGroup(class, inspect, group)
    local spec, best = {}, 0
    for tab = 1, 3 do
        local name, icon, points, file = GetTalentTabInfo(tab, inspect, false, group)
        if not name then return end
        -- the answer does not say whose talents these are, but the tree's file name starts with the class
        if file and file:upper():sub(1, #class) ~= class then return false end
        spec[tab] = points or 0
        if spec[tab] > best then best, spec.name, spec.icon, spec.tab = spec[tab], name, icon, tab end
    end
    if best == 0 then return end
    spec.role = ROLES[class] and ROLES[class][spec.tab] or "dps"
    if spec.role == "?" then spec.role = isTank(class, inspect, group) and "tank" or "dps" end
    return spec
end

-- Talents of the inspected player, or your own; nil = no points spent, false = talents of someone else.
-- off = the second set of a player with dual specialization.
function ns.ReadSpec(class, inspect)
    local active = GetActiveTalentGroup(inspect, false) or 1
    local spec = class and readGroup(class, inspect, active)
    if spec and (GetNumTalentGroups(inspect, false) or 1) > 1 then spec.off = readGroup(class, inspect, 3 - active) end
    return spec
end

-- Assigned group role (Random Dungeon Finder / party / raid), or nil when none is set.
-- In 3.3.5a UnitGroupRolesAssigned returns three booleans: isTank, isHealer, isDamage.
function ns.GroupRole(unit)
    if not unit then return end
    if UnitGroupRolesAssigned then
        local tank, healer, damage = UnitGroupRolesAssigned(unit)
        if type(tank) == "string" then
            if tank == "TANK" then return "tank" end
            if tank == "HEALER" then return "healer" end
            if tank == "DAMAGER" then return "dps" end
        elseif tank then
            return "tank"
        elseif healer then
            return "healer"
        elseif damage then
            return "dps"
        end
    end
    if GetPartyAssignment and GetPartyAssignment("MAINTANK", unit) then
        return "tank"
    end
end

function ns.SpecPoints(spec) return spec[1] .. "/" .. spec[2] .. "/" .. spec[3] end

function ns.SpecName(spec, class)
    local label = class and LOCALIZED_CLASS_NAMES_MALE[class]
    return spec.name .. (label and " " .. label or "")
end

-- "Holy Priest (healer)", the role in its colour
function ns.SpecTitle(spec, class)
    local c = ns.ROLE_COLORS[spec.role]
    return ("%s |cff%02x%02x%02x(%s)|r"):format(ns.SpecName(spec, class), c[1] * 255, c[2] * 255, c[3] * 255, spec.role)
end
