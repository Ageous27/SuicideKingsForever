SK = SK or {}
SK.UI = SK.UI or {}

function SK.UI.LiftTooltip()
	-- SetFrameStrata/Raise taint GameTooltip. Bar updates that read the tooltip
	-- then fail at protected calls such as StanceButton:SetShown. Tooltip strata
	-- is already above SKF windows, so leave the Blizzard tooltip alone.
end

SK.UI.windows = {}
SK.UI.titles = {}
SK.UI.chromeAppliers = {}
SK.UI.entries = {
	{ id = "list", label = "List", officer = false },
	{ id = "import", label = "Import", officer = true },
	{ id = "rolls", label = "Rolls", officer = true },
	{ id = "loot", label = "Loot", officer = false },
	{ id = "history", label = "History", officer = false },
	{ id = "settings", label = "Settings", officer = false },
}

local GROUP = {
	list = "main",
	import = "main",
	history = "main",
	settings = "main",
	rolls = "rolls",
	loot = "loot",
}

local function layoutPoint(id)
	local group = GROUP[id]
	if not group then
		return "CENTER", "CENTER", 0, 0
	end
	local saved = SKDB and SKDB.layout and SKDB.layout[group]
	if type(saved) == "table" and saved.point then
		return saved.point, saved.rel or "CENTER", saved.x or 0, saved.y or 0
	end
	return "CENTER", "CENTER", 0, 0
end

function SK.UI:ResetLayout()
	if type(SKDB) == "table" and SK.Saved and SK.Saved.Character then
		local layout = SK.Saved:Character().layout
		if type(layout) == "table" then
			for key in pairs(layout) do
				layout[key] = nil
			end
			SKDB.layout = layout
		else
			SKDB.layout = {}
		end
	elseif type(SKDB) == "table" then
		SKDB.layout = {}
	end
	for _, window in pairs(self.windows) do
		window:SetUserPlaced(false)
		self:ApplyLayout(window)
	end
	local function center(name)
		local window = _G[name]
		if not window then
			return
		end
		window:SetUserPlaced(false)
		window:ClearAllPoints()
		window:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
	center("SKFRaiderPopup")
	center("SKFLateJoin")
	center("SKFGargulChoice")
end

function SK.UI:Opacity()
	local alpha = 0.95
	if SK.Settings and SK.Settings.Get then
		alpha = tonumber(SK.Settings:Get().opacity) or 0.95
	end
	if alpha < 0 then
		alpha = 0
	elseif alpha > 1 then
		alpha = 1
	end
	return alpha
end

function SK.UI:Paint(frame)
	if frame and frame.skfModern and SK.Style then
		SK.Style:Shade(frame)
		return
	end
	if not frame or not frame.GetRegions then
		return
	end
	if not frame.skfShade then
		local shade = frame:CreateTexture(nil, "BACKGROUND")
		shade:SetDrawLayer("BACKGROUND", 7)
		shade:SetColorTexture(0.07, 0.07, 0.07, 1)
		shade:SetAllPoints()
		frame.skfShade = shade
	end
	local regions = { frame:GetRegions() }
	for i = 1, #regions do
		local region = regions[i]
		if region ~= frame.skfShade and region.GetDrawLayer and region.SetAlpha and region:GetDrawLayer() == "BACKGROUND" then
			region:SetAlpha(0)
		end
	end
	frame.skfShade:Show()
	frame.skfShade:SetAlpha(self:Opacity())
end

function SK.UI:ApplyOpacity()
	for _, frame in pairs(self.windows) do
		self:Paint(frame)
	end
	self:Paint(self.menu)
	self:Paint(_G.SKFRaiderPopup)
	self:Paint(_G.SKFLateJoin)
	self:Paint(_G.SKFGargulChoice)
	if SK.Style and SK.Style.ShadeAll then
		SK.Style:ShadeAll()
	end
end

function SK.UI:ApplyLayout(frame)
	if not frame then
		return
	end
	local point, rel, x, y = layoutPoint(frame.id)
	frame:SetUserPlaced(false)
	frame:ClearAllPoints()
	frame:SetPoint(point, UIParent, rel, x, y)
end

