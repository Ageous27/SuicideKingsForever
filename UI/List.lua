local frame = SK.UI:CreateWindow("list", "List")
local function modernOn()
	return SK.Style and SK.Style:On() and true or false
end
frame:SetSize(740, 588)
local moreOpen = false
local showMoreLists
local refresh
local listRoot = CreateFrame("Frame", nil, frame.body)
listRoot:SetPoint("TOPLEFT", 0, -28)
listRoot:SetPoint("BOTTOMRIGHT", 0, 0)
local body = listRoot

local teamBar = CreateFrame("Button", nil, frame.body, "UIPanelButtonTemplate")
teamBar:SetSize(180, 22)
teamBar:SetPoint("TOPLEFT", 4, 2)
teamBar:SetText("Team")
teamBar:SetScript("OnClick", function(self)
	if SK.Session:IsOfficer() and SK.Session:IsLocked() then
		return
	end
	local teams = SK.Teams:Catalog()
	local rows = {}
	for i = 1, #teams do
		local entry = teams[i]
		table.insert(rows, {
			label = entry.name,
			fn = function()
				local err = SK.Teams:SelectTeam(entry.id)
				if err then
					SK.Print(err)
				end
			end,
		})
	end
	if #rows > 0 then
		SK.UI:Pick(self, rows)
	end
end)

local listPick = CreateFrame("Button", nil, frame.body, "UIPanelButtonTemplate")
listPick:SetSize(160, 22)
listPick:SetPoint("LEFT", teamBar, "RIGHT", 8, 0)
listPick:SetText("All Lists")
listPick:SetScript("OnClick", function(self)
	local rows = {
		{
			label = "All Lists",
			fn = function()
				SK.UI.viewListId = nil
				refresh()
			end,
		},
	}
	local lists = SK.Teams:Lists()
	for i = 1, #lists do
		local entry = lists[i]
		table.insert(rows, {
			label = entry.name,
			fn = function()
				SK.UI.viewListId = entry.id
				refresh()
			end,
		})
	end
	SK.UI:Pick(self, rows)
end)

local you = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
you:SetPoint("TOPLEFT", 4, -2)
you:SetPoint("TOPRIGHT", -4, -2)
you:SetJustifyH("LEFT")

local summary = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
summary:SetPoint("TOPLEFT", you, "BOTTOMLEFT", 0, -2)
summary:SetPoint("TOPRIGHT", you, "BOTTOMRIGHT", 0, -2)
summary:SetJustifyH("LEFT")

local scroll = CreateFrame("ScrollFrame", nil, body)
scroll:SetPoint("TOPLEFT", 0, -36)
scroll:SetPoint("BOTTOMRIGHT", -8, 56)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(430, 20)
scroll:SetScrollChild(content)
scroll:EnableMouseWheel(true)
scroll:SetScript("OnMouseWheel", function(self, delta)
	local height = content:GetHeight()
	local view = self:GetHeight()
	local maxScroll = math.max(0, height - view)
	local nextValue = math.min(maxScroll, math.max(0, self:GetVerticalScroll() - delta * 18))
	self:SetVerticalScroll(nextValue)
end)

local buttons = {}
local message = ""

local notice = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
notice:SetTextColor(1, 0.3, 0.3)
notice:SetPoint("BOTTOMLEFT", 4, 30)
notice:SetPoint("BOTTOMRIGHT", -4, 30)
notice:SetJustifyH("LEFT")
notice:SetHeight(16)

local function classColor(class)
	local file = SK.CLASS_FILE[class]
	local colors = RAID_CLASS_COLORS
	local color = file and colors and colors[file]
	if color then
		return color.r, color.g, color.b
	end
	return 1, 1, 1
end

local function rowButton(index)
	local button = buttons[index]
	if button then
		return button
	end
	button = CreateFrame("Button", nil, content)
	button:SetSize(680, 18)
	button:SetPoint("TOPLEFT", 0, -((index - 1) * 18))
	button.bg = button:CreateTexture(nil, "BACKGROUND")
	button.bg:SetAllPoints()
	button.pos = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	button.pos:SetPoint("LEFT", 4, 0)
	button.pos:SetWidth(36)
	button.pos:SetJustifyH("RIGHT")
	button.name = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	button.name:SetPoint("LEFT", 64, 0)
	button.name:SetWidth(200)
	button.name:SetJustifyH("LEFT")
	button.class = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	button.class:SetPoint("LEFT", 272, 0)
	button.class:SetWidth(140)
	button.class:SetJustifyH("LEFT")
	button.status = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	button.status:SetPoint("LEFT", 420, 0)
	button.status:SetWidth(240)
	button.status:SetJustifyH("LEFT")
	buttons[index] = button
	return button
end

local controls = CreateFrame("Frame", nil, body)
controls:SetPoint("BOTTOMLEFT", 0, 0)
controls:SetPoint("BOTTOMRIGHT", 0, 0)
controls:SetHeight(28)

local function makeButton(text, width, x, y)
	local button = CreateFrame("Button", nil, controls, "UIPanelButtonTemplate")
	button:SetSize(width, 22)
	button:SetPoint("BOTTOMLEFT", x, y)
	button:SetText(text)
	return button
end

local endBtn = makeButton("End raid", 80, 0, 0)
local unlockBtn = makeButton("Unlock raid", 110, 88, 0)
unlockBtn:Hide()

local setupHold = {}
local setupError = ""
local setupTeam = nil
local importedText = nil
local notePaste
local applyTeamName

local setup = CreateFrame("Frame", nil, frame.body)
setup:SetPoint("TOPLEFT", 0, 0)
setup:SetPoint("BOTTOMRIGHT", 0, 0)
setup:SetFrameLevel((listRoot:GetFrameLevel() or 1) + 5)
setup:Hide()

local setupIntro = setup:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
setupIntro:SetPoint("TOPLEFT", 4, 0)
setupIntro:SetPoint("TOPRIGHT", -4, 0)
setupIntro:SetJustifyH("LEFT")
setupIntro:SetText("Name this raid team. Paste the roster, or click Auto Roster.")

