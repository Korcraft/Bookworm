-- Bookworm: Pins.lua
-- Book icons for books you still need (and, in green, the ones you've found
-- unless that's switched off):
--   world map - only when the map shows that book's zone (not the continent)
--   minimap   - books in the zone you're in; ones beyond the minimap's edge
--               sit on the edge, dimmed, pointing the way
-- Plus your librarian's face, on both, while you carry a book and only in his
-- city (Stormwind or Undercity).
--
-- World map pins are anchored to the canvas with the scale difference
-- converted (see Wayfinder/MapPins.lua). They're drawn INSIDE the map's
-- scroll area (parent = canvas), just under the game's quest icons, so a
-- quest turn-in is never hidden under a book (see mapLayer below).

local B = Bookworm
B.Pins = B.Pins or {}
local P = B.Pins

local function tooltip(self)
	if not self.book then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.book.n, 1, 0.82, 0)
	local s = self.spot
	if self.book.place then GameTooltip:AddLine(self.book.place, 1, 1, 1) end
	if s.dungeon then
		GameTooltip:AddLine("In Dungeon: " .. s.dungeon, 1, 0.5, 0.25)
		GameTooltip:AddLine("This pin marks the way in.", 0.8, 0.8, 0.8)
	elseif s.underground then
		local px, py, atEntrance = B.Tracker.PinXY(s)
		GameTooltip:AddLine("Underground: " .. s.underground, 1, 0.5, 0.25)
		GameTooltip:AddLine(string.format("This pin shows the %s: %s %.1f, %.1f",
			atEntrance and "cave entrance" or "book", B.Tracker.ZoneName(s.z), px, py), 1, 0.5, 0.25)
		if atEntrance then GameTooltip:AddLine("Book: " .. (s.at or string.format("%.1f, %.1f", s.x, s.y)), 1, 1, 1) end
	else
		GameTooltip:AddLine(string.format("%s %.1f, %.1f", B.Tracker.ZoneName(s.z), s.x, s.y), 0.8, 0.8, 0.8)
	end
	if self.found == "done" then GameTooltip:AddLine("Found and turned in", 0.4, 1, 0.4)
	elseif self.found == "held" then GameTooltip:AddLine("Found: in your bags, hand it in", 0.4, 1, 0.4) end
	if s.mine then GameTooltip:AddLine("Where you found it", 0.4, 1, 0.4)
	elseif self.book.uncertain then GameTooltip:AddLine("Spot unconfirmed", 0.6, 0.6, 0.6) end
	if self.book.skip then GameTooltip:AddLine(B.Tracker.SkipText(self.book), 1, 0.5, 0.25, true) end
	if self.book.note then GameTooltip:AddLine(self.book.note, 0.6, 0.6, 0.6, true) end
	GameTooltip:Show()
end

local function makePin(parent, size)
	local pin = CreateFrame("Frame", nil, parent)
	pin:SetSize(size, size)
	pin.tex = pin:CreateTexture(nil, "OVERLAY")
	pin.tex:SetAllPoints()
	pin.tex:SetTexture(B.ICON)
	pin:EnableMouse(true)
	pin:SetScript("OnEnter", tooltip)
	pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return pin
end

-- Found books are green and sit under the ones you still need.
local function paintPin(pin, found, baseLevel)
	pin.found = found
	if found then pin.tex:SetVertexColor(0.3, 1, 0.3) else pin.tex:SetVertexColor(1, 1, 1) end
	pin:SetFrameLevel(baseLevel - (found and 1 or 0))
end

-- The librarian's pin: his face (a 3D portrait of NPC lib.npc), with the book
-- icon underneath until the face has loaded (or if it never does).
local function libTooltip(self)
	local lib = self.lib
	if not lib then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(lib.name, 1, 0.82, 0)
	GameTooltip:AddLine("<Librarian>", 1, 1, 1)
	GameTooltip:AddLine(lib.place, 0.8, 0.8, 0.8)
	local n = B.Tracker.HeldCount()
	GameTooltip:AddLine("Hand in your " .. n .. (n == 1 and " book" or " books") .. " here.", 0.4, 1, 0.4)
	GameTooltip:Show()
end

