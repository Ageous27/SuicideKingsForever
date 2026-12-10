local frame = SK.UI:CreateWindow("rolls", "Rolls")
local function modernOn()
	return SK.Style and SK.Style:On() and true or false
end
frame:SetSize(modernOn() and 640 or 576, modernOn() and 360 or 400)
local body = frame.body
local function placeRollsBody()
	body:ClearAllPoints()
	if modernOn() then
		body:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -28)
		body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 8)
	else
		body:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -58)
		body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 14)
	end
end
placeRollsBody()

local BOX = {
	bgFile = "Interface\\Buttons\\WHITE8X8",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 8,
	edgeSize = 12,
	insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local function sectionBox(parent)
	local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	box:SetBackdrop(BOX)
	box:SetBackdropColor(0, 0, 0, 0.45)
	box:SetBackdropBorderColor(0.75, 0.62, 0.28, 0.9)
	return box
end

local function scrollArea(parent)
	local scroll = CreateFrame("ScrollFrame", nil, parent)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(200, 20)
	scroll:SetScrollChild(content)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
		local nextValue = math.min(maxScroll, math.max(0, self:GetVerticalScroll() - delta * 16))
		self:SetVerticalScroll(nextValue)
	end)
	return scroll, content
end

local left = CreateFrame("Frame", nil, body)
left:SetPoint("TOPLEFT", 0, 0)
left:SetPoint("BOTTOMLEFT", 0, 50)
left:SetWidth(200)

local waitingBox = sectionBox(left)
waitingBox:SetPoint("TOPLEFT", left, "TOPLEFT", 0, 0)
waitingBox:SetPoint("TOPRIGHT", left, "TOPRIGHT", 0, 0)
waitingBox:SetPoint("BOTTOM", left, "CENTER", 0, 12)
if waitingBox.SetClipsChildren then
	waitingBox:SetClipsChildren(true)
end
local clearWaitingBtn = CreateFrame("Button", nil, waitingBox, "UIPanelButtonTemplate")
clearWaitingBtn:SetSize(78, 16)
clearWaitingBtn:SetPoint("TOPRIGHT", -4, -2)
clearWaitingBtn:SetText("Remove all")
if clearWaitingBtn.SetNormalFontObject and GameFontHighlightSmall then
	clearWaitingBtn:SetNormalFontObject(GameFontHighlightSmall)
end
if clearWaitingBtn.SetFrameLevel then
	clearWaitingBtn:SetFrameLevel((waitingBox:GetFrameLevel() or 0) + 5)
end
local waitingTitle = waitingBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
waitingTitle:SetPoint("TOPLEFT", 6, -3)
waitingTitle:SetPoint("RIGHT", clearWaitingBtn, "LEFT", -4, 0)
waitingTitle:SetJustifyH("LEFT")
waitingTitle:SetText("Waiting")
local waitingScroll, waitingContent = scrollArea(waitingBox)
waitingScroll:SetPoint("TOPLEFT", 4, -16)
waitingScroll:SetPoint("BOTTOMRIGHT", -4, 3)

local addRow = CreateFrame("Frame", nil, left)
addRow:SetHeight(22)
addRow:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 0, 0)
addRow:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", 0, 0)

local linkBox = CreateFrame("EditBox", nil, addRow, "InputBoxTemplate")
linkBox:SetHeight(20)
linkBox:SetPoint("LEFT", addRow, "LEFT", 8, 0)
linkBox:SetPoint("RIGHT", addRow, "RIGHT", -8, 0)
linkBox:SetAutoFocus(false)
linkBox:SetMaxLetters(400)
local linkHint = linkBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
linkHint:SetPoint("LEFT", 4, 0)
linkHint:SetText("Shift-Click item link")
linkBox:SetScript("OnTextChanged", function(self)
	if self:GetText() == "" then
		linkHint:Show()
	else
		linkHint:Hide()
	end
end)

local tradeBox = sectionBox(left)
tradeBox:SetPoint("TOPLEFT", waitingBox, "BOTTOMLEFT", 0, -4)
tradeBox:SetPoint("BOTTOMRIGHT", addRow, "TOPRIGHT", 0, 2)
if tradeBox.SetClipsChildren then
	tradeBox:SetClipsChildren(true)
end
local tradeTitle = tradeBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
tradeTitle:SetPoint("TOPLEFT", 6, -3)
tradeTitle:SetText("Needs Trade")
local tradeScroll, tradeContent = scrollArea(tradeBox)
tradeScroll:SetPoint("TOPLEFT", 4, -16)
tradeScroll:SetPoint("BOTTOMRIGHT", -4, 3)

local right = CreateFrame("Frame", nil, body)
right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
right:SetPoint("BOTTOMRIGHT", 0, 50)

local icon = right:CreateTexture(nil, "ARTWORK")
icon:SetSize(36, 36)
icon:SetPoint("TOPLEFT", 0, 0)
icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
icon:Hide()

local liveName = right:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
liveName:SetPoint("LEFT", icon, "RIGHT", 8, 6)
liveName:SetPoint("RIGHT", right, "RIGHT", -90, 0)
liveName:SetJustifyH("LEFT")
liveName:SetText("")
liveName:Hide()

local liveHit = CreateFrame("Button", nil, right)
liveHit:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
liveHit:SetPoint("RIGHT", right, "RIGHT", -96, 0)
liveHit:SetHeight(36)
liveHit:RegisterForClicks("LeftButtonUp")
liveHit:Hide()

local bookBtn = CreateFrame("Button", nil, right)
bookBtn:SetSize(22, 22)
bookBtn:SetPoint("TOPRIGHT", right, "TOPRIGHT", 0, -4)
bookBtn:SetNormalTexture("Interface\\Icons\\INV_Misc_Book_09")
bookBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
bookBtn:SetScript("OnClick", function()
	if SK.UI.ShowAwardHistory then
		SK.UI.ShowAwardHistory()
	end
end)
bookBtn:SetScript("OnEnter", function(self)
	if not GameTooltip then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText("Award history")
	GameTooltip:Show()
	if SK.UI.LiftTooltip then
		SK.UI.LiftTooltip()
	end
end)
bookBtn:SetScript("OnLeave", function()
	if GameTooltip then
		GameTooltip:Hide()
	end
end)

local timerText = right:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
timerText:SetPoint("RIGHT", bookBtn, "LEFT", -6, 0)
timerText:SetText("")

local awardBtn = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
awardBtn:SetSize(90, 22)
awardBtn:SetPoint("TOPLEFT", right, "TOPLEFT", 0, 0)
awardBtn:SetText("Award")

local deBtn = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
deBtn:SetSize(110, 22)
deBtn:SetPoint("TOPRIGHT", right, "TOPRIGHT", 0, 0)
deBtn:SetText("Disenchant")
bookBtn:ClearAllPoints()
bookBtn:SetPoint("RIGHT", deBtn, "LEFT", -6, 0)

local ROLL_COLS = {
	{ field = "num", text = "#", x = 2, w = 16 },
	{ field = "name", text = "Name", x = 20, w = 80 },
	{ field = "response", text = "Response", x = 102, w = 62 },
	{ field = "roll", text = "Roll", x = 166, w = 28 },
	{ field = "pos", text = "Pos", x = 196, w = 26 },
	{ field = "result", text = "Result", x = 224, w = 96 },
}