function SK.UI:RememberLayout(frame)
	local group = GROUP[frame.id]
	if not group or type(SKDB) ~= "table" then
		return
	end
	local point, _, rel, x, y = frame:GetPoint(1)
	if not point then
		return
	end
	SKDB.layout = SKDB.layout or {}
	SKDB.layout[group] = {
		point = point,
		rel = rel or "CENTER",
		x = x or 0,
		y = y or 0,
	}
	frame:SetUserPlaced(false)
	frame:ClearAllPoints()
	frame:SetPoint(point, UIParent, rel or "CENTER", x or 0, y or 0)
	for id, other in pairs(self.windows) do
		if other ~= frame and GROUP[id] == group then
			other:SetUserPlaced(false)
			other:ClearAllPoints()
			other:SetPoint(point, UIParent, rel or "CENTER", x or 0, y or 0)
		end
	end
end

function SK.UI:RegisterChrome(fn)
	self.chromeAppliers[#self.chromeAppliers + 1] = fn
end

local BACKDROP = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

function SK.UI:CreateWindow(id, title)
	local frame = CreateFrame("Frame", "SKF" .. id, UIParent, "BackdropTemplate")
	frame:SetSize(480, 520)
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		SK.UI:RememberLayout(self)
	end)
	frame:SetBackdrop(BACKDROP)
	frame:Hide()
	frame.id = id

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)
	frame.closeButton = close
	local flatClose = CreateFrame("Button", nil, frame)
	local mark = flatClose:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	mark:SetPoint("CENTER", 0, 1)
	mark:SetText("×")
	flatClose:SetFontString(mark)
	flatClose:SetSize(22, 22)
	flatClose:SetPoint("TOPRIGHT", -8, -7)
	flatClose:SetScript("OnClick", function()
		frame:Hide()
	end)
	flatClose:Hide()
	frame.skfFlatClose = flatClose

	local heading = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	heading:SetPoint("TOPLEFT", 16, -14)
	heading:SetText(SK.TITLE)
	frame.heading = heading

	local page = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	page:SetPoint("TOPLEFT", 16, -36)
	page:SetText(title)
	frame.page = page

	local brand = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	brand:SetText("SKF")
	brand:SetTextColor(0.93, 0.93, 0.95)
	brand:SetPoint("TOPLEFT", 12, -11)
	brand:Hide()
	frame.brand = brand

	local drop = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	drop:SetSize(120, 22)
	drop:SetPoint("TOPRIGHT", -32, -12)
	drop:SetText(title)
	frame.menuButton = drop
	drop:SetScript("OnClick", function()
		SK.UI:ToggleMenu(frame)
	end)
	local modernDrop = CreateFrame("Button", nil, frame)
	local modernFace = modernDrop:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	modernFace:SetPoint("LEFT", 6, 0)
	modernFace:SetPoint("RIGHT", -6, 0)
	modernFace:SetJustifyH("CENTER")
	modernDrop:SetFontString(modernFace)
	modernDrop:SetSize(108, 22)
	modernDrop:SetPoint("RIGHT", flatClose, "LEFT", -6, 0)
	modernDrop:SetText(title)
	modernDrop:SetScript("OnClick", function()
		SK.UI:ToggleMenu(frame)
	end)
	modernDrop:Hide()
	frame.modernMenu = modernDrop
	if SK.Style then
		SK.Style:FlatButton(modernDrop, "quiet")
	end

	local body = CreateFrame("Frame", nil, frame)
	body:SetPoint("TOPLEFT", 14, -58)
	body:SetPoint("BOTTOMRIGHT", -14, 14)
	frame.body = body

	self.windows[id] = frame
	self.titles[id] = title
	self:ApplyWindowChrome(frame, true)
	self:ApplyLayout(frame)
	self:Paint(frame)
	tinsert(UISpecialFrames, frame:GetName())
	if hooksecurefunc then
		hooksecurefunc(frame, "Hide", function(self)
			SK.UI:HideOwnedPopups(self)
		end)
	end
	return frame
end

