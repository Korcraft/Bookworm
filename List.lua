-- Bookworm: List.lua
-- /bw list: the books in three tabs - Not Found (opens on this every time),
-- In Hand (carrying, to hand in) and Found (turned in); each book is in exactly
-- one. Two orders (a switch under the tabs, remembered; Nearest first by default):
--   By level      - your continent first, then the other; within each, zones
--                   from lowest level to highest
--   Nearest first - zones and books nearest first, with each zone's distance.
--                   Updates as you move.

local B = Bookworm
B.List = B.List or {}

local WIDTH, HEIGHT = 560, 520
local frame, text, content, levelButton, nearButton
local tab = "needed" -- the tab shown; Not Found every time the list opens
local tabButtons = {}
local TABS = { { "needed", "Not Found" }, { "held", "In Hand" }, { "done", "Found" } }

local GREY = "|cff999999"

local function coords(s)
	if s.dungeon then return "In Dungeon: " .. s.dungeon end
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
-- The list. Same list either way; near only changes the order:
--   level - zones lowest level to highest
--   near  - zones nearest first (by their nearest book), books in a zone
--           nearest first; zones you can't measure (other continent, or no
--           exact spot) after, by level
-- Your continent always comes first.
-- ---------------------------------------------------------------------------
-- tab: which books to show - needed (Not Found), held (In Hand), done (Found).
local function build(near, tab)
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
	}
	local EMPTY = {
		needed = "You've found every book!",
		held = "You're not carrying any books.",
		done = "You haven't turned in any books yet.",
	}
	local out = { INTRO[tab],
		GREY .. "Colours: the zone's level for you -|r |cff4da6ffbelow you|r, |cff40c040easy|r, |cffffff00right for you|r, "
		.. "|cffff8040hard|r, |cffff2020too high|r" .. GREY .. ".|r", "" }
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
			out[#out + 1] = "    " .. colour .. book.n .. "|r   " .. GREY .. table.concat(spots, "  or  ") .. "|r"
		end
		out[#out + 1] = ""
	end
	return table.concat(out, "\n")
end

-- ---------------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------------
-- Nearest first unless you picked By level.
local function order() return B.db.settings.listOrder == "level" and "level" or "near" end

local function refresh()
	if not frame or not frame:IsShown() then return end
	local near = order() == "near"
	text:SetText(build(near, tab))
	content:SetHeight(text:GetStringHeight() + 10)
	-- The tab and order you're viewing: lit up, white text, with a tick.
	local tick = "|TInterface\\Buttons\\UI-CheckBox-Check:16|t "
	local counts = { needed = 0, held = 0, done = 0 }
	for _, book in ipairs(B.BOOKS) do
		local s = B.Tracker.State(book)
		counts[s] = counts[s] + 1
	end
	for _, t in ipairs(TABS) do
		local b, label = tabButtons[t[1]], t[2] .. " (" .. counts[t[1]] .. ")"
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
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()
	table.insert(UISpecialFrames, "BookwormListFrame") -- Escape closes it

	-- Tabs: Not Found / In Hand / Found (see refresh for how the current one is shown).
	local prev
	for _, t in ipairs(TABS) do
		local b = CreateFrame("Button", nil, frame.Inset, "UIPanelButtonTemplate")
		b:SetSize(150, 24)
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("TOPLEFT", 10, -8) end
		b:SetScript("OnClick", function() tab = t[1]; refresh() end)
		tabButtons[t[1]] = b
		prev = b
	end

	-- The order switch, under the tabs.
	levelButton = CreateFrame("Button", nil, frame.Inset, "UIPanelButtonTemplate")
	levelButton:SetSize(120, 20)
	levelButton:SetPoint("TOPLEFT", 10, -38)
	levelButton:SetText("By level")
	levelButton:SetScript("OnClick", function() setOrder("level") end)
	nearButton = CreateFrame("Button", nil, frame.Inset, "UIPanelButtonTemplate")
	nearButton:SetSize(120, 20)
	nearButton:SetPoint("LEFT", levelButton, "RIGHT", 6, 0)
	nearButton:SetText("Nearest first")
	nearButton:SetScript("OnClick", function() setOrder("near") end)

	local scroll = CreateFrame("ScrollFrame", nil, frame.Inset, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 10, -66)
	scroll:SetPoint("BOTTOMRIGHT", -28, 8)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(WIDTH - 60, 10)
	text = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetPoint("TOPLEFT")
	text:SetWidth(WIDTH - 60)
	text:SetJustifyH("LEFT")
	text:SetSpacing(3)
	scroll:SetScrollChild(content)

	frame:HookScript("OnShow", refresh)
	-- Nearest first follows you as you move.
	frame:HookScript("OnUpdate", function(self, elapsed)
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

function B.List.Toggle()
	if not frame then create() end
	if not frame:IsShown() then tab = "needed" end -- always open on Not Found
	frame:SetShown(not frame:IsShown())
end