local headerRow = CreateFrame("Frame", nil, right)
headerRow:SetPoint("TOPLEFT", awardBtn, "BOTTOMLEFT", 0, -2)
headerRow:SetPoint("RIGHT", right, "RIGHT", 0, 0)
headerRow:SetHeight(14)
for i = 1, #ROLL_COLS do
	local spec = ROLL_COLS[i]
	local text = headerRow:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	text:SetPoint("LEFT", spec.x + 2, 0)
	text:SetWidth(spec.w)
	text:SetJustifyH("LEFT")
	text:SetText(spec.text)
end

local liveBox = sectionBox(right)
liveBox:SetPoint("TOPLEFT", headerRow, "BOTTOMLEFT", 0, -2)
liveBox:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", 0, 0)
local liveScroll, liveContent = scrollArea(liveBox)
liveScroll:SetPoint("TOPLEFT", 3, -2)
liveScroll:SetPoint("BOTTOMRIGHT", -3, 2)

local note = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
note:SetPoint("BOTTOMLEFT", 4, 28)
note:SetPoint("BOTTOMRIGHT", -4, 28)
note:SetJustifyH("LEFT")
note:SetTextColor(1, 1, 1)
note:SetText("/sk or /skf opens this window. Alt-left click an item, or shift-click one into the add box. Right-click a Waiting row, then click Award or Remove.")

local function makeButton(text, width, x)
	local button = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
	button:SetSize(width, 22)
	button:SetPoint("BOTTOMLEFT", x, 0)
	button:SetText(text)
	return button
end

local startBtn = makeButton("Start", 64, 0)
local endBtn = makeButton("End", 56, 68)
local cancelBtn = makeButton("Cancel", 64, 128)
local lockBtn = makeButton("Lock raid", 88, 196)

local blockLabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
blockLabel:SetPoint("BOTTOMRIGHT", -4, 4)
blockLabel:SetText("Block Gargul roll window")

local blockCheck = CreateFrame("CheckButton", nil, body)
blockCheck:SetSize(24, 24)
blockCheck:SetPoint("RIGHT", blockLabel, "LEFT", -2, 0)
blockCheck:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
blockCheck:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
blockCheck:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
blockCheck:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")

local function showBlockTip(self)
	if not GameTooltip then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText("Block Gargul roll window")
	GameTooltip:AddLine("Alt-left click adds the item here and does not open Gargul. Clears at the end of the raid.", 1, 1, 1, true)
	GameTooltip:Show()
	if SK.UI.LiftTooltip then
		SK.UI.LiftTooltip()
	end
end

local function hideBlockTip()
	if GameTooltip then
		GameTooltip:Hide()
	end
end

local function checkedValue(button)
	local value = button:GetChecked()
	return value == true or value == 1
end

local function applyBlock(enabled)
	blockCheck:SetChecked(enabled and true or false)
	if SK.Gargul then
		SK.Gargul:SetBlockRollOff(enabled)
	end
end

blockCheck:SetScript("OnClick", function(self)
	applyBlock(checkedValue(self))
end)
blockCheck:SetScript("OnEnter", showBlockTip)
blockCheck:SetScript("OnLeave", hideBlockTip)

local blockHit = CreateFrame("Button", nil, body)
blockHit:SetPoint("TOPLEFT", blockLabel, "TOPLEFT", -2, 2)
blockHit:SetPoint("BOTTOMRIGHT", blockLabel, "BOTTOMRIGHT", 2, -2)
blockHit:SetScript("OnClick", function()
	applyBlock(not checkedValue(blockCheck))
end)
blockHit:SetScript("OnEnter", showBlockTip)
blockHit:SetScript("OnLeave", hideBlockTip)

local waitingButtons = {}
local tradeButtons = {}
local liveButtons = {}
local message = ""
local pendingRemove = nil

local function classColor(class)
	local file = SK.CLASS_FILE[class]
	local colors = RAID_CLASS_COLORS
	local color = file and colors and colors[file]
	if color then
		return color.r, color.g, color.b
	end
	return 1, 1, 1
end

local function paint(button, selected, warn)
	if not button.bg.SetColorTexture then
		return
	end
	if warn then
		button.bg:SetColorTexture(0.85, 0.45, 0.1, 0.35)
	elseif selected then
		button.bg:SetColorTexture(1, 0.82, 0, 0.18)
	elseif button.stripe then
		button.bg:SetColorTexture(1, 1, 1, 0.04)
	else
		button.bg:SetColorTexture(0, 0, 0, 0)
	end
end

local function showItemTip(owner, entry)
	local link = SK.Item.ChatLink(entry)
	if type(link) ~= "string" or not string.find(link, "item:", 1, true) then
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then
		GameTooltip:Show()
		SK.UI.LiftTooltip()
	else
		GameTooltip:Hide()
	end
end

local function hideItemTip()
	GameTooltip:Hide()
end

local function insertShownLink(link)
	if type(link) ~= "string" or not string.find(link, "|Hitem", 1, true) then
		return false
	end
	if not (IsModifiedClick and IsModifiedClick("CHATLINK")) then
		return false
	end
	local edit = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
	if edit and edit.Insert then
		edit:Insert(link)
		return true
	end
	return false
end

liveHit:SetScript("OnEnter", function(self)
	if self.entry then
		showItemTip(self, self.entry)
	end
end)
liveHit:SetScript("OnLeave", hideItemTip)
liveHit:SetScript("OnClick", function(self)
	if not self.entry then
		return
	end
	local link = SK.Item.ChatLink(self.entry)
	if insertShownLink(link) then
		return
	end
	local itemString = type(link) == "string" and string.match(link, "item:[%d:%-]+")
	if itemString and SetItemRef then
		SetItemRef(itemString, link, "LeftButton")
	end
end)

local function lineButton(store, parent, index, width)
	local button = store[index]
	if button then
		return button
	end
	button = CreateFrame("Button", nil, parent)
	button:SetSize(width, 18)
	button:SetPoint("TOPLEFT", 0, -((index - 1) * 18))
	button.bg = button:CreateTexture(nil, "BACKGROUND")
	button.bg:SetAllPoints()
	button.stripe = index % 2 == 0
	button.label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	button.label:SetPoint("LEFT", 6, 0)
	button.label:SetPoint("RIGHT", -6, 0)
	button.label:SetJustifyH("LEFT")
	button.label:SetWordWrap(false)
	button.label:SetTextColor(1, 1, 1)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnEnter", function(self)
		if self.entry then
			showItemTip(self, self.entry)
		end
	end)
	button:SetScript("OnLeave", hideItemTip)
	store[index] = button
	return button
end

