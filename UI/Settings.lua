local frame = SK.UI:CreateWindow("settings", "Settings")
local function modernOn()
	return SK.Style and SK.Style:On() and true or false
end
frame:SetSize(modernOn() and 860 or 1100, modernOn() and 640 or 780)
local body = frame.body

local function choiceMark(button)
	local bar = button:CreateTexture(nil, "OVERLAY")
	bar:SetHeight(2)
	bar:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 4, -1)
	bar:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", -4, -1)
	bar:SetColorTexture(1, 0.82, 0, 1)
	bar:Hide()
	button.mark = bar
end

local function shadeFill(button, selected)
	local shade = selected and 0.8 or 1
	local function paint(tex)
		if tex and tex ~= button.mark and tex.SetVertexColor then
			tex:SetVertexColor(shade, shade, shade)
		end
	end
	local pushed = button.GetPushedTexture and button:GetPushedTexture()
	local normal = button.GetNormalTexture and button:GetNormalTexture()
	if pushed or normal then
		paint(pushed)
		paint(normal)
		return
	end
	local highlight = button.GetHighlightTexture and button:GetHighlightTexture()
	local regions = { button:GetRegions() }
	for i = 1, #regions do
		local region = regions[i]
		if region and region ~= highlight and region.GetObjectType and region:GetObjectType() == "Texture" then
			paint(region)
		end
	end
end

local function paintChoice(button, selected, officer)
	button:SetEnabled(officer)
	if button.skfMirror then
		button.skfMirror:SetEnabled(officer)
	end
	button.mark:SetShown(selected)
	if modernOn() and SK.Style and button.skfMirror then
		button.skfMirror:SetButtonState("NORMAL", false)
		SK.Style:FlatButton(button.skfMirror, (selected and officer) and "primary" or "quiet")
		return
	end
	if modernOn() then
		return
	end
	button:SetNormalFontObject(GameFontNormal)
	shadeFill(button, selected and officer)
	if selected and officer then
		button:SetHighlightFontObject(GameFontNormal)
		button:SetButtonState("PUSHED", true)
	else
		button:SetHighlightFontObject(GameFontHighlight)
		button:SetButtonState("NORMAL", false)
	end
end

local timerLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
timerLabel:SetPoint("TOPLEFT", 4, -308)
timerLabel:SetText("Roll timer seconds")

local timerBox = CreateFrame("EditBox", nil, body, "InputBoxTemplate")
timerBox:SetSize(60, 20)
timerBox:SetPoint("TOPLEFT", 160, -306)
timerBox:SetAutoFocus(false)
timerBox:SetNumeric(true)
timerBox:SetMaxLetters(3)

local countLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
countLabel:SetPoint("TOPLEFT", 4, -334)
countLabel:SetText("Countdown seconds")

local countBox = CreateFrame("EditBox", nil, body, "InputBoxTemplate")
countBox:SetSize(60, 20)
countBox:SetPoint("TOPLEFT", 160, -332)
countBox:SetAutoFocus(false)
countBox:SetNumeric(true)
countBox:SetMaxLetters(2)

local note = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("TOPLEFT", 4, -360)
note:SetWidth(460)
note:SetJustifyH("LEFT")
note:SetJustifyV("TOP")
note:SetWordWrap(true)
note:SetHeight(32)
note:SetText("Start reads the timer. Award reads list behavior. Changing the timer leaves an item that is already live on the timer it started with. Disenchant sends the item to the assigned disenchanter.")

local deLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
deLabel:SetPoint("TOPLEFT", 4, -400)
deLabel:SetText("Disenchanter")

local deBtn = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
deBtn:SetSize(180, 22)
deBtn:SetPoint("TOPLEFT", 160, -396)
deBtn:SetText("None")

local autoCheck = CreateFrame("CheckButton", nil, body)
autoCheck:SetSize(24, 24)
autoCheck:SetPoint("TOPLEFT", 0, -428)
autoCheck:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
autoCheck:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
autoCheck:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
autoCheck:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")

local autoLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
autoLabel:SetPoint("LEFT", autoCheck, "RIGHT", 2, 0)
autoLabel:SetText("Auto add items when master looter")

local bossCheck = CreateFrame("CheckButton", nil, body)
bossCheck:SetSize(24, 24)
bossCheck:SetPoint("TOPLEFT", 0, -458)
bossCheck:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
bossCheck:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
bossCheck:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
bossCheck:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")

local bossLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
bossLabel:SetPoint("LEFT", bossCheck, "RIGHT", 2, 0)
bossLabel:SetText("Announce Boss Loot in Raid Chat")

local opacityLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
opacityLabel:SetPoint("TOPLEFT", 4, -524)
opacityLabel:SetText("Background opacity")

local opacityValue = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
opacityValue:SetPoint("TOPLEFT", 400, -524)
opacityValue:SetText("95%")

local opacitySlider = CreateFrame("Slider", nil, body)
opacitySlider:SetPoint("TOPLEFT", 160, -520)
opacitySlider:SetSize(220, 16)
opacitySlider:SetOrientation("HORIZONTAL")
opacitySlider:SetMinMaxValues(0, 100)
opacitySlider:SetValueStep(5)
opacitySlider:SetValue(95)
if opacitySlider.SetObeyStepOnDrag then
	opacitySlider:SetObeyStepOnDrag(true)
end
opacitySlider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
local opacityTrack = opacitySlider:CreateTexture(nil, "BACKGROUND")
opacityTrack:SetColorTexture(0.25, 0.2, 0.1, 0.9)
opacityTrack:SetHeight(4)
opacityTrack:SetPoint("LEFT", 2, 0)
opacityTrack:SetPoint("RIGHT", -2, 0)

local STATUS_ROWS = {
	{ label = "Bench", status = "Bench" },
	{ label = "Absent", status = "Absent" },
	{ label = "No-call/no-show", status = "No-call/no-show" },
}

local statusHead = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
statusHead:SetPoint("TOPLEFT", 4, -160)
statusHead:SetText("Bench, Absent, and No-call")

local statusWidgets = {}
for i = 1, #STATUS_ROWS do
	local info = STATUS_ROWS[i]
	local y = -182 - (i - 1) * 26
	local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("TOPLEFT", 4, y)
	label:SetWidth(140)
	label:SetJustifyH("LEFT")
	label:SetText(info.label)
	local function modeButton(text, width, x)
		local button = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
		button:SetSize(width, 22)
		button:SetPoint("TOPLEFT", x, y + 2)
		button:SetText(text)
		return button
	end
	local holdBtn = modeButton("Hold", 64, 148)
	local raiseBtn = modeButton("Raise", 64, 216)
	local demoteBtn = modeButton("Demote", 72, 284)
	choiceMark(holdBtn)
	choiceMark(raiseBtn)
	choiceMark(demoteBtn)
	local stepsBox = CreateFrame("EditBox", nil, body, "InputBoxTemplate")
	stepsBox:SetSize(36, 20)
	stepsBox:SetPoint("TOPLEFT", 364, y + 2)
	stepsBox:SetAutoFocus(false)
	stepsBox:SetNumeric(true)
	stepsBox:SetMaxLetters(2)
	local stepsLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	stepsLabel:SetPoint("LEFT", stepsBox, "RIGHT", 6, 0)
	stepsLabel:SetText("positions")
	local function pick(mode)
		local _, steps = SK.Settings:StatusRule(info.status)
		SK.Settings:SetStatusRule(info.status, mode, stepsBox:GetText() ~= "" and stepsBox:GetText() or steps)
	end
	holdBtn:SetScript("OnClick", function()
		pick("hold")
	end)
	raiseBtn:SetScript("OnClick", function()
		pick("raise")
	end)
	demoteBtn:SetScript("OnClick", function()
		pick("demote")
	end)
	stepsBox:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	stepsBox:SetScript("OnEditFocusLost", function(self)
		local mode = SK.Settings:StatusRule(info.status)
		SK.Settings:SetStatusRule(info.status, mode, self:GetText())
	end)
	statusWidgets[info.status] = {
		hold = holdBtn,
		raise = raiseBtn,
		demote = demoteBtn,
		box = stepsBox,
		steps = stepsLabel,
	}
