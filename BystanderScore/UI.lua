-- BystanderScore - window, menus, reports and commands
local ADDON, ns = ...

local MEDIA = "Interface\\AddOns\\BystanderScore\\media\\"
local FLAT = "Interface\\Buttons\\WHITE8X8"
local FONT = "Fonts\\ARIALN.TTF"
local TITLE_H, ROW_H = 20, 17
local MAX_ROWS = 40
local MAX_SEEN = 200            -- longest "Seen Players" list
local floor, max, min = math.floor, math.max, math.min
local sort, tinsert = table.sort, table.insert
local GREY = { r = 0.45, g = 0.45, b = 0.48 }
local HEIRLOOM = { r = 0.9, g = 0.8, b = 0.5 }    -- the 3.3.5a colour table ends at artifacts

local db, win, menu
local rows = {}
local list = {}                 -- entries on display: { name, rec, unit, links }
local offset = 0
local view = "group"
local samples                   -- players of /bscore test

local VIEWS = {
    { key = "group", name = "Group" },
    { key = "seen",  name = "Seen Players" },
}

local SLOT_NAMES = { "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Ring",
    "Ring", "Trinket", "Trinket", "Back", "Main hand", "Off hand", "Ranged" }

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function skin(f, a) ns.Metal.Skin(f, a) end

local function text(parent, size, justify)
    local t = parent:CreateFontString(nil, "OVERLAY")
    t:SetFont(FONT, size)
    t:SetShadowColor(0, 0, 0, 1)
    t:SetShadowOffset(1, -1)
    t:SetJustifyH(justify or "LEFT")
    return t
end
ns.Text = text

function ns.Ago(seconds)
    if seconds < 60 then return floor(max(0, seconds)) .. "s" end
    if seconds < 3600 then return floor(seconds / 60) .. "m" end
    if seconds < 86400 then return floor(seconds / 3600) .. "h" end
    return floor(seconds / 86400) .. "d"
end

local function points(e) return e.rec and ns.Points(e.rec) or 0 end

local function scoreText(e)
    if not e.rec then return "?" end
    return ("%s%d (%d)"):format(e.rec.p and "~" or "", points(e), e.rec.l)
end

---------------------------------------------------------------------------
-- List
---------------------------------------------------------------------------
local function byScore(a, b)
    local x, y = points(a), points(b)
    if x ~= y then return x > y end
    return a.name < b.name
end

local function byTime(a, b)
    if a.rec.t ~= b.rec.t then return a.rec.t > b.rec.t end
    return a.name < b.name
end

