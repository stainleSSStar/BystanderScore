-- BystanderScore - the GearScore formula (WoW 3.3.5a)
--
-- Gives the same numbers as GearScoreLite 3x04 by Mirrikat45. Everything that depends
-- only on the item is worked out once per item id and kept.
local ADDON, ns = ...

local floor, ceil, max, min, tonumber = math.floor, math.ceil, math.max, math.min, tonumber
local GetItemInfo = GetItemInfo

local SCALE = 1.8618
local HUNTER_MELEE, HUNTER_RANGED = 0.3164, 5.3224

-- slot weight, and whether a missing enchant lowers the score
local SLOTS = {
    INVTYPE_HEAD = { 1, true }, INVTYPE_NECK = { 0.5625 }, INVTYPE_SHOULDER = { 0.75, true },
    INVTYPE_CHEST = { 1, true }, INVTYPE_ROBE = { 1, true }, INVTYPE_WAIST = { 0.75 },
    INVTYPE_LEGS = { 1, true }, INVTYPE_FEET = { 0.75, true }, INVTYPE_WRIST = { 0.5625, true },
    INVTYPE_HAND = { 0.75, true }, INVTYPE_FINGER = { 0.5625 }, INVTYPE_TRINKET = { 0.5625 },
    INVTYPE_CLOAK = { 0.5625, true }, INVTYPE_2HWEAPON = { 2, true }, INVTYPE_WEAPON = { 1, true },
    INVTYPE_WEAPONMAINHAND = { 1, true }, INVTYPE_WEAPONOFFHAND = { 1, true }, INVTYPE_SHIELD = { 1, true },
    INVTYPE_HOLDABLE = { 1 }, INVTYPE_RANGED = { 0.3164, true }, INVTYPE_RANGEDRIGHT = { 0.3164 },
    INVTYPE_THROWN = { 0.3164 }, INVTYPE_RELIC = { 0.3164 },
}

-- item level -> score, by quality: (level - a) / b
local HIGH = { [4] = { 91.45, 0.65 }, [3] = { 81.375, 0.8125 }, [2] = { 73, 1 } }       -- above item level 120
local LOW = { [4] = { 26, 1.2 }, [3] = { 0.75, 1.8 }, [2] = { 8, 2 } }

-- colour per 1000 points: start value and change per point for red, green, blue
local COLORS = {
    { 0.55, 0.00045, 0.55, 0.00045, 0.55, 0.00045 },
    { 1, -0.00088, 1, 0, 1, -0.001 },
    { 0.12, -0.00012, 1, -0.0005, 0, 0.001 },
    { 0, 0.00069, 0.5, -0.00022, 1, -0.00003 },
    { 0.69, 0.00025, 0.28, 0.00019, 0.97, -0.00096 },
    { 0.94, 0.00006, 0.47, -0.00047, 0, 0 },
}

function ns.Color(score)
    score = max(1, min(score or 1, 5999))
    local step = ceil(score / 1000)
    local c, over = COLORS[step], score - (step - 1) * 1000
    return c[1] + over * c[2], c[3] + over * c[4], c[5] + over * c[6]
end

local HUNTER = {
    INVTYPE_RANGED = HUNTER_RANGED, INVTYPE_RANGEDRIGHT = HUNTER_RANGED,
    INVTYPE_2HWEAPON = HUNTER_MELEE, INVTYPE_WEAPON = HUNTER_MELEE, INVTYPE_WEAPONMAINHAND = HUNTER_MELEE,
    INVTYPE_WEAPONOFFHAND = HUNTER_MELEE, INVTYPE_HOLDABLE = HUNTER_MELEE,
}

local known = {}        -- item id -> facts, false for items without a score

-- Returns the facts about an item and its enchant id. nil: the client has not loaded the item yet.
function ns.Item(link)
    local id, enchant = link:match("item:(%d+):?(%d*)")
    if not id then return false end
    id = tonumber(id)
    local item = known[id]
    if item == nil then
        local name, _, quality, level, _, _, _, _, loc = GetItemInfo(id)
        if not name then return nil end
        local slot = SLOTS[loc]
        item = false
        if slot and quality ~= 6 then
            local q, l, scale = quality, level, 1
            if q == 5 then
                q, scale = 4, 1.3
            elseif q < 2 then
                q, scale = 2, 0.005
            elseif q == 7 then          -- heirloom
                q, l = 3, 187.05
            end
            local f = (l > 120 and HIGH or LOW)[q]
            local base = (l - f[1]) / f[2]
            local raw = max(0, floor(base * slot[1] * SCALE * scale))
            item = { level = level, loc = loc, quality = quality, raw = raw, bare = raw, hunter = HUNTER[loc] }
            if slot[2] then
                item.enchantable = true
                item.bare = floor(raw * (1 + floor(-2 * slot[1] * 100) / 100 / 100))
            end
            item.r, item.g, item.b = ns.Color(floor(base * SCALE) * 11.25)
        end
        known[id] = item
    end
    return item, tonumber(enchant) or 0
end

-- Score of one item: with the penalty for a missing enchant, and without it.
function ns.ItemScore(link)
    local item, enchant = ns.Item(link)
    if not item then return item end
    return enchant == 0 and item.bare or item.raw, item.raw, item
end

-- The original adds the off hand first. Kept, so that rounding of hunter scores matches too.
local ORDER = { 17, 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 18 }

-- Score of a whole set of gear. links: inventory slot -> item link.
-- Returns score, score without the enchant penalty, average item level, number of items,
-- or nil when an item is not loaded yet.
function ns.GearScore(links, class)
    local main, off = links[16] and ns.Item(links[16]), links[17] and ns.Item(links[17])
    local grip = 1                      -- Titan's Grip: two-handers count half
    if off and (off.loc == "INVTYPE_2HWEAPON" or main and main.loc == "INVTYPE_2HWEAPON") then grip = 0.5 end
    local hunter = class == "HUNTER"
    local total, raw, levels, count = 0, 0, 0, 0
    for _, slot in ipairs(ORDER) do
        local link = links[slot]
        if link then
            local s, r, item = ns.ItemScore(link)
            if s == nil then return nil end
            if item then
                local weight = 1
                if slot == 16 or slot == 17 then
                    weight = hunter and HUNTER_MELEE * grip or grip
                elseif slot == 18 and hunter then
                    weight = HUNTER_RANGED
                end
                total, raw = total + s * weight, raw + r * weight
                levels, count = levels + item.level, count + 1
            end
        end
    end
    return floor(total), floor(raw), count > 0 and floor(levels / count) or 0, count
end