end

local statusNote = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
statusNote:SetPoint("TOPLEFT", 4, -260)
statusNote:SetWidth(460)
statusNote:SetJustifyH("LEFT")
statusNote:SetJustifyV("TOP")
statusNote:SetWordWrap(true)
statusNote:SetHeight(40)
statusNote:SetText("Hold and Raise apply when the status is set. Demote sets Hold, and moves them down that many positions on each list when you lock. Last place stays last.")

local BEHAVIOR_ROWS = {
	{ label = "Bid", choice = "Bid" },
	{ label = "MS", choice = "MS" },
	{ label = "OS", choice = "OS" },
}

local behaviorHead = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
behaviorHead:SetPoint("TOPLEFT", 4, -4)
behaviorHead:SetText("List Behavior")

local behaviorWidgets = {}
for i = 1, #BEHAVIOR_ROWS do
	local info = BEHAVIOR_ROWS[i]
	local y = -26 - (i - 1) * 26
	local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("TOPLEFT", 4, y)
	label:SetWidth(36)
	label:SetJustifyH("LEFT")
	label:SetText(info.label)
	local function modeButton(text, width, x)
		local button = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
		button:SetSize(width, 22)
		button:SetPoint("TOPLEFT", x, y + 2)
		button:SetText(text)
		return button
	end
	local lastPlaceBtn = modeButton("Last Place", 92, 40)
	local downBtn = modeButton("-1", 36, 136)
	local belowBidBtn = modeButton("Below lowest bidder", 148, 176)
	local noneBtn = modeButton("No Change", 96, 328)
	choiceMark(lastPlaceBtn)
	choiceMark(downBtn)
	choiceMark(belowBidBtn)
	choiceMark(noneBtn)
	lastPlaceBtn:SetScript("OnClick", function()
		SK.Settings:SetListBehavior(info.choice, "last")
	end)
	downBtn:SetScript("OnClick", function()
		SK.Settings:SetListBehavior(info.choice, "down")
	end)
	belowBidBtn:SetScript("OnClick", function()
		SK.Settings:SetListBehavior(info.choice, "below")
	end)
	noneBtn:SetScript("OnClick", function()
		SK.Settings:SetListBehavior(info.choice, "none")
	end)
	behaviorWidgets[info.choice] = {
		last = lastPlaceBtn,
		down = downBtn,
		below = belowBidBtn,
		none = noneBtn,
	}
end

local behaviorNote = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
behaviorNote:SetPoint("TOPLEFT", 4, -104)
behaviorNote:SetWidth(460)
behaviorNote:SetJustifyH("LEFT")
behaviorNote:SetJustifyV("TOP")
behaviorNote:SetWordWrap(true)
behaviorNote:SetHeight(48)
behaviorNote:SetText("When that roll wins, move them on the list. Last Place goes to the bottom. -1 swaps with the next person. Below lowest bidder sits under the lowest other bidder. No Change leaves their position alone. A holder stays put.")

local awayLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
awayLabel:SetPoint("TOPLEFT", 4, -492)
awayLabel:SetText("End raid when out of group and out of instance for")

local awayBox = CreateFrame("EditBox", nil, body, "InputBoxTemplate")
awayBox:SetSize(36, 20)
awayBox:SetPoint("LEFT", awayLabel, "RIGHT", 8, 0)
awayBox:SetAutoFocus(false)
awayBox:SetNumeric(true)
awayBox:SetMaxLetters(3)

local awayMinutesLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
awayMinutesLabel:SetPoint("LEFT", awayBox, "RIGHT", 6, 0)
awayMinutesLabel:SetText("minutes")

local mapCheck = CreateFrame("CheckButton", nil, body)
mapCheck:SetSize(24, 24)
mapCheck:SetPoint("TOPLEFT", 0, -554)
mapCheck:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
mapCheck:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
mapCheck:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
mapCheck:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")

local mapLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
mapLabel:SetPoint("LEFT", mapCheck, "RIGHT", 2, 0)
mapLabel:SetText("Show minimap button")

local modernCheck = CreateFrame("CheckButton", nil, body)
modernCheck:SetSize(24, 24)
modernCheck:SetPoint("LEFT", mapLabel, "RIGHT", 18, 0)
modernCheck:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
modernCheck:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
modernCheck:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
modernCheck:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")

local modernLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
modernLabel:SetPoint("LEFT", modernCheck, "RIGHT", 2, 0)
modernLabel:SetText("Modern UI")

local resetBtn = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
resetBtn:SetSize(200, 22)
resetBtn:SetPoint("TOPLEFT", 4, -584)
resetBtn:SetText("Reset all settings")

local clearListBtn = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
clearListBtn:SetSize(140, 22)
clearListBtn:SetPoint("TOPLEFT", 4, -612)
clearListBtn:SetText("Clear list")

local clearHistBtn = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
clearHistBtn:SetSize(140, 22)
clearHistBtn:SetPoint("LEFT", clearListBtn, "RIGHT", 8, 0)
clearHistBtn:SetText("Clear history")

local foot = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
foot:SetPoint("TOPLEFT", 4, -640)
foot:SetWidth(460)
foot:SetJustifyH("LEFT")
foot:SetJustifyV("TOP")
foot:SetWordWrap(true)
foot:SetHeight(48)
foot:SetText("List behavior, the timer, end raid, the disenchanter, auto add, boss loot announce, status defaults, and clear list stay with the officer. Opacity, the minimap button, window positions, and clear history stay on this character. Reset leaves the list and history.")

local menu

local function hideMenu()
	if menu then
		menu:Hide()
	end
end

local function ensureMenu()
	if menu then
		return menu
	end
	menu = CreateFrame("Frame", "SKFSettingsMenu", UIParent, "BackdropTemplate")
	menu:SetFrameStrata("TOOLTIP")
	menu:SetClampedToScreen(true)
	if modernOn() then
		SK.Style:Panel(menu, true)
	else
		menu:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
			edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
			tile = true,
			tileSize = 32,
			edgeSize = 24,
			insets = { left = 6, right = 6, top = 6, bottom = 6 },
		})
	end
	menu.buttons = {}
	menu:SetScript("OnUpdate", function(self)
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
	menu:Hide()
	return menu
end

local function openMenu(anchor, labels, onPick)
	local popup = ensureMenu()
	if popup:IsShown() and popup.anchor == anchor then
		popup:Hide()
		return
	end
	local width = math.max(anchor:GetWidth() or 160, 160)
	for i = 1, #labels do
		local button = popup.buttons[i]
		if not button then
			button = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
			popup.buttons[i] = button
		end
		local rowH = modernOn() and 28 or 20
		local step = modernOn() and 28 or 22
		button:SetSize(width, rowH)
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", 8, -8 - (i - 1) * step)
		if modernOn() then
			SK.Style:FlatButton(button, "quiet")
		end
		local label = labels[i]
		button:SetText(label)
		button:SetScript("OnClick", function()
			popup:Hide()
			onPick(label, i)
		end)
		button:Show()
	end
	for i = #labels + 1, #popup.buttons do
		popup.buttons[i]:Hide()
	end
	local step = modernOn() and 28 or 22
	local full = 16 + #labels * step
	local height = full
	if height > 280 then
		height = 280
	end
	popup:SetSize(width + 16, height)
	popup.count = #labels
	popup.menuWidth = width
	popup.scroll = 0
	popup.maxScroll = math.max(0, full - height)
	if popup.SetClipsChildren then
		popup:SetClipsChildren(true)
	end
	popup.anchor = anchor
	popup.down = true
	popup:ClearAllPoints()
	popup:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
	popup:EnableMouseWheel(true)
	popup:SetScript("OnMouseWheel", function(self, delta)
		local nextScroll = self.scroll - delta * 22
		if nextScroll < 0 then
			nextScroll = 0
		elseif nextScroll > self.maxScroll then
			nextScroll = self.maxScroll
		end
		self.scroll = nextScroll
		for i = 1, self.count do
			local button = self.buttons[i]
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 22 + nextScroll)
		end
	end)
	popup:Show()
	popup:Raise()