local function responseButton(index)
	local button = liveButtons[index]
	if button then
		return button
	end
	button = CreateFrame("Button", nil, liveContent)
	button:SetSize(320, 18)
	button:SetPoint("TOPLEFT", 0, -((index - 1) * 18))
	button.bg = button:CreateTexture(nil, "BACKGROUND")
	button.bg:SetAllPoints()
	button.stripe = index % 2 == 0
	for i = 1, #ROLL_COLS do
		local spec = ROLL_COLS[i]
		local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		text:SetPoint("LEFT", spec.x, 0)
		text:SetWidth(spec.w)
		text:SetJustifyH("LEFT")
		button[spec.field] = text
	end
	button.strike = button:CreateTexture(nil, "OVERLAY")
	button.strike:SetDrawLayer("OVERLAY", 7)
	button.strike:SetColorTexture(0.82, 0.82, 0.82, 0.95)
	button.strike:SetHeight(1)
	button.strike:SetPoint("LEFT", 4, 0)
	button.strike:SetPoint("RIGHT", -8, 0)
	button.strike:Hide()
	if modernOn() then
		button.mark = button:CreateTexture(nil, "OVERLAY")
		button.mark:SetWidth(2)
		button.mark:SetPoint("TOPLEFT", 0, -1)
		button.mark:SetPoint("BOTTOMLEFT", 0, 1)
		button.mark:SetColorTexture(1, 0.82, 0, 1)
		button.mark:Hide()
	end
	liveButtons[index] = button
	return button
end

local function hideFrom(store, index)
	for i = index, #store do
		store[i]:Hide()
	end
end

local function resultText(row, winner)
	if row.noRoll then
		return "No Roll"
	end
	if row.late then
		return "LATE"
	end
	if row.duplicate or row.choice == "Duplicate" then
		return ""
	end
	if row.choice == "Pass" then
		return "Pass"
	end
	if not winner then
		return ""
	end
	if row.name == winner.name then
		if row.choice == "Bid" then
			return "Best bid"
		end
		return "Wins"
	end
	if winner.choice == "Bid" and row.choice == "Bid" then
		return "Outbid"
	end
	if winner.choice == "Bid" then
		return "Bid beats " .. row.choice
	end
	if winner.choice == "MS" and row.choice == "OS" then
		return "Lower tier"
	end
	if row.choice == winner.choice then
		return "Lower roll"
	end
	return ""
end

local refresh

local function queueLink()
	local err = SK.Session:Queue(linkBox:GetText())
	if err then
		message = err
		refresh()
	else
		message = ""
		linkBox:SetText("")
		linkBox:ClearFocus()
	end
end

linkBox:SetScript("OnEnterPressed", function(self)
	queueLink()
	self:ClearFocus()
end)

