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
local frame = CreateFrame("Frame", "SKFGargulChoice", UIParent, "BackdropTemplate")
frame:SetSize(460, 180)
frame:SetFrameStrata("TOOLTIP")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetBackdrop(BACKDROP)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
frame:Hide()

frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
end)

local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -18)
title:SetText("Master looter")

local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
text:SetPoint("TOPLEFT", 24, -48)
text:SetPoint("TOPRIGHT", -24, -48)
text:SetJustifyH("CENTER")
text:SetText("Gargul and Suicide Kings Forever are both installed. Which one should run loot?")

local gargulBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
local skfBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
gargulBtn:SetText("Gargul")
gargulBtn:SetSize(120, 24)
gargulBtn:SetPoint("BOTTOMLEFT", 70, 24)
skfBtn:SetSize(120, 24)
skfBtn:SetPoint("BOTTOMRIGHT", -70, 24)
skfBtn:SetText("SKF")

gargulBtn:SetScript("OnClick", function()
	SK.Gargul:Choose("gargul")
end)
skfBtn:SetScript("OnClick", function()
	SK.Gargul:Choose("skf")
end)

function SK.UI.ShowGargulChoice()
	if frame:IsShown() then
		return
	end
	frame:Show()
	frame:Raise()
end

function SK.UI.HideGargulChoice()
	frame:Hide()
end

local gargulParked = {}
local function applyGargulChoice()
	local on = modernOn()
	frame:SetSize(on and 360 or 460, on and 120 or 180)
	if on and SK.Style then
		SK.Style.parkedOn = true
		if not frame.skfModernTitle then
			local modernTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			modernTitle:SetPoint("TOPLEFT", 12, -10)
			modernTitle:SetText("Who runs loot?")
			frame.skfModernTitle = modernTitle
			local modernText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			modernText:SetPoint("TOPLEFT", 12, -32)
			modernText:SetPoint("TOPRIGHT", -12, -32)
			modernText:SetJustifyH("LEFT")
			modernText:SetText("Gargul and SKF are both installed.")
			frame.skfModernText = modernText
		end
		title:Hide()
		text:Hide()
		local g = SK.Style:MirrorHere(gargulBtn, "quiet", gargulParked)
		local s = SK.Style:MirrorHere(skfBtn, "primary", gargulParked)
		if g then
			g:ClearAllPoints()
			g:SetSize(100, 22)
			g:SetPoint("BOTTOMLEFT", 12, 12)
		end
		if s then
			s:ClearAllPoints()
			s:SetSize(130, 22)
			s:SetPoint("BOTTOMRIGHT", -12, 12)
			s:SetText("Suicide Kings")
		end
		frame.skfModernTitle:Show()
		frame.skfModernText:Show()
		SK.Style:Panel(frame, false)
	else
		frame.skfModern = false
		frame:SetBackdrop(BACKDROP)
		frame:SetBackdropColor(1, 1, 1, 1)
		frame:SetBackdropBorderColor(1, 1, 1, 1)
		if SK.Style then
			SK.Style.parkedOn = false
			SK.Style:ReleaseParked(gargulParked)
		end
		title:Show()
		text:Show()
		if frame.skfModernTitle then
			frame.skfModernTitle:Hide()
			frame.skfModernText:Hide()
		end
	end
end
applyGargulChoice()
SK.UI:RegisterChrome(applyGargulChoice)
