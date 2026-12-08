-- Bookworm: Pins.lua
-- Book icons for books you still need:
--   world map - only when the map shows that book's zone (not the continent)
--   minimap   - books in the zone you're in; ones beyond the minimap's edge
--               sit on the edge, dimmed, pointing the way
--
-- World map pins use Wayfinder's proven way of drawing on this client: a
-- frame parented to the world map canvas never shows, so pins are parented
-- to WorldMapFrame and anchored to the canvas, with the scale difference
-- converted (see Wayfinder/MapPins.lua).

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
	else
		GameTooltip:AddLine(string.format("%s %.1f, %.1f", B.Tracker.ZoneName(s.z), s.x, s.y), 0.8, 0.8, 0.8)
	end
	if s.mine then GameTooltip:AddLine("Where you found it", 0.4, 1, 0.4)
	elseif self.book.uncertain then GameTooltip:AddLine("Spot unconfirmed", 0.6, 0.6, 0.6) end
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

-- Every spot (with coordinates) of every book you still need in zone z.
local function spotsIn(z)
	local out = {}
	for _, book in ipairs(B.BOOKS) do
		if B.Tracker.State(book) == "needed" then
			for _, s in ipairs(B.Tracker.Spots(book)) do
				if s.z == z and s.x and s.y then out[#out + 1] = { book = book, spot = s } end
			end
		end
	end
	return out
end

-- ---------------------------------------------------------------------------
-- World map
-- ---------------------------------------------------------------------------
local mapPins = {}

function P.RefreshMap()
	local shown = 0
	if B.db.settings.mapPins and WorldMapFrame and WorldMapFrame:IsShown() then
		local mapID = WorldMapFrame:GetMapID()
		local canvas = WorldMapFrame:GetCanvas()
		local w, h = canvas:GetWidth(), canvas:GetHeight()
		local scale = canvas:GetEffectiveScale() / WorldMapFrame:GetEffectiveScale()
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
			pin:SetPoint("CENTER", canvas, "TOPLEFT", e.spot.x / 100 * w * scale, -e.spot.y / 100 * h * scale)
			pin:Show()
		end
	end
	for i = shown + 1, #mapPins do mapPins[i]:Hide() end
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

function P.UpdateMinimap()
	if not (B.db.settings.minimapPins and Minimap and Minimap:IsShown()) then return hideMini(1) end
	local z = B.Tracker.CurrentZone()
	if not z then return hideMini(1) end
	local now = GetTime()
	if z ~= miniZone or now - miniListAt > 2 then -- the book list changes rarely
		miniZone, miniList, miniListAt = z, spotsIn(z), now
	end
	if #miniList == 0 then return hideMini(1) end
	local pos = C_Map.GetPlayerMapPosition(z, "player")
	local w, h = mapYards(z)
	if not (pos and w) then return hideMini(1) end
	local px, py = pos:GetXY()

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

	for i, e in ipairs(miniList) do
		-- yards from you: +x east, +y south
		local dx = (e.spot.x / 100 - px) * w
		local dy = (e.spot.y / 100 - py) * h
		-- turn with the minimap when it rotates (facing is counter-clockwise from north)
		local sx = dx * cosF - dy * sinF
		local sy = dx * sinF + dy * cosF
		local ox, oy = sx * pixPerYard, -sy * pixPerYard
		local dist = math.sqrt(ox * ox + oy * oy)
		local edge = radius - 6
		local pin = miniPins[i]
		if not pin then
			pin = makePin(Minimap, 16)
			pin:SetFrameLevel(Minimap:GetFrameLevel() + 5)
			miniPins[i] = pin
		end
		pin.book, pin.spot = e.book, e.spot
		if dist > edge then
			ox, oy = ox / dist * edge, oy / dist * edge
			pin:SetAlpha(0.6)
		else
			pin:SetAlpha(1)
		end
		pin:ClearAllPoints()
		pin:SetPoint("CENTER", Minimap, "CENTER", ox, oy)
		pin:Show()
	end
	hideMini(#miniList + 1)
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
