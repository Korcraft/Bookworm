-- Bookworm: Settings.lua
-- One settings page, built twice and kept in sync: in Bookworm's own window
-- (/bw) and under Options > AddOns > Bookworm, the same setup as the other
-- addons. The book list is its own window (/bw list, or the button here).

local B = Bookworm
B.Settings = B.Settings or {}

local WIDTH, HEIGHT = 440, 284
local PAD = 20
local SYNC_INTERVAL = 0.5

local frame
local syncers = {}

local function syncAll()
	for _, sync in ipairs(syncers) do sync() end
end

local function makeHeader(parent, y, text)
	local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	header:SetPoint("TOPLEFT", PAD, y)
	header:SetText(text)
end

local function makeCheckbox(parent, y, text, key, after)
	local check = CreateFrame("CheckButton", nil, parent)
	check:SetSize(24, 24)
	check:SetPoint("TOPLEFT", PAD, y)
	check:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
	check:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
	check:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
	check:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
	local label = check:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("LEFT", check, "RIGHT", 4, 0)
	label:SetText(text)
	check:SetHitRectInsets(0, -(label:GetStringWidth() + 4), 0, 0)
	check:SetScript("OnClick", function(self)
		B.db.settings[key] = self:GetChecked() and true or false
		if after then after() end
		syncAll()
	end)
	table.insert(syncers, function() check:SetChecked(B.db.settings[key]) end)
end

local function buildContent(page)
	makeHeader(page, -10, "Alerts")
	makeCheckbox(page, -30, "Alert when I enter a zone with a book I still need", "zoneAlert")
	makeCheckbox(page, -54, "Play a sound with alerts", "alertSound")
	makeCheckbox(page, -78, "Remind me in Stormwind/Undercity when I'm carrying books", "librarianAlert")

	makeHeader(page, -112, "Show the books")
	makeCheckbox(page, -132, "On the world map (zone maps)", "mapPins", B.Pins.Refresh)
	makeCheckbox(page, -156, "On the minimap (my zone)", "minimapPins", B.Pins.Refresh)
	makeCheckbox(page, -180, "On Wayfinder's compass", "compass")
	makeCheckbox(page, -204, "Keep books I've found on the maps, in green", "foundPins", B.Pins.Refresh)

	local button = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
	button:SetSize(140, 22)
	button:SetPoint("TOPLEFT", PAD, -240)
	button:SetText("Book List")
	button:SetScript("OnClick", B.List.Toggle)
end

local function keepSynced(page)
	page:HookScript("OnShow", syncAll)
	page:HookScript("OnUpdate", function(self, elapsed)
		self.sinceSync = (self.sinceSync or 0) + elapsed
		if self.sinceSync >= SYNC_INTERVAL then
			self.sinceSync = 0
			syncAll()
		end
	end)
end

local function buildWindow()
	frame = CreateFrame("Frame", "BookwormFrame", UIParent, "ButtonFrameTemplate")
	frame:SetSize(WIDTH + 12, HEIGHT + 60)
	frame:SetTitle("Bookworm")
	pcall(frame.SetPortraitToAsset, frame, B.ICON)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("HIGH")
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()
	table.insert(UISpecialFrames, "BookwormFrame") -- Escape closes it

	local page = CreateFrame("Frame", nil, frame.Inset)
	page:SetAllPoints()
	buildContent(page)
	keepSynced(frame)

	local version = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	version:SetPoint("BOTTOMLEFT", 12, 8)
	local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
	version:SetText("Bookworm " .. (getMeta and getMeta("Bookworm", "Version") or ""))
end

function B.Settings.Toggle()
	if not frame then buildWindow() end
	frame:SetShown(not frame:IsShown())
end

-- The same page under Options > AddOns > Bookworm.
function B.Settings.Init()
	if not (_G.Settings and _G.Settings.RegisterCanvasLayoutCategory and _G.Settings.RegisterAddOnCategory) then
		return
	end
	local canvas = CreateFrame("Frame", nil, UIParent)
	canvas:Hide()
	local title = canvas:CreateFontString(nil, "OVERLAY", "GameFontHighlightHuge")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText("Bookworm")

	local content = CreateFrame("Frame", nil, canvas)
	content:SetPoint("TOPLEFT", 0, -44)
	content:SetSize(WIDTH, HEIGHT)
	buildContent(content)
	keepSynced(canvas)

	pcall(function()
		_G.Settings.RegisterAddOnCategory(_G.Settings.RegisterCanvasLayoutCategory(canvas, "Bookworm"))
	end)
end