local function rebuild()
    wipe(list)
    if samples then
        for i, e in ipairs(samples) do list[i] = e end
        sort(list, byScore)
    elseif view == "group" then
        for name, unit in pairs(ns.Group()) do
            local _, class = UnitClass(unit)
            list[#list + 1] = { name = name, unit = unit, rec = ns.Get(name), class = class }
        end
        sort(list, byScore)
    else
        for name, rec in pairs(ns.Store()) do
            if name ~= ns.Me() then list[#list + 1] = { name = name, rec = rec } end
        end
        sort(list, byTime)
        for i = #list, MAX_SEEN + 1, -1 do list[i] = nil end
    end
end

local function average()
    local sum, n = 0, 0
    for _, e in ipairs(list) do
        if e.rec then sum, n = sum + points(e), n + 1 end
    end
    return n > 0 and floor(sum / n) or 0, n
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local createRow

local function drawRow(row, i, e, best)
    local c = RAID_CLASS_COLORS[e.class or e.rec and e.rec.c or ""] or GREY
    local dim = not e.rec or e.unit and not UnitIsConnected(e.unit)
    row.entry = e
    row.bar:SetWidth(max(1, (win:GetWidth() - 2) * (best > 0 and points(e) / best or 0)))
    row.bar:SetVertexColor(c.r, c.g, c.b, dim and 0.45 or 0.9)
    row.left:SetText(i .. ". " .. e.name)
    row.right:SetText(scoreText(e))
    local spec = db.spec and e.rec and e.rec.spec
    row.icon:SetTexture(nil)                    -- a missing file would keep the icon of the previous player
    if spec then
        local h = ns.ROLE_COLORS[spec.role]
        row.icon:SetTexture(spec.icon)
        row.spec:SetText(("|cff%02x%02x%02x%s|r %s"):format(h[1] * 255, h[2] * 255, h[3] * 255, spec.role:sub(1, 1):upper(), ns.SpecPoints(spec)))
    else
        row.spec:SetText("")
    end
    row.left:SetPoint("LEFT", spec and 18 or 4, 0)
    local shade = dim and 0.6 or 1
    row.left:SetTextColor(shade, shade, shade)
    row.right:SetTextColor(shade, shade, shade)
    row.spec:SetTextColor(shade, shade, shade)
    row:Show()
end

local function refresh()
    if not win then return end
    ns.dirty = nil
    if not win:IsShown() then return end
    rebuild()
    local fits = min(db.rows, MAX_ROWS)
    offset = max(0, min(offset, #list - fits))
    local best = 0
    for _, e in ipairs(list) do best = max(best, points(e)) end
    local shown = min(fits, #list - offset)
    for i = 1, shown do drawRow(rows[i] or createRow(i), offset + i, list[offset + i], best) end
    for i = shown + 1, #rows do
        rows[i].entry = nil
        rows[i].hover:Hide()
        rows[i]:Hide()
    end
    if samples or view == "group" then
        win.title:SetText((samples and "Test" or "Group") .. " |cff999999(avg " .. average() .. ")|r")
    else
        win.title:SetText("Seen Players |cff999999(" .. #list .. ")|r")
    end
    if shown == 0 then win.empty:Show() else win.empty:Hide() end
    win:SetHeight(TITLE_H + 2 + max(1, shown) * ROW_H)
end
ns.Refresh = refresh

local function setView(step)
    samples = nil
    for i, v in ipairs(VIEWS) do
        if v.key == view then
            view = VIEWS[(i - 1 + step) % #VIEWS + 1].key
            break
        end
    end
    offset = 0
    refresh()
end

local function setShown(on)
    db.shown = on
    if on then win:Show() else win:Hide() end
    refresh()
end

---------------------------------------------------------------------------
-- Report
---------------------------------------------------------------------------
local REPORT_ROLES = { dps = { "DPS", "D" }, healer = { "HEALER", "H" }, tank = { "TANK", "T" } }
local reportSender

local function readReportLimit()
    local limit = db.reportLimit
    if menu.reportLimit:IsShown() then limit = tonumber(menu.reportLimit:GetText()) end
    if type(limit) ~= "number" or limit ~= floor(limit) or limit < 0 or limit > MAX_ROWS then
        ns.Print("Report limit must be a whole number from 0 to 40 (0 = all).")
        return
    end
    db.reportLimit = limit
    return limit
end

local function reportLine(name, rec, unit)
    local spec = rec.spec
    local groupRole = ns.GroupRole(unit or ns.UnitOf(name))
    local role = REPORT_ROLES[groupRole or spec and spec.role]
    local specRole = spec and REPORT_ROLES[spec.role]
    return ("%s - %s - %s %s - %s%d"):format(name, role and role[1] or "?", spec and ns.SpecPoints(spec) or "?/?/?",
        specRole and specRole[2] or "?", rec.p and "~" or "", ns.Points(rec))
end

local function sendNextReport()
    if not reportSender.lines or GetTime() < (reportSender.at or 0) then return end
    SendChatMessage(reportSender.lines[reportSender.index], reportSender.channel)
    reportSender.index = reportSender.index + 1
    reportSender.at = GetTime() + 1
    if reportSender.index > #reportSender.lines then
        reportSender.lines = nil
        reportSender:Hide()
    end
end

local function sendReport(lines, channel)
    if not reportSender then
        reportSender = CreateFrame("Frame", nil, UIParent)
        reportSender:SetScript("OnUpdate", sendNextReport)
    end
    reportSender.lines, reportSender.index, reportSender.channel = lines, 1, channel
    reportSender:Show()
    sendNextReport()
end

local function report(channel)
    local limit = readReportLimit()
    if not limit then return end
    view, samples = "group", nil
    rebuild()
    local lines = {}
    for index = 1, limit > 0 and min(limit, #list) or #list do
        local entry = list[index]
        if entry.rec then lines[#lines + 1] = reportLine(entry.name, entry.rec, entry.unit) end
    end
    if #lines == 0 then
        if reportSender then reportSender.lines = nil reportSender:Hide() end
        ns.Print("no scores to report yet.")
        return
    end
    sendReport(lines, channel)
    refresh()
end

local function groupChannel()
    if GetNumRaidMembers() > 0 then
        local _, kind = IsInInstance()
        return kind == "pvp" and "BATTLEGROUND" or "RAID"
    elseif GetNumPartyMembers() > 0 then
        return "PARTY"
    end
end

---------------------------------------------------------------------------
-- Menu
---------------------------------------------------------------------------
local function openMenu(title, build)
    menu.reportLimit:Hide()
    menu.reportLimit:ClearFocus()
    menu.reportLimitLabel:Hide()
    menu.build = build
    menu.title:SetText(title)
    local items = build()
    local width = menu.title:GetStringWidth()
    for i, item in ipairs(items) do
        local b = menu.items[i]
        if not b then
            b = CreateFrame("Button", nil, menu)
            b:SetHeight(18)
            b:SetPoint("TOPLEFT", 1, -22 - (i - 1) * 18)
            b:SetPoint("TOPRIGHT", -1, -22 - (i - 1) * 18)
            b:SetHighlightTexture(FLAT)
            b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.12)
            b.box = b:CreateTexture(nil, "ARTWORK")
            b.box:SetWidth(10)
            b.box:SetHeight(10)
            b.box:SetPoint("LEFT", 7, 0)
            b.label = text(b, 12)
            b.label:SetPoint("LEFT", 23, 0)
            b:SetScript("OnClick", function(self)
                self.item.func()
                if self.item.keep then openMenu(menu.title.raw, menu.build) else menu:Hide() end
                refresh()
            end)
            menu.items[i] = b
        end
        b.item = item
        b.label:SetText(item.text)
        if item.checked == nil then
            b.box:Hide()
        else
            ns.Metal.Box(b.box, item.checked)
            b.box:Show()
        end
        b:Show()
        width = max(width, b.label:GetStringWidth() + 16)
    end
    for i = #items + 1, #menu.items do menu.items[i]:Hide() end
    menu.title.raw = title
    menu:SetWidth(width + 22)
    menu:SetHeight(24 + #items * 18)
    if not menu:IsShown() then
        local x, y = GetCursorPosition()
        local s = menu:GetEffectiveScale()
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s - 10, y / s + 10)
        menu.away = 0
        menu:Show()
    end
end

local function toggle(label, key, after)
    return { text = label, checked = db[key] and true or false, keep = true, func = function()
        db[key] = not db[key]
        if after then after() end
    end }
end

local function openOptions()
    if menu:IsShown() then menu:Hide() return end
    openMenu("Options", function()
        return {
            toggle("Score of players in tooltips", "players"),
            toggle("Score of items in tooltips", "items"),
            toggle("Show item level", "level"),
            toggle("Compare with your score", "compare"),
            toggle("Lower score without enchants", "enchant", ns.UpdateBadges),
            toggle("Show talents and role", "spec"),
            toggle("Score on character window", "paperdoll", ns.UpdateBadges),
            toggle("Scan group members", "autoScan"),
            toggle("Lock window", "locked"),
            toggle("Minimap button", "minimap", ns.UpdateMinimap),
            { text = "Theme: " .. ns.Metal.ThemeName(), keep = true, func = function() ns.Metal.NextTheme(db) end },
            { text = "Rows: " .. db.rows, keep = true, func = function()
                db.rows = ({ [5] = 10, [10] = 15, [15] = 25, [25] = 40 })[db.rows] or 5
            end },
            { text = ("Scale: %d%%"):format(db.scale * 100 + 0.5), keep = true, func = function()
                local s = floor(db.scale * 100 + 0.5) + 10
                db.scale = (s > 150 and 70 or s) / 100
                win:SetScale(db.scale)
                ns.PlaceWindow()
            end },
        }
    end)
end

local function openReport()
    if menu:IsShown() then menu:Hide() return end
    openMenu("Report group", function()
        local items = { { text = "Say", func = function() report("SAY") end } }
        local channel = groupChannel()
        if channel then
            local label = channel == "PARTY" and "Party" or channel == "RAID" and "Raid" or "Battleground"
            tinsert(items, 1, { text = label, func = function() report(channel) end })
        end
        if IsInGuild() then items[#items + 1] = { text = "Guild", func = function() report("GUILD") end } end
        return items
    end)
    local height = menu:GetHeight()
    menu:SetWidth(max(190, menu:GetWidth()))
    menu:SetHeight(height + 28)
    menu.reportLimitLabel:SetPoint("TOPLEFT", 8, -height - 7)
    menu.reportLimitLabel:Show()
    menu.reportLimit:SetPoint("TOPRIGHT", -8, -height - 3)
    menu.reportLimit:SetText(tostring(db.reportLimit))
    menu.reportLimit:Show()
end

local function inspectPlayer(name)
    local unit = ns.UnitOf(name)
    if name == ns.Me() then
        ToggleCharacter("PaperDollFrame")
    elseif unit and CanInspect(unit) and CheckInteractDistance(unit, 1) then
        InspectUnit(unit)
    else
        ns.Print(name .. " is too far away to inspect.")
    end
end

local function openRowMenu(name)
    menu:Hide()
    openMenu(name, function()
        local items = {
            { text = "Inspect", func = function() inspectPlayer(name) end },
            { text = "Scan again", func = function() ns.Rescan(name) end },
        }
        local rec, channel = ns.Get(name), groupChannel()
        if rec and channel then
            items[#items + 1] = { text = "Report to group", func = function()
                sendReport({ reportLine(name, rec, ns.UnitOf(name)) }, channel)
            end }
        end
        if rec and name ~= ns.Me() then
            items[#items + 1] = { text = "Forget score", func = function() ns.Remove(name) end }
        end
        return items
    end)
end

---------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------
local function rowEnter(self)
    local e = self.entry
    if not e then return end
    self.hover:Show()
    local tip = GameTooltip
    tip:SetOwner(win, "ANCHOR_NONE")
    tip:ClearAllPoints()
    if (win:GetLeft() or 0) > 320 then
        tip:SetPoint("TOPRIGHT", win, "TOPLEFT", -4, 0)
    else
        tip:SetPoint("TOPLEFT", win, "TOPRIGHT", 4, 0)
    end
    local rec = e.rec
    local class = e.class or rec and rec.c
    local c = RAID_CLASS_COLORS[class or ""] or GREY
    tip:AddDoubleLine(e.name, class and LOCALIZED_CLASS_NAMES_MALE[class] or " ", c.r, c.g, c.b, 0.6, 0.6, 0.6)
    if rec then
        local r, g, b = ns.Color(points(e))
        tip:AddDoubleLine("GearScore: " .. (rec.p and "~" or "") .. points(e), "iLevel " .. rec.l, r, g, b, 1, 1, 1)
        local spec = db.spec and rec.spec
        if spec then
            tip:AddDoubleLine(ns.SpecTitle(spec, class), ns.SpecPoints(spec), 1, 1, 1, 1, 1, 1)
            if spec.off then
                tip:AddDoubleLine("Second: " .. ns.SpecTitle(spec.off, class), ns.SpecPoints(spec.off), 0.6, 0.6, 0.6, 0.6, 0.6, 0.6)
            end
        end
        local links = not samples and ns.Links(e.name)
        if links then
            local bare = 0
            for slot = 1, 18 do
                local score, raw, item = nil, nil, nil
                if links[slot] then score, raw, item = ns.ItemScore(links[slot]) end
                if item then
                    local q = ITEM_QUALITY_COLORS[item.quality] or HEIRLOOM
                    local mark = ""
                    if item.enchantable and score ~= raw then mark, bare = " |cffff3333*|r", bare + 1 end
                    tip:AddDoubleLine((links[slot]:match("%[(.-)%]") or SLOT_NAMES[slot]) .. mark,
                        ("%d (%d)"):format(db.enchant and score or raw, item.level), q.r, q.g, q.b, item.r, item.g, item.b)
                end
            end
            if bare > 0 then tip:AddLine("|cffff3333*|r no enchant", 0.6, 0.6, 0.6) end
        end
        if rec.p then tip:AddLine("~ some items could not be read yet", 0.6, 0.6, 0.6) end
        tip:AddDoubleLine("Last read", ns.Ago(time() - rec.t) .. " ago", 0.6, 0.6, 0.6, 1, 1, 1)
    else
        tip:AddLine("Not read yet. The player must be within 28 yards.", 0.6, 0.6, 0.6)
    end
    tip:AddLine("Left click: inspect.  Right click: menu.", 0.5, 0.5, 0.5)
    tip:Show()
end

local function rowLeave(self)
    self.hover:Hide()
    GameTooltip:Hide()
end

local function rowClick(self, button)
    if not self.entry or samples then return end
    if button == "RightButton" then openRowMenu(self.entry.name) else inspectPlayer(self.entry.name) end
end

local function wheel(_, delta)
    offset = offset - delta
    refresh()
end

function createRow(i)
    local r = CreateFrame("Button", nil, win)
    r:SetPoint("TOPLEFT", 1, -TITLE_H - 1 - (i - 1) * ROW_H)
    r:SetPoint("TOPRIGHT", -1, -TITLE_H - 1 - (i - 1) * ROW_H)
    r:SetHeight(ROW_H - 1)
    r.bar = r:CreateTexture(nil, "ARTWORK")
    r.bar:SetTexture(MEDIA .. "bar")
    r.bar:SetPoint("TOPLEFT")
    r.bar:SetPoint("BOTTOMLEFT")
    r.hover = r:CreateTexture(nil, "OVERLAY")
    r.hover:SetTexture(1, 1, 1, 0.12)
    r.hover:SetAllPoints()
    r.hover:Hide()
    r.right = text(r, 12, "RIGHT")
    r.right:SetPoint("RIGHT", -4, 0)
    r.spec = text(r, 11, "RIGHT")
    r.spec:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
    r.icon = r:CreateTexture(nil, "OVERLAY")
    r.icon:SetPoint("LEFT", 2, 0)
    r.icon:SetWidth(13)
    r.icon:SetHeight(13)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.left = text(r, 12)
    r.left:SetPoint("LEFT", 4, 0)
    r.left:SetPoint("RIGHT", r.spec, "LEFT", -4, 0)
    r.left:SetHeight(ROW_H - 2)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", rowClick)
    r:SetScript("OnEnter", rowEnter)
    r:SetScript("OnLeave", rowLeave)
    r:EnableMouseWheel(true)
    r:SetScript("OnMouseWheel", wheel)
    rows[i] = r
    return r
end

---------------------------------------------------------------------------
-- Building the frames
---------------------------------------------------------------------------
function ns.PlaceWindow()
    win:ClearAllPoints()
    if db.x then
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.x / db.scale, db.y / db.scale)
    else
        win:SetPoint("CENTER", UIParent, "CENTER", 300, -80)
    end
end

-- Keep the top left corner fixed, so the window grows downwards.
local function stopDrag()
    if not win.dragging then return end
    win.dragging = nil
    win:StopMovingOrSizing()
    db.x, db.y = win:GetLeft() * db.scale, win:GetTop() * db.scale
    db.width = floor(win:GetWidth() + 0.5)
    win:SetWidth(db.width)
    ns.PlaceWindow()
    refresh()
end

local function startDrag(sizing)
    if db.locked then return end
    win.dragging = true
    if sizing then win:StartSizing("RIGHT") else win:StartMoving() end
end

local function titleButton(icon, tip, x, func)
    local b = CreateFrame("Button", nil, win)
    b:SetWidth(14)
    b:SetHeight(14)
    b:SetPoint("TOPRIGHT", x, -3)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    t:SetTexture(MEDIA .. icon)
    t:SetVertexColor(0.75, 0.75, 0.75)
    b:SetScript("OnEnter", function(self)
        t:SetVertexColor(1, 0.3, 0.3)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(tip)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        t:SetVertexColor(0.75, 0.75, 0.75)
        GameTooltip:Hide()
    end)
    b:SetScript("OnClick", func)
    return b
end

local function rescan()
    samples = nil
    ns.Rescan()
    refresh()
end

local function createWindow()
    win = CreateFrame("Frame", "BystanderScoreFrame", UIParent)
    ns.win, ns.rows = win, rows
    skin(win, 0.8)
    win:SetWidth(db.width)
    win:SetHeight(TITLE_H + 2 + ROW_H)
    win:SetScale(db.scale)
    win:SetMovable(true)
    win:SetResizable(true)
    win:SetMinResize(200, 10)
    win:SetMaxResize(450, 1000)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:EnableMouseWheel(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function() startDrag(false) end)
    win:SetScript("OnDragStop", stopDrag)
    win:SetScript("OnMouseWheel", wheel)

    local head = win:CreateTexture(nil, "BORDER")
    head:SetPoint("TOPLEFT", 1, -1)
    head:SetPoint("TOPRIGHT", -1, -1)
    head:SetHeight(TITLE_H - 1)
    ns.Metal.Head(head, win)
    win.title = text(win, 13)
    win.title:SetPoint("TOPLEFT", 6, -4)
    win.empty = text(win, 12)
    win.empty:SetPoint("TOPLEFT", 6, -TITLE_H - 3)
    win.empty:SetTextColor(0.5, 0.5, 0.5)
    win.empty:SetText("Nobody")

    titleButton("close", "Hide (/bscore)", -4, function() setShown(false) end)
    titleButton("next", "Next list", -20, function() setView(1) end)
    titleButton("prev", "Previous list", -34, function() setView(-1) end)
    titleButton("reset", "Scan again", -50, rescan)
    titleButton("options", "Options", -66, openOptions)
    titleButton("report", "Report group", -82, openReport)

    local grip = CreateFrame("Frame", nil, win)
    grip:SetWidth(5)
    grip:SetPoint("TOPLEFT", win, "TOPRIGHT", -1, 0)
    grip:SetPoint("BOTTOMLEFT", win, "BOTTOMRIGHT", -1, 0)
    grip:EnableMouse(true)
    grip:SetScript("OnMouseDown", function() startDrag(true) end)
    grip:SetScript("OnMouseUp", stopDrag)
    ns.PlaceWindow()
    if not db.shown then win:Hide() end

    local acc = 0
    win:SetScript("OnUpdate", function(_, elapsed)      -- runs only while the window is visible
        acc = acc + elapsed
        if acc < 0.25 or not ns.dirty or win.dragging then return end
        acc = 0
        refresh()
    end)
end

local function createMenu()
    menu = CreateFrame("Frame", "BystanderScoreMenu", UIParent)
    ns.menu = menu
    menu.items = {}
    skin(menu, 0.95)
    menu:SetFrameStrata("DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:Hide()
    menu.title = text(menu, 13)
    menu.title:SetPoint("TOPLEFT", 7, -5)
    ns.Metal.Label(menu.title, 1, 0.3, 0.3)
    menu.reportLimitLabel = text(menu, 12)
    menu.reportLimitLabel:SetText("Limit (0 = all):")
    menu.reportLimitLabel:Hide()
    local input = CreateFrame("EditBox", nil, menu)
    menu.reportLimit = input
    input:SetFont(FONT, 12)
    input:SetWidth(42)
    input:SetHeight(20)
    input:SetAutoFocus(false)
    input:SetNumeric(true)
    input:SetMaxLetters(2)
    input:SetTextInsets(5, 5, 0, 0)
    skin(input, 0.95)
    input:SetScript("OnEditFocusGained", function(self) self.editing = true end)
    input:SetScript("OnEditFocusLost", function(self) self.editing = nil end)
    input:SetScript("OnEnterPressed", function(self)
        if readReportLimit() then self:ClearFocus() end
    end)
    input:SetScript("OnEscapePressed", function(self)
        self:SetText(tostring(db.reportLimit))
        self:ClearFocus()
    end)
    input:Hide()
    menu:SetScript("OnUpdate", function(self, elapsed)
        if MouseIsOver(self) or input.editing then self.away = 0 return end
        self.away = self.away + elapsed
        if self.away > 1.5 then self:Hide() end
    end)
    menu:SetScript("OnHide", function() input:ClearFocus() end)
    tinsert(UISpecialFrames, "BystanderScoreMenu")
end

local function createMinimap()
    local b = CreateFrame("Button", "BystanderScoreMinimapButton", Minimap)
    b:SetWidth(31)
    b:SetHeight(31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetTexture("Interface\\Icons\\INV_Chest_Plate04")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetWidth(20)
    icon:SetHeight(20)
    icon:SetPoint("TOPLEFT", 6, -5)
    local ring = b:CreateTexture(nil, "OVERLAY")
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetWidth(53)
    ring:SetHeight(53)
    ring:SetPoint("TOPLEFT")
    local function place()
        local a = math.rad(db.minimapAngle)
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(a), 80 * math.sin(a))
    end
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local s = Minimap:GetEffectiveScale()
            local mx, my = Minimap:GetCenter()
            db.minimapAngle = math.deg(math.atan2(y / s - my, x / s - mx))
            place()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", function(_, button)
        if button == "RightButton" then openOptions() else setShown(not db.shown) end
    end)
    b:SetScript("OnEnter", function(self)
        local rec = ns.Get(ns.Me())
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("BystanderScore")
        if rec then GameTooltip:AddLine("Your GearScore: " .. ns.Points(rec) .. " (iLevel " .. rec.l .. ")", 1, 1, 1) end
        GameTooltip:AddLine("Left click: window.  Right click: options.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    place()
    function ns.UpdateMinimap()
        if db.minimap then b:Show() else b:Hide() end
    end
    ns.UpdateMinimap()
end

---------------------------------------------------------------------------
-- Test data and commands
---------------------------------------------------------------------------
local function test()
    samples = {}
    for i, s in ipairs({ { "Testknight", "DEATHKNIGHT", 6120, 268, { 53, 10, 8, name = "Blood", role = "tank", icon = "Spell_Deathknight_BloodPresence" } },
        { "Testmage", "MAGE", 5874, 262, { 20, 51, 0, name = "Fire", role = "dps", icon = "Spell_Fire_FlameBolt" } },
        { "Testpriest", "PRIEST", 5410, 249, { 14, 57, 0, name = "Holy", role = "healer", icon = "Spell_Holy_HolyBolt" } },
        { "Testhunter", "HUNTER", 4935, 236, { 7, 57, 7, name = "Marksmanship", role = "dps", icon = "Ability_Marksmanship" } },
        { "Testrogue", "ROGUE", 3180, 200 }, { "Testdruid", "DRUID" } }) do
        local spec = s[5]
        if spec then spec.icon = "Interface\\Icons\\" .. spec.icon end
        local rec = s[3] and { s = s[3], r = s[3], l = s[4], c = s[2], t = time(), spec = spec }
        samples[i] = { name = s[1], class = s[2], rec = rec }
    end
    ns.Print("showing 6 test players. The arrows on the window bring your list back.")
    setShown(true)
end

local function slash(msg)
    local cmd = msg:match("^%s*(%S*)"):lower()
    if cmd == "" then
        setShown(not db.shown)
    elseif cmd == "test" then
        test()
    elseif cmd == "scan" then
        rescan()
    elseif cmd == "clear" then
        samples = nil
        ns.Clear()
        ns.Print("all remembered scores deleted.")
    elseif cmd == "report" then
        openReport()
    elseif cmd == "options" then
        openOptions()
    elseif cmd == "reset" then
        db.x, db.y, db.scale, db.width = nil, nil, 1, ns.defaults.width
        win:SetScale(1)
        win:SetWidth(db.width)
        ns.PlaceWindow()
        setShown(true)
    else
        ns.Print("/bscore - show or hide, /bscore scan, /bscore report, /bscore options, /bscore clear, /bscore test, /bscore reset")
    end
end

function ns.InitUI()
    db = ns.db
    createWindow()
    createMenu()
    createMinimap()
    SLASH_BYSTANDERSCORE1, SLASH_BYSTANDERSCORE2 = "/bscore", "/bystanderscore"
    if not SlashCmdList["MY2SCRIPT"] then SLASH_BYSTANDERSCORE3 = "/gs" end     -- MY2SCRIPT is GearScoreLite
    SlashCmdList["BYSTANDERSCORE"] = slash
    refresh()
end
