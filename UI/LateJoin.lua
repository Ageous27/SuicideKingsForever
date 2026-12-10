local BACKDROP = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

local function modernOn()
	return SK.Style and SK.Style:On() and true or false
end
local frame = CreateFrame("Frame", "SKFLateJoin", UIParent, "BackdropTemplate")
frame:SetSize(460, 260)
frame:SetFrameStrata("TOOLTIP")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetBackdrop(BACKDROP)
frame:Hide()
tinsert(UISpecialFrames, frame:GetName())

local function savedPoint()
	local saved = SKDB and SKDB.layout and SKDB.layout.latejoin
	if type(saved) == "table" and saved.point then
		return saved.point, saved.rel or "CENTER", saved.x or 0, saved.y or 0
	end
	return "CENTER", "CENTER", 0, 0
end

local function applyPoint()
	local point, rel, x, y = savedPoint()
	frame:SetUserPlaced(false)
	frame:ClearAllPoints()
	frame:SetPoint(point, UIParent, rel, x, y)
end

local function rememberPoint()
	if type(SKDB) ~= "table" then
		return
	end
	local point, _, rel, x, y = frame:GetPoint(1)
	if not point then
		return
	end
	SKDB.layout = SKDB.layout or {}
	SKDB.layout.latejoin = {
		point = point,
		rel = rel or "CENTER",
		x = x or 0,
		y = y or 0,
	}
	applyPoint()
end

frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	rememberPoint()
end)
applyPoint()

local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -18)
title:SetText("Late join")

local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
text:SetPoint("TOPLEFT", 24, -48)
text:SetPoint("TOPRIGHT", -24, -48)
text:SetJustifyH("CENTER")
text:SetJustifyV("TOP")
text:SetWordWrap(true)
text:SetHeight(150)

local yesBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
local noBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
yesBtn:SetSize(90, 24)
yesBtn:SetPoint("BOTTOMLEFT", 80, 24)
yesBtn:SetText("Yes")
noBtn:SetSize(90, 24)
noBtn:SetPoint("BOTTOMRIGHT", -80, 24)
noBtn:SetText("No")

local function current()
	local queue = SK.Saved:Session().pendingJoins
	if type(queue) ~= "table" then
		return nil
	end
	return queue[1]
end

local function positionText(entry)
	if SK.Teams then
		return SK.Teams:PositionLine(entry.name)
	end
	if not entry.onList then
		return "not on the core list"
	end
	if not entry.position then
		return "unseeded"
	end
	return "stored position " .. tostring(entry.position)
end

local function refresh()
	if not SK.Session:IsOfficer() then
		frame:Hide()
		return
	end
	local entry = current()
	if not entry then
		frame:Hide()
		return
	end
	local when = date("%H:%M:%S", entry.joinedAt or time())
	local waiting = #(SK.Saved:Session().pendingJoins or {})
	local extra = ""
	if waiting > 1 then
		extra = "\n" .. tostring(waiting - 1) .. " more waiting."
	end
	text:SetText(entry.name .. " joined at " .. when .. ".\n" .. positionText(entry) .. ".\nAllow them to bid and roll?" .. extra)
	if not frame:IsShown() then
		applyPoint()
		frame:Show()
	end
	frame:Raise()
end

yesBtn:SetScript("OnClick", function()
	SK.Session:AnswerJoin(true)
end)
noBtn:SetScript("OnClick", function()
	SK.Session:AnswerJoin(false)
end)

SK.Events:On("SK_JOIN", refresh)
SK.Events:On("SK_READY", refresh)
SK.Events:On("SK_OFFICER", refresh)

local lateParked = {}
local function applyLateJoin()
	local on = modernOn()
	frame:SetSize(on and 360 or 460, on and 132 or 260)
	if on and SK.Style then
		SK.Style.parkedOn = true
		if not frame.skfModernTitle then
			local modernTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			modernTitle:SetPoint("TOPLEFT", 12, -10)
			modernTitle:SetText("Late join")
			frame.skfModernTitle = modernTitle
			local modernText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			modernText:SetPoint("TOPLEFT", 12, -32)
			modernText:SetPoint("TOPRIGHT", -12, -32)
			modernText:SetJustifyH("LEFT")
			modernText:SetJustifyV("TOP")
			modernText:SetWordWrap(true)
			modernText:SetHeight(48)
			frame.skfModernText = modernText
			if hooksecurefunc then
				hooksecurefunc(text, "SetText", function(_, value)
					if frame.skfModernText then
						frame.skfModernText:SetText(value or "")
					end
				end)
			end
		end
		title:Hide()
		text:Hide()
		frame.skfModernTitle:Show()
		frame.skfModernText:Show()
		frame.skfModernText:SetText(text:GetText() or "")
		local yesM = SK.Style:MirrorHere(yesBtn, "primary", lateParked)
		local noM = SK.Style:MirrorHere(noBtn, "quiet", lateParked)
		if yesM then
			yesM:ClearAllPoints()
			yesM:SetSize(150, 22)
			yesM:SetPoint("BOTTOMRIGHT", -12, 10)
			yesM:SetText("Yes, they can bid")
		end
		if noM then
			noM:ClearAllPoints()
			noM:SetSize(70, 22)
			noM:SetPoint("BOTTOMLEFT", 12, 10)
			noM:SetText("No")
		end
		SK.Style:Panel(frame, false)
	else
		frame.skfModern = false
		frame:SetBackdrop(BACKDROP)
		frame:SetBackdropColor(1, 1, 1, 1)
		frame:SetBackdropBorderColor(1, 1, 1, 1)
		if SK.Style then
			SK.Style.parkedOn = false
			SK.Style:ReleaseParked(lateParked)
		end
		title:Show()
		text:Show()
		if frame.skfModernTitle then
			frame.skfModernTitle:Hide()
			frame.skfModernText:Hide()
		end
	end
end
applyLateJoin()
SK.UI:RegisterChrome(applyLateJoin)
