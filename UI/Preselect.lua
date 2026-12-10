local ORDER = { "Bid", "Roll", "MS", "OS", "Pass" }

local function modernOn()
	return SK.Style and SK.Style:On() and true or false
end

local frame = SK.UI:CreateWindow("loot", "Loot")
frame:SetSize(440, 380)
local body = frame.body

local scroll = CreateFrame("ScrollFrame", nil, body)
scroll:SetPoint("TOPLEFT", 0, 0)
scroll:SetPoint("BOTTOMRIGHT", 0, 0)
scroll:EnableMouseWheel(true)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(400, 20)
scroll:SetScrollChild(content)
scroll:SetScript("OnMouseWheel", function(self, delta)
	local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
	local nextValue = math.min(maxScroll, math.max(0, self:GetVerticalScroll() - delta * 18))
	self:SetVerticalScroll(nextValue)
end)

local awardedHead = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
awardedHead:SetPoint("TOPLEFT", 0, 0)
awardedHead:SetText("Awarded")

local pendingHead = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
pendingHead:SetText("Pending")

local awardedRows = {}
local pendingRows = {}

local function offered(item)
	local name = UnitName and UnitName("player") or ""
	local live = SK.Session and SK.Session.Live and SK.Session:Live()
	local liveId = live and SK.Preselect and SK.Preselect.ItemID and SK.Preselect:ItemID(live)
	local choices = {}
	if liveId and item and item.itemID == liveId and SK.Session.ChoicesFor then
		choices = SK.Session:ChoicesFor(name)
	elseif SK.Session and SK.Session.ChoicesForItem then
		choices = SK.Session:ChoicesForItem(name, item)
	elseif SK.Session and SK.Session.ChoicesFor then
		choices = SK.Session:ChoicesFor(name)
	end
	if #choices == 0 then
		return { "Bid", "MS", "OS", "Pass" }
	end
	local want = {}
	for i = 1, #choices do
		want[choices[i]] = true
	end
	local shown = {}
	for i = 1, #ORDER do
		if want[ORDER[i]] then
			table.insert(shown, ORDER[i])
		end
	end
	if #shown == 0 then
		return { "Bid", "MS", "OS", "Pass" }
	end
	return shown
end

local function paintPending(row)
	local selected = row.itemID and SK.Preselect and SK.Preselect:Get(row.itemID) or nil
	for i = 1, #ORDER do
		local choice = ORDER[i]
		local button = row.buttons[choice]
		local picked = selected == choice
		local face = button
		if SK.Style and modernOn() then
			face = button.skfMirror or SK.Style:MirrorHere(button, "quiet")
			if face then
				button.skfParked = true
				button:Hide()
				face:Show()
				SK.Style:FlatButton(face, "quiet")
				SK.Style:GoldOutline(face, picked)
			else
				face = button
			end
		elseif button.skfMirror then
			button.skfMirror:Hide()
			button.skfParked = nil
			button:Show()
			if SK.Style then
				SK.Style:GoldOutline(button, false)
			end
		end
		local font = face.GetFontString and face:GetFontString()
		if font and font.SetTextColor then
			if modernOn() then
				if picked then
					font:SetTextColor(1, 0.82, 0)
				else
					font:SetTextColor(0.93, 0.93, 0.95)
				end
			elseif picked then
				font:SetTextColor(1, 0.82, 0)
			else
				font:SetTextColor(1, 1, 1)
			end
		end
	end
end

local function showItemTip(owner)
	local link = owner.link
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

local function hideItemTip()
	if GameTooltip then
		GameTooltip:Hide()
	end
end

