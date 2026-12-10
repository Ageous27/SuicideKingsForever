SK = SK or {}
SK.Trade = SK.Trade or {}

local placing = nil
local bothAccepted = false
local tradeCancelled = false
local busy = false

local function itemString(text)
	if type(text) ~= "string" then
		return nil
	end
	return string.match(text, "item:[%d:%-]+")
end

local function itemID(text)
	local str = itemString(text)
	if not str then
		return nil
	end
	return tonumber(string.match(str, "item:(%d+)"))
end

local function entryID(entry)
	if entry.itemID then
		return entry.itemID
	end
	return itemID(entry.raw or entry.link or entry.name or "")
end

local function entryString(entry)
	return itemString(entry.raw or entry.link or entry.name or "")
end

local function sameName(a, b)
	a = SK.ShortName(a)
	b = SK.ShortName(b)
	if a == "" or b == "" then
		return false
	end
	return string.lower(a) == string.lower(b)
end

local function note(text)
	if SK.Session and SK.Session.SetNote then
		SK.Session:SetNote(text)
	end
	if SK.Debug then
		SK.Debug:Line("Trade", "note", text or "")
	end
end

local function masterLootMethod()
	if IsMasterLooter then
		local ok, isMaster = pcall(IsMasterLooter)
		if ok and not SK.Secret(isMaster) and isMaster == true then
			return true
		end
	end
	if C_PartyInfo and C_PartyInfo.GetLootMethod and Enum and Enum.LootMethod then
		local ok, method = pcall(C_PartyInfo.GetLootMethod)
		if ok and not SK.Secret(method) then
			local masterEnum = Enum.LootMethod.Masterlooter
			if not SK.Secret(masterEnum) and method == masterEnum then
				return true
			end
			return false
		end
	end
	if GetLootMethod then
		local ok, method = pcall(GetLootMethod)
		if ok and not SK.Secret(method) and method == "master" then
			return true
		end
	end
	return false
end

local function numSlots(bag)
	if C_Container and C_Container.GetContainerNumSlots then
		return C_Container.GetContainerNumSlots(bag) or 0
	end
	if GetContainerNumSlots then
		return GetContainerNumSlots(bag) or 0
	end
	return 0
end

local function slotLink(bag, slot)
	if C_Container and C_Container.GetContainerItemLink then
		return C_Container.GetContainerItemLink(bag, slot)
	end
	if GetContainerItemLink then
		return GetContainerItemLink(bag, slot)
	end
end

local function slotCount(bag, slot)
	if C_Container and C_Container.GetContainerItemInfo then
		local info = C_Container.GetContainerItemInfo(bag, slot)
		if type(info) == "table" then
			return info.stackCount or info.count or 1, info.isLocked and true or false
		end
	end
	if GetContainerItemInfo then
		local _, count, locked = GetContainerItemInfo(bag, slot)
		return count or 0, locked and true or false
	end
	return 0, false
end

local function exactString(link, entry)
	local wantStr = entryString(entry)
	local gotStr = itemString(link)
	return wantStr and gotStr and wantStr == gotStr or false
end

local function sameItemId(link, entry)
	local wantId = entryID(entry)
	local gotId = itemID(link)
	return wantId and gotId and wantId == gotId or false
end

local function matches(link, entry)
	if type(link) ~= "string" then
		return false
	end
	local wantStr = entryString(entry)
	local gotStr = itemString(link)
	if wantStr and gotStr then
		return wantStr == gotStr
	end
	return sameItemId(link, entry)
end

local function findInBags(entry)
	local fallback
	local maxBag = NUM_BAG_SLOTS or 4
	if maxBag < 5 then
		maxBag = 5
	end
	for bag = 0, maxBag do
		local slots = numSlots(bag)
		for slot = 1, slots do
			local link = slotLink(bag, slot)
			local count, locked = slotCount(bag, slot)
			if link and not locked and count > 0 and (matches(link, entry) or sameItemId(link, entry)) then
				if exactString(link, entry) then
					return bag, slot, count
				end
				if sameItemId(link, entry) and not fallback then
					fallback = { bag, slot, count }
				end
			end
		end
	end
	if fallback then
		return fallback[1], fallback[2], fallback[3]
	end
end

local function tradeLink(index)
	if GetTradePlayerItemLink then
		return GetTradePlayerItemLink(index)
	end
end

local function emptyTradeSlot()
	for index = 1, 6 do
		local link = tradeLink(index)
		if not link or link == "" then
			return index
		end
	end
end

local function findInTrade(entry)
	for index = 1, 6 do
		local link = tradeLink(index)
		if matches(link, entry) then
			return index
		end
	end
end

