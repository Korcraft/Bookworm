-- Bookworm: Tracker.lua
-- Which books you still need, where they are, zone alerts, and the markers
-- handed to Wayfinder's compass.
--
-- A book is one of three things for this character:
--   done   - turned in (its librarian quest is completed)
--   held   - in your bags or bank, waiting to be turned in
--   needed - neither: go and find it
--
-- The book list (FreeBooks.lua) has no item or quest IDs; they're learned
-- from the game and saved by book name for every character:
--   quest - your completed quests whose title is a book's name (proven
--           2026-12-08 with /bw idscan: all matches agreed), and any quest
--           you turn in while Bookworm runs
--   item  - books in your bags or bank, recognised by name
-- So books turned in before Bookworm was installed count too.

local B = Bookworm
B.Tracker = B.Tracker or {}
local T = B.Tracker

local IsQuestDone = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or _G.IsQuestFlaggedCompleted
local GetCount = (C_Item and C_Item.GetItemCount) or _G.GetItemCount

local STORMWIND, UNDERCITY = 1453, 1458
local LOOT_WINDOW = 10 -- seconds after looting in which a new book counts as "looted here"

local byItem, byQuest = {}, {}

local function questDone(q)
	if not (q and IsQuestDone) then return false end
	local ok, done = pcall(IsQuestDone, q)
	return ok and done == true
end

local function count(item, includeBank)
	if not (item and GetCount) then return 0 end
	local ok, n = pcall(GetCount, item, includeBank)
	return ok and type(n) == "number" and n or 0
end

-- True if the book sits in the other faction's guarded town (book.town).
function T.Hostile(book)
	return book.town ~= nil and book.town ~= UnitFactionGroup("player")
end

function T.State(book)
	if B.char.turnedIn[book.n] or questDone(book.quest) then return "done" end
	if count(book.item, true) > 0 then return "held" end
	if B.db.ignored[book.n] then return "ignored" end -- you said skip it: off the map and compass
	return "needed"
end

-- The skip line shown right by a book (book.skip), or nil.
function T.SkipText(book)
	if not book.skip then return nil end
	return (book.unobtainable and "Unobtainable on Forever: " or "Probably skip: ") .. book.skip
end

-- The Ignore / Unignore links in the list.
function T.SetIgnored(book, on)
	B.db.ignored[book.n] = on or nil
	if B.Pins and B.Pins.Refresh then pcall(B.Pins.Refresh) end
	if B.List.Refresh then B.List.Refresh() end
end

-- The spots to look: where you looted it yourself if you have, else the
-- list's spot plus any alternatives. Coordinates are map percent.
-- Underground books also carry the cave's name and its entrance (yours from
-- /bw entrance first, else the data's).
-- The book's own spot as text, for underground books (the pin may be on the
-- way in): "48.4, 63.6 on the Blackrock Mountain map".
local function bookAtText(book, mine, entrance)
	local function on(z, x, y, mapName)
		return string.format("%.1f, %.1f", x, y)
			.. ((mapName or z ~= book.z) and (" on the " .. (mapName or T.ZoneName(z)) .. " map") or "")
	end
	if mine then return on(mine.z, mine.x, mine.y) .. " (where you found it)" end
	if book.at then return on(nil, book.at.x, book.at.y, book.at.map) end
	if book.cont then return on(book.cont.z, book.cont.x, book.cont.y) end
	if entrance and entrance.x == book.x and entrance.y == book.y then
		return "spot not known yet (saved when you loot it)"
	end
	return on(book.z, book.x, book.y)
end

