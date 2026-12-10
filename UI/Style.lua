SK = SK or {}
SK.Style = SK.Style or {}

SK.Style.WHITE = "Interface\\Buttons\\WHITE8X8"
SK.Style.PANEL = { 0.08, 0.08, 0.09 }
SK.Style.CARD = { 0.13, 0.13, 0.14 }
SK.Style.LINE = { 0.30, 0.30, 0.32 }
SK.Style.GOLD = { 1, 0.82, 0 }

SK.Style.cards = {}
SK.Style.dressed = {}

function SK.Style:On()
	if type(SKDB) ~= "table" or type(SKDB.settings) ~= "table" then
		return true
	end
	return SKDB.settings.modernUI ~= false
end

function SK.Style:Backdrop()
	return {
		bgFile = self.WHITE,
		edgeFile = self.WHITE,
		tile = false,
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	}
end

function SK.Style:Panel(frame, card)
	if not frame or not frame.SetBackdrop then
		return
	end
	frame:SetBackdrop(self:Backdrop())
	local alpha = 1
	if SK.UI and SK.UI.Opacity then
		alpha = SK.UI:Opacity()
	end
	local fill = card and self.CARD or self.PANEL
	frame:SetBackdropColor(fill[1], fill[2], fill[3], alpha)
	frame:SetBackdropBorderColor(self.LINE[1], self.LINE[2], self.LINE[3], 1)
	frame.skfModern = true
end

function SK.Style:Shade(frame)
	if not frame or not frame.skfModern or not frame.SetBackdropColor then
		return
	end
	local alpha = SK.UI and SK.UI.Opacity and SK.UI:Opacity() or 1
	local fill = frame.skfCard and self.CARD or self.PANEL
	frame:SetBackdropColor(fill[1], fill[2], fill[3], alpha)
	frame:SetBackdropBorderColor(self.LINE[1], self.LINE[2], self.LINE[3], 1)
end

function SK.Style:ShadeAll()
	for i = 1, #self.cards do
		self:Shade(self.cards[i])
	end
	for i = 1, #self.dressed do
		self:Shade(self.dressed[i])
	end
end

function SK.Style:Card(parent, title)
	local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	card.skfCard = true
	self:Panel(card, true)
	table.insert(self.cards, card)
	if title and title ~= "" then
		local label = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		label:SetPoint("TOPLEFT", 10, -8)
		label:SetText(title)
		label:SetTextColor(0.93, 0.93, 0.95)
		card.title = label
	end
	return card
end

local function fontOf(button)
	if button.GetFontString then
		return button:GetFontString()
	end
	return nil
end

function SK.Style:FlatButton(button, kind)
	if not button or not button.SetNormalTexture then
		return
	end
	local white = self.WHITE
	button:SetNormalTexture(white)
	button:SetPushedTexture(white)
	button:SetHighlightTexture(white, "ADD")
	if button.SetDisabledTexture then
		button:SetDisabledTexture(white)
	end
	local enabled = true
	if button.IsEnabled then
		enabled = button:IsEnabled() and true or false
	end
	local normal = button.GetNormalTexture and button:GetNormalTexture()
	local pushed = button.GetPushedTexture and button:GetPushedTexture()
	local disabled = button.GetDisabledTexture and button:GetDisabledTexture()
	local highlight = button.GetHighlightTexture and button:GetHighlightTexture()
	local function tint(tex, r, g, b, a)
		if tex and tex.SetVertexColor then
			tex:SetVertexColor(r, g, b, a or 1)
		end
	end
	local face = fontOf(button)
	if kind == "primary" and enabled then
		tint(normal, 0.18, 0.15, 0.08, 1)
		tint(pushed, 0.24, 0.19, 0.08, 1)
		tint(disabled, 0.12, 0.12, 0.13, 0.6)
		if face then
			face:SetTextColor(1, 0.82, 0)
		end
	elseif kind == "danger" then
		tint(normal, 0.13, 0.13, 0.14, 0)
		tint(pushed, 0.28, 0.08, 0.08, 1)
		tint(disabled, 0, 0, 0, 0)
		if face then
			face:SetTextColor(enabled and 1 or 0.55, enabled and 0.38 or 0.3, enabled and 0.34 or 0.3)
		end
	else
		tint(normal, 0.13, 0.13, 0.14, 1)
		tint(pushed, 0.2, 0.2, 0.22, 1)
		tint(disabled, 0.1, 0.1, 0.11, 0.7)
		if face then
			if enabled then
				face:SetTextColor(0.93, 0.93, 0.95)
			else
				face:SetTextColor(0.45, 0.45, 0.48)
			end
		end
	end
	if highlight then
		highlight:SetVertexColor(1, 0.82, 0, 0.35)
	end
	button.skfKind = kind or "quiet"
