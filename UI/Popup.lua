local BACKDROP = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

local frame = CreateFrame("Frame", "SKFRaiderPopup", UIParent, "BackdropTemplate")
frame:SetSize(286, 161)
frame:SetFrameStrata("FULLSCREEN_DIALOG")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
local function popupPoint()
	local saved = SKDB and SKDB.layout and SKDB.layout.popup
	if type(saved) == "table" and saved.point then
		return saved.point, saved.rel or "CENTER", saved.x or 0, saved.y or 0
	end
	return "CENTER", "CENTER", 0, 0
end

local function applyPopupLayout()
	local point, rel, x, y = popupPoint()
	frame:SetUserPlaced(false)
	frame:ClearAllPoints()
	local ok = pcall(frame.SetPoint, frame, point, UIParent, rel or "CENTER", x or 0, y or 0)
	if not ok then
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
end

local function rememberPopupLayout()
	if type(SKDB) ~= "table" then
		return
	end
	local point, _, rel, x, y = frame:GetPoint(1)
	if not point then
		return
	end
	SKDB.layout = SKDB.layout or {}
	SKDB.layout.popup = {
		point = point,
		rel = rel or "CENTER",
		x = x or 0,
		y = y or 0,
	}
	applyPopupLayout()
end

frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	rememberPopupLayout()
end)
frame:SetBackdrop(BACKDROP)
applyPopupLayout()
frame:Hide()
tinsert(UISpecialFrames, frame:GetName())

local function modernOn()
	return SK.Style and SK.Style:On() and true or false
end

local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -2, -2)

local itemButton = CreateFrame("Button", nil, frame)
itemButton:SetSize(231, 15)
itemButton:SetPoint("TOP", 0, -16)
itemButton:RegisterForClicks("LeftButtonUp")
local itemText = itemButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
itemText:SetAllPoints()
itemText:SetJustifyH("CENTER")
itemText:SetText("Item")

local function showPopupItem(owner)
	local live = SK.Session:Live()
	local link = live and SK.Item.ChatLink(live)
	if type(link) ~= "string" or not string.find(link, "item:", 1, true) or not GameTooltip then
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then
		GameTooltip:Show()
		if SK.UI and SK.UI.LiftTooltip then
			SK.UI.LiftTooltip()
		end
	else
		GameTooltip:Hide()
	end
end

itemButton:SetScript("OnEnter", showPopupItem)
itemButton:SetScript("OnLeave", function()
	if GameTooltip then
		GameTooltip:Hide()
	end
end)
itemButton:SetScript("OnClick", function()
	local live = SK.Session:Live()
	local link = live and SK.Item.ChatLink(live)
	if type(link) ~= "string" or not string.find(link, "|Hitem", 1, true) then
		return
	end
	if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_GetActiveWindow then
		local edit = ChatEdit_GetActiveWindow()
		if edit and edit.Insert then
			edit:Insert(link)
		end
	end
end)

local whoText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
whoText:SetPoint("TOP", itemText, "BOTTOM", 0, -5)
whoText:SetWidth(231)
whoText:SetJustifyH("CENTER")

local barBack = frame:CreateTexture(nil, "BACKGROUND")
barBack:SetColorTexture(0.15, 0.12, 0.05, 0.9)
barBack:SetPoint("TOP", whoText, "BOTTOM", 0, -8)
barBack:SetSize(190, 12)

local bar = CreateFrame("StatusBar", nil, frame)
bar:SetPoint("TOPLEFT", barBack, "TOPLEFT", 1, -1)
bar:SetPoint("BOTTOMRIGHT", barBack, "BOTTOMRIGHT", -1, 1)
bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
bar:SetStatusBarColor(1, 0.82, 0)
bar:SetMinMaxValues(0, 15)
bar:SetValue(15)

local barText = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
barText:SetPoint("CENTER", barBack, "CENTER", 0, 0)
barText:SetText("15s")

local footnote = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
footnote:SetPoint("BOTTOM", 0, 28)
footnote:SetWidth(260)
footnote:SetJustifyH("CENTER")
footnote:SetText("Pick a response. You can change it until the roll ends.")