local function makeLibPin(parent, size)
	local pin = CreateFrame("Frame", nil, parent)
	pin:SetSize(size, size)
	pin.tex = pin:CreateTexture(nil, "OVERLAY")
	pin.tex:SetAllPoints()
	pin.tex:SetTexture(B.ICON)
	pin.face = CreateFrame("PlayerModel", nil, pin)
	pin.face:SetAllPoints()
	pin.face:SetScript("OnModelLoaded", function(f)
		f:SetPortraitZoom(1)
		pin.tex:SetAlpha(0)
	end)
	pin:EnableMouse(true)
	pin:SetScript("OnEnter", libTooltip)
	pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return pin
end

local function showLibPin(pin, lib)
	pin.lib = lib
	if not pin:IsShown() or pin.face.npc ~= lib.npc then
		pin.face.npc = lib.npc
		pin.tex:SetAlpha(1)
		pin:Show()
		pin.face:SetCreature(lib.npc)
		pin.face:SetPortraitZoom(1)
	end
end

-- Every spot (with coordinates) in zone z of every book you still need, plus
-- the ones you've found (in your bags or turned in) unless that's switched
-- off. found = "held" or "done" for those.
-- Books that share a spot (both Blackrock Mountain books) would sit exactly on
-- top of each other, the top one hiding the other. The 2nd pin at a spot moves
-- right by `step` pixels, the 3rd left, the 4th further right, and so on.
-- seen: a table kept for one drawing pass.
local function spread(seen, x, y, step)
	local key = string.format("%.1f:%.1f", x, y)
	local n = seen[key] or 0
	seen[key] = n + 1
	if n == 0 then return 0 end
	local dist = math.ceil(n / 2) * step
	return (n % 2 == 1) and dist or -dist
end