local function inCombat()
	if type(InCombatLockdown) ~= "function" then
		return false
	end
	local ok, locked = pcall(InCombatLockdown)
	if not ok or SK.Secret(locked) then
		return true
	end
	return locked and true or false
end

local function pickup(bag, slot)
	if inCombat() then
		return
	end
	if C_Container and C_Container.PickupContainerItem then
		C_Container.PickupContainerItem(bag, slot)
	elseif PickupContainerItem then
		PickupContainerItem(bag, slot)
	end
end

local function holding()
	return CursorHasItem and CursorHasItem()
end

local function releaseCursor(bag, slot)
	if not holding() then
		return
	end
	pickup(bag, slot)
	if holding() and ClearCursor then
		ClearCursor()
	end
end

local function placeInTrade(bag, slot, tradeSlot)
	if inCombat() then
		return false
	end
	pickup(bag, slot)
	if not holding() then
		return false
	end
	if not ClickTradeButton or inCombat() then
		releaseCursor(bag, slot)
		return false
	end
	ClickTradeButton(tradeSlot)
	if holding() then
		releaseCursor(bag, slot)
		return false
	end
	local link = tradeLink(tradeSlot)
	return link and link ~= ""
end

local function partnerName()
	local name = UnitName and UnitName("npc")
	if type(name) ~= "string" or name == "" then
		if TradeFrameRecipientNameText and TradeFrameRecipientNameText.GetText then
			name = TradeFrameRecipientNameText:GetText()
		end
	end
	return SK.ShortName(name)
end

local function alreadyPlacing(id)
	if not placing then
		return false
	end
	for i = 1, #placing do
		if placing[i].id == id then
			return true
		end
	end
	return false
end

local tradeOpen = false

local function owedTo(who, pending)
	local exact = {}
	for i = 1, #pending do
		if sameName(pending[i].winner, who) then
			table.insert(exact, pending[i])
		end
	end
	if #exact > 0 or who == "" or not SK.Teams or not SK.Teams.Row then
		return exact
	end
	local row = SK.Teams:Row(nil, who)
	if not row then
		return exact
	end
	for i = 1, #pending do
		if sameName(pending[i].winner, row.name) then
			table.insert(exact, pending[i])
		end
	end
	return exact
end

local function placeEntry(entry)
	if findInTrade(entry) then
		return true
	end
	local bag, slot, count = findInBags(entry)
	if not bag then
		return false, "bags"
	end
	local tradeSlot = emptyTradeSlot()
	if not tradeSlot then
		return false, "full"
	end
	if placeInTrade(bag, slot, tradeSlot) then
		return true, bag, slot, count
	end
	return false, "place"
end

local retry = CreateFrame("Frame")
retry:Hide()

