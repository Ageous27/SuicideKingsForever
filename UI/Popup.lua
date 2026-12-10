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
bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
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
	if not frame:IsShown() then
		applyPopupLayout()
		frame:Show()
	end
	frame:Raise()
	itemText:SetText(SK.Item.ChatLink(live) or "Item")
	whoText:SetText(personLine(name))
	winningText:SetText(SK.Session:LeadingLine())
	local duration = live.duration or 15
	if duration < 1 then
		duration = 15
	end
	local remain = math.max(0, (live.endsAt or 0) - time())
	bar:SetMinMaxValues(0, duration)
	bar:SetValue(math.min(duration, remain))
	barText:SetText(math.ceil(remain) .. "s")
	local shown = {}
	for i = 1, #allowed do
		shown[allowed[i]] = true
	end
	local x = 16
	for i = 1, #order do
		local choice = order[i]
		local button = buttons[choice]
		if shown[choice] then
			button:ClearAllPoints()
			button:SetPoint("BOTTOMLEFT", x, 44)
			button:Show()
			local font = button:GetFontString()
			if font then
				if current == choice then
					font:SetTextColor(1, 0.82, 0)
				else
					font:SetTextColor(1, 1, 1)
				end
			end
			x = x + 52
		else
			button:Hide()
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
	itemText:SetText(SK.Item.ChatLink(live))
	winningText:SetText(SK.Session:LeadingLine())
end)