local winningText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
winningText:SetPoint("BOTTOM", 0, 10)
winningText:SetWidth(260)
winningText:SetJustifyH("CENTER")
winningText:SetTextColor(1, 0.82, 0)
winningText:SetText("")

local buttons = {}
local order = { "Bid", "Roll", "MS", "OS", "Pass" }
local current = nil
local applied = nil

local function popupLeaderLine()
	local view = SK.Session.LeaderView and SK.Session:LeaderView()
	if not view then
		return "No bids yet."
	end
	local name = view.name or ""
	if SK.Style and SK.Style.ColorName then
		name = SK.Style:ColorName(view.name, view.class)
	end
	if view.choice == "Bid" then
		local where = view.detail or ""
		if where == "" then
			where = "unseeded"
		elseif where ~= "unseeded" then
			where = "position " .. where
		end
		return name .. "  ·  Bid  ·  " .. where
	end
	if view.choice == "MS" or view.choice == "OS" or view.choice == "Roll" then
		local num = (view.detail and view.detail ~= "") and view.detail or "—"
		return name .. "  ·  " .. view.choice .. "  ·  " .. num
	end
	return name .. "  ·  " .. (view.choice or "")
end

local function choiceLine(choice, roll)
	local text = "Your choice: " .. tostring(choice or "")
	if roll then
		text = text .. " " .. tostring(roll)
	end
	return text .. ". You can change it until the roll ends."
end

local function unlockButtons()
	for i = 1, #order do
		local button = buttons[order[i]]
		if button then
			button:Enable()
		end
	end
end

local function sendChoice(choice)
	local live = SK.Session:Live()
	local open = live and (live.state == "open" or live.state == "rolloff") and time() <= (live.endsAt or 0)
	if not open then
		return
	end
	local allowed = SK.Session:ChoicesFor(UnitName("player"))
	local ok = false
	for i = 1, #allowed do
		if allowed[i] == choice then
			ok = true
		end
	end
	if not ok then
		return
	end
	if current == choice and applied == frame.token then
		return
	end
	local replacing = current ~= nil and current ~= choice
	current = choice
	applied = frame.token
	local id = SK.Preselect and SK.Preselect.ItemID and SK.Preselect:ItemID(live)
	if id and SK.Preselect.Set then
		SK.Preselect:Set(id, choice)
	end
	footnote:SetText(choiceLine(choice))
	if choice == "MS" or choice == "OS" or choice == "Roll" then
		if SK.Chat and SK.Chat.RollFor then
			SK.Chat:RollFor(choice, replacing)
		end
		return
	end
	local name = SK.ShortName(UnitName("player"))
	local row
	if choice == "Bid" then
		local live = SK.Session:Live()
		if live and live.listId and SK.Teams and SK.Teams.Row then
			row = SK.Teams:Row(live.listId, name)
		else
			row = SK.List:Find(name)
		end
		local unseeded = row and not row.pug and not row.position
		local where = unseeded and "unseeded" or (row and row.position)
		if where and SK.Chat and SK.Chat.AnnounceBid then
			SK.Chat:AnnounceBid(row and row.name or name, where)
		end
		if (unseeded or SK.Session:PugInRaid()) and SK.Chat and SK.Chat.RollFor then
			SK.Chat:RollFor("Bid")
			return
		end
	end
	if SK.Chat and SK.Chat.CancelPendingRoll then
		SK.Chat:CancelPendingRoll()
	end
	local hint = nil
	if choice == "Bid" and row and not row.pug then
		hint = row.position and tostring(row.position) or "unseeded"
	end
	local who = row and row.name or name
	local source = replacing and "change" or "popup"
	if SK.Session:IsOfficer() then
		SK.Session:Respond(who, choice, nil, source, hint)
	elseif SK.Sync and SK.Sync.SendResponse then
		SK.Sync:SendResponse(choice, nil, who, replacing)
	end
end

for i = 1, #order do
	local choice = order[i]
	local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	button:SetSize(46, 16)
	button:SetText(choice)
	button:SetScript("OnClick", function()
		if SK.UI and SK.UI.ChooseRoll then
			SK.UI.ChooseRoll(choice)
			return
		end
		sendChoice(choice)
	end)
	buttons[choice] = button
end

