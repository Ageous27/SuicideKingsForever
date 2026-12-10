local wrappedAddButton
local sawMasterMenu = false
local addingMasterItems = false

local function requestRollLabel(text)
	if text == "Request Roll" then
		return true
	end
	return REQUEST_ROLL and text == REQUEST_ROLL or false
end

local function masterMenuLabel(text)
	if text == "Master Looter" or text == "Assign Loot" or text == "Request Roll" then
		return true
	end
	if MASTER_LOOTER and text == MASTER_LOOTER then
		return true
	end
	if ASSIGN_LOOT and text == ASSIGN_LOOT then
		return true
	end
	return requestRollLabel(text)
end

local function numberSlot(value)
	if type(value) == "number" and value > 0 then
		return value
	end
	return nil
end

local function slotOn(owner)
	if not owner then
		return nil
	end
	local slot = numberSlot(owner.slot) or numberSlot(owner.slotIndex)
	if not slot and owner.GetSlot then
		local ok, value = pcall(owner.GetSlot, owner)
		slot = ok and numberSlot(value) or nil
	end
	if not slot and owner.GetID then
		slot = numberSlot(owner:GetID())
	end
	return slot
end

local function clickedSlot(owner)
	local slot = slotOn(owner)
	if slot then
		return slot
	end
	if LootFrame then
		slot = numberSlot(LootFrame.selectedSlot) or numberSlot(LootFrame.selectedSlotIndex)
		if slot then
			return slot
		end
	end
	local openMenu = UIDROPDOWNMENU_OPEN_MENU or L_UIDROPDOWNMENU_OPEN_MENU
	return slotOn(openMenu and openMenu.GetParent and openMenu:GetParent())
end

local function hideRequestRollButtons()
	for list = 1, 3 do
		for index = 1, 40 do
			local button = _G["DropDownList" .. list .. "Button" .. index] or _G["L_DropDownList" .. list .. "Button" .. index]
			local text = button and button.GetText and button:GetText()
			if requestRollLabel(text) and button.Hide then
				button:Hide()
			end
		end
	end
end

local function dropdownList()
	for list = 1, 2 do
		local frame = _G["DropDownList" .. list] or _G["L_DropDownList" .. list]
		if frame and frame.IsShown and frame:IsShown() then
			return frame
		end
	end
	return nil
end

local function listHasText(list, text)
	if not list or not list.GetName then
		return false
	end
	local name = list:GetName()
	for index = 1, 40 do
		local button = _G[name .. "Button" .. index]
		local label = button and button.GetText and button:GetText()
		if label == text and button.IsShown and button:IsShown() then
			return true
		end
	end
	return false
end

local function addMasterButton(original, level, text, fn)
	local info = UIDropDownMenu_CreateInfo and UIDropDownMenu_CreateInfo() or {}
	info.text = text
	info.notCheckable = true
	info.func = fn
	info.notClickable = nil
	info.isTitle = nil
	original(info, level)
end

local masterItemsAdded = false

local function addMasterItems(original, level)
	if addingMasterItems or masterItemsAdded then
		return
	end
	local shown = dropdownList()
	if shown and listHasText(shown, "SKF - Roll") then
		masterItemsAdded = true
		return
	end
	masterItemsAdded = true
	local slot = clickedSlot()
	local function lootAll()
		local err = SK.Session and SK.Session.LootAll and SK.Session:LootAll()
		if err and SK.Print then
			SK.Print(err)
		end
	end
	local function skfRoll()
		local err = SK.Session and SK.Session.RollCorpseSlot and SK.Session:RollCorpseSlot(slot)
		if err and SK.Print then
			SK.Print(err)
		end
	end
	addingMasterItems = true
	if original then
		addMasterButton(original, level, "SKF - Loot All", lootAll)
		addMasterButton(original, level, "SKF - Roll", skfRoll)
	end
	addingMasterItems = false
end

local menuJob = false

local function finishMasterMenu()
	menuJob = false
	if InCombatLockdown and InCombatLockdown() then
		sawMasterMenu = false
		return
	end
	hideRequestRollButtons()
	if sawMasterMenu then
		sawMasterMenu = false
		addMasterItems(UIDropDownMenu_AddButton or L_UIDropDownMenu_AddButton, UIDROPDOWNMENU_MENU_LEVEL or 1)
	end
	local list = dropdownList()
	if list and listHasText(list, "Assign Loot") and not listHasText(list, "SKF - Roll") then
		addMasterItems(UIDropDownMenu_AddButton or L_UIDropDownMenu_AddButton, 1)
	end
end

local function scheduleMasterMenu()
	if menuJob then
		return
	end
	menuJob = true
	if C_Timer and C_Timer.After then
		C_Timer.After(0, finishMasterMenu)
		return
	end
	finishMasterMenu()