local teamStep = setup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
teamStep:SetPoint("TOPLEFT", 4, -24)
teamStep:SetText("Raid team")

local teamEdit = CreateFrame("EditBox", nil, setup, "InputBoxTemplate")
teamEdit:SetSize(220, 20)
teamEdit:SetPoint("TOPLEFT", 12, -48)
teamEdit:SetAutoFocus(false)
teamEdit:SetMaxLetters(32)
teamEdit:SetScript("OnEnterPressed", function(self)
	if applyTeamName then
		applyTeamName()
	else
		self:ClearFocus()
	end
end)
teamEdit:SetScript("OnEscapePressed", function(self)
	self:ClearFocus()
end)

local renameBtn = CreateFrame("Button", nil, setup, "UIPanelButtonTemplate")
renameBtn:SetSize(80, 22)
renameBtn:SetPoint("LEFT", teamEdit, "RIGHT", 12, 0)
renameBtn:SetText("Rename")

local newTeamBtn = CreateFrame("Button", nil, setup, "UIPanelButtonTemplate")
newTeamBtn:SetSize(90, 22)
newTeamBtn:SetPoint("LEFT", renameBtn, "RIGHT", 8, 0)
newTeamBtn:SetText("New team")

local switchBtn = CreateFrame("Button", nil, setup, "UIPanelButtonTemplate")
switchBtn:SetSize(110, 22)
switchBtn:SetPoint("LEFT", newTeamBtn, "RIGHT", 8, 0)
switchBtn:SetText("Switch team")
switchBtn:Hide()

local rosterStep = setup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
rosterStep:SetPoint("TOPLEFT", 4, -84)
rosterStep:SetText("Roster")

local rosterHelp = setup:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
rosterHelp:SetPoint("TOPLEFT", 4, -106)
rosterHelp:SetPoint("TOPRIGHT", -4, -106)
rosterHelp:SetJustifyH("LEFT")
rosterHelp:SetWordWrap(true)
rosterHelp:SetHeight(28)
rosterHelp:SetText("One name per line, or click Auto Roster. Position and class are optional. Continue saves this on the first list.")