end

function SK.Style:GoldOutline(button, on)
	if not button then
		return
	end
	local lines = button.skfOutline
	if not lines then
		local function edge()
			local tex = button:CreateTexture(nil, "OVERLAY")
			tex:SetColorTexture(1, 0.82, 0, 1)
			return tex
		end
		lines = {}
		lines.top = edge()
		lines.top:SetHeight(1)
		lines.top:SetPoint("TOPLEFT", 0, 0)
		lines.top:SetPoint("TOPRIGHT", 0, 0)
		lines.bottom = edge()
		lines.bottom:SetHeight(1)
		lines.bottom:SetPoint("BOTTOMLEFT", 0, 0)
		lines.bottom:SetPoint("BOTTOMRIGHT", 0, 0)
		lines.left = edge()
		lines.left:SetWidth(1)
		lines.left:SetPoint("TOPLEFT", 0, 0)
		lines.left:SetPoint("BOTTOMLEFT", 0, 0)
		lines.right = edge()
		lines.right:SetWidth(1)
		lines.right:SetPoint("TOPRIGHT", 0, 0)
		lines.right:SetPoint("BOTTOMRIGHT", 0, 0)
		button.skfOutline = lines
	end
	lines.top:SetShown(on and true or false)
	lines.bottom:SetShown(on and true or false)
	lines.left:SetShown(on and true or false)
	lines.right:SetShown(on and true or false)
end

function SK.Style:HoverButton(button)
	if not button or button.skfHover then
		return
	end
	button.skfHover = true
	if not button.skfHi then
		local hi = button:CreateTexture(nil, "BACKGROUND")
		hi:SetAllPoints()
		hi:SetColorTexture(1, 0.82, 0, 0.16)
		hi:Hide()
		button.skfHi = hi
	end
	button:SetScript("OnEnter", function(self)
		if self.skfHi then
			self.skfHi:Show()
		end
		local face = fontOf(self)
		if face then
			face:SetTextColor(1, 0.82, 0)
		end
	end)
	button:SetScript("OnLeave", function(self)
		if self.skfHi then
			self.skfHi:Hide()
		end
		local face = fontOf(self)
		if face then
			local r, g, b = 1, 1, 1
			if self.skfBase then
				r, g, b = self.skfBase[1], self.skfBase[2], self.skfBase[3]
			end
			face:SetTextColor(r, g, b)
		end
	end)
end

function SK.Style:Dress(frame)
	if not frame then
		return
	end
	self:Panel(frame, false)
	table.insert(self.dressed, frame)
end

function SK.Style:Capture(widget)
	if not widget or widget.skfCap then
		return widget
	end
	local points = {}
	local count = widget.GetNumPoints and widget:GetNumPoints() or 0
	for i = 1, count do
		local point, rel, relPoint, x, y = widget:GetPoint(i)
		if rel == widget then
			rel = widget.GetParent and widget:GetParent() or nil
		end
		points[i] = { point = point, rel = rel, relPoint = relPoint, x = x, y = y }
	end
	local cap = {
		parent = widget.GetParent and widget:GetParent() or nil,
		points = points,
		w = widget.GetWidth and widget:GetWidth() or nil,
		h = widget.GetHeight and widget:GetHeight() or nil,
		shown = widget.IsShown and widget:IsShown() and true or false,
	}
	if widget.GetText then
		cap.text = widget:GetText()
	end
	if widget.GetFontObject then
		local font = widget:GetFontObject()
		if type(font) == "string" then
			cap.font = font
		elseif font then
			local names = {
				"GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge", "GameFontNormalHuge",
				"GameFontHighlight", "GameFontHighlightSmall", "GameFontHighlightLarge",
				"GameFontDisable", "GameFontDisableSmall", "GameFontDisableLarge",
			}
			for i = 1, #names do
				if _G[names[i]] == font then
					cap.font = names[i]
					break
				end
			end
		end
	end
	widget.skfCap = cap
	return widget
