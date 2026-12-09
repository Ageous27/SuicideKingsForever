local frame = SK.UI:CreateWindow("loot", "Loot")
frame:SetSize(480, 420)
local body = frame.body

local note = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 4, 0)
note:SetPoint("BOTTOMRIGHT", -4, 0)
note:SetJustifyH("LEFT")
note:SetText("Pick Bid, MS, OS, or Pass. You can change it until the roll ends.")

local scroll = CreateFrame("ScrollFrame", nil, body)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(440, 20)
scroll:SetScrollChild(content)
scroll:SetPoint("TOPLEFT", 0, 0)
scroll:SetPoint("BOTTOMRIGHT", 0, 18)
scroll:EnableMouseWheel(true)
scroll:SetScript("OnMouseWheel", function(self, delta)
	local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
	local nextValue = math.min(maxScroll, math.max(0, self:GetVerticalScroll() - delta * 24))
	self:SetVerticalScroll(nextValue)
end)

local CHOICES = { "Bid", "Roll", "MS", "OS", "Pass" }
local rows = {}

local function paintChoice(button, selected)
	local font = button.GetFontString and button:GetFontString()
	if not font then
		return
	end
	if selected then
		font:SetTextColor(1, 0.82, 0)
	else
		font:SetTextColor(1, 1, 1)
	end
end

local function ensureRow(index)
	local row = rows[index]
	if row then
		return row
	end
	row = CreateFrame("Frame", nil, content)
	row:SetSize(440, 28)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(22, 22)
	row.icon:SetPoint("LEFT", 2, 0)
	row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
	row.name:SetWidth(148)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row.hit = CreateFrame("Button", nil, row)
	row.hit:SetPoint("TOPLEFT", row.icon, "TOPLEFT", 0, 0)
	row.hit:SetPoint("BOTTOMRIGHT", row.name, "BOTTOMRIGHT", 0, 0)
	row.hit:RegisterForClicks("LeftButtonUp")
	row.hit:SetScript("OnEnter", function(self)
		local link = self.itemLink
		if not link or link == "" or not GameTooltip then
			return
		end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink(link)
		GameTooltip:Show()
		if SK.UI.LiftTooltip then
			SK.UI.LiftTooltip()
		end
	end)
	row.hit:SetScript("OnLeave", function()
		if GameTooltip then
			GameTooltip:Hide()
		end
	end)
	row.buttons = {}
	for i = 1, #CHOICES do
		local choice = CHOICES[i]
		local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
		button:SetSize(52, 20)
		button:SetText(choice)
		button:SetScript("OnClick", function()
			local item = row.item
			if not item or not item.id then
				return
			end
			local live = SK.Session:Live()
			local rolling = live and live.id == item.id and (live.state == "open" or live.state == "rolloff")
			if rolling and SK.UI.ChooseRoll then
				SK.UI.ChooseRoll(choice)
				return
			end
			SK.Session:SetPreselect(item.id, choice)
		end)
		row.buttons[choice] = button
	end
	rows[index] = row
	return row
end

local function itemRows()
	local list = {}
	local seen = {}
	local live = SK.Session:Live()
	if live and (live.state == "open" or live.state == "rolloff") then
		list[1] = live
		if live.id then
			seen[live.id] = true
		end
	end
	local waiting = SK.Session:Preview()
	for i = 1, #waiting do
		local item = waiting[i]
		if not item.id or not seen[item.id] then
			table.insert(list, item)
			if item.id then
				seen[item.id] = true
			end
		end
	end
	return list
end

local function refresh()
	if SK.Gargul and SK.Gargul:UseGargul() then
		frame:Hide()
		return
	end
	local items = itemRows()
	local live = SK.Session:Live()
	for i = 1, #items do
		local item = items[i]
		local row = ensureRow(i)
		row.item = item
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 0, -((i - 1) * 30))
		row:Show()
		if item.icon then
			row.icon:SetTexture(item.icon)
		else
			row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		end
		local rolling = live and live.id and item.id == live.id and (live.state == "open" or live.state == "rolloff")
		local label = SK.Item.Display(item) or item.name or "Item"
		if rolling then
			label = label .. "  (rolling)"
		end
		row.name:SetText(label)
		row.hit.itemLink = item.raw or item.link
		row.hit:SetScript("OnClick", function()
			if rolling and SK.UI.ShowRollPopup then
				SK.UI.ShowRollPopup("show")
			end
		end)
		local allowed
		if rolling then
			allowed = SK.Session:ChoicesFor(UnitName("player"))
		else
			allowed = SK.Session:ChoicesForItem(UnitName("player"), item)
		end
		local shown = {}
		for n = 1, #allowed do
			shown[allowed[n]] = true
		end
		local picked = item.id and SK.Session:Preselect(item.id) or nil
		local x = 184
		for n = 1, #CHOICES do
			local choice = CHOICES[n]
			local button = row.buttons[choice]
			if shown[choice] then
				button:ClearAllPoints()
				button:SetPoint("LEFT", x, 0)
				button:Show()
				paintChoice(button, picked == choice)
				x = x + 56
			else
				button:Hide()
			end
		end
	end
	for i = #items + 1, #rows do
		rows[i]:Hide()
	end
	content:SetHeight(math.max(20, #items * 30))
	if #items == 0 then
		note:SetText("No items waiting. They appear here when the master looter opens a corpse.")
	else
		note:SetText("Pick Bid, MS, OS, or Pass. You can change it until the roll ends.")
	end
	if scroll:GetVerticalScroll() > math.max(0, content:GetHeight() - scroll:GetHeight()) then
		scroll:SetVerticalScroll(0)
	end
end

local seenCount = 0

local function onSession()
	local waiting = SK.Session:Preview()
	local count = waiting and #waiting or 0
	local grew = count > seenCount
	seenCount = count
	if SK.Gargul and SK.Gargul:UseGargul() then
		frame:Hide()
		return
	end
	if grew then
		SK.UI:Open("loot")
	end
	if frame:IsShown() then
		refresh()
	end
end

SK.Events:On("SK_SESSION", onSession)
SK.Events:On("SK_LIST_CHANGED", function()
	if frame:IsShown() then
		refresh()
	end
end)
frame:SetScript("OnShow", refresh)