end

local function raidNames()
	local names = {}
	local seen = {}
	local members = SK.Roster and SK.Roster:Members() or {}
	for _, info in pairs(members) do
		if info.name and info.name ~= "" and not seen[string.lower(info.name)] then
			seen[string.lower(info.name)] = true
			table.insert(names, info.name)
		end
	end
	table.sort(names)
	return names
end

local refresh

local teamHead = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
teamHead:SetPoint("TOPLEFT", 500, -8)
teamHead:SetText("Raid teams")

local teamScroll = CreateFrame("ScrollFrame", nil, body)
teamScroll:SetPoint("TOPLEFT", 496, -30)
teamScroll:SetSize(180, 128)
local teamContent = CreateFrame("Frame", nil, teamScroll)
teamContent:SetSize(168, 28)
teamScroll:SetScrollChild(teamContent)
if teamScroll.SetClipsChildren then
	teamScroll:SetClipsChildren(true)
end

local lockRaidBtn = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
lockRaidBtn:SetSize(160, 22)
lockRaidBtn:SetPoint("TOPLEFT", 500, -164)
lockRaidBtn:SetText("Lock raid")

local newTeamBtn = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
newTeamBtn:SetSize(160, 22)
newTeamBtn:SetPoint("TOPLEFT", 500, -196)
newTeamBtn:SetText("New team")

local listHead = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
listHead:SetPoint("TOPLEFT", 688, -8)
listHead:SetPoint("RIGHT", -8, 0)
listHead:SetJustifyH("LEFT")
listHead:SetText("Lists")

local listScroll = CreateFrame("ScrollFrame", nil, body)
listScroll:SetPoint("TOPLEFT", 688, -30)
listScroll:SetPoint("TOPRIGHT", -8, -30)
listScroll:SetHeight(160)
local listContent = CreateFrame("Frame", nil, listScroll)
listContent:SetSize(300, 40)
listScroll:SetScrollChild(listContent)
if listScroll.SetClipsChildren then
	listScroll:SetClipsChildren(true)
end

local newListBtn = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
newListBtn:SetSize(120, 22)
newListBtn:SetPoint("TOPLEFT", 688, -196)
newListBtn:SetText("New list")

local rulePane = CreateFrame("Frame", nil, body, "BackdropTemplate")
rulePane:SetPoint("TOPLEFT", 688, -226)
rulePane:SetPoint("TOPRIGHT", -8, -226)
rulePane:SetHeight(400)
rulePane:SetBackdrop({
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 12,
})
rulePane:SetBackdropBorderColor(0.75, 0.62, 0.28, 0.9)
local ruleBg = rulePane:CreateTexture(nil, "BACKGROUND")
ruleBg:SetPoint("TOPLEFT", 4, -4)
ruleBg:SetPoint("BOTTOMRIGHT", -4, 4)
ruleBg:SetColorTexture(0.06, 0.05, 0.04, 0.92)

local ruleTitle = rulePane:CreateFontString(nil, "OVERLAY", "GameFontNormal")
ruleTitle:SetPoint("TOPLEFT", 10, -10)
ruleTitle:SetText("Main")

local ruleEmpty = rulePane:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ruleEmpty:SetPoint("TOPLEFT", 10, -32)
ruleEmpty:SetPoint("RIGHT", -10, 0)
ruleEmpty:SetJustifyH("LEFT")
ruleEmpty:SetWordWrap(true)
ruleEmpty:SetText("No rules. This list gets items no other list claims.")

local slotBtn = CreateFrame("Button", nil, rulePane, "UIPanelButtonTemplate")
slotBtn:SetSize(140, 22)
slotBtn:SetPoint("BOTTOMLEFT", 8, 36)
slotBtn:SetText("Add a slot")

local itemEdit = CreateFrame("EditBox", nil, rulePane, "InputBoxTemplate")
itemEdit:SetSize(150, 20)
itemEdit:SetPoint("BOTTOMLEFT", 12, 10)
itemEdit:SetAutoFocus(false)
itemEdit:SetMaxLetters(80)

local itemAdd = CreateFrame("Button", nil, rulePane, "UIPanelButtonTemplate")
itemAdd:SetSize(90, 22)
itemAdd:SetPoint("BOTTOMRIGHT", -8, 8)
itemAdd:SetText("Add item")

local teamRows = {}
local listRows = {}
local chipRows = {}

local function wheel(scroll, content, step)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
		local nextValue = math.min(maxScroll, math.max(0, self:GetVerticalScroll() - delta * step))
		self:SetVerticalScroll(nextValue)
	end)
end
wheel(teamScroll, teamContent, 28)
wheel(listScroll, listContent, 40)

local function paintRow(row, selected, title, sub)
	row.name:SetText(title or "")
	if row.sub then
		row.sub:SetText(sub or "")
	end
	if selected then
		row.bar:Show()
		row.name:SetTextColor(1, 1, 1)
		if row.bg.SetColorTexture then
			row.bg:SetColorTexture(0.22, 0.16, 0.06, 0.95)
		end
	else
		row.bar:Hide()
		row.name:SetTextColor(1, 1, 1)
		if row.bg.SetColorTexture then
			row.bg:SetColorTexture(0.1, 0.09, 0.08, 0.9)
		end
	end
end

local function makeRow(parent, height, withSub)
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(height)
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetAllPoints()
	row.bar = row:CreateTexture(nil, "ARTWORK")
	row.bar:SetWidth(3)
	row.bar:SetPoint("TOPLEFT", 1, -2)
	row.bar:SetPoint("BOTTOMLEFT", 1, 2)
	row.bar:SetColorTexture(1, 0.82, 0, 1)
	row.bar:Hide()
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.name:SetJustifyH("LEFT")
	if withSub then
		row.name:SetPoint("TOPLEFT", 12, -4)
		row.name:SetPoint("RIGHT", -6, 0)
		row.sub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		row.sub:SetPoint("TOPLEFT", 12, -20)
		row.sub:SetPoint("RIGHT", -6, 0)
		row.sub:SetJustifyH("LEFT")
	else
		row.name:SetPoint("LEFT", 12, 0)
		row.name:SetPoint("RIGHT", -6, 0)
	end
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	return row
end

local DIALOG = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