end

local function dependsOn(region, target, seen)
	if not region or not target or region == target then
		return region == target
	end
	if not region.GetNumPoints then
		return false
	end
	if seen[region] then
		return false
	end
	seen[region] = true
	local count = region:GetNumPoints() or 0
	for i = 1, count do
		local _, rel = region:GetPoint(i)
		if rel and dependsOn(rel, target, seen) then
			return true
		end
	end
	return false
end

local function ancestorOf(region, widget)
	local parent = widget.GetParent and widget:GetParent() or nil
	while parent do
		if parent == region then
			return true
		end
		if not parent.GetParent then
			return false
		end
		parent = parent:GetParent()
	end
	return false
end

local function readPoint(entry)
	if entry.point ~= nil or entry.relPoint ~= nil or entry.x ~= nil or entry.y ~= nil then
		return entry.point, entry.rel, entry.relPoint, entry.x, entry.y
	end
	return entry[1], entry[2], entry[3], entry[4], entry[5]
end

function SK.Style:Restore(widget)
	local cap = widget and widget.skfCap
	if not cap then
		return
	end
	if cap.parent and widget.SetParent then
		widget:SetParent(cap.parent)
	end
	if widget.ClearAllPoints then
		widget:ClearAllPoints()
		local pass = self.restorePass
		for i = 1, #cap.points do
			local point, rel, relPoint, x, y = readPoint(cap.points[i])
			if rel == widget then
				rel = widget.GetParent and widget:GetParent() or nil
			end
			if rel and dependsOn(rel, widget, {}) then
				local already = pass and rel.skfRestorePass == pass
				if not already and rel.ClearAllPoints and not ancestorOf(rel, widget) then
					rel:ClearAllPoints()
				end
			end
			local blocked = rel == widget or (rel and dependsOn(rel, widget, {}))
			if point and not blocked then
				if rel then
					pcall(widget.SetPoint, widget, point, rel, relPoint or point, x or 0, y or 0)
				else
					pcall(widget.SetPoint, widget, point, x or 0, y or 0)
				end
			end
		end
	end
	widget.skfRestorePass = self.restorePass
	if cap.w and cap.w > 1 and widget.SetWidth then
		widget:SetWidth(cap.w)
	end
	if cap.h and cap.h > 1 and widget.SetHeight then
		widget:SetHeight(cap.h)
	end
	if type(cap.font) == "string" and widget.SetFontObject then
		widget:SetFontObject(cap.font)
	end
	if cap.text ~= nil and widget.SetText then
		widget:SetText(cap.text)
	end
	if widget.SetShown then
		widget:SetShown(cap.shown)
	end
end

function SK.Style:StockButton(button)
	if not button or not button.SetNormalTexture then
		return
	end
	button:SetNormalTexture("Interface\\Buttons\\UI-Panel-Button-Up")
	button:SetPushedTexture("Interface\\Buttons\\UI-Panel-Button-Down")
	button:SetHighlightTexture("Interface\\Buttons\\UI-Panel-Button-Highlight")
	if button.SetDisabledTexture then
		button:SetDisabledTexture("Interface\\Buttons\\UI-Panel-Button-Disabled")
	end
	local face = fontOf(button)
	if face then
		face:SetTextColor(1, 0.82, 0)
	end
end

local function hookOnce(widget, method, fn)
	if not widget or not hooksecurefunc or widget["skfHook" .. method] then
		return
	end
	widget["skfHook" .. method] = true
	hooksecurefunc(widget, method, fn)
end