local pasteBack = CreateFrame("Frame", nil, setup, "BackdropTemplate")
pasteBack:SetPoint("TOPLEFT", 4, -136)
pasteBack:SetPoint("TOPRIGHT", -4, -136)
pasteBack:SetHeight(110)
pasteBack:SetBackdrop({
	bgFile = "Interface\\Buttons\\WHITE8X8",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 8,
	edgeSize = 12,
	insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
pasteBack:SetBackdropColor(0, 0, 0, 0.85)
if pasteBack.SetClipsChildren then
	pasteBack:SetClipsChildren(true)
end

local pasteScroll = CreateFrame("ScrollFrame", nil, pasteBack)
pasteScroll:SetPoint("TOPLEFT", 8, -8)
pasteScroll:SetPoint("BOTTOMRIGHT", -8, 8)
if pasteScroll.SetClipsChildren then
	pasteScroll:SetClipsChildren(true)
end
pasteScroll:EnableMouse(false)
pasteScroll:EnableMouseWheel(true)

local paste = CreateFrame("EditBox", nil, pasteScroll)
paste:SetMultiLine(true)
paste:SetAutoFocus(false)
paste:EnableMouse(true)
paste:SetFontObject(GameFontHighlight)
paste:SetTextInsets(4, 4, 2, 2)
paste:SetWidth(660)
paste:SetHeight(140)
paste:SetMaxLetters(8000)
pasteScroll:SetScrollChild(paste)
paste:SetScript("OnEscapePressed", function(self)
	self:ClearFocus()
end)

local caret = paste:CreateTexture(nil, "OVERLAY")
caret:SetSize(2, 14)
caret:SetColorTexture(1, 0.95, 0.7, 1)
caret:Hide()
local caretBlink = 0

local function placeCaret(self, x, y, h)
	local height = (h and h > 4) and h or 14
	caret:ClearAllPoints()
	caret:SetPoint("TOPLEFT", self, "TOPLEFT", x or 4, y or -2)
	caret:SetHeight(height)
	caret:Show()
	caretBlink = 0
	local top = -(y or 0)
	local view = pasteScroll:GetHeight()
	if not view or view < 20 then
		view = 130
	end
	local scroll = pasteScroll:GetVerticalScroll()
	local bottom = top + height
	if top < scroll then
		pasteScroll:SetVerticalScroll(top)
	elseif bottom > scroll + view then
		pasteScroll:SetVerticalScroll(math.max(0, bottom - view))
	end
end

paste:SetScript("OnCursorChanged", function(self, x, y, _, h)
	placeCaret(self, x, y, h)
end)
paste:SetScript("OnEditFocusGained", function(self)
	pasteBack:SetBackdropBorderColor(1, 0.82, 0, 1)
	caret:Show()
	caretBlink = 0
end)
paste:SetScript("OnEditFocusLost", function()
	pasteBack:SetBackdropBorderColor(0.75, 0.62, 0.28, 1)
	caret:Hide()
end)
paste:SetScript("OnUpdate", function(self, elapsed)
	if not self:HasFocus() then
		caret:Hide()
		return
	end
	caretBlink = caretBlink + (elapsed or 0)
	if caretBlink > 0.5 then
		caretBlink = 0
		if caret:IsShown() then
			caret:Hide()
		else
			caret:Show()
		end
	end
end)
paste:SetScript("OnTextChanged", function(self)
	local text = self:GetText() or ""
	local lines = 1
	for _ in string.gmatch(text, "\n") do
		lines = lines + 1
	end
	self:SetHeight(math.max(140, lines * 14 + 14))
	if notePaste then
		notePaste()
	end
end)
pasteScroll:SetScript("OnMouseWheel", function(self, delta)
	local maxScroll = math.max(0, paste:GetHeight() - self:GetHeight())
	local nextValue = math.min(maxScroll, math.max(0, self:GetVerticalScroll() - delta * 18))
	self:SetVerticalScroll(nextValue)
end)
pasteBack:SetScript("OnMouseDown", function()
	paste:SetFocus()
end)
pasteBack:SetBackdropBorderColor(0.75, 0.62, 0.28, 1)

local importBtn = CreateFrame("Button", nil, setup, "UIPanelButtonTemplate")
importBtn:SetSize(180, 22)
importBtn:SetPoint("TOPLEFT", 4, -254)
importBtn:SetText("Auto Roster")
importBtn:SetScript("OnEnter", function(self)
	if not GameTooltip then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText("Auto Roster", 1, 0.82, 0)
	GameTooltip:AddLine("Uses the current group or raid to create the initial raid team roster.", 1, 1, 1, true)
	GameTooltip:Show()
	if SK.UI and SK.UI.LiftTooltip then
		SK.UI.LiftTooltip()
	end
end)
importBtn:SetScript("OnLeave", function()
	if GameTooltip then
		GameTooltip:Hide()
	end
end)

local setupStatus = setup:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
setupStatus:SetPoint("LEFT", importBtn, "RIGHT", 12, 0)
setupStatus:SetPoint("RIGHT", setup, "RIGHT", -4, 0)
setupStatus:SetJustifyH("LEFT")
setupStatus:SetHeight(32)
setupStatus:SetWordWrap(true)

local listStep = setup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
listStep:SetPoint("TOPLEFT", 4, -286)
listStep:SetText("More lists")

local listHelp = setup:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
listHelp:SetPoint("TOPLEFT", 4, -304)
listHelp:SetPoint("TOPRIGHT", -4, -304)
listHelp:SetJustifyH("LEFT")
listHelp:SetJustifyV("TOP")
listHelp:SetWordWrap(true)
listHelp:SetHeight(32)
listHelp:SetText("Default is a single list for all items. If you want multiple lists such as Tier Gear, Weapons, etc, add them here.")

local listEdit = CreateFrame("EditBox", nil, setup, "InputBoxTemplate")
listEdit:SetSize(220, 20)
listEdit:Hide()

local teamHead = setup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
teamHead:SetPoint("TOPLEFT", 4, -338)
teamHead:SetText("Raid teams")

local listHead = setup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
listHead:SetPoint("TOPLEFT", 224, -338)
listHead:SetText("Lists")

local teamScroll = CreateFrame("ScrollFrame", nil, setup)
teamScroll:SetPoint("TOPLEFT", 4, -356)
teamScroll:SetSize(210, 64)
local teamContent = CreateFrame("Frame", nil, teamScroll)
teamContent:SetSize(200, 28)
teamScroll:SetScrollChild(teamContent)
if teamScroll.SetClipsChildren then
	teamScroll:SetClipsChildren(true)
end

local listScroll = CreateFrame("ScrollFrame", nil, setup)
listScroll:SetPoint("TOPLEFT", 224, -356)
listScroll:SetSize(220, 64)
local listContent = CreateFrame("Frame", nil, listScroll)
listContent:SetSize(210, 36)
listScroll:SetScrollChild(listContent)
if listScroll.SetClipsChildren then
	listScroll:SetClipsChildren(true)
end

local function wheel(scroll, content)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
		local nextValue = math.min(maxScroll, math.max(0, self:GetVerticalScroll() - delta * 20))
		self:SetVerticalScroll(nextValue)
	end)
end
wheel(teamScroll, teamContent)
wheel(listScroll, listContent)

local function paintMiniRow(row, selected, title, sub)
	row.name:SetText(title or "")
	if row.sub then
		row.sub:SetText(sub or "")
	end
	if selected then
		row.bar:Show()
		if row.bg.SetColorTexture then
			row.bg:SetColorTexture(0.22, 0.16, 0.06, 0.95)
		end
	else
		row.bar:Hide()
		if row.bg.SetColorTexture then
			row.bg:SetColorTexture(0.1, 0.09, 0.08, 0.9)
		end
	end
end

local function makeMiniRow(parent, width, height, withSub)
	local row = CreateFrame("Button", nil, parent)
	row:SetSize(width, height)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetAllPoints()
	if row.bg.SetColorTexture then
		row.bg:SetColorTexture(0.1, 0.09, 0.08, 0.9)
	end
	row.bar = row:CreateTexture(nil, "ARTWORK")
	row.bar:SetWidth(3)
	row.bar:SetPoint("TOPLEFT", 1, -2)
	row.bar:SetPoint("BOTTOMLEFT", 1, 2)
	row.bar:SetColorTexture(1, 0.82, 0, 1)
	row.bar:Hide()
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.name:SetJustifyH("LEFT")
	if withSub then
		row.name:SetPoint("TOPLEFT", 10, -2)
		row.name:SetPoint("RIGHT", -4, 0)
		row.sub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		row.sub:SetPoint("BOTTOMLEFT", 10, 2)
		row.sub:SetPoint("RIGHT", -4, 0)
		row.sub:SetJustifyH("LEFT")
	else
		row.name:SetPoint("LEFT", 10, 0)
		row.name:SetPoint("RIGHT", -4, 0)
	end
	return row
end

local setupTeamRows = {}
local function setupTeamRow(index)
	local row = setupTeamRows[index]
	if row then
		return row
	end
	row = makeMiniRow(teamContent, 200, 28, false)
	row:SetPoint("TOPLEFT", 0, -((index - 1) * 28))
	setupTeamRows[index] = row
	return row
end

local setupListRows = {}
local function setupListRow(index)
	local row = setupListRows[index]
	if row then
		return row
	end
	row = makeMiniRow(listContent, 210, 36, true)
	row:SetPoint("TOPLEFT", 0, -((index - 1) * 36))
	setupListRows[index] = row
	return row
end

local addListBtn = CreateFrame("Button", nil, setup, "UIPanelButtonTemplate")
addListBtn:SetSize(100, 20)
addListBtn:SetPoint("TOPLEFT", 224, -422)
addListBtn:SetText("New list")

local continueBtn = CreateFrame("Button", nil, setup, "UIPanelButtonTemplate")
continueBtn:SetSize(100, 20)
continueBtn:SetPoint("TOPLEFT", teamScroll, "BOTTOMLEFT", 0, -2)
continueBtn:SetText("Continue")
continueBtn:Hide()

local ask = CreateFrame("Frame", "SKFSetupAsk", UIParent, "BackdropTemplate")
ask:SetSize(320, 128)
ask:SetFrameStrata("TOOLTIP")
ask:SetClampedToScreen(true)
ask:SetBackdrop({
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
})
ask:Hide()
ask:SetPoint("CENTER")
ask.title = ask:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
ask.title:SetPoint("TOP", 0, -16)
ask.title:SetText("New team")
ask.edit = CreateFrame("EditBox", nil, ask, "InputBoxTemplate")
ask.edit:SetSize(200, 20)
ask.edit:SetPoint("TOP", 0, -48)
ask.edit:SetAutoFocus(false)
ask.edit:SetMaxLetters(32)
ask.cancel = CreateFrame("Button", nil, ask, "UIPanelButtonTemplate")
ask.cancel:SetSize(90, 22)
ask.cancel:SetPoint("BOTTOMLEFT", 40, 16)
ask.cancel:SetText("Cancel")
ask.create = CreateFrame("Button", nil, ask, "UIPanelButtonTemplate")
ask.create:SetSize(90, 22)
ask.create:SetPoint("BOTTOMRIGHT", -40, 16)
ask.create:SetText("Create")

local askAction

local function hideAsk()
	ask:Hide()
	ask.edit:ClearFocus()
end

local function showNameAsk(titleText, accept, initial, fn)
	ask.title:SetText(titleText)
	ask.create:SetText(accept or "Save")
	ask.edit:SetText(initial or "")
	askAction = fn
	ask:Show()
	ask:Raise()
	ask.edit:SetFocus()
	if ask.edit.HighlightText then
		ask.edit:HighlightText()
	end
end

local function teamHasCore()
	if SK.List and SK.List.Core and #SK.List:Core() > 0 then
		return true
	end
	if not SK.Teams then
		return false
	end
	local people = SK.Teams:People()
	for i = 1, #people do
		if not people[i].pug then
			return true
		end
	end
	return false
end

local function rosterPending()
	local text = paste:GetText() or ""
	if SK.Trim(text) == "" then
		return false
	end
	if text ~= (importedText or "") then
		return true
	end
	return not teamHasCore()
end

local function fixedList()
	local lists = SK.Teams:Lists()
	for i = 1, #lists do
		if lists[i].fixed then
			return lists[i]
		end
	end
	return lists[1]
end

local function paintSetup(ready)
	local blocked = SK.Session:TeamIsLocked() or SK.Session:Live()
	local teamId = SK.Teams:TeamId()
	if setupTeam ~= teamId then
		setupTeam = teamId
		setupError = ""
		importedText = nil
		if not teamEdit:HasFocus() then
			teamEdit:SetText(SK.Teams:TeamName())
		end
	elseif not teamEdit:HasFocus() then
		local name = SK.Teams:TeamName()
		if teamEdit:GetText() ~= name then
			teamEdit:SetText(name)
		end
	end
	local teams = SK.Teams:Catalog()
	switchBtn:SetShown(#teams > 1)
	local first = fixedList()
	local firstName = first and first.name or "Main List"
	importBtn:SetText("Auto Roster")
	listHelp:SetText("Default is a single list for all items. If you want multiple lists such as Tier Gear, Weapons, etc, add them here.")
	local catalog = SK.Teams:Catalog()
	for i = 1, #catalog do
		local entry = catalog[i]
		local row = setupTeamRow(i)
		local label = entry.name
		if SK.Session:TeamIsLocked(entry.id) then
			label = entry.name .. "  ·  locked"
		end
		paintMiniRow(row, entry.id == teamId, label)
		row:SetScript("OnClick", function(_, mouse)
			if mouse == "RightButton" then
				if blocked or SK.Session:TeamIsLocked(entry.id) then
					return
				end
				local menu = {
					{
						label = "Rename",
						fn = function()
							showNameAsk("Rename team", "Rename", entry.name, function(text)
								return SK.Teams:RenameTeam(text, entry.id)
							end)
						end,
					},
				}
				if #catalog > 1 then
					table.insert(menu, {
						label = "Remove",
						fn = function()
							local err = SK.Teams:RemoveTeam(entry.id)
							if err then
								setupError = err
							else
								setupError = ""
							end
							refresh()
						end,
					})
				end
				SK.UI:Pick(row, menu)
				return
			end
			local err = SK.Teams:SelectTeam(entry.id)
			if err then
				setupError = err
			else
				setupError = ""
			end
			refresh()
		end)
		row:Show()
	end
	for i = #catalog + 1, #setupTeamRows do
		setupTeamRows[i]:Hide()
	end
	teamContent:SetHeight(math.max(28, #catalog * 28))
	local lists = SK.Teams:Lists()
	local active = SK.Teams:ListId()
	for i = 1, #lists do
		local entry = lists[i]
		local row = setupListRow(i)
		paintMiniRow(row, entry.id == active, entry.name, SK.Teams:RuleBlurb(entry.id))
		row:SetScript("OnClick", function(_, mouse)
			if mouse == "RightButton" then
				if blocked then
					return
				end
				local menu = {
					{
						label = "Rename",
						fn = function()
							showNameAsk("Rename list", "Rename", entry.name, function(text)
								return SK.Teams:RenameList(text, entry.id)
							end)
						end,
					},
				}
				if not entry.fixed then
					table.insert(menu, {
						label = "Remove",
						fn = function()
							local err = SK.Teams:RemoveList(entry.id)
							if err then
								setupError = err
							else
								setupError = ""
							end
							refresh()
						end,
					})
				end
				SK.UI:Pick(row, menu)
				return
			end
			local err = SK.Teams:SelectList(entry.id)
			if err then
				setupError = err
			else
				setupError = ""
			end
			refresh()
		end)
		row:Show()
	end
	for i = #lists + 1, #setupListRows do
		setupListRows[i]:Hide()
	end
	listContent:SetHeight(math.max(36, #lists * 36))
	local text = paste:GetText() or ""
	local named = SK.Trim(text) ~= ""
	local pending = rosterPending()
	addListBtn:SetEnabled(not blocked)
	continueBtn.skfWant = (ready or named) and true or false
	if modernOn() then
		continueBtn:Hide()
		addListBtn:Hide()
	else
		continueBtn:SetShown(continueBtn.skfWant)
	end
	importBtn:SetEnabled(not blocked)
	renameBtn:SetEnabled(not SK.Session:TeamIsLocked())
	newTeamBtn:SetEnabled(not SK.Session:Live())
	if ready and not pending then
		setupIntro:SetText("Add a list if weapons or trinkets need their own order. Continue when you are done.")
	else
		setupIntro:SetText("Name this raid team. Paste the roster, or click Auto Roster.")
	end
	if setupError ~= "" then
		setupStatus:SetTextColor(1, 0.3, 0.3)
		setupStatus:SetText(setupError)
	elseif pending then
		setupStatus:SetTextColor(1, 0.82, 0)
		if modernOn() then
			setupStatus:SetText("")
		else
			setupStatus:SetText("Continue saves this roster.")
		end
	elseif ready then
		local count = #SK.List:Core()
		setupStatus:SetTextColor(1, 0.82, 0)
		setupStatus:SetText(count .. " names on " .. firstName .. ".")
	elseif blocked and SK.Session:Live() then
		setupStatus:SetTextColor(1, 0.3, 0.3)
		setupStatus:SetText("An item is live.")
	elseif blocked then
		setupStatus:SetTextColor(1, 0.3, 0.3)
		setupStatus:SetText("The raid is locked.")
	else
		setupStatus:SetText("")
	end
	if modernOn() and showMoreLists then
		showMoreLists()
	end
end

local function showSetup(ready)
	listRoot:Hide()
	if SK.UI.HideReconcile then
		SK.UI.HideReconcile()
	end
	teamBar:Hide()
	listPick:Hide()
	if frame.page then
		frame.page:SetText("List")
	end
	if frame.menuButton then
		frame.menuButton:SetText("List")
	end
	paintSetup(ready)
	setup:Show()
end

local renaming = false
applyTeamName = function()
	if renaming then
		return
	end
	renaming = true
	local err = SK.Teams:RenameTeam(teamEdit:GetText())
	if err then
		setupError = err
	else
		setupError = ""
		teamEdit:ClearFocus()
	end
	renaming = false
	refresh()
end

renameBtn:SetScript("OnClick", applyTeamName)

newTeamBtn:SetScript("OnClick", function()
	showNameAsk("New team", "Create", "", function(name)
		return SK.Teams:AddTeam(name)
	end)
end)

ask.cancel:SetScript("OnClick", hideAsk)
ask.create:SetScript("OnClick", function()
	local name = ask.edit:GetText()
	local fn = askAction
	hideAsk()
	local err = fn and fn(name)
	if err then
		setupError = err
	else
		setupError = ""
	end
	refresh()
end)
ask.edit:SetScript("OnEnterPressed", function()
	ask.create:Click()
end)
ask.edit:SetScript("OnEscapePressed", function()
	hideAsk()
end)

switchBtn:SetScript("OnClick", function(self)
	local teams = SK.Teams:Catalog()
	local rows = {}
	for i = 1, #teams do
		local entry = teams[i]
		table.insert(rows, {
			label = entry.name,
			fn = function()
				local err = SK.Teams:SelectTeam(entry.id)
				if err then
					setupError = err
					refresh()
				end
			end,
		})
	end
	SK.UI:Pick(self, rows)
end)

local function importPaste()
	if SK.Session:TeamIsLocked() then
		return "The raid is locked."
	end
	if SK.Session:Live() then
		return "An item is live."
	end
	local text = paste:GetText() or ""
	local rows, errors = SK.Rules.Placement.ParseCSV(text)
	if #errors > 0 then
		return table.concat(errors, " ")
	end
	if #rows == 0 then
		return "Paste a list first."
	end
	local normalized, err = SK.Rules.Placement.Normalize(rows)
	if not normalized then
		return err or "That list could not be read."
	end
	local first = fixedList()
	if first then
		local selErr = SK.Teams:SelectList(first.id)
		if selErr then
			return selErr
		end
	end
	local teamId = SK.Teams:TeamId()
	if teamId then
		setupHold[teamId] = true
	end
	local replaceErr = SK.List:ReplaceRoster(normalized)
	if replaceErr then
		if teamId then
			setupHold[teamId] = nil
		end
		return replaceErr
	end
	importedText = text
	return nil
end

local function needsImport()
	return rosterPending()
end

notePaste = function()
	if setup:IsShown() and refresh then
		refresh()
	end
end

importBtn:SetScript("OnClick", function()
	if SK.Session:TeamIsLocked() then
		setupError = "The raid is locked."
		refresh()
		return
	end
	if SK.Session:Live() then
		setupError = "An item is live."
		refresh()
		return
	end
	local text = SK.Roster:PasteText()
	if text == "" then
		setupError = "Nobody is in the group."
		refresh()
		return
	end
	paste:SetText(text)
	paste:SetFocus()
	setupError = ""
	refresh()
end)

local listAsk = CreateFrame("Frame", "SKFSetupList", UIParent, "BackdropTemplate")
listAsk:SetSize(340, 168)
listAsk:SetFrameStrata("TOOLTIP")
listAsk:SetClampedToScreen(true)
listAsk:SetBackdrop({
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
})
listAsk:Hide()
listAsk:SetPoint("CENTER")
listAsk.title = listAsk:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
listAsk.title:SetPoint("TOP", 0, -16)
listAsk.title:SetText("New list")
listAsk.edit = CreateFrame("EditBox", nil, listAsk, "InputBoxTemplate")
listAsk.edit:SetSize(180, 20)
listAsk.edit:SetPoint("TOP", 20, -50)
listAsk.edit:SetAutoFocus(false)
listAsk.edit:SetMaxLetters(32)
listAsk.nameLabel = listAsk:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
listAsk.nameLabel:SetPoint("RIGHT", listAsk.edit, "LEFT", -8, 0)
listAsk.nameLabel:SetText("Name")
local listCopy = nil
listAsk.copy = CreateFrame("Button", nil, listAsk, "UIPanelButtonTemplate")
listAsk.copy:SetSize(180, 22)
listAsk.copy:SetPoint("TOP", 20, -82)
listAsk.copy:SetText("Blank positions")
listAsk.copyLabel = listAsk:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
listAsk.copyLabel:SetPoint("RIGHT", listAsk.copy, "LEFT", -8, 0)
listAsk.copyLabel:SetText("People")
listAsk.cancel = CreateFrame("Button", nil, listAsk, "UIPanelButtonTemplate")
listAsk.cancel:SetSize(90, 22)
listAsk.cancel:SetPoint("BOTTOMLEFT", 48, 16)
listAsk.cancel:SetText("Cancel")
listAsk.create = CreateFrame("Button", nil, listAsk, "UIPanelButtonTemplate")
listAsk.create:SetSize(90, 22)
listAsk.create:SetPoint("BOTTOMRIGHT", -48, 16)
listAsk.create:SetText("Create")

local function hideListAsk()
	listAsk:Hide()
	listAsk.edit:ClearFocus()
end

listAsk.copy:SetScript("OnClick", function(self)
	local rows = {
		{
			label = "Blank positions",
			fn = function()
				listCopy = nil
				listAsk.copy:SetText("Blank positions")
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
				listAsk.copy:SetText(entry.name)
			end,
		})
	end
	SK.UI:Pick(self, rows)
end)
listAsk.cancel:SetScript("OnClick", hideListAsk)
listAsk.create:SetScript("OnClick", function()
	local err = SK.Teams:AddList(listAsk.edit:GetText(), listCopy)
	if err then
		setupError = err
		refresh()
		return
	end
	hideListAsk()
	setupError = ""
	refresh()
end)
listAsk.edit:SetScript("OnEnterPressed", function()
	listAsk.create:Click()
end)
listAsk.edit:SetScript("OnEscapePressed", hideListAsk)

addListBtn:SetScript("OnClick", function()
	if needsImport() then
		local err = importPaste()
		if err then
			setupError = err
			refresh()
			return
		end
		setupError = ""
	end
	listCopy = nil
	listAsk.copy:SetText("Blank positions")
	listAsk.edit:SetText("")
	listAsk:Show()
	listAsk:Raise()
	listAsk.edit:SetFocus()
end)

continueBtn:SetScript("OnClick", function()
	if needsImport() then
		local err = importPaste()
		if err then
			setupError = err
			refresh()
			return
		end
	end
	if not teamHasCore() then
		setupError = "Add at least one name."
		refresh()
		return
	end
	local first = fixedList()
	if first then
		SK.Teams:SelectList(first.id)
	end
	local teamId = SK.Teams:TeamId()
	if teamId then
		setupHold[teamId] = nil
	end
	setupError = ""
	paste:ClearFocus()
	teamEdit:ClearFocus()
	hideAsk()
	hideListAsk()
	refresh()
end)

local matchingRaid = false

function refresh()
	if not matchingRaid and SK.Session and SK.Session.DetectRaid then
		matchingRaid = true
		SK.Session:DetectRaid()
		matchingRaid = false
	end
	local officer = SK.Session:IsOfficer()
	local teamId = SK.Teams and SK.Teams:TeamId()
	local emptyTeam = not teamHasCore()
	if emptyTeam and teamId then
		setupHold[teamId] = nil
	end
	if officer and teamId and (emptyTeam or setupHold[teamId]) then
		showSetup(setupHold[teamId] and true or false)
		message = ""
		return
	end
	setup:Hide()
	hideAsk()
	if listAsk then
		listAsk:Hide()
	end
	teamBar:Show()
	listPick:Show()
	if SK.Teams then
		teamBar:SetText(SK.Teams:TeamName())
		local officerLocked = officer and SK.Session:IsLocked()
		teamBar:SetEnabled(not officerLocked and true or false)
		local lists = SK.Teams:Lists()
		local viewId = SK.UI.viewListId
		local viewName = nil
		for i = 1, #lists do
			if lists[i].id == viewId then
				viewName = lists[i].name
			end
		end
		if not viewName then
			SK.UI.viewListId = nil
			listPick:SetText("All Lists")
		else
			listPick:SetText(viewName)
		end
	end
	local reconcileMode = officer and not SK.Session:TeamIsLocked()
	if frame.page then
		frame.page:SetText(reconcileMode and "Reconcile" or "List")
	end
	if frame.menuButton then
		frame.menuButton:SetText("List")
	end
	listRoot:Hide()
	if SK.UI.ShowReconcile then
		SK.UI.ShowReconcile(message, SK.UI.viewListId, reconcileMode)
	end
	message = ""
end

endBtn:SetScript("OnClick", function()
	message = SK.List:EndRaid() or ""
	refresh()
end)
unlockBtn:SetScript("OnClick", function()
	message = SK.Session:UnlockRaid() or "Raid unlocked."
	refresh()
end)

function SK.UI.RefreshList()
	refresh()
end

function SK.UI.Note(text)
	message = text or ""
end

SK.Events:On("SK_READY", refresh)
SK.Events:On("SK_LIST_CHANGED", refresh)
SK.Events:On("SK_SESSION", function()
	if frame:IsShown() then
		refresh()
	end
end)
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
frame:SetScript("OnShow", function()
	if SK.Session and SK.Session.DetectRaid then
		SK.Session:DetectRaid()
	end
	refresh()
end)
frame:SetScript("OnHide", function()
	if SK.UI.HideReconcile then
		SK.UI.HideReconcile()
	end
	hideAsk()
	paste:ClearFocus()
	teamEdit:ClearFocus()
	listEdit:ClearFocus()
end)

local teamCard, rosterCard, moreBtn, moreCard
local listMoved = {}
local listReady = false
local function takeList(widget)
	if widget and not widget.skfCap then
		SK.Style:Capture(widget)
		listMoved[#listMoved + 1] = widget
	end
end
local function applyList()
	if not listReady then
		takeList(setupIntro)
		takeList(teamStep)
		takeList(teamEdit)
		takeList(renameBtn)
		takeList(newTeamBtn)
		takeList(switchBtn)
		takeList(rosterHelp)
		takeList(rosterStep)
		takeList(pasteBack)
		takeList(importBtn)
		takeList(setupStatus)
		takeList(listStep)
		takeList(listHelp)
		takeList(teamHead)
		takeList(listHead)
		takeList(teamScroll)
		takeList(listScroll)
		takeList(addListBtn)
		takeList(continueBtn)
		takeList(endBtn)
		takeList(unlockBtn)
		takeList(teamBar)
		takeList(listPick)
		listReady = true
	end
	local on = modernOn()
	if not on or not SK.Style then
		SK.Style.parkedOn = false
		SK.Style:ReleaseParked(listMoved)
		setupIntro:Show()
		teamStep:Show()
		rosterStep:Show()
		listStep:Show()
		listHelp:Show()
		teamHead:Show()
		listHead:Show()
		teamScroll:Show()
		listScroll:Show()
		addListBtn:Show()
		if teamCard then
			teamCard:Hide()
		end
		if rosterCard then
			rosterCard:Hide()
		end
		if moreBtn then
			moreBtn:Hide()
		end
		if moreCard then
			moreCard:Hide()
		end
		if pasteBack.skfCap then
			SK.Style:Restore(pasteBack)
		end
		paste:SetWidth(660)
		pasteBack:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true,
			tileSize = 8,
			edgeSize = 12,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
		pasteBack:SetBackdropColor(0, 0, 0, 0.85)
		pasteBack:SetBackdropBorderColor(0.75, 0.62, 0.28, 1)
		local function putBack(widget)
			if widget and widget.skfCap then
				SK.Style:Restore(widget)
			end
		end
		putBack(listHelp)
		putBack(teamHead)
		putBack(listHead)
		putBack(teamScroll)
		putBack(listScroll)
		putBack(addListBtn)
		putBack(continueBtn)
		if frame:IsShown() then
			refresh()
		end
		return
	end
	SK.Style.parkedOn = true
	if not teamCard then
		teamCard = SK.Style:Card(setup, "Raid team")
	end
	teamCard:Show()
	teamCard:ClearAllPoints()
	teamCard:SetPoint("TOPLEFT", 0, 0)
	teamCard:SetPoint("TOPRIGHT", 0, 0)
	teamCard:SetHeight(58)
	setupIntro:Hide()
	teamStep:Hide()
	local function moveOnto(widget, parent)
		local mirror = SK.Style:Adopt(widget, parent)
		if not mirror then
			return nil
		end
		local seen = false
		for i = 1, #listMoved do
			if listMoved[i] == widget then
				seen = true
			end
		end
		if not seen then
			listMoved[#listMoved + 1] = widget
		end
		return mirror
	end
	local teamEditM = moveOnto(teamEdit, teamCard)
	if teamEditM then
		teamEditM:SetPoint("TOPLEFT", teamCard, "TOPLEFT", 12, -28)
	end
	local renameM = moveOnto(renameBtn, teamCard)
	if renameM and teamEditM then
		renameM:ClearAllPoints()
		renameM:SetPoint("LEFT", teamEditM, "RIGHT", 8, 0)
	end
	local newTeamM = moveOnto(newTeamBtn, teamCard)
	if newTeamM and renameM then
		newTeamM:ClearAllPoints()
		newTeamM:SetPoint("LEFT", renameM, "RIGHT", 6, 0)
	end
	local switchM = moveOnto(switchBtn, teamCard)
	if switchM and newTeamM then
		switchM:ClearAllPoints()
		switchM:SetPoint("LEFT", newTeamM, "RIGHT", 6, 0)
	end
	if not rosterCard then
		rosterCard = SK.Style:Card(setup, "Roster")
	end
	rosterCard:Show()
	rosterCard:ClearAllPoints()
	rosterCard:SetPoint("TOPLEFT", teamCard, "BOTTOMLEFT", 0, -8)
	rosterCard:SetPoint("TOPRIGHT", teamCard, "BOTTOMRIGHT", 0, -8)
	rosterCard:SetHeight(220)
	local rosterHelpM = moveOnto(rosterHelp, rosterCard)
	if rosterHelpM then
		rosterHelpM:SetPoint("TOPLEFT", rosterCard, "TOPLEFT", 10, -28)
		rosterHelpM:SetPoint("TOPRIGHT", rosterCard, "TOPRIGHT", -10, -28)
		rosterHelpM:SetHeight(16)
	end
	rosterHelp:SetText("One name per line. Position and class are optional.")
	rosterStep:Hide()
	pasteBack:SetParent(rosterCard)
	pasteBack:ClearAllPoints()
	pasteBack:SetPoint("TOPLEFT", rosterCard, "TOPLEFT", 12, -48)
	pasteBack:SetPoint("BOTTOMRIGHT", rosterCard, "BOTTOMRIGHT", -12, 38)
	pasteBack:SetFrameLevel((rosterCard:GetFrameLevel() or 1) + 4)
	pasteBack:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		tile = false,
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	pasteBack:SetBackdropColor(0.08, 0.08, 0.09, 1)
	pasteBack:SetBackdropBorderColor(0.30, 0.30, 0.32, 1)
	pasteBack:Show()
	local function fitPaste()
		local width = pasteScroll:GetWidth() or 0
		if width < 40 then
			width = (rosterCard:GetWidth() or 0) - 40
		end
		if width > 40 then
			paste:SetWidth(width)
		end
	end
	if not pasteScroll.skfFit then
		pasteScroll.skfFit = true
		pasteScroll:SetScript("OnSizeChanged", function(self, width)
			if rosterCard and pasteBack:GetParent() == rosterCard and width and width > 40 then
				paste:SetWidth(width)
			end
		end)
	end
	fitPaste()
	local importM = moveOnto(importBtn, rosterCard)
	if importM then
		importM:SetPoint("BOTTOMLEFT", rosterCard, "BOTTOMLEFT", 10, 8)
		importM:SetFrameLevel((rosterCard:GetFrameLevel() or 1) + 5)
	end
	local statusM = moveOnto(setupStatus, rosterCard)
	if statusM and importM then
		statusM:ClearAllPoints()
		statusM:SetPoint("LEFT", importM, "RIGHT", 8, 0)
		statusM:SetPoint("RIGHT", rosterCard, "RIGHT", -8, 0)
	end
	listStep:Hide()
	listHelp:Hide()
	teamHead:Hide()
	listHead:Hide()
	teamScroll:Hide()
	listScroll:Hide()
	addListBtn:Hide()
	if not moreBtn then
		moreBtn = CreateFrame("Button", nil, setup)
		local face = moreBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		face:SetPoint("LEFT", 8, 0)
		face:SetPoint("RIGHT", -8, 0)
		face:SetJustifyH("CENTER")
		moreBtn:SetFontString(face)
		SK.Style:FlatButton(moreBtn, "quiet")
	end
	moreBtn:Show()
	moreBtn:ClearAllPoints()
	moreBtn:SetSize(110, 14)
	moreBtn:SetPoint("TOPLEFT", setup, "TOPLEFT", 4, -290)
	moreBtn:SetText("More lists")
	if not moreCard then
		moreCard = SK.Style:Card(setup, "")
	end
	local continueM = moveOnto(continueBtn, setup)
	local addM = moveOnto(addListBtn, moreCard)
	if addM then
		addM:SetSize(100, 22)
		SK.Style:FlatButton(addM, "quiet")
	end
	if continueM then
		continueM:SetSize(110, 22)
		SK.Style:FlatButton(continueM, "primary")
	end
	local function placeInCard(widget, parent)
		widget:SetParent(parent)
		widget:ClearAllPoints()
	end
	showMoreLists = function()
		moreBtn:SetText("More lists")
		local want = continueBtn.skfWant and true or false
		continueBtn:Hide()
		addListBtn:Hide()
		if not moreOpen then
			moreCard:Hide()
			listHelp:Hide()
			teamHead:Hide()
			listHead:Hide()
			teamScroll:Hide()
			listScroll:Hide()
			if addM then
				addM:Hide()
			end
			if continueM then
				continueM:SetParent(setup)
				continueM:ClearAllPoints()
				continueM:SetPoint("BOTTOMRIGHT", setup, "BOTTOMRIGHT", 0, 0)
				continueM:SetShown(want)
			end
			return
		end
		moreCard:Show()
		moreCard:ClearAllPoints()
		moreCard:SetPoint("TOPLEFT", setup, "TOPLEFT", 0, -312)
		moreCard:SetPoint("TOPRIGHT", setup, "TOPRIGHT", 0, -312)
		moreCard:SetHeight(176)
		placeInCard(listHelp, moreCard)
		listHelp:SetPoint("TOPLEFT", moreCard, "TOPLEFT", 10, -10)
		listHelp:SetPoint("TOPRIGHT", moreCard, "TOPRIGHT", -10, -10)
		listHelp:Show()
		placeInCard(teamHead, moreCard)
		teamHead:SetPoint("TOPLEFT", moreCard, "TOPLEFT", 10, -46)
		teamHead:Show()
		placeInCard(listHead, moreCard)
		listHead:SetPoint("TOPLEFT", moreCard, "TOPLEFT", 230, -46)
		listHead:Show()
		placeInCard(teamScroll, moreCard)
		teamScroll:SetPoint("TOPLEFT", moreCard, "TOPLEFT", 10, -64)
		teamScroll:SetSize(200, 72)
		teamScroll:Show()
		placeInCard(listScroll, moreCard)
		listScroll:SetPoint("TOPLEFT", moreCard, "TOPLEFT", 230, -64)
		listScroll:SetSize(210, 72)
		listScroll:Show()
		if addM then
			addM:ClearAllPoints()
			addM:SetPoint("TOPLEFT", listScroll, "BOTTOMLEFT", 0, -6)
			addM:Show()
		end
		if continueM then
			continueM:SetParent(moreCard)
			continueM:ClearAllPoints()
			continueM:SetPoint("TOPLEFT", teamScroll, "BOTTOMLEFT", 0, -6)
			continueM:SetShown(want)
		end
	end
	moreBtn:SetScript("OnClick", function()
		moreOpen = not moreOpen
		showMoreLists()
	end)
	showMoreLists()
	local function flatCopy(button, kind)
		local parent = button:GetParent()
		local count = button.GetNumPoints and button:GetNumPoints() or 0
		local points = {}
		for i = 1, count do
			points[i] = { button:GetPoint(i) }
		end
		local w, h = button:GetWidth(), button:GetHeight()
		local mirror = moveOnto(button, parent)
		if not mirror then
			return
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
		if w and h and w > 1 and h > 1 then
			mirror:SetSize(w, h)
		end
		SK.Style:FlatButton(mirror, kind)
	end
	flatCopy(endBtn, "quiet")
	flatCopy(unlockBtn, "quiet")
	flatCopy(teamBar, "quiet")
	flatCopy(listPick, "quiet")
	if frame:IsShown() then
		refresh()
	end
end
applyList()
SK.UI:RegisterChrome(applyList)