function SK.UI:ApplyWindowChrome(frame, classic)
	if not frame or not frame.body then
		return
	end
	local on = not classic and SK.Style and SK.Style:On()
	local rolls = frame.id == "rolls"
	if on and SK.Style then
		SK.Style:Panel(frame, false)
		if frame.skfShade then
			frame.skfShade:Hide()
		end
	else
		frame.skfModern = false
		frame:SetBackdrop(BACKDROP)
		frame:SetBackdropColor(1, 1, 1, 1)
		frame:SetBackdropBorderColor(1, 1, 1, 1)
	end
	if frame.heading then
		frame.heading:SetShown(not on)
	end
	if frame.page then
		frame.page:SetShown(not on)
	end
	if frame.brand then
		frame.brand:SetShown(on)
	end
	if frame.closeButton then
		frame.closeButton:SetShown(not on)
	end
	if frame.skfFlatClose then
		frame.skfFlatClose:SetSize(rolls and 16 or 22, rolls and 16 or 22)
		frame.skfFlatClose:SetShown(on)
	end
	if frame.menuButton then
		frame.menuButton:SetShown(not on)
		frame.menuButton:SetText(self.titles[frame.id] or "")
	end
	if frame.modernMenu then
		frame.modernMenu:SetShown(on)
		frame.modernMenu:SetText(self.titles[frame.id] or "")
		frame.modernMenu:SetSize(rolls and 96 or 108, rolls and 18 or 22)
	end
	self:Paint(frame)
end

function SK.UI:ApplyChrome()
	if SK.Style then
		SK.Style.restorePass = (SK.Style.restorePass or 0) + 1
		SK.Style.parkedOn = SK.Style:On()
	end
	for _, frame in pairs(self.windows) do
		self:ApplyWindowChrome(frame)
	end
	local list = self.chromeAppliers
	for i = 1, #list do
		list[i]()
	end
	local on = SK.Style and SK.Style:On()
	if self.menu then
		if on and SK.Style then
			SK.Style:Panel(self.menu, true)
		else
			self.menu.skfModern = false
			self.menu:SetBackdrop(BACKDROP)
			self.menu:SetBackdropColor(1, 1, 1, 1)
			self.menu:SetBackdropBorderColor(1, 1, 1, 1)
		end
		self:Paint(self.menu)
	end
	self:ApplyOpacity()
end

local pick

local function insideWindow(anchor, window)
	local current = anchor
	while current do
		if current == window then
			return true
		end
		if not current.GetParent then
			return false
		end
		current = current:GetParent()
	end
	return false
end

function SK.UI:HideOwnedPopups(window)
	local menu = self.menu
	if menu and menu:IsShown() and menu.owner == window then
		menu:Hide()
	end
	if pick and pick:IsShown() and insideWindow(pick.anchor, window) then
		pick:Hide()
	end
end

function SK.UI:Open(id)
	local frame = self.windows[id]
	if not frame then
		return
	end
	self:ApplyLayout(frame)
	frame:Show()
	frame:Raise()
end

function SK.UI:Toggle(id)
	local frame = self.windows[id]
	if not frame then
		return
	end
	if frame:IsShown() then
		frame:Hide()
	else
		self:ApplyLayout(frame)
		frame:Show()
		frame:Raise()
	end
end

SK.Events:On("SK_READY", function()
	for _, frame in pairs(SK.UI.windows) do
		SK.UI:ApplyLayout(frame)
	end
	SK.UI:ApplyChrome()
end)

SK.Events:On("SK_SETTINGS", function()
	SK.UI:ApplyOpacity()
end)