local function spotsIn(z)
	local out = {}
	local keepFound = B.db.settings.foundPins
	for _, book in ipairs(B.BOOKS) do
		local state = B.Tracker.State(book)
		if state == "needed" or (keepFound and (state == "held" or state == "done")) then
			local found = state ~= "needed" and state or nil
			for _, s in ipairs(B.Tracker.Spots(book)) do
				if s.z == z and s.x and s.y then out[#out + 1] = { book = book, spot = s, found = found } end
			end
		end
	end
	return out
end

-- ---------------------------------------------------------------------------
-- World map
-- ---------------------------------------------------------------------------
local mapPins = {}
local mapLibPin

-- Quests on top of books (same fix as Wayfinder 1.25.2, confirmed working
-- 2026-12-31). The map draws everything in its scroll area (tiles ~2002,
-- quest icons ~2741+) as one layer beside WorldMapFrame's own children, so
-- a pin on WorldMapFrame is always on top of every quest icon. So pins go
-- inside the scroll area at one below the lowest shown quest pin (the
-- found ones one lower again), above the tiles, fog and quest areas.
-- Nothing readable: nil, and pins stay on WorldMapFrame as before.
local function mapLayer()
	local ok, questLow, baseHigh = pcall(function()
		local q, b
		if type(WorldMapFrame.pinPools) ~= "table" then return end
		for template, pool in pairs(WorldMapFrame.pinPools) do
			local t = string.lower(tostring(template))
			local isQuest = t:find("quest", 1, true) and not t:find("blob", 1, true)
			local isBase = t:find("exploration", 1, true) or t:find("fog", 1, true)
				or t:find("blob", 1, true) or t:find("highlight", 1, true)
			if (isQuest or isBase) and type(pool) == "table" and pool.EnumerateActive then
				for pin in pool:EnumerateActive() do
					if pin:IsShown() then
						local lvl = pin:GetFrameLevel()
						if isQuest then
							if not q or lvl < q then q = lvl end
						elseif not b or lvl > b then
							b = lvl
						end
					end
				end
			end
		end
		return q, b
	end)
	if not ok then return nil end
	if not questLow then return baseHigh and (baseHigh + 2) or nil end
	-- found books sit one below the level returned, so leave room for them
	local level = questLow - 1
	if baseHigh and level - 1 <= baseHigh then return nil end
	return level
end

-- level given: inside the scroll area (parent = canvas), scaled so the pin
-- keeps its size and its SetPoint offsets stay in WorldMapFrame units.
-- level nil: on WorldMapFrame, the old way.
local function setPinLayer(pin, level, canvas)
	if level then
		if pin:GetParent() ~= canvas then pin:SetParent(canvas) end
		local s = WorldMapFrame:GetEffectiveScale() / canvas:GetEffectiveScale()
		if math.abs(pin:GetScale() - s) > 0.0001 then pin:SetScale(s) end
	else
		if pin:GetParent() ~= WorldMapFrame then pin:SetParent(WorldMapFrame) end
		if pin:GetScale() ~= 1 then pin:SetScale(1) end
	end
	pin:SetFrameLevel(level or (WorldMapFrame:GetFrameLevel() + 49))
end

function P.RefreshMap()
	local shown, libShown = 0, false
	if B.db.settings.mapPins and WorldMapFrame and WorldMapFrame:IsShown() then
		local mapID = WorldMapFrame:GetMapID()
		local canvas = WorldMapFrame:GetCanvas()
		local w, h = canvas:GetWidth(), canvas:GetHeight()
		local scale = canvas:GetEffectiveScale() / WorldMapFrame:GetEffectiveScale()
		local level = mapLayer()
		local base = level or (WorldMapFrame:GetFrameLevel() + 49)
		local lib, spot = B.Tracker.LibrarianOn(mapID)
		if lib then
			if not mapLibPin then
				mapLibPin = makeLibPin(WorldMapFrame, 30)
				mapLibPin:SetFrameStrata(WorldMapFrame:GetFrameStrata())
				mapLibPin:SetFrameLevel(WorldMapFrame:GetFrameLevel() + 49)
			end
			setPinLayer(mapLibPin, level, canvas)
			mapLibPin.face:SetFrameLevel(mapLibPin:GetFrameLevel() + 1)
			mapLibPin:ClearAllPoints()
			mapLibPin:SetPoint("CENTER", canvas, "TOPLEFT", spot.x / 100 * w * scale, -spot.y / 100 * h * scale)
			showLibPin(mapLibPin, lib)
			libShown = true
		end
		local seen = {}
		for _, e in ipairs(mapID and spotsIn(mapID) or {}) do
			shown = shown + 1
			local pin = mapPins[shown]
			if not pin then
				pin = makePin(WorldMapFrame, 22)
				pin:SetFrameStrata(WorldMapFrame:GetFrameStrata())
				pin:SetFrameLevel(WorldMapFrame:GetFrameLevel() + 49) -- just under Wayfinder's pins
				mapPins[shown] = pin
			end
			pin.book, pin.spot = e.book, e.spot
			pin:ClearAllPoints()
			setPinLayer(pin, level, canvas)
			paintPin(pin, e.found, base)
			local px, py = B.Tracker.PinXY(e.spot)
			local shift = spread(seen, px, py, 16)
			pin:SetPoint("CENTER", canvas, "TOPLEFT", px / 100 * w * scale + shift, -py / 100 * h * scale)
			pin:Show()
		end
	end
	for i = shown + 1, #mapPins do mapPins[i]:Hide() end
	if mapLibPin and not libShown then mapLibPin:Hide() end
end

-- ---------------------------------------------------------------------------
-- Minimap
-- ---------------------------------------------------------------------------
-- Minimap DIAMETER in yards per zoom level (0-5), indoors and outdoors: the
-- standard figures map addons (HereBeDragons) use.
local MINIMAP_YARDS = {
	indoor = { [0] = 300, 240, 180, 120, 80, 50 },
	outdoor = { [0] = 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 },
}
local miniPins = {}
local miniZone, miniList, miniListAt = nil, {}, 0
local worldSize = {}

local function mapYards(z)
	if not worldSize[z] then
		local ok, w, h = pcall(C_Map.GetMapWorldSize, z)
		worldSize[z] = (ok and w and h and w > 0) and { w, h } or false
	end
	local s = worldSize[z]
	if s then return s[1], s[2] end
end

local function hideMini(from)
	for i = from, #miniPins do miniPins[i]:Hide() end
end

local miniLibPin, miniLib, miniLibSpot

local function hideAllMini()
	hideMini(1)
	if miniLibPin then miniLibPin:Hide() end
end

function P.UpdateMinimap()
	if not (B.db.settings.minimapPins and Minimap and Minimap:IsShown()) then return hideAllMini() end
	local z = B.Tracker.CurrentZone()
	if not z then return hideAllMini() end
	local now = GetTime()
	if z ~= miniZone or now - miniListAt > 2 then -- the book list changes rarely
		miniZone, miniList, miniListAt = z, spotsIn(z), now
		miniLib, miniLibSpot = B.Tracker.LibrarianOn(z)
	end
	if #miniList == 0 and not miniLib then return hideAllMini() end
	local px, py = B.Tracker.PlayerPos(z)
	local w, h = mapYards(z)
	if not (px and w) then return hideAllMini() end

	local zoom = Minimap:GetZoom() or 0
	local indoors = _G.IsIndoors and _G.IsIndoors()
	local yardsAcross = (indoors and MINIMAP_YARDS.indoor or MINIMAP_YARDS.outdoor)[zoom] or 400
	local radius = Minimap:GetWidth() / 2
	local pixPerYard = radius / (yardsAcross / 2)

	local facing = 0
	if GetCVar("rotateMinimap") == "1" and GetPlayerFacing then
		local f = GetPlayerFacing()
		if type(f) == "number" and not (_G.issecretvalue and _G.issecretvalue(f)) then facing = f end
	end
	local cosF, sinF = math.cos(facing), math.sin(facing)

	-- Puts pin at map spot (x, y in percent) relative to you; past the edge
	-- it sits on the edge, dimmed (returns true then).
	local function place(pin, x, y, shift)
		-- yards from you: +x east, +y south
		local dx = (x / 100 - px) * w
		local dy = (y / 100 - py) * h
		-- turn with the minimap when it rotates (facing is counter-clockwise from north)
		local sx = dx * cosF - dy * sinF
		local sy = dx * sinF + dy * cosF
		local ox, oy = sx * pixPerYard, -sy * pixPerYard
		local dist = math.sqrt(ox * ox + oy * oy)
		local edge = radius - 6
		if dist > edge then
			ox, oy = ox / dist * edge, oy / dist * edge
			pin:SetAlpha(0.6)
		else
			pin:SetAlpha(1)
		end
		pin:ClearAllPoints()
		pin:SetPoint("CENTER", Minimap, "CENTER", ox + (shift or 0), oy)
		return dist > edge
	end

	local seen = {}
	for i, e in ipairs(miniList) do
		local pin = miniPins[i]
		if not pin then
			pin = makePin(Minimap, 16)
			pin:SetFrameLevel(Minimap:GetFrameLevel() + 5)
			miniPins[i] = pin
		end
		pin.book, pin.spot = e.book, e.spot
		paintPin(pin, e.found, Minimap:GetFrameLevel() + 5)
		-- found books only when they're in range: the edge is for the way to ones you need
		local x, y = B.Tracker.PinXY(e.spot)
		local onEdge = place(pin, x, y, spread(seen, x, y, 12))
		pin:SetShown(not (onEdge and e.found))
	end
	hideMini(#miniList + 1)

	if miniLib then
		if not miniLibPin then
			miniLibPin = makeLibPin(Minimap, 22)
			miniLibPin:SetFrameLevel(Minimap:GetFrameLevel() + 6)
		end
		place(miniLibPin, miniLibSpot.x, miniLibSpot.y)
		showLibPin(miniLibPin, miniLib)
	elseif miniLibPin then
		miniLibPin:Hide()
	end
end

-- ---------------------------------------------------------------------------
-- Init
-- ---------------------------------------------------------------------------
function P.Refresh()
	miniListAt = 0
	if WorldMapFrame and WorldMapFrame:IsShown() then pcall(P.RefreshMap) end
end

function P.Init()
	local warned = false
	local function safe(fn)
		local ok, err = pcall(fn)
		if not ok and not warned then
			warned = true
			B.Print("pin update error (won't repeat): " .. tostring(err))
		end
	end
	if WorldMapFrame then
		WorldMapFrame:HookScript("OnShow", function() safe(P.RefreshMap) end)
		hooksecurefunc(WorldMapFrame, "SetMapID", function() safe(P.RefreshMap) end)
	end
	local ticker = CreateFrame("Frame")
	ticker:SetScript("OnUpdate", function(self, elapsed)
		self.mini = (self.mini or 0) + elapsed
		self.map = (self.map or 0) + elapsed
		if self.mini >= 0.05 then
			self.mini = 0
			safe(P.UpdateMinimap)
		end
		if self.map >= 1 then
			self.map = 0
			if WorldMapFrame and WorldMapFrame:IsShown() then safe(P.RefreshMap) end
		end
	end)
end
