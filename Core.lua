-- Bookworm: Core.lua
-- Saved settings, the slash command and start-up. The book list is
-- FreeBooks.lua (warcraft.wiki.gg, CC BY-SA); IDs are learned in game.

Bookworm = Bookworm or {}
local B = Bookworm

B.CHAT = "|cff9966ffBookworm|r "
-- Made from Assests/Book Icon.png: pages filled white, 128x128 like
-- Wayfinder's textures.
B.ICON = "Interface\\AddOns\\Bookworm\\Textures\\Book.png"

local DEFAULTS = {
	zoneAlert = true,     -- say so when you enter a zone with a book you still need
	alertSound = true,
	librarianAlert = true, -- say so when you reach Stormwind/Undercity carrying books
	compass = true,       -- book markers on Wayfinder's compass
	mapPins = true,       -- book pins on the world map (zone maps only)
	minimapPins = true,   -- book pins on the minimap (your zone only)
	foundPins = true,     -- books you've found stay on the map and minimap, in green
}

function B.Print(msg) print(B.CHAT .. msg) end

local function initDB()
	BookwormDB = BookwormDB or {}
	local db = BookwormDB
	db.settings = db.settings or {}
	for k, v in pairs(DEFAULTS) do
		if db.settings[k] == nil then db.settings[k] = v end
	end
	db.chars = db.chars or {}   -- [name-realm] = { turnedIn = {[book name]=true} }
	db.spots = db.spots or {}   -- [book name] = {z, x, y, date}: where you looted it
	db.quests = db.quests or {} -- [book name] = turn-in questID, learned in game
	db.items = db.items or {}   -- [book name] = itemID, learned in game
	db.entrances = db.entrances or {} -- [book name] = {x, y}: cave entrance saved with /bw entrance
	db.ignored = db.ignored or {}     -- [book name] = true: hidden from the list, map and compass (Ignored tab)
	db.rewardQuests = db.rewardQuests or {} -- [milestone books] = quest ID, learned from its title (the 10-book one has no known ID)
	db.librarians = db.librarians or {} -- [faction] = {x, y}: where you handed books in
	local key = (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
	db.chars[key] = db.chars[key] or {}
	B.char = db.chars[key]
	B.char.turnedIn = B.char.turnedIn or {}
	B.db = db
end

SLASH_BOOKWORM1 = "/bookworm"
SLASH_BOOKWORM2 = "/bw"
SlashCmdList.BOOKWORM = function(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if msg == "" then
		B.Settings.Toggle()
	elseif msg == "list" then
		B.List.Toggle()
	elseif msg == "zone" then
		B.Tracker.ZoneAlert(true)
	elseif msg == "debug" then
		B.Tracker.Debug()
	elseif msg == "entrance" then
		B.Tracker.SaveEntrance()
	elseif msg == "entrance clear" then
		B.Tracker.SaveEntrance(true)
	else
		B.Print("commands:")
		print("  /bw        - Bookworm settings")
		print("  /bw list   - every book's zone and coordinates")
		print("  /bw zone   - say which books you still need in this zone")
		print("  /bw debug  - what Bookworm sees right now (copy window)")
		print("  /bw entrance - stand at a cave entrance: saves it as the way in")
		print("                 to the nearest book in this zone (marks it underground)")
		print("  /bw entrance clear - forget that saved entrance")
	end
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
	-- Drop the books only the other faction can get (book.faction).
	local mine = UnitFactionGroup("player")
	if mine == "Alliance" or mine == "Horde" then
		local kept = {}
		for _, book in ipairs(B.BOOKS) do
			if not book.faction or book.faction == mine then kept[#kept + 1] = book end
		end
		B.BOOKS = kept
	end
	-- Books given on the continent map (book.cont): turn that into the zone's
	-- own coordinates, so the pin sits on the book, not on the way in.
	for _, book in ipairs(B.BOOKS) do
		local c = book.cont
		if c and C_Map.GetMapRectOnMap then
			local ok, l, r, t, b = pcall(C_Map.GetMapRectOnMap, book.z, c.z)
			if ok and l and r and t and b and r > l and b > t then
				book.x = math.floor(((c.x / 100 - l) / (r - l)) * 1000 + 0.5) / 10
				book.y = math.floor(((c.y / 100 - t) / (b - t)) * 1000 + 0.5) / 10
			end
		end
	end
	initDB()
	-- Spots saved on a continent map (a cave with no map, before 1.2.1 fixed
	-- that): move them onto the book's own zone map, so its pin shows there.
	for _, book in ipairs(B.BOOKS) do
		local s = BookwormDB.spots[book.n]
		local info = s and s.z ~= book.z and C_Map.GetMapInfo(s.z)
		if info and info.mapType <= ((Enum and Enum.UIMapType and Enum.UIMapType.Continent) or 2) and C_Map.GetMapRectOnMap then
			local ok, l, r, t, b = pcall(C_Map.GetMapRectOnMap, book.z, s.z)
			if ok and l and r and t and b and r > l and b > t then
				local x, y = (s.x / 100 - l) / (r - l), (s.y / 100 - t) / (b - t)
				if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
					s.z, s.x, s.y = book.z, math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10
				end
			end
		end
	end
	B.Tracker.Init()
	B.Pins.Init()
	B.Settings.Init()
end)

-- ---------------------------------------------------------------------------
-- Copy window (Ctrl+A, Ctrl+C) for /bw debug.
-- ---------------------------------------------------------------------------
local copyWindow
function B.ShowCopyableText(title, text)
	if not copyWindow then
		local f = CreateFrame("Frame", "BookwormCopyWindow", UIParent, "ButtonFrameTemplate")
		f:SetSize(560, 440)
		f:SetPoint("CENTER")
		f:SetFrameStrata("DIALOG")
		f:EnableMouse(true)
		f:SetMovable(true)
		f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving)
		f:SetScript("OnDragStop", f.StopMovingOrSizing)
		pcall(f.SetPortraitToAsset, f, B.ICON)
		table.insert(UISpecialFrames, "BookwormCopyWindow")
		local scroll = CreateFrame("ScrollFrame", nil, f.Inset, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", 8, -8)
		scroll:SetPoint("BOTTOMRIGHT", -28, 8)
		local edit = CreateFrame("EditBox", nil, scroll)
		edit:SetMultiLine(true)
		edit:SetAutoFocus(false)
		edit:SetFontObject(ChatFontNormal)
		edit:SetWidth(500)
		edit:SetScript("OnEscapePressed", function() f:Hide() end)
		scroll:SetScrollChild(edit)
		f.edit = edit
		copyWindow = f
	end
	copyWindow:SetTitle(title)
	-- Plain printable text only: one odd byte can blank the whole box.
	copyWindow.edit:SetText((text:gsub("[^\10\32-\126]", "?")))
	copyWindow:Show()
	copyWindow.edit:SetFocus()
	copyWindow.edit:HighlightText()
end