local function attemptTrade(finalTry)
	if not tradeOpen or not SK.Session or not SK.Session:IsOfficer() then
		retry:Hide()
		return
	end
	local who = partnerName()
	if who == "" then
		if finalTry then
			note("Trade target is not available.")
			retry:Hide()
		end
		return
	end
	local owed = owedTo(who, SK.Session:NeedsTrade())
	if #owed == 0 then
		retry:Hide()
		return
	end
	busy = true
	placing = placing or {}
	local problems = {}
	local placedNames = {}
	for i = 1, #owed do
		local entry = owed[i]
		if not alreadyPlacing(entry.id) then
			local label = SK.Item.Display(entry)
			local ok, bag, slot, count = placeEntry(entry)
			if ok then
				local record = { id = entry.id, itemID = entryID(entry) }
				if type(bag) == "number" then
					record.bag = bag
					record.slot = slot
					record.count = count
				else
					record.inTrade = true
				end
				table.insert(placing, record)
				table.insert(placedNames, label)
			elseif bag == "bags" then
				table.insert(problems, label .. " is not in your bags.")
			elseif bag == "full" then
				table.insert(problems, "The trade window is full.")
			else
				table.insert(problems, "Could not place " .. label .. " in the trade window.")
			end
		end
	end
	if #placedNames == 1 then
		note(placedNames[1] .. " is in the trade window.")
	elseif #placedNames > 1 then
		note(#placedNames .. " items are in the trade window.")
	end
	if #placedNames > 0 then
		retry:Hide()
		return
	end
	if finalTry and #problems > 0 then
		note(table.concat(problems, " ") .. " The award stays in Needs Trade.")
		retry:Hide()
	end
end

retry:SetScript("OnUpdate", function(self, elapsed)
	self.wait = (self.wait or 0) + (elapsed or 0)
	if self.wait < 0.2 then
		return
	end
	self.wait = 0
	self.tries = (self.tries or 0) + 1
	attemptTrade(self.tries >= 8)
end)

local function onTradeShow()
	tradeOpen = true
	placing = {}
	bothAccepted = false
	tradeCancelled = false
	busy = false
	retry.tries = 0
	retry.wait = 0
	retry:Show()
	attemptTrade(false)
end

local function countAt(row)
	if not row.bag then
		return nil
	end
	local link = slotLink(row.bag, row.slot)
	if not link or itemID(link) ~= row.itemID then
		return 0
	end
	local count = slotCount(row.bag, row.slot)
	return count or 0
end

local function stillCarrying(itemID)
	if not itemID then
		return false
	end
	local maxBag = NUM_BAG_SLOTS or 4
	if maxBag < 5 then
		maxBag = 5
	end
	for bag = 0, maxBag do
		local slots = numSlots(bag)
		for slot = 1, slots do
			local link = slotLink(bag, slot)
			if link and itemID(link) == itemID then
				return true
			end
		end
	end
	return false
end

local function finishTrade()
	local rows = placing
	local accepted = bothAccepted and not tradeCancelled
	placing = nil
	bothAccepted = false
	tradeCancelled = false
	busy = false
	if not rows or #rows == 0 or not SK.Session then
		return
	end
	local function settle()
		for i = 1, #rows do
			local row = rows[i]
			local handedOver = false
			if row.inTrade then
				handedOver = accepted and not stillCarrying(row.itemID)
			else
				local still = countAt(row)
				handedOver = accepted and still ~= nil and still < (row.count or 1)
			end
			if handedOver then
				SK.Session:MarkDelivered(row.id)
			end
		end
	end
	if C_Timer and C_Timer.After then
		C_Timer.After(0.3, settle)
	else
		settle()
	end
end

local function plainLootLink(slot)
	if type(GetLootSlotLink) ~= "function" then
		return nil
	end
	local ok, link = pcall(GetLootSlotLink, slot)
	if not ok or SK.Secret(link) or type(link) ~= "string" or link == "" then
		return nil
	end
	return link
end

local function slotIsItem(slot)
	if not plainLootLink(slot) then
		return false
	end
	if not GetLootSlotType then
		return true
	end
	local ok, kind = pcall(GetLootSlotType, slot)
	if not ok or SK.Secret(kind) then
		return true
	end
	local itemKind = LOOT_SLOT_ITEM
	if itemKind ~= nil and not SK.Secret(itemKind) then
		return kind == itemKind
	end
	return true
end

local function playerCandidate(slot)
	if not GetMasterLootCandidate or not UnitName then
		return nil
	end
	local name, second = UnitName("player")
	local mine = SK.PersonName(name, second)
	for index = 1, 40 do
		local candidate = GetMasterLootCandidate(slot, index)
		if SK.Secret(candidate) or type(candidate) ~= "string" or candidate == "" then
			break
		end
		local theirs = SK.PersonName(candidate)
		local full = mine ~= "" and string.lower(theirs) == string.lower(mine)
		local firstOnly = not (SK.HasSurname(mine) and SK.HasSurname(theirs))
		local first = firstOnly and SK.FirstName(mine) ~= "" and string.lower(SK.FirstName(theirs)) == string.lower(SK.FirstName(mine))
		if full or first then
			return index
		end
	end
	return nil
end

local function giveSlot(slot, winner)
	local candidate
	if GetMasterLootCandidate then
		for index = 1, 40 do
			local name = GetMasterLootCandidate(slot, index)
			if not name or name == "" then
				break
			end
			if sameName(name, winner) then
				candidate = index
				break
			end
		end
	end
	if not candidate then
		candidate = playerCandidate(slot)
		if candidate and not sameName(winner, UnitName("player")) then
			candidate = nil
		end
	end
	local ok = false
	if candidate then
		ok = pcall(GiveMasterLoot, slot, candidate)
	end
	if not ok then
		ok = pcall(GiveMasterLoot, slot, winner)
	end
	return ok
end

local function slotMatches(slot, entry)
	if not slotIsItem(slot) then
		return false
	end
	local link = plainLootLink(slot)
	if not link then
		return false
	end
	if entry.corpseLink and link ~= entry.corpseLink and itemID(link) ~= entryID(entry) then
		return false
	end
	local wantId = entryID(entry)
	if wantId and itemID(link) ~= wantId then
		return false
	end
	if not matches(link, entry) then
		return false
	end
	return true
end

function SK.Trade:InBags(entry)
	if type(entry) ~= "table" then
		return false
	end
	if findInBags(entry) then
		return true
	end
	local id = entryID(entry)
	if id and GetItemCount then
		local held = GetItemCount(id)
		return type(held) == "number" and held > 0
	end
	return false
end

function SK.Trade:StillOnCorpse(entry)
	if type(entry) ~= "table" or not GetNumLootItems or not GetLootSlotLink then
		return false
	end
	local slots = GetNumLootItems() or 0
	for slot = 1, slots do
		if slotMatches(slot, entry) then
			return true
		end
	end
	return false
end

function SK.Trade:WinnerHolds(entry, winner)
	local mine = ""
	if UnitName then
		local name, second = UnitName("player")
		if SK.PersonName then
			mine = SK.PersonName(name, second)
		elseif type(name) == "string" then
			mine = name
		end
	end
	if not sameName(winner, mine) then
		return false
	end
	if not self:InBags(entry) then
		return false
	end
	if self:StillOnCorpse(entry) then
		return false
	end
	return true
end

function SK.Trade:GiveMasterLoot(entry, winner)
	if not masterLootMethod() or not GiveMasterLoot or not GetNumLootItems then
		return false
	end
	local slots = GetNumLootItems() or 0
	if slots < 1 then
		return false
	end
	local function give(slot)
		if not slotIsItem(slot) then
			return false
		end
		local ok = giveSlot(slot, winner)
		if not ok then
			return false
		end
		if SK.Debug then
			SK.Debug:Line("Trade", "master", SK.Item.Display(entry) .. " to " .. tostring(winner))
		end
		return true
	end
	local function scan(want)
		if entry.corpseSlot and want(entry.corpseSlot) and give(entry.corpseSlot) then
			return true
		end
		for slot = 1, slots do
			if slot ~= entry.corpseSlot and want(slot) and give(slot) then
				return true
			end
		end
		return false
	end
	local function exactSlot(slot)
		local link = plainLootLink(slot)
		return link and exactString(link, entry) or false
	end
	local function idSlot(slot)
		local link = plainLootLink(slot)
		return link and sameItemId(link, entry) and not exactString(link, entry) or false
	end
	if scan(exactSlot) then
		return true
	end
	for slot = 1, slots do
		if exactSlot(slot) then
			return false
		end
	end
	return scan(idSlot)
end

function SK.Trade:GiveAllToSelf(skip)
	if not masterLootMethod() or not GiveMasterLoot or not GetNumLootItems then
		return "Master loot is not available."
	end
	local name = UnitName and UnitName("player") or ""
	local slots = GetNumLootItems() or 0
	local given = 0
	local rows = {}
	for slot = slots, 1, -1 do
		if (not skip or not skip[slot]) and slotIsItem(slot) then
			local link = plainLootLink(slot)
			local quality = nil
			if GetLootSlotInfo then
				local ok, _, _, _, fourth, fifth = pcall(GetLootSlotInfo, slot)
				if ok then
					local function qualityNumber(value)
						if SK.Secret(value) or type(value) ~= "number" then
							return nil
						end
						if value >= 0 and value <= 7 then
							return value
						end
						return nil
					end
					quality = qualityNumber(fifth) or qualityNumber(fourth)
				end
			end
			if giveSlot(slot, name) then
				given = given + 1
				if type(link) == "string" and link ~= "" then
					table.insert(rows, { link = link, quality = quality, slot = slot })
				end
			end
		end
	end
	if given < 1 then
		return "No items were looted."
	end
	return nil, rows
end

local function onAccept(playerAccepted, targetAccepted)
	local function flag(value)
		return value == 1 or value == true
	end
	bothAccepted = flag(playerAccepted) and flag(targetAccepted)
end

local function onError(a, b)
	if not busy then
		return
	end
	local message = a
	if type(a) == "number" then
		message = b
	end
	if type(message) ~= "string" then
		return
	end
	if (ERR_TRADE_BAG_FULL and message == ERR_TRADE_BAG_FULL) or (ERR_INV_FULL and message == ERR_INV_FULL) then
		note("Bags are full. The award stays in Needs Trade.")
		return
	end
	local lower = string.lower(message)
	if string.find(lower, "bag", 1, true) and string.find(lower, "full", 1, true) then
		note("Bags are full. The award stays in Needs Trade.")
		return
	end
	if string.find(lower, "too far", 1, true) or string.find(lower, "out of range", 1, true) then
		note("Out of range. The award stays in Needs Trade.")
	end
end

SK.Events:Register("TRADE_SHOW", onTradeShow)
SK.Events:Register("TRADE_ACCEPT_UPDATE", onAccept)
SK.Events:Register("TRADE_CLOSED", function()
	tradeOpen = false
	retry:Hide()
	finishTrade()
end)
SK.Events:Register("TRADE_REQUEST_CANCEL", function()
	bothAccepted = false
	tradeCancelled = true
end)
SK.Events:Register("UI_ERROR_MESSAGE", onError)