function SK.Style:Mirror(widget, parent)
	if not widget or not parent then
		return nil
	end
	if widget.skfMirror then
		local existing = widget.skfMirror
		if existing.SetParent and existing:GetParent() ~= parent then
			existing:SetParent(parent)
		end
		if existing.Show then
			existing:Show()
		end
		return existing
	end
	local kind = widget.GetObjectType and widget:GetObjectType() or ""
	local mirror
	if kind == "FontString" then
		mirror = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		mirror:SetText(widget.GetText and widget:GetText() or "")
		if widget.GetTextColor and mirror.SetTextColor then
			local r, g, b, a = widget:GetTextColor()
			mirror:SetTextColor(r or 1, g or 1, b or 1, a or 1)
		end
		hookOnce(widget, "SetText", function(self, text)
			if self.skfMirror then
				self.skfMirror:SetText(text or "")
			end
		end)
		hookOnce(widget, "SetTextColor", function(self, r, g, b, a)
			if self.skfMirror and self.skfMirror.SetTextColor then
				self.skfMirror:SetTextColor(r or 1, g or 1, b or 1, a or 1)
			end
		end)
	elseif kind == "CheckButton" then
		mirror = CreateFrame("CheckButton", nil, parent)
		mirror:SetSize(widget:GetWidth() or 24, widget:GetHeight() or 24)
		if widget.GetNormalTexture and widget:GetNormalTexture() then
			mirror:SetNormalTexture(widget:GetNormalTexture():GetTexture())
			mirror:SetPushedTexture(widget.GetPushedTexture and widget:GetPushedTexture() and widget:GetPushedTexture():GetTexture())
			mirror:SetCheckedTexture(widget.GetCheckedTexture and widget:GetCheckedTexture() and widget:GetCheckedTexture():GetTexture())
			mirror:SetHighlightTexture(widget.GetHighlightTexture and widget:GetHighlightTexture() and widget:GetHighlightTexture():GetTexture(), "ADD")
		end
		mirror:SetScript("OnClick", function(self)
			widget:Click()
			if widget.GetChecked then
				self:SetChecked(widget:GetChecked())
			end
		end)
		if widget.GetChecked then
			mirror:SetChecked(widget:GetChecked())
		end
		hookOnce(widget, "SetChecked", function(self, value)
			if self.skfMirror and self.skfMirror.SetChecked then
				self.skfMirror:SetChecked(value and true or false)
			end
		end)
	elseif kind == "EditBox" then
		mirror = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
		mirror:SetAutoFocus(false)
		mirror:SetFontObject(GameFontHighlight)
		mirror:SetSize(widget:GetWidth() or 80, widget:GetHeight() or 20)
		mirror:SetTextInsets(4, 4, 2, 2)
		mirror:SetText(widget:GetText() or "")
		mirror:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Buttons\\WHITE8X8",
			tile = false,
			edgeSize = 1,
			insets = { left = 1, right = 1, top = 1, bottom = 1 },
		})
		mirror:SetBackdropColor(0.08, 0.08, 0.09, 1)
		mirror:SetBackdropBorderColor(0.30, 0.30, 0.32, 1)
		mirror:SetScript("OnTextChanged", function(self)
			local text = self:GetText() or ""
			if widget:GetText() ~= text then
				widget:SetText(text)
			end
		end)
		mirror:SetScript("OnEnterPressed", function(self)
			self:ClearFocus()
		end)
		mirror:SetScript("OnEscapePressed", function(self)
			self:ClearFocus()
		end)
		hookOnce(widget, "SetText", function(self, text)
			local twin = self.skfMirror
			if twin and twin:GetText() ~= (text or "") then
				twin:SetText(text or "")
			end
		end)
	elseif kind == "Slider" then
		mirror = CreateFrame("Slider", nil, parent)
		mirror:SetOrientation("HORIZONTAL")
		mirror:SetSize(widget:GetWidth() or 120, widget:GetHeight() or 16)
		local minV, maxV = widget:GetMinMaxValues()
		mirror:SetMinMaxValues(minV or 0, maxV or 1)
		mirror:SetValue(widget:GetValue() or 0)
		local thumb = mirror:CreateTexture(nil, "ARTWORK")
		thumb:SetColorTexture(1, 0.82, 0, 1)
		thumb:SetSize(10, 16)
		mirror:SetThumbTexture(thumb)
		mirror:SetScript("OnValueChanged", function(self, value)
			if widget:GetValue() ~= value then
				widget:SetValue(value)
			end
		end)
		hookOnce(widget, "SetValue", function(self, value)
			if self.skfMirror and self.skfMirror:GetValue() ~= value then
				self.skfMirror:SetValue(value)
			end
		end)
	elseif kind == "Button" then
		mirror = CreateFrame("Button", nil, parent)
		local face = mirror:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		face:SetPoint("LEFT", 4, 0)
		face:SetPoint("RIGHT", -4, 0)
		face:SetJustifyH("CENTER")
		mirror:SetFontString(face)
		mirror:SetSize(widget:GetWidth() or 80, widget:GetHeight() or 22)
		mirror:SetText(widget:GetText() or "")
		mirror:SetScript("OnClick", function()
			widget:Click()
		end)
		self:FlatButton(mirror, widget.skfKind or "quiet")
		hookOnce(widget, "SetText", function(self, text)
			if self.skfMirror then
				self.skfMirror:SetText(text or "")
			end
		end)
		hookOnce(widget, "Enable", function(self)
			if self.skfMirror and self.skfMirror.Enable then
				self.skfMirror:Enable()
			end
		end)
		hookOnce(widget, "Disable", function(self)
			if self.skfMirror and self.skfMirror.Disable then
				self.skfMirror:Disable()
			end
		end)
		if widget.IsEnabled and not widget:IsEnabled() and mirror.Disable then
			mirror:Disable()
		end
	else
		return nil
	end
	widget.skfMirror = mirror
	mirror.skfSource = widget
	hookOnce(widget, "Show", function(self)
		if SK.Style.parkedOn and self.skfParked then
			self:Hide()
		end
	end)
	return mirror