local ctx = CreateFrame("Frame", "SKFTeamMenu", UIParent, "BackdropTemplate")
ctx:SetFrameStrata("TOOLTIP")
ctx:SetClampedToScreen(true)
ctx:EnableMouse(true)
ctx:Hide()
ctx:SetBackdrop({
	bgFile = "Interface\\Buttons\\WHITE8X8",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 8,
	edgeSize = 12,
	insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
ctx:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
ctx:SetBackdropBorderColor(0.75, 0.62, 0.28, 1)

local function menuItem(parent, label, destructive)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(140, 20)
	button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	button.text:SetPoint("LEFT", 8, 0)
	button.text:SetPoint("RIGHT", -8, 0)
	button.text:SetJustifyH("LEFT")
	button.text:SetText(label)
	button.baseR, button.baseG, button.baseB = 1, 1, 1
	if destructive then
		button.baseR, button.baseG, button.baseB = 1, 0.45, 0.4
	end
	button.text:SetTextColor(button.baseR, button.baseG, button.baseB)
	button.hi = button:CreateTexture(nil, "BACKGROUND")
	button.hi:SetAllPoints()
	if button.hi.SetColorTexture then
		button.hi:SetColorTexture(1, 0.82, 0, 0.16)
	end
	button.hi:Hide()
	button:SetScript("OnEnter", function(self)
		self.hi:Show()
		self.text:SetTextColor(1, 0.82, 0)
	end)
	button:SetScript("OnLeave", function(self)
		self.hi:Hide()
		self.text:SetTextColor(self.baseR, self.baseG, self.baseB)
	end)
	return button
end

ctx.renameBtn = menuItem(ctx, "Rename", false)
ctx.removeBtn = menuItem(ctx, "Remove", true)
ctx:SetScript("OnUpdate", function(self)
	if not self:IsShown() then
		return
	end
	local down = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
	if down then
		if not self.arming and not self:IsMouseOver() then
			self:Hide()
		end
	else
		self.arming = false
	end
end)

local function hideContext()
	ctx:Hide()
end

local function showContext(hasRename, onRename, onRemove)
	ctx.renameBtn:SetShown(hasRename)
	ctx.removeBtn:SetShown(onRemove ~= nil)
	ctx.renameBtn:ClearAllPoints()
	ctx.removeBtn:ClearAllPoints()
	if hasRename then
		ctx.renameBtn:SetPoint("TOPLEFT", 4, -4)
		ctx.removeBtn:SetPoint("TOPLEFT", ctx.renameBtn, "BOTTOMLEFT", 0, -2)
		ctx:SetSize(148, onRemove and 50 or 28)
	else
		ctx.removeBtn:SetPoint("TOPLEFT", 4, -4)
		ctx:SetSize(148, 28)
	end
	ctx.renameBtn:SetScript("OnClick", function()
		hideContext()
		if onRename then
			onRename()
		end
	end)
	ctx.removeBtn:SetScript("OnClick", function()
		hideContext()
		if onRemove then
			onRemove()
		end
	end)
	local x, y = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	ctx:ClearAllPoints()
	ctx:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
	ctx.arming = true
	ctx:Show()
	ctx:Raise()
end

local ask = CreateFrame("Frame", "SKFAskName", UIParent, "BackdropTemplate")
ask:SetSize(320, 128)
ask:SetFrameStrata("TOOLTIP")
ask:SetClampedToScreen(true)
ask:SetBackdrop(DIALOG)
ask:Hide()
ask:SetPoint("CENTER")
ask.title = ask:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
ask.title:SetPoint("TOP", 0, -16)
ask.title:SetText("Name")
ask.edit = CreateFrame("EditBox", nil, ask, "InputBoxTemplate")
ask.edit:SetSize(200, 20)
ask.edit:SetPoint("TOP", 0, -48)
ask.edit:SetAutoFocus(false)
ask.edit:SetMaxLetters(32)
ask.cancel = CreateFrame("Button", nil, ask, "UIPanelButtonTemplate")
ask.cancel:SetSize(90, 22)
ask.cancel:SetPoint("BOTTOMLEFT", 40, 16)
ask.cancel:SetText("Cancel")
ask.accept = CreateFrame("Button", nil, ask, "UIPanelButtonTemplate")
ask.accept:SetSize(90, 22)
ask.accept:SetPoint("BOTTOMRIGHT", -40, 16)
ask.accept:SetText("Save")

local function hideAsk()
	ask:Hide()
	ask.edit:ClearFocus()
end

local function showAsk(title, acceptLabel, initial, onAccept)
	ask.title:SetText(title)
	ask.accept:SetText(acceptLabel)
	ask.edit:SetText(initial or "")
	ask.onAccept = onAccept
	ask:Show()
	ask:Raise()
	ask.edit:SetFocus()
	ask.edit:HighlightText()
end

ask.cancel:SetScript("OnClick", hideAsk)
ask.accept:SetScript("OnClick", function()
	local fn = ask.onAccept
	local text = ask.edit:GetText()
	hideAsk()
	if fn then
		local err = fn(text)
		if err then
			SK.Print(err)
		end
	end
end)
ask.edit:SetScript("OnEnterPressed", function(self)
	ask.accept:Click()
end)
ask.edit:SetScript("OnEscapePressed", function(self)
	hideAsk()
end)

local newList = CreateFrame("Frame", "SKFNewList", UIParent, "BackdropTemplate")
newList:SetSize(340, 168)
newList:SetFrameStrata("TOOLTIP")
newList:SetClampedToScreen(true)
newList:SetBackdrop(DIALOG)
newList:Hide()
newList:SetPoint("CENTER")
local newListTitle = newList:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
newListTitle:SetPoint("TOP", 0, -16)
newListTitle:SetText("New list")
local newListEdit = CreateFrame("EditBox", nil, newList, "InputBoxTemplate")
newListEdit:SetSize(180, 20)
newListEdit:SetPoint("TOP", 20, -50)
newListEdit:SetAutoFocus(false)
newListEdit:SetMaxLetters(32)
local newListName = newList:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
newListName:SetPoint("RIGHT", newListEdit, "LEFT", -8, 0)
newListName:SetText("Name")
local listCopy = nil
local listCopyBtn = CreateFrame("Button", nil, newList, "UIPanelButtonTemplate")
listCopyBtn:SetSize(180, 22)
listCopyBtn:SetPoint("TOP", 20, -82)
listCopyBtn:SetText("Blank positions")
local listCopyLabel = newList:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
listCopyLabel:SetPoint("RIGHT", listCopyBtn, "LEFT", -8, 0)
listCopyLabel:SetText("People")
local newListCancel = CreateFrame("Button", nil, newList, "UIPanelButtonTemplate")
newListCancel:SetSize(90, 22)
newListCancel:SetPoint("BOTTOMLEFT", 48, 16)
newListCancel:SetText("Cancel")
local newListCreate = CreateFrame("Button", nil, newList, "UIPanelButtonTemplate")
newListCreate:SetSize(90, 22)
newListCreate:SetPoint("BOTTOMRIGHT", -48, 16)
newListCreate:SetText("Create")

local function hideNewList()
	newList:Hide()
	newListEdit:ClearFocus()
end

local function openNewList()
	listCopy = nil
	listCopyBtn:SetText("Blank positions")
	newListEdit:SetText("")
	newList:Show()
	newList:Raise()
	newListEdit:SetFocus()
end

listCopyBtn:SetScript("OnClick", function(self)
	local rows = {
		{
			label = "Blank positions",
			fn = function()
				listCopy = nil
				listCopyBtn:SetText("Blank positions")
			end,
		},
	}
	local lists = SK.Teams:Lists()
	for i = 1, #lists do
		local entry = lists[i]
		table.insert(rows, {
			label = "Copy from " .. entry.name,
			fn = function()
				listCopy = entry.id
				listCopyBtn:SetText(entry.name)
			end,
		})
	end
	SK.UI:Pick(self, rows)
end)
newListCancel:SetScript("OnClick", hideNewList)
newListCreate:SetScript("OnClick", function()
	local err = SK.Teams:AddList(newListEdit:GetText(), listCopy)
	if err then
		SK.Print(err)
		return
	end
	hideNewList()
end)
newListEdit:SetScript("OnEnterPressed", function()
	newListCreate:Click()
end)
newListEdit:SetScript("OnEscapePressed", hideNewList)

local function commitRule(err)
	if err then
		SK.Print(err)
		return
	end
	err = SK.Teams:Save()
	if err then
		SK.Print(err)
	end
end

local function teamRow(index)
	local row = teamRows[index]
	if row then
		return row
	end
	row = makeRow(teamContent, 28, false)
	row:SetWidth(160)
	row:SetPoint("TOPLEFT", 0, -((index - 1) * 28))
	teamRows[index] = row
	return row
end

local function listRow(index)
	local row = listRows[index]
	if row then
		return row
	end
	row = makeRow(listContent, 40, true)
	row:SetWidth(300)
	row:SetPoint("TOPLEFT", 0, -((index - 1) * 40))
	listRows[index] = row
	return row
end

local function chipRow(index)
	local chip = chipRows[index]
	if chip then
		return chip
	end
	chip = CreateFrame("Button", nil, rulePane, "UIPanelButtonTemplate")
	chip:SetSize(148, 20)
	chip:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	chipRows[index] = chip
	return chip
end

local function openRowMenu(canRemove, onRename, onRemove)
	if not SK.Session:IsOfficer() then
		return
	end
	showContext(true, onRename, canRemove and onRemove or nil)
end

newTeamBtn:SetScript("OnClick", function()
	showAsk("New team", "Create", "", function(text)
		return SK.Teams:AddTeam(text)
	end)
end)
lockRaidBtn:SetScript("OnClick", function()
	if not SK.Session:IsOfficer() then
		return
	end
	local err
	if SK.Session:IsLocked() then
		err = SK.Session:UnlockRaid()
	else
		err = SK.Session:LockRaid()
	end
	if err then
		SK.Print(err)
	end
end)
newListBtn:SetScript("OnClick", openNewList)
slotBtn:SetScript("OnClick", function(self)
	local labels = SK.Item.SLOTS or {}
	openMenu(self, labels, function(label)
		commitRule(SK.Teams:DraftAddSlot(label))
	end)
end)
itemAdd:SetScript("OnClick", function()
	commitRule(SK.Teams:DraftAddItem(itemEdit:GetText()))
	if itemEdit:GetText() ~= "" then
		local rows = SK.Teams:RuleRows()
		local id = tonumber(itemEdit:GetText()) or tonumber(string.match(itemEdit:GetText(), "item:(%d+)"))
		if id then
			for i = 1, #rows do
				if rows[i].kind == "items" and rows[i].key == tostring(id) then
					itemEdit:SetText("")
					break
				end
			end
		end
	end
end)
itemEdit:SetScript("OnEnterPressed", function(self)
	itemAdd:Click()
	self:ClearFocus()
end)

local holdOpacity = false

opacitySlider:SetScript("OnValueChanged", function(self, value)
	local percent = math.floor((tonumber(value) or 100) + 0.5)
	opacityValue:SetText(tostring(percent) .. "%")
	if holdOpacity then
		return
	end
	SK.Settings:SetOpacity(percent / 100)
	SK.UI:ApplyOpacity()
end)

local numberBusy

function refresh()
	local settings = SK.Settings:Get()
	holdOpacity = true
	opacitySlider:SetValue((tonumber(settings.opacity) or 0.95) * 100)
	holdOpacity = false
	opacityValue:SetText(tostring(math.floor(((tonumber(settings.opacity) or 0.95) * 100) + 0.5)) .. "%")
	local officer = SK.Session:IsOfficer()
	if not awayBox:HasFocus() then
		awayBox:SetText(tostring(settings.awayMinutes or 10))
	end
	awayBox:SetEnabled(officer)
	local timer = settings.timer
	if timer == nil then
		timer = 15
	end
	local countdown = settings.countdown
	if countdown == nil then
		countdown = 5
	end
	if not numberBusy(timerBox) then
		timerBox:SetText(tostring(timer))
	end
	if not numberBusy(countBox) then
		countBox:SetText(tostring(countdown))
	end
	timerBox:SetEnabled(officer)
	countBox:SetEnabled(officer)
	local enchanter = settings.disenchanter
	if not enchanter or enchanter == "" then
		deBtn:SetText("None")
	else
		deBtn:SetText(enchanter)
	end
	deBtn:SetEnabled(officer)
	mapCheck:SetChecked(settings.minimapShown ~= false)
	modernCheck:SetChecked(settings.modernUI ~= false)
	autoCheck:SetChecked(settings.autoAdd and true or false)
	autoCheck:SetEnabled(officer)
	bossCheck:SetChecked(settings.announceBoss and true or false)
	bossCheck:SetEnabled(officer)
	for n = 1, #STATUS_ROWS do
		local info = STATUS_ROWS[n]
		local widget = statusWidgets[info.status]
		local mode, steps = SK.Settings:StatusRule(info.status)
		paintChoice(widget.hold, mode == "hold", officer)
		paintChoice(widget.raise, mode == "raise", officer)
		paintChoice(widget.demote, mode == "demote", officer)
		local showSteps = mode == "demote"
		widget.box:SetShown(showSteps)
		widget.steps:SetShown(showSteps)
		widget.box:SetEnabled(officer and showSteps)
		if not widget.box:HasFocus() then
			widget.box:SetText(tostring(steps))
		end
	end
	for n = 1, #BEHAVIOR_ROWS do
		local info = BEHAVIOR_ROWS[n]
		local widget = behaviorWidgets[info.choice]
		local mode = SK.Settings:ListBehavior(info.choice)
		paintChoice(widget.last, mode == "last", officer)
		paintChoice(widget.down, mode == "down", officer)
		paintChoice(widget.below, mode == "below", officer)
		paintChoice(widget.none, mode == "none", officer)
	end
	resetBtn:SetEnabled(true)
	local viewLocked = SK.Session:TeamIsLocked()
	clearListBtn:SetEnabled(officer and not viewLocked)
	clearHistBtn:SetEnabled(true)
	local live = SK.Session:Live()
	local rulesOpen = officer and not viewLocked
	hideContext()
	newTeamBtn:SetEnabled(officer and not live)
	newListBtn:SetEnabled(rulesOpen and not live)
	slotBtn:SetEnabled(rulesOpen)
	itemEdit:SetEnabled(rulesOpen)
	itemAdd:SetEnabled(rulesOpen)
	if SK.Session:IsLocked() then
		lockRaidBtn:SetText("Unlock raid")
	else
		lockRaidBtn:SetText("Lock raid")
	end
	lockRaidBtn:SetEnabled(officer)
	if viewLocked then
		listHead:SetTextColor(0.45, 0.45, 0.45)
		ruleTitle:SetTextColor(0.45, 0.45, 0.45)
		if modernOn() then
			rulePane:SetBackdropBorderColor(0.30, 0.30, 0.32, 0.7)
		else
			rulePane:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.7)
			ruleBg:SetColorTexture(0.06, 0.05, 0.04, 0.45)
		end
	else
		listHead:SetTextColor(modernOn() and 0.93 or 1, modernOn() and 0.93 or 0.82, modernOn() and 0.95 or 0)
		ruleTitle:SetTextColor(modernOn() and 0.93 or 1, modernOn() and 0.93 or 0.82, modernOn() and 0.95 or 0)
		if modernOn() then
			rulePane:SetBackdropBorderColor(0.30, 0.30, 0.32, 1)
		else
			rulePane:SetBackdropBorderColor(0.75, 0.62, 0.28, 0.9)
			ruleBg:SetColorTexture(0.06, 0.05, 0.04, 0.92)
		end
	end
	local teamId = SK.Teams:TeamId()
	local catalog = SK.Teams:Catalog()
	listHead:SetText("Lists on " .. SK.Teams:TeamName())
	for i = 1, #catalog do
		local entry = catalog[i]
		local row = teamRow(i)
		local selected = entry.id == teamId
		local label = entry.name
		if SK.Session:TeamIsLocked(entry.id) then
			label = entry.name .. "  ·  locked"
		end
		paintRow(row, selected, label)
		row:SetScript("OnClick", function(_, mouse)
			if mouse == "RightButton" then
				if not officer or SK.Session:TeamIsLocked(entry.id) then
					return
				end
				local teamCount = #SK.Teams:Catalog()
				openRowMenu(teamCount > 1, function()
					showAsk("Rename team", "Rename", entry.name, function(text)
						return SK.Teams:RenameTeam(text, entry.id)
					end)
				end, function()
					local err = SK.Teams:RemoveTeam(entry.id)
					if err then
						SK.Print(err)
					end
				end)
				return
			end
			local err = SK.Teams:SelectTeam(entry.id)
			if err then
				SK.Print(err)
			end
		end)
		row:Show()
	end
	for i = #catalog + 1, #teamRows do
		teamRows[i]:Hide()
	end
	teamContent:SetHeight(math.max(28, #catalog * 28))
	local listId = SK.Teams:ListId()
	local lists = SK.Teams:Lists()
	for i = 1, #lists do
		local entry = lists[i]
		local row = listRow(i)
		local selected = entry.id == listId
		paintRow(row, selected, entry.name, SK.Teams:RuleBlurb(entry.id))
		row:SetScript("OnClick", function(_, mouse)
			if mouse == "RightButton" then
				if not officer or viewLocked then
					return
				end
				openRowMenu(not entry.fixed, function()
					showAsk("Rename list", "Rename", entry.name, function(text)
						return SK.Teams:RenameList(text, entry.id)
					end)
				end, function()
					local err = SK.Teams:RemoveList(entry.id)
					if err then
						SK.Print(err)
					end
				end)
				return
			end
			local err = SK.Teams:SelectList(entry.id)
			if err then
				SK.Print(err)
			end
		end)
		row:Show()
	end
	for i = #lists + 1, #listRows do
		listRows[i]:Hide()
	end
	listContent:SetHeight(math.max(40, #lists * 40))
	ruleTitle:SetText(SK.Teams:ListName())
	local rules = SK.Teams:RuleRows()
	ruleEmpty:SetShown(#rules == 0)
	if #rules == 0 then
		local open = SK.Teams:UnclaimedList()
		if open and open.id == SK.Teams:ListId() then
			ruleEmpty:SetText("No rules. This list gets items no other list claims.")
		else
			ruleEmpty:SetText("No rules on more than one list. Rolls will ask which list to use.")
		end
	end
	for i = 1, #rules do
		local rule = rules[i]
		local chip = chipRow(i)
		local col = (i - 1) % 2
		local line = math.floor((i - 1) / 2)
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", 10 + col * 154, -32 - line * 24)
		chip:SetText(rule.label .. "  x")
		chip:SetEnabled(rulesOpen)
		chip:SetScript("OnClick", function(_, mouse)
			if mouse ~= "RightButton" and mouse ~= "LeftButton" then
				return
			end
			if not rulesOpen then
				return
			end
			showContext(false, nil, function()
				commitRule(SK.Teams:DraftClear(rule.kind, rule.key))
			end)
		end)
		chip:Show()
	end
	for i = #rules + 1, #chipRows do
		chipRows[i]:Hide()
	end
end

function numberBusy(box)
	if box:HasFocus() then
		return true
	end
	local mirror = box.skfMirror
	return mirror and mirror.HasFocus and mirror:HasFocus() and true or false
end

local function saveTimer(box)
	SK.Settings:SetTimer(box:GetText())
end

local function saveCountdown(box)
	SK.Settings:SetCountdown(box:GetText())
end

local function bindNumber(box, save)
	box:SetScript("OnEnterPressed", function(self)
		save(self)
		self:ClearFocus()
	end)
	box:SetScript("OnEditFocusLost", function(self)
		save(self)
	end)
	local mirror = box.skfMirror
	if not mirror or mirror.skfNumber then
		return
	end
	mirror.skfNumber = true
	if mirror.SetNumeric then
		mirror:SetNumeric(true)
	end
	if box.GetMaxLetters and mirror.SetMaxLetters then
		local max = box:GetMaxLetters()
		if type(max) == "number" and max > 0 then
			mirror:SetMaxLetters(max)
		end
	end
	mirror:SetScript("OnEnterPressed", function(self)
		box:SetText(self:GetText() or "")
		save(box)
		self:ClearFocus()
	end)
	mirror:SetScript("OnEditFocusLost", function(self)
		box:SetText(self:GetText() or "")
		save(box)
	end)
end

bindNumber(timerBox, saveTimer)
bindNumber(countBox, saveCountdown)
awayBox:SetScript("OnEnterPressed", function(self)
	SK.Settings:SetAwayMinutes(self:GetText())
	self:ClearFocus()
end)
awayBox:SetScript("OnEditFocusLost", function(self)
	SK.Settings:SetAwayMinutes(self:GetText())
end)
deBtn:SetScript("OnClick", function(self)
	local labels = { "None" }
	local names = raidNames()
	local saved = SK.Settings:Get().disenchanter
	local seen = {}
	for i = 1, #names do
		seen[string.lower(names[i])] = true
		table.insert(labels, names[i])
	end
	if saved and saved ~= "" and not seen[string.lower(saved)] then
		table.insert(labels, saved)
	end
	openMenu(self, labels, function(label)
		SK.Settings:SetDisenchanter(label == "None" and "" or label)
	end)
end)
mapCheck:SetScript("OnClick", function(self)
	SK.Settings:SetMinimapShown(self:GetChecked())
end)
modernCheck:SetScript("OnClick", function(self)
	if SK.Style and SK.Style.SetModern then
		local checked = self:GetChecked()
		SK.Style:SetModern(checked == true or checked == 1)
	else
		self:SetChecked(false)
	end
end)
autoCheck:SetScript("OnClick", function(self)
	SK.Settings:SetAutoAdd(self:GetChecked())
end)
bossCheck:SetScript("OnClick", function(self)
	SK.Settings:SetAnnounceBoss(self:GetChecked())
end)
resetBtn:SetScript("OnClick", function()
	local err = SK.Settings:Reset()
	if err then
		SK.Print(err)
	end
	if SK.UI and SK.UI.ApplyChrome then
		SK.UI:ApplyChrome()
	end
	refresh()
end)

local confirm = CreateFrame("Frame", "SKFConfirm", UIParent, "BackdropTemplate")
confirm:SetSize(460, 148)
confirm:SetFrameStrata("TOOLTIP")
if confirm.SetFrameLevel then
	confirm:SetFrameLevel(1000)
end
if confirm.SetToplevel then
	confirm:SetToplevel(true)
end
confirm:SetClampedToScreen(true)
confirm:EnableMouse(true)
confirm:SetBackdrop(DIALOG)
confirm:Hide()
confirm:SetPoint("CENTER")
confirm.text = confirm:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
confirm.text:SetPoint("TOPLEFT", 20, -20)
confirm.text:SetPoint("TOPRIGHT", -20, -20)
confirm.text:SetJustifyH("CENTER")
confirm.text:SetJustifyV("TOP")
confirm.text:SetWordWrap(true)
confirm.text:SetHeight(72)
confirm.accept = CreateFrame("Button", nil, confirm, "UIPanelButtonTemplate")
confirm.accept:SetSize(100, 22)
confirm.accept:SetPoint("BOTTOMLEFT", 80, 18)
confirm.accept:SetText("Clear")
confirm.cancel = CreateFrame("Button", nil, confirm, "UIPanelButtonTemplate")
confirm.cancel:SetSize(100, 22)
confirm.cancel:SetPoint("BOTTOMRIGHT", -80, 18)
confirm.cancel:SetText("Cancel")

local function hideConfirm()
	confirm:Hide()
	confirm.onAccept = nil
end

local function raiseConfirm()
	confirm:SetFrameStrata("TOOLTIP")
	if confirm.SetFrameLevel then
		confirm:SetFrameLevel(1000)
	end
	confirm:Raise()
end

local function showConfirm(text, onAccept)
	confirm.text:SetText(text)
	confirm.onAccept = onAccept
	confirm:Show()
	raiseConfirm()
end

confirm:SetScript("OnShow", raiseConfirm)
confirm.cancel:SetScript("OnClick", hideConfirm)
confirm.accept:SetScript("OnClick", function()
	local fn = confirm.onAccept
	hideConfirm()
	if fn then
		fn()
	end
end)
if UISpecialFrames then
	local listed = false
	for i = 1, #UISpecialFrames do
		if UISpecialFrames[i] == "SKFConfirm" then
			listed = true
		end
	end
	if not listed then
		table.insert(UISpecialFrames, "SKFConfirm")
	end
end

clearListBtn:SetScript("OnClick", function()
	showConfirm("Clear the selected list? People who are only on this list are removed. Other lists on the team stay.", function()
		local err = SK.List:Clear()
		if err then
			SK.Print(err)
		end
	end)
end)
clearHistBtn:SetScript("OnClick", function()
	showConfirm("Are you sure you want to clear history on this character?", function()
		SK.History:Clear()
	end)
end)

SK.Events:On("SK_READY", refresh)
SK.Events:Register("GROUP_ROSTER_UPDATE", function()
	if frame:IsShown() then
		refresh()
	end
end)
SK.Events:On("SK_OFFICER", function()
	if frame:IsShown() then
		refresh()
	end
end)
SK.Events:On("SK_SETTINGS", refresh)
SK.Events:On("SK_LIST_CHANGED", function()
	if frame:IsShown() then
		refresh()
	end
end)
frame:SetScript("OnShow", refresh)
frame:SetScript("OnHide", function()
	hideMenu()
	hideContext()
	hideAsk()
	hideNewList()
	hideConfirm()
end)

local settingsLook
local function applySettings()
	local on = modernOn()
	frame:SetSize(on and 860 or 1100, on and 640 or 780)
	if not on or not SK.Style then
		SK.Style.parkedOn = false
		if settingsLook then
			settingsLook.leftScroll:Hide()
			settingsLook.right:Hide()
			SK.Style:ReleaseParked(settingsLook.moved)
			foot:Show()
			ruleBg:Show()
		end
		teamHead:SetParent(body)
		teamHead:ClearAllPoints()
		teamHead:SetPoint("TOPLEFT", body, "TOPLEFT", 500, -8)
		teamHead:Show()
		teamScroll:SetParent(body)
		teamScroll:ClearAllPoints()
		teamScroll:SetPoint("TOPLEFT", body, "TOPLEFT", 496, -30)
		teamScroll:SetSize(180, 128)
		teamScroll:Show()
		listHead:SetParent(body)
		listHead:ClearAllPoints()
		listHead:SetPoint("TOPLEFT", body, "TOPLEFT", 688, -8)
		listHead:SetPoint("RIGHT", body, "RIGHT", -8, 0)
		listHead:Show()
		listScroll:SetParent(body)
		listScroll:ClearAllPoints()
		listScroll:SetPoint("TOPLEFT", body, "TOPLEFT", 688, -30)
		listScroll:SetPoint("TOPRIGHT", body, "TOPRIGHT", -8, -30)
		listScroll:SetHeight(160)
		listScroll:Show()
		rulePane:SetParent(body)
		rulePane:ClearAllPoints()
		rulePane:SetPoint("TOPLEFT", body, "TOPLEFT", 688, -226)
		rulePane:SetPoint("TOPRIGHT", body, "TOPRIGHT", -8, -226)
		rulePane:SetHeight(400)
		rulePane:Show()
		if frame:IsShown() then
			refresh()
		end
		return
	end
	SK.Style.parkedOn = true
	if not settingsLook then
		settingsLook = { moved = {}, flat = {}, captions = {} }
	end
	local function findFont(parent, text)
		local regions = { parent:GetRegions() }
		for i = 1, #regions do
			local region = regions[i]
			if region.GetText and region:GetText() == text then
				return region
			end
		end
		return nil
	end
	local function captionFor(text)
		local cached = settingsLook.captions[text]
		if cached then
			return cached
		end
		local found = findFont(body, text)
		if found then
			settingsLook.captions[text] = found
		end
		return found
	end
	local function pin(widget, parent, x, y)
		if not widget then
			return nil
		end
		local mirror = SK.Style:Adopt(widget, parent)
		if not mirror then
			return nil
		end
		local seen = false
		for i = 1, #settingsLook.moved do
			if settingsLook.moved[i] == widget then
				seen = true
			end
		end
		if not seen then
			settingsLook.moved[#settingsLook.moved + 1] = widget
		end
		mirror:ClearAllPoints()
		mirror:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
		if widget.GetWidth and mirror.SetSize then
			local w = widget:GetWidth()
			local h = widget:GetHeight()
			if w and w > 1 and h and h > 1 then
				mirror:SetSize(w, h)
			end
		end
		return mirror
	end
	local function take(widget)
		if widget and not widget.skfCap then
			SK.Style:Capture(widget)
			settingsLook.moved[#settingsLook.moved + 1] = widget
		end
		return widget
	end
	if not settingsLook.leftScroll then
		local leftScroll = CreateFrame("ScrollFrame", nil, body)
		local left = CreateFrame("Frame", nil, leftScroll)
		left:SetSize(488, 800)
		leftScroll:SetScrollChild(left)
		leftScroll:EnableMouseWheel(true)
		leftScroll:SetScript("OnMouseWheel", function(self, delta)
			local maxScroll = math.max(0, (left:GetHeight() or 0) - (self:GetHeight() or 0))
			local nextValue = math.min(maxScroll, math.max(0, self:GetVerticalScroll() - delta * 28))
			self:SetVerticalScroll(nextValue)
		end)
		settingsLook.leftScroll = leftScroll
		settingsLook.left = left
		settingsLook.right = CreateFrame("Frame", nil, body)
	end
	local leftScroll = settingsLook.leftScroll
	local left = settingsLook.left
	local right = settingsLook.right
	leftScroll:Show()
	leftScroll:ClearAllPoints()
	leftScroll:SetPoint("TOPLEFT", 0, 0)
	leftScroll:SetPoint("BOTTOMLEFT", 0, 0)
	leftScroll:SetWidth(500)
	right:Show()
	right:ClearAllPoints()
	right:SetPoint("TOPLEFT", leftScroll, "TOPRIGHT", 8, 0)
	right:SetPoint("BOTTOMRIGHT", 0, 0)
	if not settingsLook.raid then
		settingsLook.raid = SK.Style:Card(left, "Raid night")
	end
	local raid = settingsLook.raid
	raid:Show()
	raid:ClearAllPoints()
	raid:SetPoint("TOPLEFT", 0, 0)
	raid:SetPoint("TOPRIGHT", 0, 0)
	local y = -30
	pin(behaviorHead, raid, 10, y)
	y = y - 24
	for n = 1, #BEHAVIOR_ROWS do
		local info = BEHAVIOR_ROWS[n]
		local caption = captionFor(info.label)
		if caption then
			pin(caption, raid, 10, y + 2)
		end
		local widget = behaviorWidgets[info.choice]
		local x = 56
		local order = { widget.last, widget.down, widget.below, widget.none }
		for i = 1, #order do
			local button = order[i]
			local mirror = pin(button, raid, x, y)
			if mirror and mirror.SetHeight then
				mirror:SetHeight(22)
			end
			x = x + (button:GetWidth() or 40)
		end
		y = y - 26
	end
	pin(behaviorNote, raid, 10, y)
	behaviorNote:SetWidth(460)
	y = y - 52
	pin(timerLabel, raid, 10, y)
	timerLabel:SetText("Timer")
	pin(timerBox, raid, 70, y + 2)
	pin(countLabel, raid, 148, y)
	countLabel:SetText("Count")
	if countLabel.skfMirror and countLabel.skfMirror.SetWidth then
		countLabel.skfMirror:SetWidth(72)
	end
	pin(countBox, raid, 228, y + 2)
	bindNumber(timerBox, saveTimer)
	bindNumber(countBox, saveCountdown)
	y = y - 28
	pin(note, raid, 10, y)
	note:SetWidth(460)
	y = y - 36
	pin(deLabel, raid, 10, y)
	pin(deBtn, raid, 120, y + 2)
	y = y - 30
	pin(autoCheck, raid, 8, y)
	pin(autoLabel, raid, 34, y - 4)
	y = y - 28
	pin(bossCheck, raid, 8, y)
	pin(bossLabel, raid, 34, y - 4)
	y = y - 32
	pin(statusHead, raid, 10, y)
	y = y - 24
	for n = 1, #STATUS_ROWS do
		local info = STATUS_ROWS[n]
		local caption = captionFor(info.label)
		if caption then
			pin(caption, raid, 10, y + 2)
		end
		local widget = statusWidgets[info.status]
		local x = 150
		local order = { widget.hold, widget.raise, widget.demote }
		for i = 1, #order do
			local button = order[i]
			pin(button, raid, x, y)
			x = x + (button:GetWidth() or 40) + 4
		end
		local boxMirror = pin(widget.box, raid, x + 4, y + 2)
		local stepsMirror = pin(widget.steps, raid, 0, 0)
		if stepsMirror and boxMirror then
			stepsMirror:ClearAllPoints()
			stepsMirror:SetPoint("LEFT", boxMirror, "RIGHT", 6, 0)
		end
		y = y - 26
	end
	pin(statusNote, raid, 10, y)
	statusNote:SetWidth(460)
	y = y - 44
	local awayMirror = pin(awayLabel, raid, 10, y)
	awayLabel:SetText("Away")
	local awayBoxMirror = pin(awayBox, raid, 0, 0)
	if awayBoxMirror and awayMirror then
		awayBoxMirror:ClearAllPoints()
		awayBoxMirror:SetPoint("LEFT", awayMirror, "RIGHT", 8, 0)
	end
	local awayMinMirror = pin(awayMinutesLabel, raid, 0, 0)
	if awayMinMirror and awayBoxMirror then
		awayMinMirror:ClearAllPoints()
		awayMinMirror:SetPoint("LEFT", awayBoxMirror, "RIGHT", 6, 0)
	end
	y = y - 28
	raid:SetHeight(-y + 8)
	if not settingsLook.character then
		settingsLook.character = SK.Style:Card(left, "This character")
	end
	local character = settingsLook.character
	character:Show()
	character:ClearAllPoints()
	character:SetPoint("TOPLEFT", raid, "BOTTOMLEFT", 0, -8)
	character:SetPoint("TOPRIGHT", raid, "BOTTOMRIGHT", 0, -8)
	character:SetHeight(108)
	pin(opacityLabel, character, 10, -30)
	opacityLabel:SetText("Opacity")
	local sliderMirror = pin(opacitySlider, character, 90, -30)
	local valueMirror = pin(opacityValue, character, 0, 0)
	if valueMirror and sliderMirror then
		valueMirror:ClearAllPoints()
		valueMirror:SetPoint("LEFT", sliderMirror, "RIGHT", 8, 0)
	end
	pin(mapCheck, character, 8, -54)
	pin(mapLabel, character, 34, -58)
	pin(modernCheck, character, 8, -78)
	pin(modernLabel, character, 34, -82)
	if not settingsLook.danger then
		settingsLook.danger = SK.Style:Card(left, "Danger")
	end
	local danger = settingsLook.danger
	danger:Show()
	danger:ClearAllPoints()
	danger:SetPoint("TOPLEFT", character, "BOTTOMLEFT", 0, -8)
	danger:SetPoint("TOPRIGHT", character, "BOTTOMRIGHT", 0, -8)
	danger:SetHeight(78)
	local resetM = pin(resetBtn, danger, 10, -28)
	if resetM then
		resetM:SetSize(168, 22)
	end
	local listM = pin(clearListBtn, danger, 184, -28)
	if listM then
		listM:SetSize(110, 22)
	end
	local histM = pin(clearHistBtn, danger, 300, -28)
	if histM then
		histM:SetSize(120, 22)
	end
	if resetBtn.skfMirror then
		SK.Style:FlatButton(resetBtn.skfMirror, "danger")
	end
	if clearListBtn.skfMirror then
		SK.Style:FlatButton(clearListBtn.skfMirror, "danger")
	end
	if clearHistBtn.skfMirror then
		SK.Style:FlatButton(clearHistBtn.skfMirror, "danger")
	end
	foot:Hide()
	left:SetHeight(raid:GetHeight() + character:GetHeight() + danger:GetHeight() + 24)
	if not settingsLook.teams then
		settingsLook.teams = SK.Style:Card(right, "Teams")
	end
	local teams = settingsLook.teams
	teams:Show()
	teams:ClearAllPoints()
	teams:SetPoint("TOPLEFT", 0, 0)
	teams:SetPoint("TOPRIGHT", 0, 0)
	teams:SetHeight(188)
	teamHead:SetParent(teams)
	teamHead:ClearAllPoints()
	teamHead:SetPoint("TOPLEFT", teams, "TOPLEFT", 10, -28)
	teamHead:Show()
	teamScroll:SetParent(teams)
	teamScroll:ClearAllPoints()
	teamScroll:SetPoint("TOPLEFT", teams, "TOPLEFT", 8, -48)
	teamScroll:SetPoint("TOPRIGHT", teams, "TOPRIGHT", -8, -48)
	teamScroll:SetHeight(102)
	teamScroll:Show()
	local lockMirror = pin(lockRaidBtn, teams, 8, -158)
	if lockMirror then
		lockMirror:SetSize(120, 22)
	end
	local newTeamMirror = pin(newTeamBtn, teams, 0, 0)
	if newTeamMirror and lockMirror then
		newTeamMirror:ClearAllPoints()
		newTeamMirror:SetPoint("LEFT", lockMirror, "RIGHT", 6, 0)
		newTeamMirror:SetSize(100, 22)
	end
	if not settingsLook.listsCard then
		settingsLook.listsCard = SK.Style:Card(right, "Lists")
	end
	local listsCard = settingsLook.listsCard
	listsCard:Show()
	listsCard:ClearAllPoints()
	listsCard:SetPoint("TOPLEFT", teams, "BOTTOMLEFT", 0, -8)
	listsCard:SetPoint("TOPRIGHT", teams, "BOTTOMRIGHT", 0, -8)
	listsCard:SetHeight(168)
	if listHead.skfMirror then
		listHead.skfMirror:Hide()
	end
	listHead.skfParked = nil
	listHead:SetParent(listsCard)
	listHead:ClearAllPoints()
	listHead:SetPoint("TOPLEFT", listsCard, "TOPLEFT", 10, -28)
	listHead:SetPoint("RIGHT", listsCard, "RIGHT", -8, 0)
	listHead:Show()
	listScroll:SetParent(listsCard)
	listScroll:ClearAllPoints()
	listScroll:SetPoint("TOPLEFT", listsCard, "TOPLEFT", 8, -48)
	listScroll:SetPoint("TOPRIGHT", listsCard, "TOPRIGHT", -8, -48)
	listScroll:SetHeight(82)
	listScroll:Show()
	local newListMirror = pin(newListBtn, listsCard, 8, -138)
	if newListMirror then
		newListMirror:SetSize(newListBtn:GetWidth() or 80, 22)
	end
	rulePane:SetParent(right)
	rulePane:ClearAllPoints()
	rulePane:SetPoint("TOPLEFT", listsCard, "BOTTOMLEFT", 0, -8)
	rulePane:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", 0, 0)
	rulePane:Show()
	if rulePane.SetFrameLevel then
		rulePane:SetFrameLevel((right:GetFrameLevel() or 1) + 2)
	end
	local function flat(button, kind)
		if button and button.skfMirror then
			SK.Style:FlatButton(button.skfMirror, kind)
		end
	end
	flat(deBtn, "quiet")
	flat(lockRaidBtn, "primary")
	flat(newTeamBtn, "quiet")
	flat(newListBtn, "quiet")
	flat(slotBtn, "quiet")
	flat(itemAdd, "quiet")
	flat(resetBtn, "danger")
	flat(clearListBtn, "danger")
	flat(clearHistBtn, "danger")
	if not ask.skfDressed then
		SK.Style:Dress(ask)
		ask.skfDressed = true
	else
		SK.Style:Panel(ask, false)
	end
	flat(ask.cancel, "quiet")
	flat(ask.accept, "primary")
	if not newList.skfDressed then
		SK.Style:Dress(newList)
		newList.skfDressed = true
	else
		SK.Style:Panel(newList, false)
	end
	flat(newListCancel, "quiet")
	flat(newListCreate, "primary")
	flat(listCopyBtn, "quiet")
	if not confirm.skfDressed then
		SK.Style:Dress(confirm)
		confirm.skfDressed = true
	else
		SK.Style:Panel(confirm, false)
	end
	flat(confirm.cancel, "quiet")
	flat(confirm.accept, "primary")
	ctx:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		tile = false,
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	ctx:SetBackdropColor(0.13, 0.13, 0.14, 0.98)
	ctx:SetBackdropBorderColor(0.30, 0.30, 0.32, 1)
	if frame:IsShown() then
		refresh()
	end
end
applySettings()
SK.UI:RegisterChrome(applySettings)