end

local function noteMasterButton(info)
	if addingMasterItems or type(info) ~= "table" then
		return
	end
	if info.text == "Master Looter" or (MASTER_LOOTER and info.text == MASTER_LOOTER) then
		masterItemsAdded = false
		sawMasterMenu = true
	elseif masterMenuLabel(info.text) then
		sawMasterMenu = true
	end
end

local function wrapRequestRoll()
	if wrappedAddButton or type(hooksecurefunc) ~= "function" then
		return
	end
	local hooked = false
	if type(UIDropDownMenu_AddButton) == "function" then
		hooksecurefunc("UIDropDownMenu_AddButton", noteMasterButton)
		hooked = true
	end
	if type(L_UIDropDownMenu_AddButton) == "function" then
		hooksecurefunc("L_UIDropDownMenu_AddButton", noteMasterButton)
		hooked = true
	end
	if hooked then
		wrappedAddButton = noteMasterButton
	end
end

local hookedMasterMenu = false

local function elementText(element)
	if MenuUtil and MenuUtil.GetElementText then
		local ok, text = pcall(MenuUtil.GetElementText, element)
		if ok and type(text) == "string" then
			return text
		end
	end
	if type(element) == "table" and type(element.text) == "string" then
		return element.text
	end
	return nil
end

local function isMasterMenu(root)
	if not root or not root.EnumerateElementDescriptions then
		return false
	end
	local ok, found = pcall(function()
		for _, element in root:EnumerateElementDescriptions() do
			if masterMenuLabel(elementText(element)) then
				return true
			end
		end
		return false
	end)
	return ok and found or false
end

local function menuHas(root, text)
	local found = false
	pcall(function()
		for _, element in root:EnumerateElementDescriptions() do
			if elementText(element) == text then
				found = true
			end
		end
	end)
	return found
end

local function hideContextRequestRoll(root)
	if not root or not root.EnumerateElementDescriptions then
		return
	end
	pcall(function()
		for _, element in root:EnumerateElementDescriptions() do
			if requestRollLabel(elementText(element)) and element.SetEnabled then
				element:SetEnabled(false)
			end
		end
	end)
end

local function addContextItems(owner, root)
	if not root or not root.CreateButton or not isMasterMenu(root) then
		return
	end
	hideContextRequestRoll(root)
	if menuHas(root, "SKF - Roll") then
		return
	end
	local slot = clickedSlot(owner)
	local function report(err)
		if err and SK.Print then
			SK.Print(err)
		end
		return MenuResponse and MenuResponse.Close or nil
	end
	root:CreateButton("SKF - Loot All", function()
		return report(SK.Session and SK.Session.LootAll and SK.Session:LootAll())
	end)
	root:CreateButton("SKF - Roll", function()
		return report(SK.Session and SK.Session.RollCorpseSlot and SK.Session:RollCorpseSlot(slot))
	end)
end

local hookedContextMenu = false

local function hookContextMenu()
	if hookedContextMenu or type(hooksecurefunc) ~= "function" then
		return
	end
	if type(Menu) ~= "table" or type(Menu.PopulateDescription) ~= "function" then
		return
	end
	hookedContextMenu = true
	-- CreateContextMenu fills the description, then opens the menu. A post-hook
	-- adds SKF entries before the menu is built and does not replace the Blizzard function.
	hooksecurefunc(Menu, "PopulateDescription", function(_, ownerRegion, rootDescription)
		addContextItems(ownerRegion, rootDescription)
	end)
end

local function hookMasterMenu()
	wrapRequestRoll()
	hookContextMenu()
	if hookedMasterMenu or not hooksecurefunc then
		return
	end
	if type(UIDropDownMenu_Initialize) == "function" then
		hooksecurefunc("UIDropDownMenu_Initialize", scheduleMasterMenu)
	end
	if type(L_UIDropDownMenu_Initialize) == "function" then
		hooksecurefunc("L_UIDropDownMenu_Initialize", scheduleMasterMenu)
	end
	if type(ToggleDropDownMenu) == "function" then
		hooksecurefunc("ToggleDropDownMenu", scheduleMasterMenu)
	end
	if type(L_ToggleDropDownMenu) == "function" then
		hooksecurefunc("L_ToggleDropDownMenu", scheduleMasterMenu)
	end
	hookedMasterMenu = type(UIDropDownMenu_Initialize) == "function"
		or type(L_UIDropDownMenu_Initialize) == "function"
		or type(ToggleDropDownMenu) == "function"
		or type(L_ToggleDropDownMenu) == "function"
end

hookMasterMenu()
SK.Events:Register("PLAYER_LOGIN", hookMasterMenu)
SK.Events:Register("ADDON_LOADED", hookMasterMenu)
