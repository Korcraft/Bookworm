-- Bookworm: List.lua
-- /bw list: the books in three tabs - Not Found (opens on this every time),
-- In Hand (carrying, to hand in) and Found (turned in); each book is in exactly
-- one. A fourth tab, Rewards, lists the milestone rewards by books needed. Two orders (a switch under the tabs, remembered; Nearest first by default):
--   By level      - your continent first, then the other; within each, zones
--                   from lowest level to highest
--   Nearest first - zones and books nearest first, with each zone's distance.
--                   Updates as you move.

local B = Bookworm
B.List = B.List or {}

local WIDTH, HEIGHT = 560, 520
local frame, content, levelButton, nearButton
local tab = "needed" -- the tab shown; Not Found every time the list opens
local tabButtons = {}
-- Tabs on a grid: { key, label, row, column }. Top row the four book lists;
-- second row the two orders (see create), a gap, then Rewards under Ignored.
local TABS = {
	{ "needed", "Not Found", 1, 1 }, { "done", "Found", 1, 2 }, { "held", "In Hand", 1, 3 }, { "ignored", "Ignored", 1, 4 },
	{ "rewards", "Rewards", 2, 4 },
}
local TAB_W, TAB_H, TAB_GAP = 126, 24, 6
local function gridPoint(b, row, col)
	b:SetPoint("TOPLEFT", 10 + (col - 1) * (TAB_W + TAB_GAP), row == 1 and -8 or -38)
end

local GREY = "|cff999999"

-- The Ignore / Restore button at the right of each book's row.
local ROW_BUTTON_W, ROW_BUTTON_H = 74, 20
local INFO_BUTTON_W = 50 -- the Info button, left of Ignore / Restore, on books with a note

local function coords(s)
	if s.dungeon then return "In Dungeon: " .. s.dungeon end
	if s.underground then return B.Tracker.UndergroundText(s) end
	if not (s.x and s.y) then return "no exact spot known" end
	return string.format("%.1f, %.1f", s.x, s.y)
end