end

function SK.Style:Adopt(widget, parent)
	local mirror = self:Mirror(widget, parent)
	if not mirror then
		return nil
	end
	widget.skfParked = true
	if widget.Hide then
		widget:Hide()
	end
	if mirror.Show then
		mirror:Show()
	end
	return mirror
end

function SK.Style:ReleaseParked(list)
	self.parkedOn = false
	for i = 1, #(list or {}) do
		local widget = list[i]
		if widget then
			widget.skfParked = nil
			if widget.skfMirror and widget.skfMirror.Hide then
				widget.skfMirror:Hide()
			end
			if widget.Show then
				widget:Show()
			end
		end
	end
end

function SK.Style:MirrorHere(widget, kind, list)
	if not widget then
		return nil
	end
	local parent = widget.GetParent and widget:GetParent() or nil
	local count = widget.GetNumPoints and widget:GetNumPoints() or 0
	local points = {}
	for i = 1, count do
		points[i] = { widget:GetPoint(i) }
	end
	local w = widget.GetWidth and widget:GetWidth() or nil
	local h = widget.GetHeight and widget:GetHeight() or nil
	if kind then
		widget.skfKind = kind
	end
	local mirror = self:Adopt(widget, parent)
	if not mirror then
		return nil
	end
	mirror:ClearAllPoints()
	for i = 1, #points do
		local point, rel, relPoint, x, y = points[i][1], points[i][2], points[i][3], points[i][4], points[i][5]
		if point and rel then
			mirror:SetPoint(point, rel, relPoint, x, y)
		elseif point then
			mirror:SetPoint(point, x or 0, y or 0)
		end
	end
	if w and h and w > 1 and h > 1 and mirror.SetSize then
		mirror:SetSize(w, h)
	end
	if kind and mirror.SetText then
		self:FlatButton(mirror, kind)
	end
	if list then
		local seen = false
		for i = 1, #list do
			if list[i] == widget then
				seen = true
			end
		end
		if not seen then
			list[#list + 1] = widget
		end
	end
	return mirror
end

function SK.Style:SetModern(on)
	local settings = SK.Settings and SK.Settings:Get()
	if settings then
		settings.modernUI = on and true or false
	end
	if SK.UI and SK.UI.ApplyChrome then
		SK.UI:ApplyChrome()
	end
end

function SK.Style:ClassColor(class)
	local file = SK.CLASS_FILE and SK.CLASS_FILE[class]
	local colors = RAID_CLASS_COLORS
	local color = file and colors and colors[file]
	if not color then
		return 1, 1, 1
	end
	return color.r, color.g, color.b
end

function SK.Style:ColorName(name, class)
	local r, g, b = self:ClassColor(class)
	return string.format("|cff%02x%02x%02x%s|r", (r or 1) * 255, (g or 1) * 255, (b or 1) * 255, name or "")
end
