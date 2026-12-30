-- BystanderScore - scores in tooltips, on the character window and on the inspect window
local ADDON, ns = ...

local floor, abs = math.floor, math.abs
local LABEL = "GearScore: "

local db
local hover                     -- player shown in GameTooltip: { name, guid, line, spec, compare }

---------------------------------------------------------------------------
-- Players
---------------------------------------------------------------------------
local function tooltipUnit()
    local name, unit = GameTooltip:GetUnit()
    if unit and UnitExists(unit) then return unit end
    if not name then return end
    if UnitExists("mouseover") and UnitName("mouseover") == name then return "mouseover" end
    local focus = GetMouseFocus()               -- unit frames of other addons
    unit = focus and (focus.unit or focus.GetAttribute and focus:GetAttribute("unit"))
    if type(unit) == "string" and UnitExists(unit) and UnitName(unit) == name then return unit end
end

local function texts(name)
    local rec = ns.Get(name)
    if not rec then return LABEL .. (ns.Pending(name) and "..." or "unknown"), " ", 0.6, 0.6, 0.6 end
    local score = ns.Points(rec)
    local left = LABEL .. (rec.p and "~" or "") .. score
    local age = time() - rec.t
    if age >= 600 then left = left .. " |cff999999(" .. ns.Ago(age) .. " ago)|r" end
    return left, db.level and "(iLevel " .. rec.l .. ")" or " ", ns.Color(score)
end

local function compareTexts(name)
    local rec, mine = ns.Get(name), ns.Get(ns.Me())
    if not db.compare or not rec or not mine or name == ns.Me() then return end
    local own = ns.Points(mine)
    local diff = own - ns.Points(rec)
    local r, g, b = 0, 1, 0
    if diff < 0 then r, g = 1, 0 elseif diff == 0 then b = 1 end
    return "Your score: " .. own, "(" .. (diff < 0 and "-" or "+") .. abs(diff) .. ")", r, g, b
end

-- Adds a line, or rewrites line n when it exists already. Returns the line number.
local function put(n, left, right, r, g, b)
    if not n then
        GameTooltip:AddDoubleLine(left, right, r, g, b, r, g, b)
        return GameTooltip:NumLines()
    end
    local l, rt = _G["GameTooltipTextLeft" .. n], _G["GameTooltipTextRight" .. n]
    l:SetText(left)
    l:SetTextColor(r, g, b)
    rt:SetText(right)
    rt:SetTextColor(r, g, b)
    return n
end

-- False when the tooltip was rebuilt since and our line is gone.
local function written()
    local line = hover and _G["GameTooltipTextLeft" .. hover.line]
    return line and (line:GetText() or ""):sub(1, #LABEL) == LABEL
end

local function write()
    hover.line = put(hover.line, texts(hover.name))
    local rec = ns.Get(hover.name)
    if db.spec and rec and rec.spec then
        hover.spec = put(hover.spec, ns.SpecTitle(rec.spec, rec.c), ns.SpecPoints(rec.spec), 1, 1, 1)
    end
    local left, right, r, g, b = compareTexts(hover.name)
    if left then hover.compare = put(hover.compare, left, right, r, g, b) end
end

local function onUnit()
    if not db.players or written() then return end
    local unit = tooltipUnit()
    if not unit or not UnitIsPlayer(unit) then return end
    local name = ns.FullName(unit)
    if not name then return end
    local coming = name ~= ns.Me() and ns.Want(unit, name)
    if not ns.Get(name) and not coming then return end
    hover = { name = name, guid = UnitGUID(unit) }
    write()
end

-- A score arrived or changed: refresh the open tooltip and the inspect window.
local function updateTooltip(name)
    if not hover or hover.name ~= name or not GameTooltip:IsShown() or not written() then return end
    local unit = tooltipUnit()
    if not unit or UnitGUID(unit) ~= hover.guid then return end
    write()
    GameTooltip:Show()                          -- fit the new text
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------
local function onItem(tip)
    if tip.bystanderScore or not db.items then return end
    local _, link = tip:GetItem()
    if not link then return end
    local score, raw, item = ns.ItemScore(link)
    if not item then return end
    tip.bystanderScore = true
    if not db.enchant then score = raw end
    local r, g, b = item.r, item.g, item.b
    tip:AddDoubleLine(LABEL .. score, db.level and "(iLevel " .. item.level .. ")" or " ", r, g, b, r, g, b)
    if item.hunter and select(2, UnitClass("player")) == "HUNTER" then
        tip:AddLine("HunterScore: " .. floor(score * item.hunter), r, g, b)
    end
end

---------------------------------------------------------------------------
-- Character and inspect window: the number on the model, where GearScoreLite has it
---------------------------------------------------------------------------
local own, other

local function badge(parent, model)
    local f = CreateFrame("Frame", nil, parent)
    f:SetFrameLevel(model:GetFrameLevel() + 5)
    f:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", 72, -265)
    f:SetWidth(80)
    f:SetHeight(28)
    f.label = ns.Text(f, 12)
    f.label:SetPoint("BOTTOMLEFT")
    f.label:SetText("GearScore")
    f.value = ns.Text(f, 14)
    f.value:SetPoint("BOTTOMLEFT", 0, 13)
    return f
end

local function fill(f, name)
    local rec = db.paperdoll and name and ns.Get(name)
    if not rec then f:Hide() return end
    f.value:SetText((rec.p and "~" or "") .. ns.Points(rec))
    f.value:SetTextColor(ns.Color(ns.Points(rec)))
    f:Show()
end

local function updateInspect()
    if not other and InspectPaperDollFrame and InspectModelFrame then
        other = badge(InspectPaperDollFrame, InspectModelFrame)
        InspectPaperDollFrame:HookScript("OnShow", updateInspect)
    end
    local unit = other and InspectFrame.unit
    if other then fill(other, unit and ns.FullName(unit)) end
end

function ns.UpdateBadges()
    fill(own, ns.Me())
    updateInspect()
end

function ns.OnScore(name)
    updateTooltip(name)
    if name == ns.Me() then fill(own, name) else updateInspect() end
end

function ns.InitTooltips()
    db = ns.db
    own = badge(PaperDollFrame, CharacterModelFrame)
    ns.UpdateBadges()
    GameTooltip:HookScript("OnTooltipSetUnit", onUnit)
    GameTooltip:HookScript("OnTooltipCleared", function() hover = nil end)
    for _, tip in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2, ShoppingTooltip3 }) do
        tip:HookScript("OnTooltipSetItem", onItem)
        tip:HookScript("OnTooltipCleared", function(self) self.bystanderScore = nil end)
    end
end