function SK.UI:ToggleMenu(owner)
	local menu = self.menu
	if menu and menu:IsShown() and menu.owner == owner then
		menu:Hide()
		return
	end
	if not menu then
		menu = CreateFrame("Frame", "SKFMenu", UIParent, "BackdropTemplate")
		menu:SetFrameStrata("TOOLTIP")
		if SK.Style and SK.Style:On() then
			SK.Style:Panel(menu, true)
		else
			menu:SetBackdrop(BACKDROP)
		end
		menu.buttons = {}
		self.menu = menu
		self:Paint(menu)
	end
	if SK.Style and SK.Style:On() then
		SK.Style:Panel(menu, true)
	else
		menu.skfModern = false
		menu:SetBackdrop(BACKDROP)
		menu:SetBackdropColor(1, 1, 1, 1)
		menu:SetBackdropBorderColor(1, 1, 1, 1)
	end
	local shown = {}
	local officer = SK.Session:IsOfficer()
	for i = 1, #self.entries do
		local entry = self.entries[i]
		if self.windows[entry.id] and (officer or not entry.officer) then
			table.insert(shown, entry)
		end
	end
	local modernPick = SK.Style and SK.Style:On()
	if not menu.flatButtons then
		menu.flatButtons = {}
	end
	local pool = modernPick and menu.flatButtons or menu.buttons
	for i = 1, #shown do
		local button = pool[i]
		if not button then
			if modernPick then
				button = CreateFrame("Button", nil, menu)
				local face = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
				face:SetAllPoints()
				face:SetJustifyH("CENTER")
				button:SetFontString(face)
				SK.Style:FlatButton(button, "quiet")
			else
				button = CreateFrame("Button", nil, menu, "UIPanelButtonTemplate")
			end
			pool[i] = button
		end
		if modernPick then
			SK.Style:FlatButton(button, "quiet")
		end
		local rowH = modernPick and 28 or 22
		local gap = modernPick and 0 or 2
		button:SetSize(modernPick and 148 or 110, rowH)
		button:ClearAllPoints()
		if modernPick then
			button:SetPoint("TOPLEFT", 4, -4 - (i - 1) * rowH)
		else
			button:SetPoint("TOP", 0, -10 - (i - 1) * (rowH + gap))
		end
		local entry = shown[i]
		button:SetText(entry.label)
		button:SetScript("OnClick", function()
			menu:Hide()
			if owner then
				owner:Hide()
			end
			SK.UI:Open(entry.id)
		end)
		button:Show()
	end
	local function hideAll(extra)
		for i = 1, #(extra or {}) do
			extra[i]:Hide()
		end
	end
	if modernPick then
		hideAll(menu.buttons)
	else
		hideAll(menu.flatButtons)
	end
	for i = #shown + 1, #pool do
		pool[i]:Hide()
	end
	local modernMenu = SK.Style and SK.Style:On()
	if modernMenu then
		menu:SetSize(156, 8 + #shown * 28)
	else
		menu:SetSize(130, 16 + #shown * 24)
	end
	menu.owner = owner
	menu:ClearAllPoints()
	if modernMenu and owner.modernMenu then
		menu:SetPoint("TOPRIGHT", owner.modernMenu, "BOTTOMRIGHT", 0, -2)
	else
		menu:SetPoint("TOPRIGHT", owner, "TOPRIGHT", -28, -36)
	end
	menu:Show()
	menu:Raise()
end

SLASH_SKF1 = "/sk"
SLASH_SKF2 = "/skf"
SLASH_SKF3 = "/suicidekings"
SlashCmdList.SKF = function(msg)
	msg = string.lower(SK.Trim(msg))
	if msg == "debug" then
		SK.Debug.on = not SK.Debug.on
		SK.Print("debug " .. (SK.Debug.on and "on" or "off") .. ". " .. SK.Debug:Status())
		if SK.Debug.on then
			SK.Debug:Dump()
		end
		return
	end
	if msg == "rolls" then
		if not SK.Session:IsOfficer() then
			SK.Print("Rolls stays with the officer.")
			return
		end
		SK.UI:Toggle("rolls")
		return
	end
	if msg == "loot" then
		SK.UI:Toggle("loot")
		return
	end
	local page = {
		list = "list",
		import = "import",
		reconcile = "list",
		history = "history",
		settings = "settings",
	}
	local id = page[msg] or "list"
	local entryOfficer = {
		import = true,
	}
	if entryOfficer[id] and not SK.Session:IsOfficer() then
		SK.Print(SK.UI.titles[id] .. " stays with the officer.")
		return
	end
	SK.UI:Toggle(id)
end

function SK.UI:Pick(anchor, rows, maxLines)
	if not pick then
		pick = CreateFrame("Frame", "SKFPick", UIParent, "BackdropTemplate")
		pick:SetFrameStrata("TOOLTIP")
		pick:SetClampedToScreen(true)
		if SK.Style and SK.Style:On() then
			SK.Style:Panel(pick, true)
		else
			pick:SetBackdrop({
				bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
				edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
				tile = true,
				tileSize = 32,
				edgeSize = 24,
				insets = { left = 6, right = 6, top = 6, bottom = 6 },
			})
		end
		pick.buttons = {}
		local scroll = CreateFrame("ScrollFrame", nil, pick)
		scroll:SetPoint("TOPLEFT", 8, -8)
		scroll:SetPoint("BOTTOMRIGHT", -8, 8)
		scroll:EnableMouseWheel(true)
		local content = CreateFrame("Frame", nil, scroll)
		content:SetSize(20, 20)
		scroll:SetScrollChild(content)
		pick.scrollFrame = scroll
		pick.content = content
		pick:SetScript("OnUpdate", function(self)
			if not self:IsShown() then
				return
			end
			local down = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
			if down then
				if not self.down then
					self.down = true
					if not self:IsMouseOver() and not (self.anchor and self.anchor:IsMouseOver()) then
						self:Hide()
					end
				end
			else
				self.down = false
			end
		end)
		pick:Hide()
	end
	if SK.Style and SK.Style:On() then
		SK.Style:Panel(pick, true)
	else
		pick.skfModern = false
		pick:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
			edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
			tile = true,
			tileSize = 32,
			edgeSize = 24,
			insets = { left = 6, right = 6, top = 6, bottom = 6 },
		})
		pick:SetBackdropColor(1, 1, 1, 1)
		pick:SetBackdropBorderColor(1, 1, 1, 1)
	end
	if pick:IsShown() and pick.anchor == anchor then
		pick:Hide()
		return
	end
	local width = math.max(anchor:GetWidth() or 160, 180)
	local function onWheel(_, delta)
		local scrollFrame = pick.scrollFrame
		local maxScroll = math.max(0, pick.content:GetHeight() - scrollFrame:GetHeight())
		local step = (SK.Style and SK.Style:On()) and 28 or 22
		local nextValue = scrollFrame:GetVerticalScroll() - delta * step
		if nextValue < 0 then
			nextValue = 0
		elseif nextValue > maxScroll then
			nextValue = maxScroll
		end
		scrollFrame:SetVerticalScroll(nextValue)
	end
	local modernPick = SK.Style and SK.Style:On()
	local pool = modernPick and pick.flatButtons or pick.buttons
	if not pool then
		pool = {}
		if modernPick then
			pick.flatButtons = pool
		else
			pick.buttons = pool
		end
	end
	for i = 1, #rows do
		local button = pool[i]
		if not button then
			if modernPick then
				button = CreateFrame("Button", nil, pick.content)
				local face = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
				face:SetAllPoints()
				button:SetFontString(face)
				if SK.Style then
					SK.Style:FlatButton(button, "quiet")
				end
			else
				button = CreateFrame("Button", nil, pick.content, "UIPanelButtonTemplate")
			end
			pool[i] = button
		end
		local rowH = modernPick and 28 or 20
		local step = modernPick and 28 or 22
		button:SetSize(width, rowH)
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", 0, -(i - 1) * step)
		button:SetText(rows[i].label)
		local fn = rows[i].fn
		button:SetScript("OnClick", function()
			pick:Hide()
			if fn then
				fn()
			end
		end)
		button:EnableMouseWheel(true)
		button:SetScript("OnMouseWheel", onWheel)
		button:Show()
	end
	local function hideExtra(extra)
		for i = #rows + 1, #(extra or {}) do
			extra[i]:Hide()
		end
	end
	hideExtra(pick.buttons)
	hideExtra(pick.flatButtons)
	local idle = modernPick and pick.buttons or pick.flatButtons
	for i = 1, #(idle or {}) do
		idle[i]:Hide()
	end
	local step = (SK.Style and SK.Style:On()) and 28 or 22
	local cap = maxLines or math.floor(264 / step)
	if cap < 1 then
		cap = 1
	end
	local visible = #rows
	if visible > cap then
		visible = cap
	end
	if visible < 1 then
		visible = 1
	end
	pick.content:SetSize(width, math.max(step, #rows * step))
	local pad = (SK.Style and SK.Style:On()) and 8 or 16
	pick:SetSize(width + pad, pad + visible * step)
	pick.scrollFrame:SetVerticalScroll(0)
	pick.scrollFrame:SetScript("OnMouseWheel", onWheel)
	pick.anchor = anchor
	pick.down = true
	pick:ClearAllPoints()
	pick:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
	pick:EnableMouseWheel(true)
	pick:SetScript("OnMouseWheel", onWheel)
	pick:Show()
	pick:Raise()
end