function T.Spots(book)
	local saved = B.db.entrances[book.n]
	local underground = book.underground or (saved and (book.place or "cave"))
	local entrance = saved or book.entrance
	local mine = B.db.spots[book.n]
	if mine then
		-- the entrance is on the book's zone map; a spot saved on another map
		-- (a cave with its own map) has no way in on that map
		local e = (mine.z == book.z) and entrance or nil
		return { { z = mine.z, x = mine.x, y = mine.y, mine = true, underground = underground, entrance = e,
			at = underground and bookAtText(book, mine) } }
	end
	local list = { { z = book.z, x = book.x, y = book.y, dungeon = book.dungeon,
		underground = underground, entrance = entrance, at = underground and bookAtText(book, nil, entrance) } }
	for _, a in ipairs(book.alt or {}) do
		list[#list + 1] = { z = a.z or book.z, x = a.x, y = a.y }
	end
	return list
end

local nameCache = {}
function T.ZoneName(z)
	if not nameCache[z] then
		local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(z)
		nameCache[z] = info and info.name or ("map " .. z)
	end
	return nameCache[z]
end

-- The zone a map belongs to: walks up from caves, buildings and city
-- districts (map type above Zone) to the zone itself.
local function zoneOf(mapID)
	local guard = 0
	while mapID and guard < 10 do
		local info = C_Map.GetMapInfo(mapID)
		if not info then return mapID end
		local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
		if info.mapType <= zoneType or not info.parentMapID or info.parentMapID == 0 then return mapID end
		mapID = info.parentMapID
		guard = guard + 1
	end
	return mapID
end

-- Where zone z sits on a bigger map (its continent), as 0-1 fractions:
-- left, right, top, bottom. nil if the game can't say.
local rectCache = {}
local function rectOn(z, on)
	local key = z .. ":" .. on
	if rectCache[key] == nil then
		local ok, l, r, t, b = pcall(C_Map.GetMapRectOnMap, z, on)
		rectCache[key] = (ok and l and r and t and b and r > l and b > t) and { l, r, t, b } or false
	end
	return rectCache[key] or nil
end

-- Some caves (Wailing Caverns' outer cave) have no map of their own: the
-- game puts you on the whole continent map in there. Then you count as
-- still in the zone you were last in, if you're inside its edges.
local lastRealZone
local function isContinent(mapID)
	local info = C_Map.GetMapInfo(mapID)
	local continentType = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
	return info and info.mapType <= continentType
end

-- Your position on zone z's map (0-1), worked out from the continent map
-- when the game gives no position on z itself.
function T.PlayerPos(z)
	local pos = z and C_Map.GetPlayerMapPosition(z, "player")
	if pos then
		local x, y = pos:GetXY()
		if x and y and not (x == 0 and y == 0) then return x, y end
	end
	local map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	if not (z and map and map ~= z) then return nil end
	local cpos = C_Map.GetPlayerMapPosition(map, "player")
	local rect = cpos and rectOn(z, map)
	if not rect then return nil end
	local cx, cy = cpos:GetXY()
	if not (cx and cy) then return nil end
	return (cx - rect[1]) / (rect[2] - rect[1]), (cy - rect[3]) / (rect[4] - rect[3])
end

local function currentZone()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local z = map and zoneOf(map)
	if z and isContinent(z) then
		lastRealZone = lastRealZone or (B.db and B.db.lastZone)
		if lastRealZone and lastRealZone ~= z then
			local x, y = T.PlayerPos(lastRealZone)
			if x and x >= -0.02 and x <= 1.02 and y >= -0.02 and y <= 1.02 then return lastRealZone, map end
		end
	elseif z then
		lastRealZone = z
		if B.db then B.db.lastZone = z end -- survives a /reload in the cave
	end
	return z, map
end
T.CurrentZone = currentZone

-- The continent a map is on (walks up to map type Continent).
local continentCache = {}
function T.ContinentOf(mapID)
	if not mapID then return nil end
	if continentCache[mapID] ~= nil then return continentCache[mapID] or nil end
	local id, guard, found = mapID, 0, false
	local continentType = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
	while id and guard < 10 do
		local info = C_Map.GetMapInfo(id)
		if not info then break end
		if info.mapType == continentType then found = id; break end
		id = info.parentMapID
		guard = guard + 1
	end
	continentCache[mapID] = found
	return found or nil
end

-- Classic level ranges of the zones with books, for sorting the list from
-- lowest to highest. Cities count as level 1.
local LEVELS = {
	[1455] = { 1, 1 }, [1454] = { 1, 1 },                       -- Ironforge, Orgrimmar
	[1420] = { 1, 10 },                                         -- Tirisfal Glades
	[1432] = { 10, 20 }, [1436] = { 10, 20 }, [1421] = { 10, 20 }, [1439] = { 10, 20 }, -- Loch Modan, Westfall, Silverpine, Darkshore
	[1413] = { 10, 25 },                                        -- The Barrens
	[1442] = { 15, 27 },                                        -- Stonetalon Mountains
	[1431] = { 18, 30 },                                        -- Duskwood
	[1437] = { 20, 30 },                                        -- Wetlands
	[1441] = { 25, 35 },                                        -- Thousand Needles
	[1416] = { 30, 40 }, [1417] = { 30, 40 }, [1443] = { 30, 40 }, -- Alterac, Arathi, Desolace
	[1434] = { 30, 45 },                                        -- Stranglethorn Vale
	[1445] = { 35, 45 }, [1418] = { 35, 45 }, [1435] = { 35, 45 }, -- Dustwallow, Badlands, Swamp of Sorrows
	[1444] = { 40, 50 }, [1425] = { 40, 50 }, [1446] = { 40, 50 }, -- Feralas, Hinterlands, Tanaris
	[1427] = { 43, 50 },                                        -- Searing Gorge
	[1447] = { 45, 55 }, [1419] = { 45, 55 },                   -- Azshara, Blasted Lands
	[1448] = { 48, 55 },                                        -- Felwood
	[1428] = { 50, 58 },                                        -- Burning Steppes
	[1422] = { 51, 58 },                                        -- Western Plaguelands
	[1423] = { 53, 60 }, [1452] = { 53, 60 },                   -- Eastern Plaguelands, Winterspring
}
function T.ZoneLevels(z)
	local l = LEVELS[z]
	if l then return l[1], l[2] end
	if C_Map.GetMapLevels then
		local ok, lo, hi = pcall(C_Map.GetMapLevels, z)
		if ok and type(lo) == "number" and lo > 0 then return lo, hi end
	end
	return 99, 99
end

-- A zone's colour for your level, like the game's quest colours but blue
-- where the game would use grey:
--   blue   - you're past the zone's levels by more than the game's green range
--   green  - you're past its levels, but not by much
--   yellow - you're within its levels, or up to 2 below
--   orange - 3-4 levels below it
--   red    - 5 or more below it
-- Cities (no levels) stay white.
local DIFFICULTY = {
	blue = "|cff4da6ff", green = "|cff40c040", yellow = "|cffffff00",
	orange = "|cffff8040", red = "|cffff2020", none = "|cffffffff",
}
function T.LevelColor(z)
	local lo, hi = T.ZoneLevels(z)
	if lo == 99 or hi <= 1 then return DIFFICULTY.none end
	local me = UnitLevel("player") or 1
	if me > hi then
		local range = 8
		if _G.GetQuestGreenRange then
			local ok, r = pcall(_G.GetQuestGreenRange)
			if ok and type(r) == "number" then range = r end
		end
		return (me - hi <= range) and DIFFICULTY.green or DIFFICULTY.blue
	end
	local below = lo - me
	if below >= 5 then return DIFFICULTY.red end
	if below >= 3 then return DIFFICULTY.orange end
	return DIFFICULTY.yellow
end

-- Books you still need with a spot in zone z: list of {book, spot}.
local function neededIn(z)
	local out = {}
	for _, book in ipairs(B.BOOKS) do
		if T.State(book) == "needed" then
			for _, s in ipairs(T.Spots(book)) do
				if s.z == z then out[#out + 1] = { book = book, spot = s }; break end
			end
		end
	end
	return out
end

-- "Underground: Wailing Caverns outer cave. Map pin: the cave entrance,
-- 46.0, 36.5. Book: 52.8, 54.7 on the Kalimdor map"
function T.UndergroundText(s)
	if not s.underground then return nil end
	return "Underground: " .. s.underground .. ". "
		.. (s.entrance and string.format("Map pin: the cave entrance, %.1f, %.1f. ", s.entrance.x, s.entrance.y)
			or "Entrance not known. ")
		.. "Book: " .. (s.at or string.format("%.1f, %.1f", s.x, s.y))
end

-- Where a book's pin goes: an underground book with a known entrance points
-- at the entrance while you're outdoors, and at the book itself once you're
-- in the cave (indoors). Third return: true when it's the entrance.
function T.PinXY(s)
	if s.underground and s.entrance and not (_G.IsIndoors and _G.IsIndoors()) then
		return s.entrance.x, s.entrance.y, true
	end
	return s.x, s.y, false
end

local function spotText(s)
	if s.dungeon then return "In Dungeon: " .. s.dungeon end
	if s.underground then return T.UndergroundText(s) end
	if not (s.x and s.y) then return "no exact spot known" end
	return string.format("%.1f, %.1f", s.x, s.y) .. (s.mine and " (where you found it)" or "")
end

-- ---------------------------------------------------------------------------
-- Alerts
-- ---------------------------------------------------------------------------
local lastZone

local function onScreen(text)
	if RaidNotice_AddMessage and RaidWarningFrame then
		RaidNotice_AddMessage(RaidWarningFrame, text, { r = 0.7, g = 0.5, b = 1 })
	end
	if B.db.settings.alertSound and SOUNDKIT then
		pcall(PlaySound, SOUNDKIT.READY_CHECK or SOUNDKIT.RAID_WARNING)
	end
end

-- force: from /bw zone, says something even if nothing's needed here.
function T.ZoneAlert(force)
	local z = currentZone()
	if not z then
		if force then B.Print("can't tell which zone you're in here.") end
		return
	end
	if not force and z == lastZone then return end
	lastZone = z

	if not force and B.db.settings.librarianAlert and (z == STORMWIND or z == UNDERCITY) then
		local held = {}
		for _, book in ipairs(B.BOOKS) do
			if T.State(book) == "held" then held[#held + 1] = book.n end
		end
		if #held > 0 then
			onScreen(#held .. (#held == 1 and " book" or " books") .. " to hand in at the librarian")
			B.Print("hand in at " .. (z == STORMWIND and "Garion Wendell (Mage Tower)" or "Owen Thadd (Magic Quarter)")
				.. ": " .. table.concat(held, ", "))
		end
	end

	if not (force or B.db.settings.zoneAlert) then return end
	local list = neededIn(z)
	if #list == 0 then
		if force then B.Print("no books you still need in " .. T.ZoneName(z) .. ".") end
		return
	end
	local text = #list .. (#list == 1 and " book" or " books") .. " to find in " .. T.ZoneName(z)
	if not force then
		-- entering a zone: the on-screen warning plus the same line in chat
		onScreen(text)
		B.Print(text)
		return
	end
	-- /bw zone: the full list, with spots and notes
	onScreen(text)
	B.Print(text .. ":")
	for _, e in ipairs(list) do
		print("   " .. e.book.n .. "  |cffffd100" .. spotText(e.spot) .. "|r"
			.. (e.book.uncertain and not e.spot.mine and " |cff999999(spot unconfirmed)|r" or "")
			.. (e.book.skip and ("  |cffff8040" .. T.SkipText(e.book) .. "|r") or "")
			.. (e.book.note and ("  |cff999999" .. e.book.note .. "|r") or ""))
	end
end

-- ---------------------------------------------------------------------------
-- Learning the IDs from the game (the open book list has none)
-- ---------------------------------------------------------------------------
-- Names are compared loosely: the wiki and the game spell some differently
-- ("Theocritus's" / "Theocritus'"), so "'s", punctuation, spaces and case
-- are dropped, and up to 2 letters may differ.
local function norm(s)
	return (tostring(s or ""):lower():gsub("'s", ""):gsub("[^%w]", ""))
end

local function closeEnough(a, b)
	if a == b then return true end
	local la, lb = #a, #b
	if math.abs(la - lb) > 2 or la < 8 then return false end
	-- edit distance, stopping early once it's over 2
	local prev = {}
	for j = 0, lb do prev[j] = j end
	for i = 1, la do
		local cur, best = { [0] = i }, i
		local ca = a:byte(i)
		for j = 1, lb do
			local cost = (ca == b:byte(j)) and 0 or 1
			cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
			if cur[j] < best then best = cur[j] end
		end
		if best > 2 then return false end
		prev = cur
	end
	return prev[lb] <= 2
end

local normCache = {}
function T.FindBook(name)
	if type(name) ~= "string" or (_G.issecretvalue and _G.issecretvalue(name)) then return nil end
	local k = norm(name)
	if #k < 4 then return nil end
	for _, b in ipairs(B.BOOKS) do
		normCache[b.n] = normCache[b.n] or norm(b.n)
		if closeEnough(k, normCache[b.n]) then return b end
	end
end

local function learnQuest(book, questID)
	if book.quest == questID then return end
	book.quest = questID
	byQuest[questID] = book
	B.db.quests[book.n] = questID
end

local function learnItem(book, itemID)
	if book.item == itemID then return end
	book.item = itemID
	byItem[itemID] = book
	B.db.items[book.n] = itemID
end

local function questTitle(id)
	local ok, t = pcall(C_QuestLog.GetTitleForQuestID, id)
	if ok and type(t) == "string" and t ~= "" and not (_G.issecretvalue and _G.issecretvalue(t)) then return t end
	if C_QuestLog.RequestLoadQuestByID then pcall(C_QuestLog.RequestLoadQuestByID, id) end
end

-- Your completed quests named after a book are its turn-in quest. Titles
-- load on request, so this runs a few times after login.
-- Returns how many completed quests still have no title (0 = all checked).
local checkedQuest = {}
T.titlesPending = nil
-- A milestone reward quest with no ID in the data ("Friend of the Library",
-- the 10-book one): its ID comes from its title among your completed quests.
-- Only names that belong to one milestone alone (the later ones share a name).
local function learnRewardQuest(title, id)
	for _, r in ipairs(B.REWARDS) do
		if not r.quest and r.name == title then
			local same = 0
			for _, o in ipairs(B.REWARDS) do if o.name == r.name then same = same + 1 end end
			if same == 1 then B.db.rewardQuests[r.books] = id end
		end
	end
end

-- Whether you've claimed a milestone: its quest done (from the data or
-- learned above), or one of its reward items on you, in your bags or bank.
function T.RewardClaimed(r)
	local q = r.quest or B.db.rewardQuests[r.books]
	if q and questDone(q) then return true end
	local getCount = C_Item and C_Item.GetItemCount or _G.GetItemCount
	if getCount then
		for _, item in ipairs(r.items or {}) do
			local ok, n = pcall(getCount, item.id, true)
			if ok and type(n) == "number" and n > 0 then return true end
		end
	end
	return false
end

local function scanCompletedQuests()
	if not (C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs and C_QuestLog.GetTitleForQuestID) then return 0 end
	local ok, ids = pcall(C_QuestLog.GetAllCompletedQuestIDs)
	if not ok or type(ids) ~= "table" then return 0 end
	local pending = 0
	for _, id in ipairs(ids) do
		if not checkedQuest[id] and not byQuest[id] then
			local title = questTitle(id)
			if title then
				checkedQuest[id] = true
				local book = T.FindBook(title)
				if book then learnQuest(book, id) end
				if not book then learnRewardQuest(title, id) end
			else
				pending = pending + 1
			end
		end
	end
	T.titlesPending = pending
	return pending
end

-- After a loading screen: re-scan every 2 s until every title has loaded
-- (or 40 s pass), and only then announce the zone, so books you turned in
-- are never announced as needed. (Elwynn alert for a turned-in book,
-- 2026-12-08: a fixed 9 s wait wasn't always enough.)
local function alertWhenTitlesLoaded(tries)
	local pending = scanCompletedQuests()
	if pending > 0 and tries < 20 then
		C_Timer.After(2, function() alertWhenTitlesLoaded(tries + 1) end)
	else
		T.ZoneAlert(false)
	end
end

-- Books in your bags (and bank while it's open), recognised by name.
local BAGS = { 0, 1, 2, 3, 4 }
local BANK = { -1, 5, 6, 7, 8, 9, 10, 11 }
local function scanContainers(list)
	local getSlots = C_Container and C_Container.GetContainerNumSlots or _G.GetContainerNumSlots
	local getId = C_Container and C_Container.GetContainerItemID or _G.GetContainerItemID
	if not (getSlots and getId) then return end
	for _, bag in ipairs(list) do
		local okN, n = pcall(getSlots, bag)
		for slot = 1, (okN and type(n) == "number" and n or 0) do
			local okI, id = pcall(getId, bag, slot)
			if okI and type(id) == "number" and not byItem[id] then
				local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
				local book = name and T.FindBook(name)
				if book then learnItem(book, id) end
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- Where you looted a book, and turn-ins
-- ---------------------------------------------------------------------------
local lastLoot = 0
local bagCounts = {}    -- [book name] = count in bags, last seen
local beforeTurnIn = {} -- [book name] = count when a quest's turn-in window opened

local function snapshotBags(into)
	for _, book in ipairs(B.BOOKS) do into[book.n] = count(book.item, false) end
end

local function recordSpot(book)
	local z, map = currentZone()
	if not z then return end
	local x, y = T.PlayerPos(z)
	if not x and map then
		local pos = C_Map.GetPlayerMapPosition(map, "player")
		if pos then x, y = pos:GetXY(); z = map end
	end
	if not (x and y) or (x == 0 and y == 0) then return end
	B.db.spots[book.n] = { z = z, x = math.floor(x * 1000 + 0.5) / 10, y = math.floor(y * 1000 + 0.5) / 10,
		date = date("%Y-%m-%d") }
	pcall(T.LearnEntrance, book, z, x * 100, y * 100)
	return B.db.spots[book.n]
end

-- Cave entrances, learned automatically: while you're outdoors we remember
-- where you last stood in each zone. Loot a book while you're indoors (in a
-- cave, crypt or tunnel) and that last outdoor spot becomes its entrance,
-- unless it's right beside the book (then it was just a building door).
local lastOutside = {} -- [zone uiMapID] = {x, y} in map percent
local ENTRANCE_MIN_DIST = 1.0 -- map percent

local function noteOutside()
	if not (_G.IsIndoors and not _G.IsIndoors()) then return end
	local z = currentZone()
	local x, y = T.PlayerPos(z)
	if not (x and y) or (x == 0 and y == 0) then return end
	lastOutside[z] = { x = x * 100, y = y * 100 }
end

function T.LearnEntrance(book, z, bx, by)
	if not (_G.IsIndoors and _G.IsIndoors()) then return end
	if B.db.entrances[book.n] then return end -- yours already
	local out = lastOutside[z]
	if not out then return end
	if math.sqrt((out.x - bx) ^ 2 + (out.y - by) ^ 2) < ENTRANCE_MIN_DIST then return end
	B.db.entrances[book.n] = { x = math.floor(out.x * 10 + 0.5) / 10, y = math.floor(out.y * 10 + 0.5) / 10,
		learned = true }
	B.Print(book.n .. ": saved the way in - " .. T.UndergroundText(T.Spots(book)[1]))
end

-- /bw entrance: your spot on the zone map becomes the way in to the nearest
-- book in this zone you haven't turned in. /bw entrance clear forgets it.
function T.SaveEntrance(clear)
	local z = currentZone()
	local px, py = T.PlayerPos(z)
	if not (px and py) or (px == 0 and py == 0) then
		B.Print("can't read your position here - try again outside, at the entrance.")
		return
	end
	px, py = px * 100, py * 100
	local best, bestD
	for _, book in ipairs(B.BOOKS) do
		if T.State(book) ~= "done" then
			for _, s in ipairs(T.Spots(book)) do
				if s.z == z and s.x and not s.dungeon then
					local d = (s.x - px) ^ 2 + (s.y - py) ^ 2
					if not bestD or d < bestD then best, bestD = book, d end
				end
			end
		end
	end
	if not best then
		B.Print("no book you still need in " .. T.ZoneName(z) .. ".")
		return
	end
	if clear then
		B.db.entrances[best.n] = nil
		B.Print("forgot your saved entrance for " .. best.n .. ".")
	else
		B.db.entrances[best.n] = { x = math.floor(px * 10 + 0.5) / 10, y = math.floor(py * 10 + 0.5) / 10 }
		B.Print(best.n .. ": " .. T.UndergroundText(T.Spots(best)[1]))
	end
	if B.List.Refresh then B.List.Refresh() end
end

local function onBagsChanged()
	scanContainers(BAGS)
	local now = {}
	snapshotBags(now)
	for _, book in ipairs(B.BOOKS) do
		local before = bagCounts[book.n] or 0
		if now[book.n] > before and GetTime() - lastLoot <= LOOT_WINDOW then
			local s = recordSpot(book)
			B.Print("found |cffffd100" .. book.n .. "|r!"
				.. (s and (" Spot saved: " .. T.ZoneName(s.z) .. " " .. spotText(s)) or ""))
		end
	end
	bagCounts = now
end

T.QuestDone = questDone

function T.Count()
	local n = 0
	for _, book in ipairs(B.BOOKS) do
		if T.State(book) == "done" then n = n + 1 end
	end
	return n
end

local function markDone(book, how)
	B.char.turnedIn[book.n] = true
	B.Print("turned in |cffffd100" .. book.n .. "|r (" .. T.Count() .. "/" .. #B.BOOKS .. ")" .. (how or ""))
end

local function onTurnIn(questID)
	local book = byQuest[questID]
	if not book then
		local title = questTitle(questID)
		book = title and T.FindBook(title)
		if book then learnQuest(book, questID) end
	end
	if book then return markDone(book) end
	-- Title not loaded yet: if a book just left your bags, this was its turn-in.
	C_Timer.After(1, function()
		for _, b in ipairs(B.BOOKS) do
			if not b.quest and (beforeTurnIn[b.n] or 0) > count(b.item, false) then
				learnQuest(b, questID)
				markDone(b)
				return
			end
		end
	end)
end

-- ---------------------------------------------------------------------------
-- The librarian
-- ---------------------------------------------------------------------------
-- Your faction's librarian and his spot (yours from a hand-in, else the data's).
function T.Librarian()
	local lib = B.LIBRARIANS[UnitFactionGroup("player") or ""]
	if not lib then return nil end
	local mine = B.db.librarians[UnitFactionGroup("player")]
	return lib, { z = lib.z, x = mine and mine.x or lib.x, y = mine and mine.y or lib.y }
end

function T.HeldCount()
	local n = 0
	for _, book in ipairs(B.BOOKS) do
		if T.State(book) == "held" then n = n + 1 end
	end
	return n
end

-- The librarian to mark on map z: only while you carry a book, and only in his
-- city (you're in it and z is its map).
function T.LibrarianOn(z)
	local lib, spot = T.Librarian()
	if not lib or z ~= lib.z or currentZone() ~= lib.z or T.HeldCount() == 0 then return nil end
	return lib, spot
end

-- Talking to him (quest window): save where you stand as his spot.
local function learnLibrarian()
	local lib = T.Librarian()
	local guid = lib and UnitGUID and UnitGUID("npc")
	if not guid or (issecretvalue and issecretvalue(guid)) then return end
	local id = tonumber(select(6, strsplit("-", guid)))
	if id ~= lib.npc then return end
	local pos = C_Map.GetPlayerMapPosition(lib.z, "player")
	local x, y
	if pos then x, y = pos:GetXY() end
	if not (x and y) or (x == 0 and y == 0) then return end
	B.db.librarians[UnitFactionGroup("player")] = {
		x = math.floor(x * 1000 + 0.5) / 10, y = math.floor(y * 1000 + 0.5) / 10 }
end

-- ---------------------------------------------------------------------------
-- Wayfinder compass markers
-- ---------------------------------------------------------------------------
local cache = { map = nil, at = 0, list = {} }

local function compassMarkers(uiMapID)
	if not B.db.settings.compass then return nil end
	local now = GetTime()
	if cache.map == uiMapID and now - cache.at < 2 then return cache.list end
	local list = {}
	for _, book in ipairs(B.BOOKS) do
		if T.State(book) == "needed" then
			for _, s in ipairs(T.Spots(book)) do
				if s.z == uiMapID and s.x and s.y then
					local px, py, atEntrance = T.PinXY(s)
					list[#list + 1] = { x = px / 100, y = py / 100, texture = B.ICON, showDistance = true,
						tooltip = "Book: " .. book.n .. (s.dungeon and (" (In Dungeon: " .. s.dungeon .. ")") or "")
							.. (atEntrance and (" - this marks the cave entrance (" .. s.underground .. "); book: "
								.. (s.at or "inside")) or "") }
				end
			end
		end
	end
	local lib, spot = T.LibrarianOn(uiMapID)
	if lib then
		local n = T.HeldCount()
		list[#list + 1] = { x = spot.x / 100, y = spot.y / 100, texture = B.ICON, creature = lib.npc,
			size = 26, showDistance = true,
			tooltip = lib.name .. " <Librarian>: hand in your " .. n .. (n == 1 and " book" or " books") }
	end
	cache.map, cache.at, cache.list = uiMapID, now, list
	return list
end

-- ---------------------------------------------------------------------------
-- Debug
-- ---------------------------------------------------------------------------
function T.Debug()
	local z, map = currentZone()
	local quests, items = 0, 0
	for _, b in ipairs(B.BOOKS) do
		if b.quest then quests = quests + 1 end
		if b.item then items = items + 1 end
	end
	local lines = {
		"Bookworm debug " .. date("%Y-%m-%d %H:%M"),
		"map now: " .. tostring(map) .. " -> zone " .. tostring(z) .. " (" .. (z and T.ZoneName(z) or "?") .. ")",
		(function()
			local px, py = T.PlayerPos(z)
			return "your spot on that zone: " .. (px and string.format("%.1f, %.1f", px * 100, py * 100) or "unknown")
				.. "; indoors: " .. tostring(_G.IsIndoors and _G.IsIndoors() and true or false)
		end)(),
		"Wayfinder compass hook: " .. tostring(Wayfinder ~= nil and Wayfinder.RegisterCompassProvider ~= nil),
		"turned in: " .. T.Count() .. "/" .. #B.BOOKS .. "; quest IDs known " .. quests .. ", item IDs known " .. items,
		"completed quests whose title hasn't loaded yet: " .. tostring(T.titlesPending),
		"",
	}
	for _, book in ipairs(B.BOOKS) do
		local spots = {}
		for _, s in ipairs(T.Spots(book)) do spots[#spots + 1] = T.ZoneName(s.z) .. " " .. spotText(s) end
		lines[#lines + 1] = T.State(book) .. "  " .. book.n .. "  [item " .. tostring(book.item or "?")
			.. ", quest " .. tostring(book.quest or "?") .. "]  " .. table.concat(spots, " / ")
	end
	B.ShowCopyableText("Bookworm debug", table.concat(lines, "\n"))
end

-- ---------------------------------------------------------------------------
-- Init
-- ---------------------------------------------------------------------------
function T.Init()
	for _, book in ipairs(B.BOOKS) do
		book.quest = B.db.quests[book.n]
		book.item = B.db.items[book.n]
		if book.quest then byQuest[book.quest] = book end
		if book.item then byItem[book.item] = book end
	end
	scanContainers(BAGS)
	snapshotBags(bagCounts)
	scanCompletedQuests()
	-- Quest titles arrive after they're requested: look again a few times.
	for _, delay in ipairs({ 3, 8, 20 }) do C_Timer.After(delay, scanCompletedQuests) end

	if Wayfinder and Wayfinder.RegisterCompassProvider then
		Wayfinder.RegisterCompassProvider("Bookworm", compassMarkers)
	end

	C_Timer.NewTicker(1, function() pcall(noteOutside) end)

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "LOOT_OPENED", "LOOT_READY",
		"BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "QUEST_COMPLETE", "QUEST_TURNED_IN" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	ev:SetScript("OnEvent", function(_, event, arg1)
		if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
			-- The map isn't settled the moment you arrive. On a loading
			-- screen, also wait until every quest title has loaded.
			if event == "PLAYER_ENTERING_WORLD" then
				C_Timer.After(2, function() alertWhenTitlesLoaded(0) end)
			else
				C_Timer.After(2, function() T.ZoneAlert(false) end)
			end
		elseif event == "LOOT_OPENED" or event == "LOOT_READY" then
			lastLoot = GetTime()
		elseif event == "BAG_UPDATE_DELAYED" then
			onBagsChanged()
		elseif event == "BANKFRAME_OPENED" then
			C_Timer.After(0.5, function() scanContainers(BANK) end)
		elseif event == "QUEST_COMPLETE" then
			snapshotBags(beforeTurnIn)
			pcall(learnLibrarian)
		elseif event == "QUEST_TURNED_IN" then
			onTurnIn(arg1)
		end
	end)
end