-- ---------------------------------------------------------------------------
-- Distances (for Nearest first)
-- ---------------------------------------------------------------------------
-- World positions in yards from C_Map.GetWorldPosFromMapPos, for the book and
-- for you alike, so both are in the same units. Only comparable on the same
-- continent.
local worldCache = {}
local function worldPos(z, x, y)
	if not (C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
	local ok, continent, pos = pcall(C_Map.GetWorldPosFromMapPos, z, CreateVector2D(x, y))
	if not (ok and continent and pos) then return nil end
	local wx, wy = pos:GetXY()
	return continent, wx, wy
end

local function spotWorld(s)
	local key = s.z .. ":" .. s.x .. ":" .. s.y
	if worldCache[key] == nil then
		local c, wx, wy = worldPos(s.z, s.x / 100, s.y / 100)
		worldCache[key] = c and { c, wx, wy } or false
	end
	return worldCache[key] or nil
end

local function playerWorld()
	local map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local pos = map and C_Map.GetPlayerMapPosition(map, "player")
	if not pos then return nil end
	local px, py = pos:GetXY()
	return worldPos(map, px, py)
end

local function distanceText(yards)
	if yards >= 1000 then
		return string.format("%d,%03d yd", math.floor(yards / 1000), math.floor(yards % 1000))
	end
	return string.format("%d yd", math.floor(yards / 10 + 0.5) * 10)
end

-- ---------------------------------------------------------------------------
-- Rewards tab: the milestone quests in order of books needed, with where you
-- stand on each - claimed (quest done), ready to claim, or how many more.
-- ---------------------------------------------------------------------------
-- Each reward is a real item button, like a quest reward: mouse over for its
-- tooltip, Ctrl+click to try it on, Shift+click to link it in chat.
local rewardsPanel, rewardsHeader
local rewardRows = {} -- per milestone: { title = FontString, buttons = {...} }
local ICON, ITEM_W, ROW_GAP = 36, 168, 10

-- This client only has the C_Item versions of these.
local GetItemInfo = _G.GetItemInfo or (C_Item and C_Item.GetItemInfo)
local GetItemIcon = _G.GetItemIcon or (C_Item and C_Item.GetItemIconByID)

local function itemLink(id)
	local _, link = GetItemInfo(id)
	return link
end

local function rewardEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetItemByID(self.itemID)
	GameTooltip:Show()
	local getBool = _G.GetCVarBool or (C_CVar and C_CVar.GetCVarBool)
	if IsModifiedClick("COMPAREITEMS") or (getBool and getBool("alwaysCompareItems")) then
		pcall(GameTooltip_ShowCompareItem, GameTooltip)
	end
	self.hasTip = true
end

local function rewardClick(self)
	-- HandleModifiedItemClick does what every item in the game does: Ctrl
	-- tries it on, Shift links it. Without the full link yet, try-on still
	-- works from the plain item string.
	local link = itemLink(self.itemID) or ("item:" .. self.itemID)
	local ok, handled = pcall(HandleModifiedItemClick, link)
	if not (ok and handled) and IsModifiedClick("DRESSUP") and DressUpItemLink then pcall(DressUpItemLink, link) end
end

local function makeRewardButton(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(ITEM_W, ICON)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(ICON, ICON)
	b.icon:SetPoint("LEFT")
	b.border = b:CreateTexture(nil, "OVERLAY")
	b.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	b.border:SetBlendMode("ADD")
	b.border:SetSize(ICON * 1.8, ICON * 1.8)
	b.border:SetPoint("CENTER", b.icon)
	b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.name:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
	b.name:SetWidth(ITEM_W - ICON - 10)
	b.name:SetJustifyH("LEFT")
	b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	b:GetHighlightTexture():SetAllPoints(b.icon)
	b:SetScript("OnEnter", rewardEnter)
	b:SetScript("OnLeave", function(self) self.hasTip = false; GameTooltip:Hide() end)
	b:SetScript("OnClick", rewardClick)
	b:SetScript("OnUpdate", function(self) -- Shift to compare, like bag items
		if self.hasTip and GameTooltip:IsOwned(self) then
			if IsModifiedClick("COMPAREITEMS") then pcall(GameTooltip_ShowCompareItem, GameTooltip) end
		end
	end)
	return b
end

local function createRewardsPanel()
	rewardsPanel = CreateFrame("Frame", nil, content)
	rewardsPanel:SetPoint("TOPLEFT")
	rewardsPanel:SetSize(WIDTH - 60, 10)
	rewardsHeader = rewardsPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	rewardsHeader:SetPoint("TOPLEFT")
	rewardsHeader:SetWidth(WIDTH - 60)
	rewardsHeader:SetJustifyH("LEFT")
	rewardsHeader:SetSpacing(3)
	for i, r in ipairs(B.REWARDS) do
		local row = { buttons = {} }
		row.title = rewardsPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		row.title:SetJustifyH("LEFT")
		row.title:SetWidth(WIDTH - 60)
		for j, item in ipairs(r.items) do
			local b = makeRewardButton(rewardsPanel)
			b.itemID, b.fallbackName = item.id, item.name
			b:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 4 + (j - 1) * ITEM_W, -6)
			row.buttons[j] = b
		end
		rewardRows[i] = row
	end
	-- Item names and qualities arrive from the server after asking.
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	ev:SetScript("OnEvent", function() if rewardsPanel:IsShown() then B.List.Refresh() end end)
end

-- Fills in the panel; returns its height.
local function updateRewards()
	if not rewardsPanel then createRewardsPanel() end
	local T = B.Tracker
	local have, held = T.Count(), T.HeldCount()
	local lib = T.Librarian()
	rewardsHeader:SetText("|cffffd100Books handed in: " .. have .. " / " .. #B.BOOKS .. "|r"
		.. (held > 0 and ("   (" .. held .. " more in hand)") or "") .. "\n"
		.. GREY .. "Each milestone is a quest from " .. (lib and lib.name or "your librarian")
		.. " once you've handed in that many books in all. Choose one reward.\n"
		.. "Mouse over for stats, Ctrl+click to try it on, Shift+click to link it.|r")
	local y = -(rewardsHeader:GetStringHeight() + 14)
	for i, r in ipairs(B.REWARDS) do
		local row = rewardRows[i]
		local status, dim
		if T.RewardClaimed(r) then
			status, dim = "|cff40ff40claimed|r", true
		elseif have >= r.books then
			status = "|cff40ff40ready - go claim it!|r"
		elseif have + held >= r.books then
			status = "|cffffd100hand in the books you're carrying to reach it|r"
		else
			-- books you're carrying count: they only need handing in
			status = GREY .. (r.books - have - held) .. " more to find"
				.. (held > 0 and (", plus the " .. held .. " you're carrying") or "") .. "|r"
		end
		row.title:ClearAllPoints()
		row.title:SetPoint("TOPLEFT", rewardsPanel, "TOPLEFT", 0, y)
		row.title:SetText(r.books .. " books - " .. r.name .. "   " .. status)
		for _, b in ipairs(row.buttons) do
			local name, _, quality, _, _, _, _, _, _, icon = GetItemInfo(b.itemID)
			if not name and C_Item and C_Item.RequestLoadItemDataByID then
				pcall(C_Item.RequestLoadItemDataByID, b.itemID)
			end
			icon = icon or (GetItemIcon and GetItemIcon(b.itemID)) or "Interface\\Icons\\INV_Misc_QuestionMark"
			b.icon:SetTexture(icon)
			b.icon:SetDesaturated(dim and true or false)
			local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
			b.name:SetText(name or b.fallbackName)
			if c then b.name:SetTextColor(c.r, c.g, c.b) else b.name:SetTextColor(1, 1, 1) end
			if c and quality and quality > 1 then
				b.border:SetVertexColor(c.r, c.g, c.b); b.border:Show()
			else
				b.border:Hide()
			end
			b:SetAlpha(dim and 0.6 or 1)
		end
		y = y - row.title:GetStringHeight() - 6 - ICON - ROW_GAP - 6
	end
	local h = -y + 10
	rewardsPanel:SetHeight(h)
	return h
end

-- ---------------------------------------------------------------------------
-- The list. Same list either way; near only changes the order:
--   level - zones lowest level to highest
--   near  - zones nearest first (by their nearest book), books in a zone
--           nearest first; zones you can't measure (other continent, or no
--           exact spot) after, by level
-- Your continent always comes first.
-- ---------------------------------------------------------------------------
-- tab: which books to show - needed (Not Found), held (In Hand), done (Found).
-- Returns the lines, and which of them are books ([line number] = book).
local function build(near, tab)
	local rowBook = {}
	local T = B.Tracker
	local here = T.CurrentZone()
	local myContinent = here and T.ContinentOf(here)
	local note

	-- distance to each book (its nearest spot), if near and we know where you are
	local bookDist = {}
	if near then
		local pc, px, py = playerWorld()
		if pc then
			for _, book in ipairs(B.BOOKS) do
				for _, s in ipairs(T.Spots(book)) do
					local w = s.x and s.y and spotWorld(s)
					if w and w[1] == pc then
						local d = math.sqrt((w[2] - px) ^ 2 + (w[3] - py) ^ 2)
						if not bookDist[book] or d < bookDist[book] then bookDist[book] = d end
					end
				end
			end
		else
			note = GREY .. "Can't tell where you are right now (in a dungeon?), so this is by level.|r"
			near = false
		end
	end

	-- group by zone (the zone of a book's first spot); only this tab's books
	local zones, order, zoneDist = {}, {}, {}
	for _, book in ipairs(B.BOOKS) do
		if T.State(book) == tab then
			local z = T.Spots(book)[1].z
			if not zones[z] then zones[z] = {}; order[#order + 1] = z end
			table.insert(zones[z], book)
			local d = bookDist[book]
			if d and (not zoneDist[z] or d < zoneDist[z]) then zoneDist[z] = d end
		end
	end

	local function byLevel(a, b)
		local la, ha = T.ZoneLevels(a)
		local lb, hb = T.ZoneLevels(b)
		if la ~= lb then return la < lb end
		if ha ~= hb then return ha < hb end
		return T.ZoneName(a) < T.ZoneName(b)
	end
	table.sort(order, function(a, b)
		local ca, cb = T.ContinentOf(a) == myContinent, T.ContinentOf(b) == myContinent
		if ca ~= cb then return ca end                       -- your continent first
		local ka, kb = T.ContinentOf(a) or 0, T.ContinentOf(b) or 0
		if ka ~= kb then return ka < kb end                  -- keep each continent together
		if near then
			local da, db = zoneDist[a], zoneDist[b]
			if da and db and da ~= db then return da < db end
			if (da ~= nil) ~= (db ~= nil) then return da ~= nil end -- measurable zones first
		end
		return byLevel(a, b)
	end)
	if near then
		for _, list in pairs(zones) do
			table.sort(list, function(a, b)
				local da, db = bookDist[a] or math.huge, bookDist[b] or math.huge
				if da ~= db then return da < db end
				return a.n < b.n
			end)
		end
	end

	local INTRO = {
		needed = "Books you haven't found yet.",
		held = "Books you're carrying: hand them in to Garion Wendell (Stormwind, Mage Tower) or Owen Thadd (Undercity, Magic Quarter).",
		done = "Books you've turned in.",
		ignored = "Books you've chosen to ignore: hidden from the Not Found list, the map and the compass. Click Restore to bring one back.",
	}
	local EMPTY = {
		needed = "You've found every book!",
		held = "You're not carrying any books.",
		done = "You haven't turned in any books yet.",
		ignored = "You're not ignoring any books.",
	}
	local out = { INTRO[tab],
		GREY .. "Colours: the zone's level for you -|r |cff4da6ffbelow you|r, |cff40c040easy|r, |cffffff00right for you|r, "
		.. "|cffff8040hard|r, |cffff2020too high|r" .. GREY .. ". Books in the other faction's towns are always|r |cffff2020red|r" .. GREY .. ".|r", "" }
	if note then out[#out + 1] = note; out[#out + 1] = "" end
	if #order == 0 then out[#out + 1] = "|cffffffff" .. EMPTY[tab] .. "|r" end

	local lastContinent
	for _, z in ipairs(order) do
		local c = T.ContinentOf(z)
		if c ~= lastContinent then
			lastContinent = c
			out[#out + 1] = "|cff9966ff== " .. (c and T.ZoneName(c) or "?") .. " ==|r"
		end
		local lo, hi = T.ZoneLevels(z)
		local levels = lo == 99 and "" or (lo == hi and " (city)" or string.format(" (%d-%d)", lo, hi))
		local colour = T.LevelColor(z)
		out[#out + 1] = colour .. T.ZoneName(z) .. levels .. "|r"
			.. (near and zoneDist[z] and ("  |cffffffff" .. distanceText(zoneDist[z]) .. "|r") or "")
			.. (z == here and "  |cffffffff<- you are here|r" or "")
		for _, book in ipairs(zones[z]) do
			local spots = {}
			for _, s in ipairs(T.Spots(book)) do
				spots[#spots + 1] = (s.z ~= z and (T.ZoneName(s.z) .. " ") or "") .. coords(s)
			end
			local hostile = T.Hostile(book)
			local bookColour = (book.skip and GREY) or (hostile and "|cffff2020") or colour
			out[#out + 1] = "    " .. bookColour .. book.n .. "|r   " .. GREY .. table.concat(spots, "  or  ") .. "|r"
				.. (hostile and ("  |cffff2020(" .. book.town .. " town, guarded)|r") or "")
				.. (book.skip and ("  |cffff8040" .. T.SkipText(book) .. "|r") or "")
			if tab == "needed" or tab == "ignored" then rowBook[#out] = book end
		end
		out[#out + 1] = ""
	end
	return out, rowBook
end

-- ---------------------------------------------------------------------------
-- The book tabs, drawn a line at a time so each book's row can carry a real
-- Ignore / Restore button on its right.
-- ---------------------------------------------------------------------------
local listFrame -- holds every line and button; hidden on the Rewards tab
local lineStrings, rowButtons, infoButtons = {}, {}, {}

-- The Info window: one book's directions, kept open while you walk there.
-- Clicking the same book's Info again closes it.
local infoFrame
local function showInfo(book)
	if not infoFrame then
		local f = CreateFrame("Frame", "BookwormInfoFrame", UIParent, "ButtonFrameTemplate")
		pcall(ButtonFrameTemplate_HidePortrait, f)
		f:SetFrameStrata("DIALOG")
		f:SetClampedToScreen(true)
		f:EnableMouse(true)
		f:SetMovable(true)
		f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving)
		f:SetScript("OnDragStop", f.StopMovingOrSizing)
		f:SetPoint("LEFT", frame, "RIGHT", 8, 0)
		f.where = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		f.where:SetPoint("TOPLEFT", f.Inset, "TOPLEFT", 12, -12)
		f.where:SetPoint("RIGHT", f.Inset, "RIGHT", -12, 0)
		f.where:SetJustifyH("LEFT")
		f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		f.text:SetPoint("TOPLEFT", f.where, "BOTTOMLEFT", 0, -10)
		f.text:SetPoint("RIGHT", f.Inset, "RIGHT", -12, 0)
		f.text:SetJustifyH("LEFT")
		f.text:SetSpacing(2)
		f:SetWidth(340)
		f:Hide()
		table.insert(UISpecialFrames, "BookwormInfoFrame") -- Escape closes it
		infoFrame = f
	end
	local f = infoFrame
	if f:IsShown() and f.book == book then f:Hide(); return end
	f.book = book
	f:SetTitle(book.n)
	local T = B.Tracker
	local spots = {}
	for _, s in ipairs(T.Spots(book)) do spots[#spots + 1] = T.ZoneName(s.z) .. " " .. coords(s) end
	f.where:SetText((book.place and (book.place .. "\n") or "") .. table.concat(spots, "  or  "))
	local skip = T.SkipText(book)
	f.text:SetText((book.note or "") .. ((book.note and skip) and "\n\n" or "") .. (skip and ("|cffff8040" .. skip .. "|r") or ""))
	f:SetHeight(f.where:GetStringHeight() + f.text:GetStringHeight() + 110)
	f:Show()
end

local function infoButtonTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.book.n, 1, 1, 1, 1, true)
	if self.book.note then GameTooltip:AddLine(self.book.note, 1, 0.5, 0.25, true) end
	local skip = B.Tracker.SkipText(self.book)
	if skip then GameTooltip:AddLine(skip, 1, 0.5, 0.25, true) end
	GameTooltip:AddLine("Click to keep these directions open.", 0.6, 0.6, 0.6, true)
	GameTooltip:Show()
end

local function getInfoButton(i)
	local b = infoButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, listFrame, "UIPanelButtonTemplate")
	b:SetSize(INFO_BUTTON_W, ROW_BUTTON_H)
	b:SetNormalFontObject("GameFontNormalSmall")
	b:SetHighlightFontObject("GameFontHighlightSmall")
	b:SetText("Info")
	b:SetScript("OnClick", function(self) GameTooltip:Hide(); showInfo(self.book) end)
	b:SetScript("OnEnter", infoButtonTooltip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	infoButtons[i] = b
	return b
end

local function rowButtonTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if self.ignore then
		GameTooltip:SetText("Ignore this book", 1, 1, 1)
		GameTooltip:AddLine("Hides it from this list, the map and the compass. It moves to the Ignored tab.", nil, nil, nil, true)
	else
		GameTooltip:SetText("Restore this book", 1, 1, 1)
		GameTooltip:AddLine("Puts it back on the Not Found list, the map and the compass.", nil, nil, nil, true)
	end
	GameTooltip:Show()
end

local function getRowButton(i)
	local b = rowButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, listFrame, "UIPanelButtonTemplate")
	b:SetSize(ROW_BUTTON_W, ROW_BUTTON_H)
	b:SetNormalFontObject("GameFontNormalSmall")
	b:SetHighlightFontObject("GameFontHighlightSmall")
	b:SetScript("OnClick", function(self)
		GameTooltip:Hide()
		if self.book then B.Tracker.SetIgnored(self.book, self.ignore) end
	end)
	b:SetScript("OnEnter", rowButtonTooltip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	rowButtons[i] = b
	return b
end

-- Lays the lines out top to bottom; returns the height used.
local function renderLines(lines, rowBook, tab)
	local fullW = WIDTH - 60
	local y, used, usedInfo = 0, 0, 0
	for i, line in ipairs(lines) do
		local fs = lineStrings[i]
		if not fs then
			fs = listFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			fs:SetJustifyH("LEFT")
			lineStrings[i] = fs
		end
		local book = rowBook[i]
		fs:SetWidth(book and (fullW - ROW_BUTTON_W - INFO_BUTTON_W - 12) or fullW)
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 0, -y - (book and 4 or 0))
		fs:SetText(line == "" and " " or line)
		fs:Show()
		local h = fs:GetStringHeight()
		if book then
			used = used + 1
			local b = getRowButton(used)
			b.book, b.ignore = book, tab == "needed"
			b:SetText(b.ignore and "Ignore" or "Restore")
			b:ClearAllPoints()
			b:SetPoint("TOPRIGHT", listFrame, "TOPRIGHT", 0, -y)
			b:Show()
			if book.note or book.skip then
				usedInfo = usedInfo + 1
				local info = getInfoButton(usedInfo)
				info.book = book
				info:ClearAllPoints()
				info:SetPoint("TOPRIGHT", b, "TOPLEFT", -4, 0)
				info:Show()
			end
			h = math.max(h + 4, ROW_BUTTON_H)
		end
		y = y + h + 3
	end
	for i = #lines + 1, #lineStrings do lineStrings[i]:Hide() end
	for i = used + 1, #rowButtons do rowButtons[i]:Hide() end
	for i = usedInfo + 1, #infoButtons do infoButtons[i]:Hide() end
	return y
end

-- ---------------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------------
-- Nearest first unless you picked By level.
local function order() return B.db.settings.listOrder == "level" and "level" or "near" end

local function refresh()
	if not frame or not frame:IsShown() then return end
	local counts = { needed = 0, held = 0, done = 0, ignored = 0 }
	for _, book in ipairs(B.BOOKS) do
		local s = B.Tracker.State(book)
		counts[s] = counts[s] + 1
	end
	local near = order() == "near"
	if tab == "rewards" then
		listFrame:Hide()
		local h = updateRewards()
		rewardsPanel:Show()
		content:SetHeight(h)
	else
		if rewardsPanel then rewardsPanel:Hide() end
		listFrame:Show()
		local lines, rowBook = build(near, tab)
		content:SetHeight(renderLines(lines, rowBook, tab) + 10)
	end
	-- The order switch only means something for the book tabs.
	levelButton:SetShown(tab ~= "rewards")
	nearButton:SetShown(tab ~= "rewards")
	-- The tab and order you're viewing: lit up, white text, with a tick.
	local tick = "|TInterface\\Buttons\\UI-CheckBox-Check:16|t "
	for _, t in ipairs(TABS) do
		local b = tabButtons[t[1]]
		local label = counts[t[1]] and (t[2] .. " (" .. counts[t[1]] .. ")") or t[2]
		if t[1] == tab then
			b:SetText("|cffffffff" .. tick .. label .. "|r"); b:LockHighlight()
		else
			b:SetText(label); b:UnlockHighlight()
		end
	end
	levelButton:SetText(near and "By level" or ("|cffffffff" .. tick .. "By level|r"))
	nearButton:SetText(near and ("|cffffffff" .. tick .. "Nearest first|r") or "Nearest first")
	if near then
		levelButton:UnlockHighlight(); nearButton:LockHighlight()
	else
		nearButton:UnlockHighlight(); levelButton:LockHighlight()
	end
end

local function setOrder(o)
	B.db.settings.listOrder = o
	refresh()
end

-- Stepping aside: when a game window (gossip, flight map, vendor, quest...)
-- opens over the list, the list moves to its right, and goes back to where
-- you put it when that window closes. Only reads which windows are open
-- (GetUIPanel); the list stays a plain frame you can drag anywhere.
local home        -- {left, top}: your spot, while the list is moved aside
local leaveAlone  -- you dragged it while a window was open: stay put till it closes

local function panelsRight()
	if type(GetUIPanel) ~= "function" then return nil end
	local right
	for _, key in ipairs({ "left", "center", "right", "doublewide" }) do
		local ok, p = pcall(GetUIPanel, key)
		if ok and p and p ~= frame and p.IsShown and p:IsShown() and p.GetRight then
			local r = p:GetRight()
			if r then
				r = r * p:GetEffectiveScale() / frame:GetEffectiveScale()
				if not right or r > right then right = r end
			end
		end
	end
	return right
end

local function dodge()
	if not frame or frame.moving then return end
	local right = panelsRight()
	if leaveAlone then
		if not right then leaveAlone = nil end
		return
	end
	local left = home and home[1] or frame:GetLeft()
	if not left then return end
	if right and left < right + 8 then
		if not home then home = { frame:GetLeft(), frame:GetTop() } end
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", right + 8, home[2])
	elseif home then
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", home[1], home[2])
		home = nil
	end
end

local function create()
	frame = CreateFrame("Frame", "BookwormListFrame", UIParent, "ButtonFrameTemplate")
	frame:SetSize(WIDTH, HEIGHT)
	frame:SetTitle("Bookworm - Books")
	pcall(frame.SetPortraitToAsset, frame, B.ICON)
	frame:SetPoint("CENTER", 60, 0)
	frame:SetFrameStrata("HIGH")
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self)
		self.moving = true
		self:StartMoving()
	end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self.moving = false
		home = nil -- where you dropped it is your spot now
		leaveAlone = panelsRight() ~= nil
	end)
	frame:Hide()
	table.insert(UISpecialFrames, "BookwormListFrame") -- Escape closes it

	-- Tabs (see refresh for how the current one is shown).
	for _, t in ipairs(TABS) do
		local b = CreateFrame("Button", nil, frame.Inset, "UIPanelButtonTemplate")
		b:SetSize(TAB_W, TAB_H)
		gridPoint(b, t[3], t[4])
		b:SetScript("OnClick", function() tab = t[1]; refresh() end)
		tabButtons[t[1]] = b
	end

	-- The order switch, under the tabs.
	levelButton = CreateFrame("Button", nil, frame.Inset, "UIPanelButtonTemplate")
	levelButton:SetSize(TAB_W, TAB_H)
	gridPoint(levelButton, 2, 1)
	levelButton:SetText("By level")
	levelButton:SetScript("OnClick", function() setOrder("level") end)
	nearButton = CreateFrame("Button", nil, frame.Inset, "UIPanelButtonTemplate")
	nearButton:SetSize(TAB_W, TAB_H)
	gridPoint(nearButton, 2, 2)
	nearButton:SetText("Nearest first")
	nearButton:SetScript("OnClick", function() setOrder("near") end)

	local scroll = CreateFrame("ScrollFrame", nil, frame.Inset, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 10, -66)
	scroll:SetPoint("BOTTOMRIGHT", -28, 8)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(WIDTH - 60, 10)
	listFrame = CreateFrame("Frame", nil, content)
	listFrame:SetPoint("TOPLEFT")
	listFrame:SetSize(WIDTH - 60, 10)
	scroll:SetScrollChild(content)

	frame:HookScript("OnShow", refresh)
	frame:HookScript("OnShow", dodge)
	-- Out of the way while the world map is open (with its Info window), back
	-- when the map closes if it was open before.
	if WorldMapFrame then
		WorldMapFrame:HookScript("OnShow", function()
			if frame:IsShown() then
				frame.hiddenForMap = true
				frame:Hide()
				if infoFrame and infoFrame:IsShown() then
					infoFrame.hiddenForMap = true
					infoFrame:Hide()
				end
			end
		end)
		WorldMapFrame:HookScript("OnHide", function()
			if frame.hiddenForMap then
				frame.hiddenForMap = nil
				frame:Show()
				if infoFrame and infoFrame.hiddenForMap then infoFrame:Show() end
			end
			if infoFrame then infoFrame.hiddenForMap = nil end
		end)
	end
	-- Nearest first follows you as you move.
	frame:HookScript("OnUpdate", function(self, elapsed)
		self.dodgeSince = (self.dodgeSince or 0) + elapsed
		if self.dodgeSince >= 0.2 then self.dodgeSince = 0; dodge() end
		self.since = (self.since or 0) + elapsed
		if self.since >= 2 then
			self.since = 0
			if order() == "near" then refresh() end
		end
	end)
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "BAG_UPDATE_DELAYED", "QUEST_TURNED_IN", "ZONE_CHANGED_NEW_AREA", "PLAYER_LEVEL_UP" }) do ev:RegisterEvent(e) end
	ev:SetScript("OnEvent", function() C_Timer.After(1.5, refresh) end)
end

B.List.Refresh = refresh

function B.List.Toggle()
	if not frame then create() end
	if not frame:IsShown() then tab = "needed" end -- always open on Not Found
	frame:SetShown(not frame:IsShown())
end