local removeMenu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
removeMenu:SetFrameStrata("TOOLTIP")
removeMenu:SetSize(84, 24)
removeMenu:SetClampedToScreen(true)
removeMenu:EnableMouse(true)
removeMenu:Hide()
removeMenu:SetBackdrop({
	bgFile = "Interface\\Buttons\\WHITE8X8",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 8,
	edgeSize = 12,
	insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
removeMenu:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
removeMenu:SetBackdropBorderColor(0.75, 0.62, 0.28, 1)

local menuButtons = {}

local function menuButton(index)
	local button = menuButtons[index]
	if button then
		return button
	end
	button = CreateFrame("Button", nil, removeMenu)
	button:SetHeight(20)
	button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	button.text:SetPoint("LEFT", 8, 0)
	button.text:SetPoint("RIGHT", -6, 0)
	button.text:SetJustifyH("LEFT")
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
		self.text:SetTextColor(self.baseR or 1, self.baseG or 1, self.baseB or 1)
	end)
	menuButtons[index] = button
	return button
end

local awardMenu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
awardMenu:SetFrameStrata("TOOLTIP")
awardMenu:SetFrameLevel(200)
if awardMenu.SetToplevel then
	awardMenu:SetToplevel(true)
end
awardMenu:SetSize(160, 24)
awardMenu:SetClampedToScreen(true)
awardMenu:EnableMouse(true)
awardMenu:EnableMouseWheel(true)
awardMenu:Hide()
awardMenu:SetBackdrop({
	bgFile = "Interface\\Buttons\\WHITE8X8",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 8,
	edgeSize = 12,
	insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
awardMenu:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
awardMenu:SetBackdropBorderColor(0.75, 0.62, 0.28, 1)

local awardButtons = {}
local awardNames = {}
local awardOffset = 0
local pendingAward = nil
local AWARD_ROWS = 12
local hideRemoveMenu

local function awardButton(index)
	local button = awardButtons[index]
	if button then
		return button
	end
	button = CreateFrame("Button", nil, awardMenu)
	button:SetHeight(20)
	button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	button.text:SetPoint("LEFT", 8, 0)
	button.text:SetPoint("RIGHT", -6, 0)
	button.text:SetJustifyH("LEFT")
	button.hi = button:CreateTexture(nil, "BACKGROUND")
	button.hi:SetAllPoints()
	if button.hi.SetColorTexture then
		button.hi:SetColorTexture(1, 0.82, 0, 0.16)
	end
	button.hi:Hide()
	button:SetScript("OnEnter", function(self)
		if self.quiet then
			return
		end
		self.hi:Show()
		self.text:SetTextColor(1, 0.82, 0)
	end)
	button:SetScript("OnLeave", function(self)
		self.hi:Hide()
		self.text:SetTextColor(1, 1, 1)
	end)
	button:SetScript("OnMouseWheel", function(_, delta)
		awardMenu:GetScript("OnMouseWheel")(awardMenu, delta)
	end)
	awardButtons[index] = button
	return button
end

local function hideAwardMenu()
	pendingAward = nil
	awardNames = {}
	awardOffset = 0
	awardMenu.arming = false
	awardMenu:Hide()
end

local function raiseAwardMenu()
	local level = 200
	if frame.GetFrameLevel then
		level = math.max(level, (frame:GetFrameLevel() or 1) + 50)
	end
	if removeMenu.GetFrameLevel then
		level = math.max(level, (removeMenu:GetFrameLevel() or 1) + 20)
	end
	awardMenu:SetFrameStrata("TOOLTIP")
	awardMenu:SetFrameLevel(level)
	awardMenu:Raise()
end

local function raidPeople()
	local people = {}
	if SK.Roster and IsInRaid and IsInRaid() and SK.Roster.RaidMembers then
		local raid = SK.Roster:RaidMembers()
		for i = 1, #raid do
			table.insert(people, raid[i])
		end
	elseif SK.Roster and SK.Roster.Members then
		local grouped = SK.Roster:Members()
		for _, row in pairs(grouped) do
			if type(row) == "table" and row.name and row.name ~= "" then
				table.insert(people, row)
			end
		end
		table.sort(people, function(a, b)
			return a.name < b.name
		end)
	end
	return people
end

local function paintAwardMenu()
	local count = #awardNames
	local shown = count
	if shown > AWARD_ROWS then
		shown = AWARD_ROWS
	end
	if shown < 1 then
		shown = 1
	end
	local maxOffset = math.max(0, count - AWARD_ROWS)
	if awardOffset > maxOffset then
		awardOffset = maxOffset
	end
	if awardOffset < 0 then
		awardOffset = 0
	end
	local width = 160
	for i = 1, count do
		local name = awardNames[i].name or ""
		if #name > 22 then
			width = 240
		elseif #name > 16 and width < 200 then
			width = 200
		end
	end
	for i = 1, shown do
		local button = awardButton(i)
		local person = awardNames[awardOffset + i]
		button:SetWidth(width)
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 22)
		button.hi:Hide()
		button.text:SetTextColor(1, 1, 1)
		if person then
			button.quiet = false
			button:Enable()
			button.text:SetText(person.name)
			local picked = person.name
			button:SetScript("OnClick", function()
				local itemId = pendingAward
				hideAwardMenu()
				hideRemoveMenu()
				local err = SK.Session:AwardWaiting(itemId, picked)
				if err then
					message = err
					refresh()
				end
			end)
		else
			button.quiet = true
			button:Disable()
			button.text:SetText("No one is in the raid")
			button:SetScript("OnClick", function()
			end)
		end
		button:Show()
	end
	for i = shown + 1, #awardButtons do
		awardButtons[i]:Hide()
	end
	awardMenu:SetSize(width + 8, 8 + shown * 22)
end

local function showAwardMenu(item)
	pendingAward = item.id
	awardNames = raidPeople()
	awardOffset = 0
	paintAwardMenu()
	local x, y = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	awardMenu:ClearAllPoints()
	awardMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (x / scale) + 8, (y / scale))
	awardMenu.arming = true
	awardMenu:Show()
	raiseAwardMenu()
end

awardMenu:SetScript("OnMouseWheel", function(_, delta)
	if #awardNames <= AWARD_ROWS then
		return
	end
	awardOffset = awardOffset - delta
	paintAwardMenu()
	raiseAwardMenu()
end)

awardMenu:SetScript("OnUpdate", function(self)
	if not self:IsShown() then
		return
	end
	raiseAwardMenu()
	if pendingAward and SK.Session.Waiting then
		local still = false
		local rows = SK.Session:Waiting()
		for i = 1, #rows do
			if rows[i].id == pendingAward then
				still = true
				break
			end
		end
		if not still then
			hideAwardMenu()
			return
		end
	end
	if self.arming then
		if not IsMouseButtonDown("LeftButton") and not IsMouseButtonDown("RightButton") then
			self.arming = false
		end
		return
	end
	if (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")) and not self:IsMouseOver() then
		hideAwardMenu()
	end
end)

function hideRemoveMenu()
	pendingRemove = nil
	removeMenu.arming = false
	removeMenu:Hide()
	hideAwardMenu()
end

local function showRemoveMenu(kind, item)
	pendingRemove = { kind = kind, id = item.id }
	local entries = {}
	if kind == "waiting" and SK.Teams then
		local lists = SK.Teams:Lists()
		if #lists > 1 then
			for i = 1, #lists do
				local entry = lists[i]
				table.insert(entries, {
					label = entry.name,
					selected = item.listId == entry.id,
					fn = function()
						item.listId = entry.id
						item.listName = entry.name
						item.listPick = true
						refresh()
					end,
				})
			end
		end
	end
	if kind == "waiting" then
		table.insert(entries, {
			label = "Award",
			fn = function()
				showAwardMenu(item)
			end,
		})
	end
	table.insert(entries, {
		label = "Remove",
		remove = true,
		fn = function()
			local err
			if kind == "trade" then
				err = SK.Session:RemoveNeedsTrade(item.id)
			else
				err = SK.Session:RemoveWaiting(item.id)
			end
			if err then
				message = err
				refresh()
			end
		end,
	})
	local width = 120
	for i = 1, #entries do
		local button = menuButton(i)
		local label = entries[i].label
		if #label > 18 then
			width = 180
		end
		button:SetWidth(width)
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 22)
		button.text:SetText(label)
		if entries[i].remove then
			button.baseR, button.baseG, button.baseB = 1, 0.45, 0.4
		elseif entries[i].selected then
			button.baseR, button.baseG, button.baseB = 1, 0.82, 0
		else
			button.baseR, button.baseG, button.baseB = 1, 1, 1
		end
		button.text:SetTextColor(button.baseR, button.baseG, button.baseB)
		button.hi:Hide()
		local fn = entries[i].fn
		button:SetScript("OnClick", function()
			hideRemoveMenu()
			if fn then
				fn()
			end
		end)
		button:Show()
	end
	for i = #entries + 1, #menuButtons do
		menuButtons[i]:Hide()
	end
	removeMenu:SetSize(width + 8, 8 + #entries * 22)
	local x, y = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	removeMenu:ClearAllPoints()
	removeMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (x / scale) + 2, y / scale)
	removeMenu.arming = true
	removeMenu:Show()
	removeMenu:Raise()
end

removeMenu:SetScript("OnUpdate", function(self)
	if not self:IsShown() then
		return
	end
	if self.arming then
		if not IsMouseButtonDown("RightButton") then
			self.arming = false
		end
		return
	end
	if (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")) and not self:IsMouseOver() then
		hideRemoveMenu()
	end
end)

function refresh()
	local officer = SK.Session:IsOfficer()
	linkBox:SetEnabled(officer)
	local waiting = SK.Session:Waiting()
	local selected = SK.Saved:Session().selected
	if pendingRemove and removeMenu:IsShown() then
		local stillThere = false
		local rows = pendingRemove.kind == "trade" and SK.Session:NeedsTrade() or waiting
		for i = 1, #rows do
			if rows[i].id == pendingRemove.id then
				stillThere = true
				break
			end
		end
		if not stillThere then
			hideRemoveMenu()
		end
	end
	for i = 1, #waiting do
		local item = waiting[i]
		if SK.Teams then
			SK.Teams:Assign(item)
		end
		local button = lineButton(waitingButtons, waitingContent, i, 220)
		button.entry = item
		local many = SK.Teams and #SK.Teams:Lists() > 1
		local listLabel = many and item.listName or ""
		button.label:ClearAllPoints()
		button.label:SetPoint("LEFT", modernOn() and 20 or 6, 0)
		button.label:SetPoint("RIGHT", -6, 0)
		if modernOn() then
			if not button.icon then
				button.icon = button:CreateTexture(nil, "ARTWORK")
				button.icon:SetSize(16, 16)
				button.icon:SetPoint("LEFT", 0, 0)
			end
			button.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
			button.icon:Show()
		end
		if listLabel and listLabel ~= "" then
			button.label:SetText(SK.Item.ChatLink(item) .. "   " .. listLabel)
		else
			button.label:SetText(SK.Item.ChatLink(item))
		end
		button.label:SetTextColor(1, 1, 1)
		paint(button, item.id == selected)
		button:SetScript("OnClick", function(_, mouse)
			if mouse == "RightButton" then
				if officer then
					showRemoveMenu("waiting", item)
				end
				return
			end
			if insertShownLink(SK.Item.ChatLink(item)) then
				return
			end
			hideRemoveMenu()
			SK.Session:Select(item.id)
		end)
		button:Show()
	end
	hideFrom(waitingButtons, #waiting + 1)
	waitingContent:SetHeight(math.max(18, #waiting * 18))
	waitingTitle:SetText("Waiting")
	clearWaitingBtn:SetEnabled(officer and #waiting > 0 and true or false)

	local trades = SK.Session:NeedsTrade()
	for i = 1, #trades do
		local item = trades[i]
		local button = lineButton(tradeButtons, tradeContent, i, 220)
		button.entry = item
		button.label:ClearAllPoints()
		button.label:SetPoint("LEFT", modernOn() and 20 or 6, 0)
		button.label:SetPoint("RIGHT", -6, 0)
		if modernOn() then
			if not button.icon then
				button.icon = button:CreateTexture(nil, "ARTWORK")
				button.icon:SetSize(16, 16)
				button.icon:SetPoint("LEFT", 0, 0)
			end
			button.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
			button.icon:Show()
		end
		button.label:SetText(SK.Item.ChatLink(item) .. "    " .. (item.winner or ""))
		button.label:SetTextColor(1, 1, 1)
		paint(button, false)
		button:SetScript("OnClick", function(_, mouse)
			if mouse == "RightButton" then
				if officer then
					showRemoveMenu("trade", item)
				end
				return
			end
			if insertShownLink(SK.Item.ChatLink(item)) then
				return
			end
			hideRemoveMenu()
		end)
		button:Show()
	end
	hideFrom(tradeButtons, #trades + 1)
	tradeContent:SetHeight(math.max(18, #trades * 18))

	local live = SK.Session:Live()
	local collecting = live and (live.state == "open" or live.state == "rolloff")
	local chosen = SK.Session:Chosen()
	local function placeLiveChrome(showing)
		local function pin(widget, point, rel, relPoint, x, y)
			widget:ClearAllPoints()
			widget:SetPoint(point, rel, relPoint, x, y)
			if widget.skfMirror then
				widget.skfMirror:ClearAllPoints()
				widget.skfMirror:SetPoint(point, rel, relPoint, x, y)
			end
		end
		if showing then
			icon:Show()
			liveName:Show()
			liveHit:Show()
			pin(awardBtn, "TOPLEFT", icon, "BOTTOMLEFT", 0, -2)
			pin(deBtn, "TOPRIGHT", right, "TOPRIGHT", 0, -38)
			pin(bookBtn, "TOPRIGHT", right, "TOPRIGHT", 0, -2)
			if frame.rollLine and modernOn() then
				frame.rollLine:Show()
			end
		else
			icon:Hide()
			liveName:Hide()
			liveName:SetText("")
			liveHit:Hide()
			pin(awardBtn, "TOPLEFT", right, "TOPLEFT", 0, 0)
			pin(deBtn, "TOPRIGHT", right, "TOPRIGHT", 0, 0)
			pin(bookBtn, "RIGHT", deBtn, "LEFT", -6, 0)
			if frame.rollLine then
				frame.rollLine:Hide()
			end
		end
	end
	if not live then
		placeLiveChrome(false)
		liveHit.entry = nil
		timerText:SetText("")
		if frame.listName then
			frame.listName:SetText("")
		end
		hideFrom(liveButtons, 1)
		liveContent:SetHeight(18)
	else
		placeLiveChrome(true)
		icon:SetTexture(live.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
		liveHit.entry = live
		liveName:SetTextColor(1, 1, 1)
		liveName:SetText(SK.Item.ChatLink(live))
		local ordered = {}
		local decision = select(2, SK.Session:Chosen())
		if decision and decision.ordered then
			ordered = decision.ordered
		end
		local rows = {}
		local seen = {}
		for i = 1, #ordered do
			rows[i] = ordered[i]
			seen[string.lower(ordered[i].name or "")] = true
		end
		for i = 1, #(live.responses or {}) do
			local row = live.responses[i]
			local key = string.lower(row.name or "")
			if row.choice == "Bid" and key ~= "" and not seen[key] then
				table.insert(rows, row)
				seen[key] = true
			end
		end
		if not collecting and SK.Session.AbsentRolls then
			local missing = SK.Session:AbsentRolls()
			for i = 1, #missing do
				table.insert(rows, missing[i])
			end
		end
		for i = 1, #rows do
			local row = rows[i]
			local button = responseButton(i)
			local listRow = SK.List:Find(row.name)
			local duplicate = row.duplicate or row.choice == "Duplicate"
			local mustRoll = row.choice == "Bid" and not row.roll and not duplicate and (row.unseeded or SK.Session:PugInRaid())
			button.num:SetText(tostring(i))
			button.name:SetText(row.name .. SK.Session:PlusSuffix(row.name))
			if button.mark then
				button.mark:Hide()
			end
			if row.noRoll then
				button.num:SetTextColor(0.6, 0.6, 0.6)
				button.response:SetText("-")
				button.roll:SetText("-")
				button.pos:SetText("-")
				button.result:SetText("No Roll")
				button.response:SetTextColor(0.6, 0.6, 0.6)
				button.roll:SetTextColor(0.6, 0.6, 0.6)
				button.pos:SetTextColor(0.6, 0.6, 0.6)
				button.result:SetTextColor(0.6, 0.6, 0.6)
				button.strike:Hide()
				local quiet = listRow and listRow.class or row.class
				button.name:SetTextColor(classColor(quiet))
				button:SetScript("OnClick", nil)
				paint(button, false, false)
				button:Show()
			elseif duplicate then
				button.name:SetTextColor(0.55, 0.55, 0.55)
				button.num:SetTextColor(0.55, 0.55, 0.55)
				button.response:SetTextColor(0.55, 0.55, 0.55)
				button.roll:SetTextColor(0.55, 0.55, 0.55)
				button.pos:SetTextColor(0.55, 0.55, 0.55)
				button.result:SetTextColor(0.55, 0.55, 0.55)
				button.response:SetText("Duplicate")
				button.strike:Show()
			else
				button.num:SetTextColor(1, 1, 1)
				button.response:SetTextColor(1, 1, 1)
				button.roll:SetTextColor(1, 1, 1)
				button.pos:SetTextColor(1, 1, 1)
				button.result:SetTextColor(1, 1, 1)
				if listRow then
					button.name:SetTextColor(classColor(listRow.class))
				else
					button.name:SetTextColor(1, 1, 1)
				end
				if mustRoll then
					button.response:SetText("Bid - Must Roll")
					button.response:SetTextColor(1, 0.82, 0)
				else
					button.response:SetText(row.choice or "")
				end
				button.strike:Hide()
			end
			if row.noRoll then
			else
			button.roll:SetText(row.roll and tostring(row.roll) or "-")
			button.pos:SetText(row.position and tostring(row.position) or "-")
			button.result:SetText(resultText(row, chosen))
			if row.late then
				button.response:SetTextColor(1, 0.2, 0.2)
				button.roll:SetTextColor(1, 0.2, 0.2)
				button.pos:SetTextColor(1, 0.2, 0.2)
				button.result:SetTextColor(1, 0.2, 0.2)
			end
			paint(button, (not duplicate) and chosen and chosen.name == row.name, mustRoll)
			if button.mark then
				button.mark:SetShown((not duplicate) and chosen and chosen.name == row.name and true or false)
			end
			button:SetScript("OnClick", function()
				if duplicate then
					return
				end
				if not collecting and row.choice ~= "Pass" then
					SK.Session:SetOverride(row.name)
				end
			end)
			button:Show()
			end
		end
		hideFrom(liveButtons, #rows + 1)
		liveContent:SetWidth(320)
		liveContent:SetHeight(math.max(18, #rows * 18))
		local many = SK.Teams and #SK.Teams:Lists() > 1
		local listLabel = many and live.listName or ""
		if listLabel == "" then
			listLabel = nil
		end
		if modernOn() then
			local remain = math.max(0, math.ceil((live.endsAt or 0) - time()))
			if frame.listName then
				frame.listName:SetText(live.listName or "")
			end
			if collecting then
				timerText:SetText(remain .. "s")
			else
				timerText:SetText("closed")
			end
		elseif collecting then
			local remain = math.max(0, math.ceil((live.endsAt or 0) - time()))
			if listLabel then
				timerText:SetText(listLabel .. "  " .. remain .. "s")
			else
				timerText:SetText("Timer " .. remain .. "s")
			end
		elseif listLabel then
			timerText:SetText(listLabel .. "  closed")
		else
			timerText:SetText("Timer closed")
		end
	end

	local selectedItem = SK.Session:Selected()
	if selectedItem and SK.Teams then
		SK.Teams:Assign(selectedItem)
	end
	local needsList = selectedItem and SK.Teams and not selectedItem.listId and #SK.Teams:Lists() > 1
	local function rollSentence(item)
		if not item or not item.listName or item.listName == "" then
			return nil
		end
		return "Roll " .. SK.Item.Display(item) .. " for " .. item.listName .. " list."
	end
	note:SetTextColor(1, 1, 1)
	local sentence = rollSentence(live) or rollSentence(selectedItem)
	if message ~= "" then
		note:SetText(message)
	elseif sentence then
		note:SetText(sentence)
	elseif needsList then
		note:SetText("Right-click the item and pick a list.")
		else
			local sessionNote = SK.Session:Note()
			if sessionNote ~= "" then
				note:SetText(sessionNote)
			elseif modernOn() then
				note:SetText("")
			else
				note:SetText("/sk or /skf opens this window. Alt-left click an item, or shift-click one into the add box. Right-click a Waiting row, then click Award or Remove.")
			end
		end
	startBtn:SetEnabled(officer and not live and selectedItem ~= nil and not needsList)
	endBtn:SetEnabled(officer and collecting and true or false)
	awardBtn:SetEnabled(officer and live and not collecting and chosen ~= nil and true or false)
	deBtn:SetEnabled(officer and live and not collecting and true or false)
	cancelBtn:SetEnabled(officer and live and not collecting and true or false)
	lockBtn:SetEnabled(officer and not SK.Session:IsLocked() and true or false)
	blockCheck:SetChecked(SK.Gargul and SK.Gargul:BlockRollOff() and true or false)
	if modernOn() and SK.Style then
		local awardOn = officer and live and not collecting and chosen ~= nil
		SK.Style:FlatButton(awardBtn, awardOn and "primary" or "quiet")
		SK.Style:FlatButton(startBtn, "quiet")
		SK.Style:FlatButton(deBtn, "quiet")
		SK.Style:FlatButton(cancelBtn, "quiet")
		SK.Style:FlatButton(endBtn, "quiet")
		SK.Style:FlatButton(lockBtn, "quiet")
		if frame.historyBtn then
			SK.Style:FlatButton(frame.historyBtn, "quiet")
		end
		if clearWaitingBtn then
			SK.Style:FlatButton(clearWaitingBtn, "quiet")
		end
	end
end

startBtn:SetScript("OnClick", function()
	message = SK.Session:Start() or ""
	refresh()
end)
endBtn:SetScript("OnClick", function()
	message = SK.Session:EndEarly() or ""
	refresh()
end)
awardBtn:SetScript("OnClick", function()
	message = SK.Session:Award() or ""
	refresh()
end)
deBtn:SetScript("OnClick", function()
	message = SK.Session:Disenchant() or ""
	refresh()
end)
cancelBtn:SetScript("OnClick", function()
	message = SK.Session:Cancel() or ""
	refresh()
end)
lockBtn:SetScript("OnClick", function()
	if SK.Session:IsLocked() then
		return
	end
	message = SK.Session:LockRaid() or "Raid locked."
	refresh()
end)

local function acceptClearWaiting()
	local err = SK.Session:ClearWaiting()
	if err then
		message = err
	else
		message = ""
	end
	hideRemoveMenu()
	refresh()
end

StaticPopupDialogs["SKF_CLEAR_WAITING"] = {
	text = "Remove all items from Waiting?",
	button1 = "Remove all",
	button2 = "Cancel",
	OnAccept = acceptClearWaiting,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

local function dropSpecial(name)
	if not name or not UISpecialFrames then
		return
	end
	for i = #UISpecialFrames, 1, -1 do
		if UISpecialFrames[i] == name then
			table.remove(UISpecialFrames, i)
		end
	end
end

local function showClearAsk()
	local ask = frame.clearAsk
	if not ask then
		ask = CreateFrame("Frame", "SKFClearWaiting", frame, "BackdropTemplate")
		ask:SetSize(320, 118)
		ask:EnableMouse(true)
		ask:SetFrameStrata("FULLSCREEN_DIALOG")
		ask:SetClampedToScreen(true)
		local text = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		text:SetPoint("TOPLEFT", 16, -18)
		text:SetPoint("TOPRIGHT", -16, -18)
		text:SetJustifyH("CENTER")
		text:SetText("Remove all items from Waiting?")
		ask.text = text
		local cancel = CreateFrame("Button", nil, ask)
		cancel:SetSize(120, 22)
		cancel:SetPoint("BOTTOMLEFT", 16, 16)
		local cancelFace = cancel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		cancelFace:SetAllPoints()
		cancel:SetFontString(cancelFace)
		cancel:SetText("Cancel")
		cancel:SetScript("OnClick", function()
			ask:Hide()
		end)
		ask.cancel = cancel
		local accept = CreateFrame("Button", nil, ask)
		accept:SetSize(140, 22)
		accept:SetPoint("BOTTOMRIGHT", -16, 16)
		local acceptFace = accept:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		acceptFace:SetAllPoints()
		accept:SetFontString(acceptFace)
		accept:SetText("Remove all")
		accept:SetScript("OnClick", function()
			ask:Hide()
			acceptClearWaiting()
		end)
		ask.accept = accept
		ask:SetScript("OnShow", function(self)
			dropSpecial(self:GetName())
			tinsert(UISpecialFrames, self:GetName())
		end)
		ask:SetScript("OnHide", function(self)
			dropSpecial(self:GetName())
		end)
		frame.clearAsk = ask
	end
	if SK.Style then
		SK.Style:Panel(ask, true)
		SK.Style:FlatButton(ask.cancel, "quiet")
		SK.Style:FlatButton(ask.accept, "primary")
	end
	ask:SetFrameLevel((frame:GetFrameLevel() or 1) + 40)
	ask:ClearAllPoints()
	ask:SetPoint("CENTER", frame, "CENTER", 0, 40)
	ask:Show()
	ask:Raise()
end

clearWaitingBtn:SetScript("OnClick", function()
	if not SK.Session:IsOfficer() or #SK.Session:Waiting() == 0 then
		return
	end
	hideRemoveMenu()
	if modernOn() and SK.Style then
		showClearAsk()
		return
	end
	StaticPopup_Show("SKF_CLEAR_WAITING")
	for i = 1, 4 do
		local popup = _G["StaticPopup" .. i]
		if popup and popup.which == "SKF_CLEAR_WAITING" and popup:IsShown() then
			popup:SetFrameStrata("FULLSCREEN_DIALOG")
			popup:SetFrameLevel((frame:GetFrameLevel() or 1) + 40)
			popup:Raise()
		end
	end
end)

local lastLink = ""
local lastWhen = 0

local function takeItem(link)
	if type(link) ~= "string" or not SK.Session:IsOfficer() then
		return
	end
	if SK.Gargul and SK.Gargul:UseGargul() then
		return
	end
	if SK.Gargul and SK.Gargul.asking then
		SK.Gargul:Choose("skf")
	end
	if not string.find(link, "item:", 1, true) then
		return
	end
	local now = GetTime and GetTime() or time()
	if link == lastLink and (now - lastWhen) < 0.4 then
		return
	end
	lastLink = link
	lastWhen = now
	message = SK.Session:Queue(link) or ""
	SK.UI:Open("rolls")
end

local function hideSplit()
	if type(InCombatLockdown) == "function" then
		local ok, locked = pcall(InCombatLockdown)
		if not ok or (SK and SK.Secret and SK.Secret(locked)) or locked then
			return
		end
	end
	if StackSplitFrame and StackSplitFrame.Hide and StackSplitFrame.IsShown and StackSplitFrame:IsShown() then
		StackSplitFrame:Hide()
	end
end

local function shiftIntoAddBox(link)
	if type(link) ~= "string" or not string.find(link, "item:", 1, true) then
		return false
	end
	if not linkBox:IsShown() or not linkBox:HasFocus() then
		return false
	end
	if not IsShiftKeyDown() and not (IsModifiedClick and IsModifiedClick("CHATLINK")) then
		return false
	end
	local now = GetTime and GetTime() or time()
	if link == lastLink and (now - lastWhen) < 0.4 then
		hideSplit()
		return true
	end
	lastLink = link
	lastWhen = now
	linkBox:SetText(link)
	if linkHint then
		linkHint:Hide()
	end
	hideSplit()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, hideSplit)
	end
	local err = SK.Session:Queue(link)
	if err then
		message = err
		refresh()
	else
		message = ""
		linkBox:SetText("")
	end
	return true
end

local function linkFromButton(self)
	if type(self) ~= "table" then
		return nil
	end
	if type(self.itemLink) == "string" then
		return self.itemLink
	end
	if type(self.link) == "string" then
		return self.link
	end
	local bag = self.bagID
	if not bag and self.GetBagID then
		bag = self:GetBagID()
	end
	if not bag and self.GetParent and self:GetParent() then
		bag = self:GetParent():GetID()
	end
	local slot = self.slotID or (self.GetID and self:GetID())
	if self.GetItemLink then
		local ok, itemLink = pcall(self.GetItemLink, self)
		if ok and type(itemLink) == "string" then
			return itemLink
		end
	end
	if bag and slot and C_Container and C_Container.GetContainerItemInfo then
		local info = C_Container.GetContainerItemInfo(bag, slot)
		if type(info) == "table" and type(info.hyperlink) == "string" then
			return info.hyperlink
		end
	end
	if bag and slot and C_Container and C_Container.GetContainerItemLink then
		return C_Container.GetContainerItemLink(bag, slot)
	end
	if bag and slot and GetContainerItemLink then
		return GetContainerItemLink(bag, slot)
	end
	local lootSlot = self.slotIndex or slot
	if self.GetSlotIndex then
		lootSlot = self:GetSlotIndex()
	end
	if lootSlot and GetLootSlotLink then
		local lootLink = GetLootSlotLink(lootSlot)
		if lootLink then
			return lootLink
		end
	end
	return nil
end

local hooked = {}

local function altLeftClick(button)
	if not IsAltKeyDown() or IsShiftKeyDown() or IsControlKeyDown() then
		return false
	end
	if type(button) ~= "string" or button == "" then
		if GetMouseButtonClicked then
			button = GetMouseButtonClicked()
		elseif IsMouseButtonDown and IsMouseButtonDown("LeftButton") then
			button = "LeftButton"
		end
	end
	return button == "LeftButton"
end

local function hookClick(object, method)
	if type(hooksecurefunc) ~= "function" or type(object) ~= "table" or type(object[method]) ~= "function" then
		return
	end
	local key = tostring(object) .. method
	if hooked[key] then
		return
	end
	hooked[key] = true
	hooksecurefunc(object, method, function(self, button)
		if shiftIntoAddBox(linkFromButton(self)) then
			return
		end
		if altLeftClick(button) then
			takeItem(linkFromButton(self))
		end
	end)
end

local function hookPlainClick(button)
	if not button or button.skfAlt then
		return
	end
	if button.IsProtected and button:IsProtected() then
		return
	end
	button.skfAlt = true
	button:HookScript("OnClick", function(self, clicked)
		if shiftIntoAddBox(linkFromButton(self)) then
			return
		end
		if altLeftClick(clicked) then
			takeItem(linkFromButton(self))
		end
	end)
end

local function hookItemClicks()
	if type(hooksecurefunc) ~= "function" then
		return
	end
	if type(SetItemRef) == "function" and not hooked.SetItemRef then
		hooked.SetItemRef = true
		hooksecurefunc("SetItemRef", function(link, _, button)
			if altLeftClick(button) then
				takeItem(link)
			end
		end)
	end
	-- Replacing these globals taints every secure caller after the call returns.
	-- hooksecurefunc leaves the original secure.
	if type(HandleModifiedItemClick) == "function" and not hooked.HandleModifiedItemClick then
		hooked.HandleModifiedItemClick = true
		hooksecurefunc("HandleModifiedItemClick", function(link)
			if shiftIntoAddBox(link) then
				return
			end
			if altLeftClick() then
				takeItem(link)
			end
		end)
	end
	if type(ChatEdit_InsertLink) == "function" and not hooked.insertLink then
		hooked.insertLink = true
		hooksecurefunc("ChatEdit_InsertLink", function(text)
			shiftIntoAddBox(text)
		end)
	end
	if type(StackSplitFrame) == "table" and type(StackSplitFrame.OpenStackSplitFrame) == "function" and not hooked.split then
		hooked.split = true
		hooksecurefunc(StackSplitFrame, "OpenStackSplitFrame", function(_, _, parent)
			if not (linkBox:IsShown() and linkBox:HasFocus() and IsShiftKeyDown()) then
				return
			end
			shiftIntoAddBox(linkFromButton(parent))
			local function hideSplit()
				if type(InCombatLockdown) == "function" then
					local ok, locked = pcall(InCombatLockdown)
					if not ok or (SK and SK.Secret and SK.Secret(locked)) or locked then
						return
					end
				end
				if StackSplitFrame.Hide then
					StackSplitFrame:Hide()
				end
			end
			if C_Timer and C_Timer.After then
				C_Timer.After(0, hideSplit)
				return
			end
			hideSplit()
		end)
	end
	hookClick(ContainerFrameItemButtonMixin, "OnModifiedClick")
	hookClick(ContainerFrameItemButtonMixin, "OnClick")
	hookClick(LootFrameElementMixin, "OnClick")
	hookClick(LootFrameItemMixin, "OnClick")
	if type(ContainerFrameItemButton_OnModifiedClick) == "function" and not hooked.bagFunc then
		hooked.bagFunc = true
		hooksecurefunc("ContainerFrameItemButton_OnModifiedClick", function(self, button)
			if shiftIntoAddBox(linkFromButton(self)) then
				return
			end
			if altLeftClick(button) then
				takeItem(linkFromButton(self))
			end
		end)
	end
	for bag = 1, 13 do
		for slot = 1, 36 do
			hookPlainClick(_G["ContainerFrame" .. bag .. "Item" .. slot])
		end
	end
end

SK.Events:Register("PLAYER_LOGIN", hookItemClicks)
SK.Events:Register("ADDON_LOADED", hookItemClicks)
SK.Events:Register("LOOT_OPENED", function()
	hookItemClicks()
	local slots = GetNumLootItems and GetNumLootItems() or 0
	for i = 1, slots do
		local button = _G["LootButton" .. i]
		if button and not button.skfAlt and not (button.IsProtected and button:IsProtected()) then
			button.skfAlt = true
			button:HookScript("OnClick", function(self, clicked)
				local lootLink = self.link or (GetLootSlotLink and GetLootSlotLink(self:GetID() or i))
				if shiftIntoAddBox(lootLink) then
					return
				end
				if altLeftClick(clicked) then
					takeItem(lootLink)
				end
			end)
		end
		if GetLootSlotLink then
			local lootLink = GetLootSlotLink(i)
			local element = _G["LootFrameElement" .. i] or _G["LootButton" .. i]
			if element and lootLink and not element.skfAlt and not (element.IsProtected and element:IsProtected()) then
				element.skfAlt = true
				element:HookScript("OnClick", function(_, clicked)
					local lootLink = GetLootSlotLink(i)
					if shiftIntoAddBox(lootLink) then
						return
					end
					if altLeftClick(clicked) then
						takeItem(lootLink)
					end
				end)
			end
		end
	end
end)

SK.Events:On("SK_READY", refresh)
SK.Events:On("SK_SESSION", function()
	message = ""
	refresh()
end)
SK.Events:On("SK_LIST_CHANGED", function(action)
	if action == "endraid" then
		blockCheck:SetChecked(false)
	end
	if frame:IsShown() then
		refresh()
	end
end)
SK.Events:On("SK_OFFICER", function()
	if frame:IsShown() then
		refresh()
	end
end)
pcall(function()
	SK.Events:Register("GET_ITEM_INFO_RECEIVED", function()
		if frame:IsShown() then
			refresh()
		end
	end)
end)
frame:SetScript("OnHide", function()
	hideRemoveMenu()
	if StaticPopup_Hide then
		StaticPopup_Hide("SKF_CLEAR_WAITING")
	end
end)
frame:SetScript("OnShow", function()
	hookItemClicks()
	if SK.Item and SK.Item.RefreshSession then
		SK.Item.RefreshSession()
	end
	refresh()
end)
frame:SetScript("OnUpdate", function()
	if not frame:IsShown() then
		return
	end
	local live = SK.Session:Live()
	if live and (live.state == "open" or live.state == "rolloff") then
		local remain = math.max(0, math.ceil((live.endsAt or 0) - time()))
		if modernOn() then
			timerText:SetText(remain .. "s")
			if frame.listName then
				frame.listName:SetText(live.listName or "")
			end
		else
			timerText:SetText("Timer " .. remain .. "s")
		end
	end
end)

local rollsMoved = {}
local rollsReady = false
local function takeRoll(widget)
	if widget and not widget.skfCap then
		SK.Style:Capture(widget)
		rollsMoved[#rollsMoved + 1] = widget
	end
end
local function applyRolls()
	frame:SetSize(modernOn() and 640 or 576, modernOn() and 360 or 400)
	placeRollsBody()
	if not rollsReady then
		takeRoll(waitingBox)
		takeRoll(tradeBox)
		takeRoll(liveBox)
		takeRoll(left)
		takeRoll(waitingTitle)
		takeRoll(clearWaitingBtn)
		takeRoll(waitingScroll)
		takeRoll(addRow)
		takeRoll(tradeTitle)
		takeRoll(tradeScroll)
		takeRoll(right)
		takeRoll(icon)
		takeRoll(liveName)
		takeRoll(timerText)
		takeRoll(bookBtn)
		takeRoll(liveHit)
		takeRoll(deBtn)
		takeRoll(startBtn)
		takeRoll(awardBtn)
		takeRoll(cancelBtn)
		takeRoll(headerRow)
		takeRoll(liveScroll)
		takeRoll(note)
		takeRoll(endBtn)
		takeRoll(lockBtn)
		takeRoll(blockLabel)
		takeRoll(blockCheck)
		rollsReady = true
	end
	if not frame.rollLine then
		local line = right:CreateTexture(nil, "ARTWORK")
		line:SetColorTexture(1, 0.82, 0, 1)
		line:SetSize(36, 2)
		line:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -1)
		line:Hide()
		frame.rollLine = line
		local seconds = right:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		seconds:SetWidth(48)
		seconds:SetHeight(14)
		seconds:SetJustifyH("RIGHT")
		seconds:SetWordWrap(false)
		seconds:SetTextColor(1, 0.82, 0)
		seconds:SetPoint("RIGHT", bookBtn, "LEFT", -6, 0)
		seconds:Hide()
		frame.rollSeconds = seconds
		if hooksecurefunc then
			hooksecurefunc(timerText, "SetText", function(_, text)
				if frame.rollSeconds then
					frame.rollSeconds:SetText(text or "")
				end
			end)
		end
	end
	if not modernOn() or not SK.Style then
		SK.Style.parkedOn = false
		SK.Style:ReleaseParked(rollsMoved)
		frame.rollLine:Hide()
		frame.rollSeconds:Hide()
		timerText:Show()
		if frame.historyBtn then
			frame.historyBtn:Hide()
		end
		if frame.listName then
			frame.listName:Hide()
		end
		if frame.clearAsk then
			frame.clearAsk:Hide()
		end
		return
	end
	SK.Style.parkedOn = true
	timerText:Hide()
	if SK.Session and SK.Session:Live() then
		frame.rollLine:Show()
	else
		frame.rollLine:Hide()
	end
	frame.rollSeconds:Show()
	frame.rollSeconds:SetText(timerText:GetText() or "")
	SK.Style:MirrorHere(startBtn, "quiet", rollsMoved)
	SK.Style:MirrorHere(endBtn, "quiet", rollsMoved)
	SK.Style:MirrorHere(awardBtn, "quiet", rollsMoved)
	SK.Style:MirrorHere(cancelBtn, "quiet", rollsMoved)
	SK.Style:MirrorHere(deBtn, "quiet", rollsMoved)
	SK.Style:MirrorHere(lockBtn, "quiet", rollsMoved)
	SK.Style:MirrorHere(clearWaitingBtn, "quiet", rollsMoved)
	return
end
applyRolls()
SK.UI:RegisterChrome(applyRolls)