local function personLine(name)
	name = SK.ShortName(name or "")
	if name == "" then
		name = "You"
	end
	local row = SK.List:Find(name)
	if not row then
		return name
	end
	if row.pug then
		return row.name .. ", " .. (row.class or "") .. ", pug / fill"
	end
	if not row.position then
		return row.name .. ", " .. (row.class or "") .. ", unseeded"
	end
	return row.name .. ", " .. (row.class or "") .. ", position " .. row.position
end

local function liveToken(live)
	if not live then
		return nil
	end
	return table.concat({
		live.nonce or "",
		live.state or "",
		tostring(live.endsAt or 0),
		live.listId or "",
		live.raw or live.link or live.name or "",
	}, "\031")
end

close:HookScript("OnClick", function()
	frame.dismissed = frame.token
end)

local function paintTimerLine(remain, duration)
	local line = frame.timerLine
	if not line then
		return
	end
	local total = tonumber(duration) or 15
	if total < 1 then
		total = 15
	end
	local left = tonumber(remain) or 0
	if left < 0 then
		left = 0
	elseif left > total then
		left = total
	end
	local full = (frame:GetWidth() or 300) - 16
	if full < 8 then
		full = 8
	end
	line:SetWidth(math.max(1, math.floor(full * left / total + 0.5)))
end