local function awardedRow(index)
	local row = awardedRows[index]
	if row then
		return row
	end
	row = CreateFrame("Frame", nil, content)
	row:SetSize(400, 16)
	row:EnableMouse(true)
	row:SetScript("OnEnter", showItemTip)
	row:SetScript("OnLeave", hideItemTip)
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.name:SetPoint("TOPLEFT", 0, 0)
	row.name:SetPoint("RIGHT", 0, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	awardedRows[index] = row
	return row
end

local function pendingRow(index)
	local row = pendingRows[index]
	if row then
		return row
	end
	row = CreateFrame("Frame", nil, content)
	row:SetSize(400, 40)
	row:EnableMouse(true)
	row:SetScript("OnEnter", showItemTip)
	row:SetScript("OnLeave", hideItemTip)
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.name:SetPoint("TOPLEFT", 0, 0)
	row.name:SetPoint("RIGHT", 0, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row.buttons = {}
	for i = 1, #ORDER do
		local choice = ORDER[i]
		local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
		button:SetSize(58, 18)
		button:SetText(choice)
		button:SetScript("OnClick", function()
			if not row.itemID or not SK.Preselect then
				return
			end
			SK.Preselect:Set(row.itemID, choice)
			paintPending(row)
			if SK.Events then
				SK.Events:Fire("SK_PRESELECT", row.itemID, choice)
			end
		end)
		row.buttons[choice] = button
	end
	pendingRows[index] = row
	return row
end

local function itemText(value, fallback)
	if type(value) == "string" and value ~= "" then
		return value
	end
	if type(fallback) == "string" and fallback ~= "" then
		return fallback
	end
	return "Item"
end

local function pendingLabel(item)
	local link = item and item.link
	if type(link) == "string" and string.find(link, "|Hitem", 1, true) then
		return link
	end
	if item and SK.Item and SK.Item.ChatLink then
		local built = SK.Item.ChatLink(item)
		if type(built) == "string" and string.find(built, "|Hitem", 1, true) then
			return built
		end
	end
	if item and type(item.name) == "string" and item.name ~= "" and not string.find(item.name, "^item:", 1) then
		return item.name
	end
	return itemText(link, item and item.name)
end

local function paint()
	local raidId = SK.Session and SK.Session.RaidId and SK.Session:RaidId()
	local awards = SK.History and SK.History.LootAwards and SK.History:LootAwards(raidId or false) or {}
	local y = -18
	if #awards == 0 then
		local row = awardedRow(1)
		row.link = nil
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 0, y)
		row.name:SetText("No awarded loot yet.")
		row:Show()
		y = y - 16
		for i = 2, #awardedRows do
			awardedRows[i].link = nil
			awardedRows[i]:Hide()
		end
	else
		for i = 1, #awards do
			local award = awards[i]
			local row = awardedRow(i)
			local label = pendingLabel(award)
			row.link = (type(label) == "string" and string.find(label, "|Hitem", 1, true)) and label or award.link
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 0, y)
			row.name:SetText(label .. "  " .. (award.winner or "") .. "  " .. (award.how or ""))
			row:Show()
			y = y - 16
		end
		for i = #awards + 1, #awardedRows do
			awardedRows[i].link = nil
			awardedRows[i]:Hide()
		end
	end
	y = y - 8
	pendingHead:ClearAllPoints()
	pendingHead:SetPoint("TOPLEFT", 0, y)
	y = y - 18
	local items = SK.Session and SK.Session.PendingItems and SK.Session:PendingItems() or {}
	if #items == 0 then
		local row = pendingRow(1)
		row.itemID = nil
		row.link = nil
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 0, y)
		row.name:SetText("No pending loot.")
		for n = 1, #ORDER do
			row.buttons[ORDER[n]]:Hide()
		end
		row:Show()
		y = y - 18
		for i = 2, #pendingRows do
			pendingRows[i].itemID = nil
			pendingRows[i]:Hide()
		end
	else
		for i = 1, #items do
			local item = items[i]
			local row = pendingRow(i)
			local label = pendingLabel(item)
			row.itemID = item.itemID
			row.link = (type(label) == "string" and string.find(label, "|Hitem", 1, true)) and label or item.link
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 0, y)
			row.name:SetText(label)
			local choices = offered(item)
			local want = {}
			for n = 1, #choices do
				want[choices[n]] = true
			end
			local x = 0
			for n = 1, #ORDER do
				local choice = ORDER[n]
				local button = row.buttons[choice]
				if want[choice] then
					button:ClearAllPoints()
					button:SetPoint("TOPLEFT", x, -16)
					button:Show()
					x = x + 64
				else
					button:Hide()
				end
			end
			paintPending(row)
			row:Show()
			y = y - 42
		end
		for i = #items + 1, #pendingRows do
			pendingRows[i].itemID = nil
			pendingRows[i].link = nil
			pendingRows[i]:Hide()
		end
	end
	content:SetHeight(math.max(40, -y + 8))
end

frame:SetScript("OnShow", function()
	paint()
	frame:Raise()
end)

local function refreshIfShown()
	if frame:IsShown() then
		paint()
	end
end

SK.Events:Register("LOOT_OPENED", refreshIfShown)
SK.Events:Register("LOOT_READY", refreshIfShown)
SK.Events:Register("LOOT_SLOT_CHANGED", refreshIfShown)
SK.Events:Register("LOOT_SLOT_CLEARED", refreshIfShown)
SK.Events:Register("LOOT_CLOSED", refreshIfShown)
SK.Events:On("SK_SESSION", refreshIfShown)
SK.Events:On("SK_HISTORY", refreshIfShown)
SK.Events:On("SK_PRESELECT", refreshIfShown)

local function applyLoot()
	if frame:IsShown() then
		paint()
		return
	end
	for i = 1, #pendingRows do
		paintPending(pendingRows[i])
	end
end
applyLoot()
SK.UI:RegisterChrome(applyLoot)