local function refresh(reason)
	if SK.Gargul and SK.Gargul:UseGargul() then
		frame:Hide()
		return
	end
	local live = SK.Session:Live()
	local name = UnitName("player")
	local open = live and (live.state == "open" or live.state == "rolloff") and time() <= (live.endsAt or 0)
	local allowed = open and SK.Session:ChoicesFor(name) or {}
	local token = liveToken(live)
	local officerStarting = reason == "start" and SK.Session:IsOfficer()
	local show = open and token ~= frame.dismissed and (#allowed > 0 or officerStarting)
	frame.hadChoices = open and #allowed > 0 and true or false
	if not show then
		if frame:IsShown() and not open then
			frame:Hide()
		end
		return
	end
	local preset = open and SK.Preselect and SK.Preselect.ForLive and SK.Preselect:ForLive(live) or nil
	local presetOk = false
	for i = 1, #allowed do
		if allowed[i] == preset then
			presetOk = true
		end
	end
	if frame.token ~= token then
		current = nil
		applied = nil
		unlockButtons()
		if presetOk then
			current = preset
		end
		if #allowed == 0 then
			footnote:SetText("You are not eligible to roll on this list.")
		elseif current then
			footnote:SetText(choiceLine(current))
		else
			footnote:SetText("Pick a response. You can change it until the roll ends.")
		end
	end
	frame.token = token
	if presetOk and applied ~= token then
		sendChoice(preset)
	end
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	local rolls = _G.SKFrolls
	local level = 200
	if rolls and rolls.GetFrameLevel then
		level = (rolls:GetFrameLevel() or 1) + 50
	end
	if frame.SetFrameLevel then
		frame:SetFrameLevel(level)
	end
	if not frame:IsShown() then
		applyPopupLayout()
		frame:Show()
	end
	frame:Raise()
	itemText:SetText(SK.Item.ChatLink(live) or "Item")
	whoText:SetText(personLine(name))
	if modernOn() then
		winningText:SetText(popupLeaderLine())
		if frame.itemIcon then
			frame.itemIcon:SetTexture(live.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
		end
	else
		winningText:SetText(SK.Session:LeadingLine())
	end
	local duration = live.duration or 15
	if duration < 1 then
		duration = 15
	end
	local remain = math.max(0, (live.endsAt or 0) - time())
	bar:SetMinMaxValues(0, duration)
	bar:SetValue(math.min(duration, remain))
	barText:SetText(math.ceil(remain) .. "s")
	paintTimerLine(remain, duration)
	local shown = {}
	for i = 1, #allowed do
		shown[allowed[i]] = true
	end
	local shownOrder = {}
	for i = 1, #order do
		if shown[order[i]] then
			table.insert(shownOrder, order[i])
		end
	end
	local x = 16
	local gap = 6
	local buttonW = 46
	local buttonY = 44
	if modernOn() then
		local count = #shownOrder
		if count < 1 then
			count = 1
		end
		local inner = (frame:GetWidth() or 300) - 16
		buttonW = math.floor((inner - gap * (count - 1)) / count)
		if buttonW < 36 then
			buttonW = 36
		end
		x = 8
		buttonY = 26
	end
	for i = 1, #order do
		local choice = order[i]
		local button = buttons[choice]
		if shown[choice] then
			if modernOn() and SK.Style then
				local mirror = button.skfMirror or SK.Style:Adopt(button, frame)
				if mirror then
					button.skfParked = true
					button:Hide()
					mirror:ClearAllPoints()
					mirror:SetSize(buttonW, 22)
					mirror:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, buttonY)
					mirror:Show()
					SK.Style:FlatButton(mirror, "quiet")
					SK.Style:GoldOutline(mirror, current == choice)
				end
			else
				if button.skfMirror then
					button.skfMirror:Hide()
				end
				button.skfParked = nil
				button:ClearAllPoints()
				button:SetPoint("BOTTOMLEFT", x, buttonY)
				button:Show()
				local font = button.GetFontString and button:GetFontString()
				if font then
					if current == choice then
						font:SetTextColor(1, 0.82, 0)
					else
						font:SetTextColor(1, 1, 1)
					end
				end
			end
			x = x + (modernOn() and (buttonW + gap) or 52)
		else
			button:Hide()
			if button.skfMirror then
				button.skfMirror:Hide()
			end
		end
	end
end

SK.UI = SK.UI or {}
function SK.UI.ShowRollPopup(reason)
	refresh(reason or "start")
end

function SK.UI.ChooseRoll(choice)
	sendChoice(choice)
	refresh("choose")
end

SK.Events:On("SK_READY", applyPopupLayout)
SK.Events:On("SK_OWN_ROLL", function(choice, roll)
	if current == choice and roll then
		footnote:SetText(choiceLine(choice, roll))
	end
end)
SK.Events:On("SK_PRESELECT", function(id, choice)
	local live = SK.Session:Live()
	local liveId = live and SK.Preselect and SK.Preselect.ItemID and SK.Preselect:ItemID(live)
	if not liveId or liveId ~= id then
		return
	end
	if live.state ~= "open" and live.state ~= "rolloff" then
		return
	end
	if time() > (live.endsAt or 0) then
		return
	end
	sendChoice(choice)
	refresh("preselect")
end)
SK.Events:On("SK_SESSION", refresh)
SK.Events:On("SK_LIST_CHANGED", function()
	refresh("list")
end)
frame:SetScript("OnUpdate", function()
	if not frame:IsShown() then
		return
	end
	local live = SK.Session:Live()
	if not live or time() > (live.endsAt or 0) then
		frame:Hide()
		current = nil
		applied = nil
		footnote:SetText("Pick a response. You can change it until the roll ends.")
		return
	end
	local duration = live.duration or 15
	local remain = math.max(0, (live.endsAt or 0) - time())
	bar:SetMinMaxValues(0, math.max(1, duration))
	bar:SetValue(math.min(duration, remain))
	barText:SetText(math.ceil(remain) .. "s")
	paintTimerLine(remain, duration)
	if modernOn() and frame.seconds then
		frame.seconds:SetText(math.ceil(remain) .. "s")
	end
	itemText:SetText(SK.Item.ChatLink(live))
	if modernOn() then
		winningText:SetText(popupLeaderLine())
		if frame.itemIcon then
			frame.itemIcon:SetTexture(live.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
		end
	else
		winningText:SetText(SK.Session:LeadingLine())
	end
end)

local popupMoved = {}
local popupReady = false
local popupDressed = false
local function takePopup(widget)
	if widget and not widget.skfCap then
		SK.Style:Capture(widget)
		popupMoved[#popupMoved + 1] = widget
	end
end
local function applyPopupChrome()
	if not popupReady then
		takePopup(itemButton)
		takePopup(bar)
		takePopup(winningText)
		takePopup(close)
		takePopup(whoText)
		takePopup(footnote)
		takePopup(barBack)
		takePopup(barText)
		for i = 1, #order do
			takePopup(buttons[order[i]])
		end
		popupReady = true
	end
	local on = modernOn()
	frame:SetSize(on and 300 or 286, on and 90 or 161)
	if not on or not SK.Style then
		frame.skfModern = false
		frame:SetBackdrop(BACKDROP)
		frame:SetBackdropColor(1, 1, 1, 1)
		frame:SetBackdropBorderColor(1, 1, 1, 1)
		SK.Style.parkedOn = false
		for i = 1, #order do
			local button = buttons[order[i]]
			if button.skfMirror then
				button.skfMirror:Hide()
			end
			button.skfParked = nil
			SK.Style:GoldOutline(button, false)
		end
		if frame.skfX then
			frame.skfX:Hide()
		end
		if frame.itemIcon then
			frame.itemIcon:Hide()
		end
		if frame.seconds then
			frame.seconds:Hide()
		end
		if frame.modernName then
			frame.modernName:Hide()
		end
		if frame.modernLead then
			frame.modernLead:Hide()
		end
		if frame.timerLine then
			frame.timerLine:Hide()
		end
		itemButton:Show()
		close:Show()
		whoText:Show()
		footnote:Show()
		bar:Show()
		barBack:Show()
		barText:Show()
		winningText:Show()
		return
	end
	SK.Style.parkedOn = true
	if not popupDressed then
		SK.Style:Dress(frame)
		popupDressed = true
	else
		SK.Style:Panel(frame, false)
	end
	if not frame.skfX then
		local xbtn = CreateFrame("Button", nil, frame)
		xbtn:SetSize(12, 12)
		xbtn:SetPoint("TOPRIGHT", -6, -6)
		local mark = xbtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		mark:SetPoint("CENTER")
		mark:SetText("×")
		xbtn:SetFontString(mark)
		xbtn:SetScript("OnClick", function()
			frame.dismissed = frame.token
			frame:Hide()
		end)
		frame.skfX = xbtn
		local icon = frame:CreateTexture(nil, "ARTWORK")
		icon:SetSize(16, 16)
		icon:SetPoint("TOPLEFT", 8, -6)
		icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		frame.itemIcon = icon
		local seconds = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		seconds:SetPoint("RIGHT", xbtn, "LEFT", -4, 0)
		seconds:SetJustifyH("RIGHT")
		seconds:SetText("")
		frame.seconds = seconds
	end
	if not frame.modernName then
		local name = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		name:SetPoint("LEFT", frame.itemIcon, "RIGHT", 6, 0)
		name:SetPoint("RIGHT", frame.seconds, "LEFT", -6, 0)
		name:SetJustifyH("LEFT")
		name:SetWordWrap(false)
		name:SetHeight(16)
		frame.modernName = name
		local lead = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		lead:SetPoint("BOTTOMLEFT", 8, 6)
		lead:SetPoint("BOTTOMRIGHT", -8, 6)
		lead:SetJustifyH("LEFT")
		lead:SetTextColor(0.93, 0.93, 0.95)
		frame.modernLead = lead
		local line = frame:CreateTexture(nil, "ARTWORK")
		line:SetColorTexture(1, 0.82, 0, 1)
		line:SetSize(268, 2)
		line:SetPoint("TOPLEFT", frame.itemIcon, "BOTTOMLEFT", 0, -3)
		frame.timerLine = line
		if hooksecurefunc then
			hooksecurefunc(itemText, "SetText", function(_, text)
				if frame.modernName then
					frame.modernName:SetText(text or "")
				end
			end)
			hooksecurefunc(winningText, "SetText", function(_, text)
				if frame.modernLead then
					frame.modernLead:SetText(text or "")
				end
			end)
			hooksecurefunc(barText, "SetText", function(_, text)
				if frame.seconds then
					frame.seconds:SetText(text or "")
				end
			end)
		end
	end
	frame.skfX:Show()
	frame.itemIcon:Show()
	frame.seconds:Show()
	frame.seconds:SetTextColor(1, 0.82, 0)
	frame.seconds:SetText(barText:GetText() or "")
	frame.modernName:Show()
	frame.modernName:SetText(itemText:GetText() or "")
	frame.modernLead:Show()
	frame.modernLead:SetText(winningText:GetText() or "")
	frame.timerLine:Show()
	close:Hide()
	whoText:Hide()
	footnote:Hide()
	bar:Hide()
	barBack:Hide()
	barText:Hide()
	itemButton:Hide()
	winningText:Hide()
end
applyPopupChrome()
SK.UI:RegisterChrome(applyPopupChrome)
