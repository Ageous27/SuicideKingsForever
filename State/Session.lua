SK = SK or {}
SK.Session = SK.Session or {}

local function samePlayer(name)
	if SK.Secret(name) or type(name) ~= "string" or name == "" then
		return false
	end
	local mine = SK.ShortName(UnitName("player") or "")
	if mine == "" then
		return false
	end
	return string.lower(SK.ShortName(name)) == string.lower(mine)
end

local function methodIsMaster(method)
	if SK.Secret(method) then
		return false
	end
	if method == "master" or method == "masterlooter" then
		return true
	end
	local masterEnum = Enum and Enum.LootMethod and Enum.LootMethod.Masterlooter
	if masterEnum ~= nil and not SK.Secret(masterEnum) and method == masterEnum then
		return true
	end
	return type(method) == "number" and method == 2
end

local function unitIsPlayer(unit)
	if type(unit) ~= "string" or unit == "" or not UnitExists or not UnitExists(unit) or not UnitIsUnit then
		return nil
	end
	return UnitIsUnit("player", unit) and true or false
end

local function raidSlotIsPlayer(index)
	if type(index) ~= "number" or index <= 0 then
		return nil
	end
	local byUnit = unitIsPlayer("raid" .. index)
	if byUnit ~= nil then
		return byUnit
	end
	if GetRaidRosterInfo then
		local name = GetRaidRosterInfo(index)
		if not SK.Secret(name) and type(name) == "string" and name ~= "" then
			return samePlayer(name)
		end
	end
	return nil
end

local function isZero(value)
	if SK.Secret(value) then
		return false
	end
	return value == 0
end

local function playerIsListedMaster(partyId, raidId)
	if isZero(partyId) or isZero(raidId) then
		return true
	end
	if IsInRaid and IsInRaid() then
		local byRaid = raidSlotIsPlayer(raidId)
		if byRaid ~= nil then
			return byRaid
		end
		local byPartyNumber = raidSlotIsPlayer(partyId)
		if byPartyNumber ~= nil then
			return byPartyNumber
		end
		if type(raidId) == "string" and not SK.Secret(raidId) and samePlayer(raidId) then
			return true
		end
		if type(partyId) == "string" and not SK.Secret(partyId) and samePlayer(partyId) then
			return true
		end
		return nil
	end
	if type(partyId) == "number" and partyId > 0 then
		return unitIsPlayer("party" .. partyId)
	end
	local byUnit = unitIsPlayer(partyId)
	if byUnit ~= nil then
		return byUnit
	end
	if type(partyId) == "string" and partyId ~= "" and not SK.Secret(partyId) then
		return samePlayer(partyId)
	end
	local byRaidUnit = unitIsPlayer(raidId)
	if byRaidUnit ~= nil then
		return byRaidUnit
	end
	return nil
end

local function plainFlag(value)
	if SK.Secret(value) then
		return nil
	end
	if value == true then
		return true
	end
	if value == false then
		return false
	end
	return nil
end

local function masterLooterIsPlayer()
	if IsMasterLooter then
		local ok, isMaster = pcall(IsMasterLooter)
		local flag = ok and plainFlag(isMaster) or nil
		if flag == true then
			return true
		end
	end
	if C_PartyInfo and C_PartyInfo.GetLootMethod then
		local ok, method, partyId, raidId = pcall(C_PartyInfo.GetLootMethod)
		if ok and methodIsMaster(method) then
			return playerIsListedMaster(partyId, raidId)
		end
	end
	if GetLootMethod then
		local method, partyIndex, raidIndex = GetLootMethod()
		if methodIsMaster(method) then
			return playerIsListedMaster(partyIndex, raidIndex)
		end
	end
	return nil
end

function SK.Session:IsMasterLooter()
	return masterLooterIsPlayer() == true
end

function SK.Session:IsOfficer()
	if not IsInGroup then
		return true
	end
	local ok, grouped = pcall(IsInGroup)
	if not ok or SK.Secret(grouped) or not grouped then
		return true
	end
	local isMaster = masterLooterIsPlayer()
	if isMaster ~= nil then
		return isMaster
	end
	if not UnitIsGroupLeader then
		return false
	end
	local leadOk, leader = pcall(UnitIsGroupLeader, "player")
	if not leadOk or SK.Secret(leader) then
		return false
	end
	return leader and true or false
end

local function namesMatch(a, b)
	a = string.lower(SK.ShortName(a or ""))
	b = string.lower(SK.ShortName(b or ""))
	return a ~= "" and a == b
end

local function rosterName(index)
	if type(index) ~= "number" or index <= 0 then
		return nil
	end
	if GetRaidRosterInfo then
		local name = GetRaidRosterInfo(index)
		if not SK.Secret(name) and type(name) == "string" and name ~= "" then
			return name
		end
	end
	if UnitName then
		local name = UnitName("raid" .. index)
		if not SK.Secret(name) and type(name) == "string" and name ~= "" then
			return name
		end
	end
	return nil
end

function SK.Session:SenderIsOfficer(sender)
	sender = SK.ShortName(sender or "")
	if sender == "" then
		return false
	end
	if IsMasterLooter then
		local ok, isMaster = pcall(IsMasterLooter)
		if ok and plainFlag(isMaster) == true then
			return namesMatch(sender, UnitName("player"))
		end
	end
	local method, partyId, raidId
	if C_PartyInfo and C_PartyInfo.GetLootMethod then
		local ok, found, party, raid = pcall(C_PartyInfo.GetLootMethod)
		if ok and methodIsMaster(found) then
			method, partyId, raidId = found, party, raid
		end
	end
	if not method and GetLootMethod then
		local found, party, raid = GetLootMethod()
		if methodIsMaster(found) then
			method, partyId, raidId = found, party, raid
		end
	end
	if method then
		if isZero(partyId) or isZero(raidId) then
			return namesMatch(sender, UnitName("player"))
		end
		local name
		if IsInRaid and IsInRaid() then
			name = rosterName(raidId) or rosterName(partyId)
			if not name and not SK.Secret(raidId) and type(raidId) == "string" and raidId ~= "" then
				name = raidId
			end
			if not name and not SK.Secret(partyId) and type(partyId) == "string" and partyId ~= "" then
				name = partyId
			end
		elseif not SK.Secret(partyId) and type(partyId) == "number" and partyId > 0 and UnitName then
			name = UnitName("party" .. partyId)
		elseif not SK.Secret(partyId) and type(partyId) == "string" and partyId ~= "" then
			name = partyId
		end
		if type(name) == "string" and name ~= "" then
			return namesMatch(sender, name)
		end
		return false
	end
	if UnitIsGroupLeader and UnitIsGroupLeader("player") and namesMatch(sender, UnitName("player")) then
		return true
	end
	if IsInRaid and IsInRaid() and GetNumGroupMembers and GetRaidRosterInfo then
		local count = GetNumGroupMembers()
		if type(count) == "number" and count > 0 then
			for i = 1, count do
				local name, rank = GetRaidRosterInfo(i)
				if rank == 2 and type(name) == "string" and namesMatch(sender, name) then
					return true
				end
			end
		end
	end
	if IsInGroup and IsInGroup() and not (IsInRaid and IsInRaid()) and UnitName and UnitIsGroupLeader then
		local count = GetNumGroupMembers and GetNumGroupMembers() or 0
		if type(count) == "number" then
			for i = 1, count do
				local unit = "party" .. i
				if UnitIsGroupLeader(unit) and namesMatch(sender, UnitName(unit)) then
					return true
				end
			end
		end
	end
	return false
end

function SK.Session:IsSeeding()
	local session = SK.Saved:Session()
	return session.seeding and true or false
end

function SK.Session:IsLocked()
	return SK.Saved:Session().locked and true or false
end

function SK.Session:LockedTeam()
	local teamId = SK.Saved:Session().lockedTeam
	if type(teamId) == "string" and teamId ~= "" then
		return teamId
	end
	return nil
end

function SK.Session:TeamIsLocked(teamId)
	if not self:IsLocked() then
		return false
	end
	local lockedId = self:LockedTeam()
	if not lockedId then
		return true
	end
	if not teamId and SK.Teams then
		teamId = SK.Teams:TeamId()
	end
	return teamId == lockedId
end

function SK.Session:Unlock()
	local session = SK.Saved:Session()
	session.locked = false
	session.lockedTeam = nil
	session.pendingJoins = {}
	session.blocked = {}
	session.joinAnswers = {}
	session.raidAtLock = nil
end

function SK.Session:UnlockRaid()
	if not self:IsOfficer() then
		return "Officer only"
	end
	if not self:IsLocked() then
		return "The raid is not locked."
	end
	if SK.Sync and SK.Sync.BroadcastTeam then
		SK.Sync:BroadcastTeam("0")
	end
	self:Unlock()
	SK.Events:Fire("SK_LIST_CHANGED", "unlock")
	return nil
end

function SK.Session:SetBlocked(name, waiting)
	local key = string.lower(SK.ShortName(name))
	if key == "" then
		return
	end
	local session = SK.Saved:Session()
	session.blocked = session.blocked or {}
	if waiting then
		session.blocked[key] = true
	else
		session.blocked[key] = nil
	end
	SK.Events:Fire("SK_LIST_CHANGED", "join")
end

function SK.Session:ApplyLock(locked)
	if self:IsOfficer() then
		return
	end
	local session = SK.Saved:Session()
	session.locked = locked and true or false
	if not session.locked then
		session.blocked = {}
		session.pendingJoins = {}
	end
end

function SK.Session:RefreshSeeding()
	local seeding = false
	local core = SK.List:Core()
	for i = 1, #core do
		if not core[i].position then
			seeding = true
			break
		end
	end
	SK.Saved:Session().seeding = seeding
	return seeding
end

local function db()
	return SK.Saved:Session()
end

local function changed(reason)
	SK.Events:Fire("SK_SESSION", reason or "change")
end

local function say(text, warning)
	SK.Events:Fire("SK_ANNOUNCE", text, warning and true or false)
end

function SK.Session:Live()
	return db().live
end

function SK.Session:Waiting()
	return db().waiting
end

function SK.Session:NeedsTrade()
	return db().needsTrade
end

function SK.Session:Selected()
	local id = db().selected
	if not id then
		return nil
	end
	local waiting = db().waiting
	for i = 1, #waiting do
		if waiting[i].id == id then
			return waiting[i]
		end
	end
	return nil
end

function SK.Session:Note()
	return db().note or ""
end

function SK.Session:SetNote(text)
	db().note = text or ""
	changed("note")
end

function SK.Session:MarkDelivered(id)
	local trades = db().needsTrade
	local found
	for i = 1, #trades do
		if trades[i].id == id then
			found = table.remove(trades, i)
			break
		end
	end
	if not found then
		return false
	end
	if found.historyId and SK.History and SK.History.MarkDelivered then
		SK.History:MarkDelivered(found.historyId)
	end
	db().note = SK.Item.Display(found) .. " delivered to " .. (found.winner or "") .. "."
	changed("deliver")
	return true
end

local function shownItem(item)
	if SK.Item and SK.Item.ChatLink then
		return SK.Item.ChatLink(item)
	end
	return item.name or item.link or "item"
end

local function linkItemID(link)
	if type(link) ~= "string" then
		return nil
	end
	return tonumber(string.match(link, "item:(%d+)"))
end

local function entryItemID(entry)
	if type(entry) ~= "table" then
		return nil
	end
	return tonumber(entry.itemID) or linkItemID(entry.link) or linkItemID(entry.raw)
end

local function pendingName(entry, id)
	if entry.name and entry.name ~= "" and not string.find(entry.name, "^item:", 1) then
		return entry.name
	end
	if SK.Item and SK.Item.Display then
		local name = SK.Item.Display(entry)
		if name and name ~= "" and name ~= "Loading item..." then
			return name
		end
	end
	return "item:" .. tostring(id)
end

function SK.Session:RaidId()
	local id = db().raidId
	if type(id) ~= "string" or id == "" then
		return nil
	end
	return id
end

function SK.Session:EnsureRaid()
	local current = self:RaidId()
	if current then
		return current
	end
	if not self:IsOfficer() then
		return nil
	end
	local session = db()
	session.raidSerial = (tonumber(session.raidSerial) or 0) + 1
	session.raidId = tostring(time()) .. "-" .. tostring(session.raidSerial)
	changed("raid")
	return session.raidId
end

function SK.Session:SetRaidId(id)
	if self:IsOfficer() then
		return
	end
	if id == "" then
		id = nil
	end
	local session = db()
	if session.raidId == id then
		return
	end
	session.raidId = id
	if not id then
		session.pendingRemote = {}
	end
	changed("raid")
end

function SK.Session:PendingItems()
	local items = {}
	local seen = {}
	local raid = self:RaidId()
	local function add(entry)
		local id = entryItemID(entry)
		if not id or seen[id] then
			return
		end
		seen[id] = true
		table.insert(items, {
			itemID = id,
			link = entry.link or entry.raw,
			name = pendingName(entry, id),
			listId = entry.listId,
			listName = entry.listName,
			seeding = entry.seeding,
		})
	end
	local function addStored(entry)
		if type(entry) ~= "table" or not raid or entry.raidId ~= raid then
			return
		end
		add(entry)
	end
	local waiting = db().waiting or {}
	for i = 1, #waiting do
		addStored(waiting[i])
	end
	addStored(db().live)
	if GetNumLootItems and GetLootSlotLink then
		local count = GetNumLootItems() or 0
		for index = 1, count do
			local link = GetLootSlotLink(index)
			if not SK.Secret(link) and type(link) == "string" and string.find(link, "item:", 1, true) and self:MeetsLootThreshold(link, index) then
				add({ link = link, raw = link })
			end
		end
	end
	if not self:IsOfficer() then
		local remote = db().pendingRemote or {}
		for i = 1, #remote do
			add(remote[i])
		end
	end
	return items
end

function SK.Session:SetPendingRemote(items)
	if self:IsOfficer() then
		return
	end
	if type(items) ~= "table" then
		items = {}
	end
	db().pendingRemote = items
	changed("pending")
end

local pendingParts = nil

local function pendingBody(body)
	local genText, indexText, countText, rest = string.match(body, "^(%d+),(%d+),(%d+),(.*)$")
	if not genText then
		pendingParts = nil
		return body
	end
	local gen = tonumber(genText)
	local index = tonumber(indexText)
	local count = tonumber(countText)
	if not gen or not index or not count or count < 1 or index < 1 or index > count then
		pendingParts = nil
		return body
	end
	if not pendingParts or pendingParts.gen ~= gen or index == 1 then
		pendingParts = { gen = gen, count = count, pieces = {} }
	end
	pendingParts.pieces[index] = rest
	local all = {}
	for i = 1, pendingParts.count do
		if not pendingParts.pieces[i] then
			return nil
		end
		table.insert(all, pendingParts.pieces[i])
	end
	pendingParts = nil
	return table.concat(all, ";")
end

function SK.Session:ApplyPendingMessage(text)
	if type(text) ~= "string" then
		return
	end
	local body = pendingBody(string.match(text, "^P,(.*)$") or "")
	if body == nil then
		return
	end
	local items = {}
	if body ~= "" then
		for piece in string.gmatch(body, "[^;]+") do
			local idText, value = string.match(piece, "^(%d+)=(.*)$")
			local id = tonumber(idText or piece)
			if id then
				local name = value
				local link = "item:" .. tostring(id)
				if type(value) == "string" and string.find(value, "|Hitem", 1, true) then
					link = value
					name = string.match(value, "%[(.-)%]")
				elseif value == "" then
					name = nil
				end
				table.insert(items, {
					itemID = id,
					name = name,
					link = link,
				})
			end
		end
	end
	self:SetPendingRemote(items)
end

local dropCopiesSeen

local function openRows(itemID)
	if not itemID then
		return 0
	end
	local session = db()
	local count = 0
	local waiting = session.waiting
	for i = 1, #waiting do
		if entryItemID(waiting[i]) == itemID then
			count = count + 1
		end
	end
	if entryItemID(session.live) == itemID then
		count = count + 1
	end
	return count
end

function SK.Session:Queue(link, mode)
	if not self:IsOfficer() then
		return "Officer only"
	end
	link = SK.Trim(link)
	if link == "" then
		return "Paste an item link."
	end
	local info = SK.Item.Describe(link)
	local itemID = info.itemID or linkItemID(link)
	if mode == "drop" and itemID and dropCopiesSeen then
		local seen = dropCopiesSeen(itemID)
		if seen > 0 and openRows(itemID) >= seen then
			return nil
		end
	end
	if mode ~= "drop" and mode ~= "corpse" and itemID and openRows(itemID) > 0 then
		local held = GetItemCount and GetItemCount(itemID)
		if type(held) ~= "number" or held <= openRows(itemID) then
			return "That item is already waiting."
		end
	end
	local waiting = db().waiting
	local id = "i" .. tostring(time()) .. tostring(#waiting + 1)
	local entry = {
		id = id,
		raw = link,
		link = info.link or link,
		name = info.name or "Loading item...",
		icon = info.icon,
		itemID = info.itemID,
		raidId = self:EnsureRaid(),
	}
	if SK.Teams then
		SK.Teams:Assign(entry)
	end
	table.insert(waiting, entry)
	db().selected = id
	db().note = (info.name or "Item") .. " added to Waiting."
	changed("queue")
	return nil
end

function SK.Session:RemoveWaiting(id)
	if not self:IsOfficer() then
		return "Officer only"
	end
	local waiting = db().waiting
	for i = 1, #waiting do
		if waiting[i].id == id then
			local name = SK.Item.Display(waiting[i])
			if waiting[i].corpseSlot and self.ReleaseCorpseSlot then
				self:ReleaseCorpseSlot(waiting[i].corpseSlot)
			end
			table.remove(waiting, i)
			if db().selected == id then
				local nextItem = waiting[i] or waiting[i - 1]
				db().selected = nextItem and nextItem.id or nil
			end
			db().note = name .. " removed from Waiting."
			changed("queue")
			return nil
		end
	end
	return "That item is not waiting."
end

function SK.Session:AwardWaiting(id, winnerName)
	if not self:IsOfficer() then
		return "Officer only"
	end
	winnerName = SK.ShortName(winnerName)
	if winnerName == "" then
		return "Pick a player."
	end
	local waiting = db().waiting
	local entry
	local index
	for i = 1, #waiting do
		if waiting[i].id == id then
			entry = waiting[i]
			index = i
			break
		end
	end
	if not entry then
		return "That item is not waiting."
	end
	local event = {
		type = "loot",
		action = "Award",
		name = winnerName,
		detail = SK.Item.Display(entry),
		item = entry.link,
		itemID = entry.itemID,
		officer = UnitName("player"),
		delivered = false,
		teamId = entry.teamId,
		teamName = entry.teamName,
		listId = entry.listId,
		listName = entry.listName,
		raidId = entry.raidId or self:EnsureRaid(),
	}
	local given = SK.Trade and SK.Trade.GiveMasterLoot and SK.Trade:GiveMasterLoot(entry, winnerName)
	local held = not given and SK.Trade and SK.Trade.WinnerHolds and SK.Trade:WinnerHolds(entry, winnerName)
	if given or held then
		event.delivered = true
	end
	SK.History:Append(event)
	if given then
		say(winnerName .. " awarded " .. shownItem(entry) .. ".")
		db().note = SK.Item.Display(entry) .. " given to " .. winnerName .. " by master loot."
	elseif held then
		say(winnerName .. " awarded " .. shownItem(entry) .. ".")
		db().note = SK.Item.Display(entry) .. " awarded to " .. winnerName .. ". It is already in their bags."
	else
		table.insert(db().needsTrade, {
			id = entry.id,
			link = entry.link,
			name = entry.name,
			winner = winnerName,
			method = "Award",
			icon = entry.icon,
			itemID = entry.itemID,
			raw = entry.raw,
			historyId = event.id,
		})
		say(winnerName .. " awarded " .. shownItem(entry) .. ". Open trade.")
		if SK.Chat and SK.Chat.Whisper then
			SK.Chat:Whisper(winnerName, "You won " .. shownItem(entry) .. ". Open trade.")
		end
		db().note = SK.Item.Display(entry) .. " awarded to " .. winnerName .. ". It is in Needs Trade."
	end
	table.remove(waiting, index)
	if db().selected == id then
		local nextItem = waiting[index] or waiting[index - 1]
		db().selected = nextItem and nextItem.id or nil
	end
	changed("award")
	return nil
end

function SK.Session:ClearWaiting()
	if not self:IsOfficer() then
		return "Officer only"
	end
	local waiting = db().waiting
	local count = #waiting
	for i = count, 1, -1 do
		if waiting[i].corpseSlot and self.ReleaseCorpseSlot then
			self:ReleaseCorpseSlot(waiting[i].corpseSlot)
		end
		table.remove(waiting, i)
	end
	db().selected = nil
	if count > 0 then
		db().note = "Removed all items from Waiting."
		changed("queue")
	end
	return nil
end

function SK.Session:RemoveNeedsTrade(id)
	if not self:IsOfficer() then
		return "Officer only"
	end
	local trades = db().needsTrade
	for i = 1, #trades do
		if trades[i].id == id then
			local name = SK.Item.Display(trades[i])
			table.remove(trades, i)
			db().note = name .. " removed from Needs Trade."
			changed("trade")
			return nil
		end
	end
	return "That item is not in Needs Trade."
end

function SK.Session:Select(id)
	db().selected = id
	changed("select")
end

local function removeResponses(live, name)
	local key = string.lower(name)
	local i = 1
	while i <= #live.responses do
		if string.lower(live.responses[i].name) == key then
			table.remove(live.responses, i)
		else
			i = i + 1
		end
	end
end

local function firstResponse(live, name)
	local key = string.lower(name)
	for i = 1, #live.responses do
		local row = live.responses[i]
		if string.lower(row.name) == key and not row.duplicate then
			return row
		end
	end
	return nil
end

local function recentSameRoll(live, name, roll)
	if not roll then
		return false
	end
	local key = string.lower(name)
	local now = time()
	for i = 1, #live.responses do
		local row = live.responses[i]
		if string.lower(row.name) == key and row.roll == roll and (now - (row.at or 0)) <= 3 then
			return true
		end
	end
	return false
end

function SK.Session:PlusCount(name)
	local map = SK.Saved:Session().plus
	if type(map) ~= "table" then
		return 0
	end
	return map[string.lower(SK.ShortName(name or ""))] or 0
end

function SK.Session:PlusSuffix(name)
	local count = self:PlusCount(name)
	if count > 0 then
		return " +" .. tostring(count)
	end
	return ""
end

function SK.Session:AddPlus(name)
	if not self:PugInRaid() then
		return
	end
	local key = string.lower(SK.ShortName(name or ""))
	if key == "" then
		return
	end
	local session = SK.Saved:Session()
	if type(session.plus) ~= "table" then
		session.plus = {}
	end
	session.plus[key] = (session.plus[key] or 0) + 1
	if SK.Events then
		SK.Events:Fire("SK_LIST_CHANGED", "plus")
	end
end

function SK.Session:PugInRaid()
	if not IsInRaid or not IsInRaid() then
		return false
	end
	if not SK.Roster or not SK.Roster.RaidMembers then
		return false
	end
	local members = SK.Roster:RaidMembers()
	local present = {}
	for i = 1, #members do
		present[string.lower(SK.ShortName(members[i].name))] = true
	end
	local list = SK.Saved:List()
	for i = 1, #list do
		local row = list[i]
		if (row.pug or row.status == "Pug/fill") and present[string.lower(row.name)] then
			return true
		end
	end
	return false
end

function SK.Session:Contest()
	if not self:PugInRaid() then
		return nil
	end
	return { active = true, plus = SK.Saved:Session().plus }
end

function SK.Session:AbsentRolls()
	local live = self:Live()
	if not live or live.state == "open" or live.state == "rolloff" then
		return {}
	end
	local rolled = {}
	local function mark(name)
		name = SK.ShortName(name)
		if name == "" then
			return
		end
		rolled[string.lower(name)] = true
		if SK.Roster and SK.Roster.Resolve then
			local resolved = SK.Roster:Resolve(name)
			if type(resolved) == "string" and resolved ~= "" then
				rolled[string.lower(resolved)] = true
			end
		end
	end
	for i = 1, #(live.responses or {}) do
		mark(live.responses[i].name)
	end
	local members = {}
	if SK.Roster and SK.Roster.Members then
		for _, member in pairs(SK.Roster:Members()) do
			table.insert(members, member)
		end
	end
	table.sort(members, function(a, b)
		return (a.name or "") < (b.name or "")
	end)
	local missing = {}
	for i = 1, #members do
		local name = members[i].name or ""
		if name ~= "" and not rolled[string.lower(name)] then
			table.insert(missing, {
				name = name,
				class = members[i].class,
				noRoll = true,
			})
		end
	end
	return missing
end

function SK.Session:Decision()
	local live = self:Live()
	if not live then
		return nil
	end
	local rolloff = nil
	if live.rolloff and live.state ~= "open" then
		rolloff = live.rolloff
	end
	return SK.Rules.Priority.Decide(live.responses, live.seeding, rolloff, self:Contest())
end

function SK.Session:ChoicesForItem(name, item)
	name = SK.ShortName(name)
	local row
	if item and item.listId and SK.Teams then
		row = SK.Teams:Row(item.listId, name)
	else
		row = SK.List:Find(name)
	end
	local seeding = self:IsSeeding()
	if item and item.seeding ~= nil then
		seeding = item.seeding
	elseif item and item.listId and SK.Teams and SK.Teams.IsSeeding then
		seeding = SK.Teams:IsSeeding(item.listId)
	end
	local blocked = SK.Saved:Session().blocked
	local key = string.lower(name)
	if blocked and blocked[key] then
		return {}
	end
	return SK.Rules.Priority.Choices(row, seeding, self:IsLocked())
end

function SK.Session:ChoicesFor(name)
	local live = self:Live()
	local blocked = SK.Saved:Session().blocked
	local key = string.lower(SK.ShortName(name))
	if blocked and blocked[key] then
		return {}
	end
	if live and live.state == "rolloff" and live.rolloff then
		if not live.rolloff.names[key] then
			return {}
		end
		return { live.rolloff.tier, "Pass" }
	end
	return self:ChoicesForItem(name, live)
end

local function announceReroll(record)
	if record.duplicate or record.late or record.choice == "Duplicate" then
		return
	end
	if record.choice == "Pass" then
		say(record.name .. " passes.")
		return
	end
	local roll = record.roll and tostring(record.roll) or ""
	if roll == "" then
		return
	end
	if record.choice == "Roll" then
		say("Re-roll: " .. record.name .. ", roll " .. roll .. ".")
		return
	end
	say("Re-roll: " .. record.name .. ", " .. record.choice .. ", roll " .. roll .. ".")
end

function SK.Session:Respond(name, choice, roll, source, positionHint)
	local live = self:Live()
	local accepting = live and (live.state == "open" or live.state == "rolloff" or live.state == "closed")
	if not accepting then
		return
	end
	local late = live.state == "closed" or time() > (live.endsAt or 0)
	name = SK.ShortName(name)
	if name == "" then
		return
	end
	local choices = self:ChoicesFor(name)
	local hintedBid = choice == "Bid" and type(positionHint) == "string" and positionHint ~= ""
	if not SK.Rules.Priority.Allows(choices, choice) then
		if SK.Debug then
			SK.Debug:Line("Session", "ignore", name .. " " .. tostring(choice))
		end
		return
	end
	if choice == "MS" or choice == "OS" or choice == "Roll" then
		roll = tonumber(roll)
		if not roll or roll < 1 or roll > 100 then
			return
		end
		roll = math.floor(roll)
	elseif choice == "Bid" then
		roll = tonumber(roll)
		if roll then
			if roll < 1 or roll > 100 then
				return
			end
			roll = math.floor(roll)
		end
	else
		roll = nil
	end
	local row
	if live.listId and SK.Teams then
		row = SK.Teams:Row(live.listId, name)
	else
		row = SK.List:Find(name)
	end
	local realPug = row and row.pug and true or false
	local fillStatus = row and row.status == "Pug/fill"
	local record = {
		name = row and row.name or name,
		choice = choice,
		roll = roll,
		position = row and row.position or nil,
		status = row and row.status or nil,
		pug = (realPug or fillStatus) and true or false,
		unseeded = row and (not realPug) and (not row.position) or false,
		source = source or "popup",
		at = time(),
		late = late or nil,
	}
	if hintedBid and positionHint == "unseeded" and not record.position and record.unseeded then
		record.unseeded = true
	end
	if choice == "Bid" and record.roll then
		local key = string.lower(record.name)
		local now = time()
		for i = 1, #live.responses do
			local prior = live.responses[i]
			if string.lower(prior.name) == key and prior.roll == record.roll and not prior.duplicate and (now - (prior.at or 0)) <= 3 and (prior.choice == "MS" or prior.choice == "OS") then
				prior.choice = "Bid"
				prior.source = source or prior.source
				changed("response")
				return
			end
		end
	end
	if recentSameRoll(live, record.name, record.roll) then
		return
	end
	local prior = firstResponse(live, record.name)
	if prior then
		if choice == "MS" and prior.choice == "Bid" and not prior.roll and source ~= "change" then
			prior.roll = record.roll
			prior.at = record.at
			changed("response")
			return
		end
		if choice == "Bid" and prior.choice ~= "Duplicate" then
			if prior.choice ~= "Bid" or (not prior.roll and record.roll) then
				prior.choice = "Bid"
				if record.roll then
					prior.roll = record.roll
				end
				prior.position = record.position
				prior.unseeded = record.unseeded
				prior.pug = record.pug
				prior.source = record.source
				prior.at = record.at
				changed("response")
			end
			return
		end
		if not late and source == "change" and choice ~= prior.choice and prior.choice ~= "Duplicate" then
			prior.choice = record.choice
			prior.roll = record.roll
			prior.position = record.position
			prior.unseeded = record.unseeded
			prior.pug = record.pug
			prior.source = record.source
			prior.at = record.at
			prior.duplicate = nil
			prior.original = nil
			prior.late = nil
			changed("response")
			return
		end
		if choice ~= "MS" and choice ~= "OS" and choice ~= "Roll" then
			return
		end
		record.duplicate = true
		record.original = choice
		record.choice = "Duplicate"
		record.late = nil
	end
	table.insert(live.responses, record)
	changed("response")
	if live.state == "rolloff" then
		announceReroll(record)
	end
end

function SK.Session:SetOverride(name)
	local live = self:Live()
	if not live or live.state == "open" or live.state == "rolloff" then
		return
	end
	live.override = name
	changed("override")
end

local function removeWaiting(id)
	local waiting = db().waiting
	for i = 1, #waiting do
		if waiting[i].id == id then
			table.remove(waiting, i)
			return
		end
	end
end

local function findWaiting(id)
	local waiting = db().waiting
	for i = 1, #waiting do
		if waiting[i].id == id then
			return waiting[i], i
		end
	end
	return nil
end

function SK.Session:Start()
	if not self:IsOfficer() then
		return "Officer only"
	end
	if SK.Gargul and SK.Gargul:UseGargul() then
		return "Loot is running in Gargul."
	end
	if self:Live() then
		return "An item is already live."
	end
	local item = self:Selected()
	if not item then
		return "Select a Waiting item."
	end
	if SK.Teams then
		SK.Teams:Assign(item)
		if not item.listId then
			return "Pick a list for this item."
		end
	end
	local settings = SK.Settings:Get()
	local duration = settings.timer or 15
	local countdown = settings.countdown or 5
	db().live = {
		id = item.id,
		link = item.link,
		name = item.name,
		icon = item.icon,
		itemID = item.itemID,
		raw = item.raw or item.link,
		started = time(),
		duration = duration,
		countdownFrom = countdown,
		endsAt = time() + duration,
		nonce = tostring(time()) .. tostring(math.random(1000, 9999)),
		state = "open",
		responses = {},
		rolloff = nil,
		said = {},
		seeding = (item.listId and SK.Teams and SK.Teams:IsSeeding(item.listId)) or self:IsSeeding(),
		override = nil,
		rolloffTries = 0,
		listId = item.listId,
		listName = item.listName,
		listPick = item.listPick,
		corpseSlot = item.corpseSlot,
		corpseLink = item.corpseLink,
		teamId = SK.Teams and SK.Teams:TeamId() or nil,
		teamName = SK.Teams and SK.Teams:TeamName() or nil,
		raidId = item.raidId or self:EnsureRaid(),
	}
	removeWaiting(item.id)
	db().selected = nil
	local listLabel = item.listName or "list"
	db().note = SK.Item.Display(item) .. " is live on " .. listLabel .. ". " .. duration .. " seconds."
	say(shownItem(item) .. " — " .. listLabel .. " — Type 'Bid', or MS /roll 100, OS /roll 99. " .. duration .. " seconds.", true)
	changed("start")
	if SK.UI and SK.UI.ShowRollPopup then
		SK.UI.ShowRollPopup("start")
	end
	return nil
end

local function winnerRecord(live, decision)
	if live.override then
		local key = string.lower(live.override)
		for i = 1, #live.responses do
			local row = live.responses[i]
			if string.lower(row.name) == key and not row.duplicate and row.choice ~= "Pass" then
				return row
			end
		end
	end
	return decision and decision.winner or nil
end

function SK.Session:RulesWinner()
	local decision = self:Decision()
	if not decision then
		return nil, nil
	end
	return decision.winner, decision
end

function SK.Session:Chosen()
	local live = self:Live()
	if not live then
		return nil
	end
	local decision = self:Decision()
	return winnerRecord(live, decision), decision
end

local function labelName(name)
	if SK.ShortName then
		name = SK.ShortName(name)
	end
	if type(name) ~= "string" then
		return ""
	end
	return string.lower(name)
end

function SK.Session:ResultLabel(row, winner)
	if type(row) ~= "table" then
		return ""
	end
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
	if type(winner) ~= "table" or labelName(winner.name) == "" then
		return ""
	end
	if labelName(row.name) == labelName(winner.name) then
		local reason = "High roll"
		if winner.choice == "Bid" then
			reason = "Best Bid"
		elseif winner.choice == "MS" then
			reason = "Best MS"
		elseif winner.choice == "OS" then
			reason = "Best OS"
		elseif winner.choice == "Roll" then
			reason = "High roll"
		elseif winner.choice and winner.choice ~= "" then
			reason = winner.choice
		end
		return "Wins - " .. reason
	end
	if winner.choice == "Bid" and row.choice == "Bid" then
		return "Outbid"
	end
	if winner.choice == "Bid" then
		return "Bid beats " .. (row.choice or "")
	end
	if winner.choice == "MS" and row.choice == "OS" then
		return "Lower tier"
	end
	if row.choice == winner.choice then
		return "Lower roll"
	end
	return ""
end

function SK.Session:LeadingLine()
	local live = self:Live()
	if not live or (live.state ~= "open" and live.state ~= "rolloff") then
		return ""
	end
	local winner, decision = self:RulesWinner()
	if winner and winner.name and winner.name ~= "" then
		local roll = winner.roll and tostring(winner.roll) or ""
		if winner.choice == "Roll" then
			return "Winning: " .. winner.name .. ", roll " .. roll
		end
		if roll ~= "" then
			return "Winning: " .. winner.name .. ", " .. (winner.choice or "") .. ", roll " .. roll
		end
		return "Winning: " .. winner.name .. ", " .. (winner.choice or "")
	end
	local tie = decision and decision.tie
	if tie and type(tie.names) == "table" and #tie.names > 0 then
		local who = {}
		local tiedRoll = nil
		for i = 1, #tie.names do
			who[i] = tie.names[i].name
			if tie.names[i].roll then
				tiedRoll = tie.names[i].roll
			end
		end
		table.sort(who)
		local tier = tie.tier or ""
		local detail = tier
		if tier == "Roll" then
			detail = tiedRoll and ("roll " .. tostring(tiedRoll)) or "roll"
		elseif tiedRoll then
			detail = tier .. ", roll " .. tostring(tiedRoll)
		end
		return "Tie: " .. table.concat(who, ", ") .. ", " .. detail
	end
	return "Winning: none yet"
end

local function leaderClass(name, listId)
	local row
	if listId and SK.Teams and SK.Teams.Row then
		row = SK.Teams:Row(listId, name)
	end
	if not row and SK.List and SK.List.Find then
		row = SK.List:Find(name)
	end
	return row and row.class or ""
end

function SK.Session:NoteLeader(endsAt, name, choice, detail, class)
	local view = {
		endsAt = tonumber(endsAt) or 0,
		name = name or "",
		choice = choice or "",
		detail = detail or "",
		class = class or "",
	}
	local live = self:Live()
	if live and tonumber(live.endsAt) == view.endsAt then
		live.leaderView = view
		self.pendingLeader = nil
	else
		self.pendingLeader = view
	end
	changed("leader")
end

function SK.Session:LeaderView()
	local live = self:Live()
	if not live or (live.state ~= "open" and live.state ~= "rolloff") then
		return nil
	end
	if self:IsOfficer() then
		local winner = self:RulesWinner()
		if not winner or not winner.name or winner.name == "" then
			return nil
		end
		local detail = ""
		if winner.choice == "Bid" then
			if winner.unseeded or not winner.position then
				detail = "unseeded"
			else
				detail = tostring(winner.position)
			end
		elseif winner.roll then
			detail = tostring(winner.roll)
		end
		return {
			name = winner.name,
			choice = winner.choice or "",
			detail = detail,
			class = leaderClass(winner.name, live.listId),
		}
	end
	local view = live.leaderView
	if type(view) ~= "table" or view.name == nil or view.name == "" then
		return nil
	end
	if tonumber(view.endsAt) ~= tonumber(live.endsAt) then
		return nil
	end
	return view
end

local function copyResponses(list)
	local out = {}
	for i = 1, #list do
		local row = list[i]
		local copy = {}
		for key, value in pairs(row) do
			copy[key] = value
		end
		table.insert(out, copy)
	end
	return out
end

local function beginRolloff(live, tie)
	if tie.side and not live.sideBase then
		live.sideBase = copyResponses(live.responses)
	end
	live.rolloffTries = (live.rolloffTries or 0) + 1
	if live.rolloffTries > 3 then
		live.state = "closed"
		live.rolloff = { tier = tie.tier, names = live.rolloff and live.rolloff.names or {} }
		db().note = "Still tied. Pick an override, then Award."
		say("Roll-off still tied. Officer will pick the winner.")
		changed("close")
		return
	end
	local names = {}
	local label = {}
	for i = 1, #tie.names do
		local person = tie.names[i]
		names[string.lower(person.name)] = true
		table.insert(label, person.name)
		removeResponses(live, person.name)
	end
	local tier = tie.tier
	if tier == "Bid" then
		tier = "Roll"
	end
	live.rolloff = { tier = tier, names = names, side = tie.side and true or false }
	live.state = "rolloff"
	live.override = nil
	live.said = {}
	live.endsAt = time() + (live.duration or 15)
	local who = table.concat(label, ", ")
	local tiedRoll = nil
	for i = 1, #tie.names do
		if tie.names[i].roll then
			tiedRoll = tie.names[i].roll
			break
		end
	end
	local seconds = tostring(live.duration or 15)
	local detail = tier
	if tier == "Roll" then
		detail = tiedRoll and ("roll " .. tostring(tiedRoll)) or "roll"
	elseif tiedRoll then
		detail = tier .. ", roll " .. tostring(tiedRoll)
	end
	local line = "Tie: " .. who .. ", " .. detail .. ". Re-roll. " .. seconds .. " seconds."
	db().note = line
	say(line)
	changed("rolloff")
end

function SK.Session:CloseTimer()
	local live = self:Live()
	if not live or (live.state ~= "open" and live.state ~= "rolloff") then
		return
	end
	local decision = self:Decision()
	if decision.tie then
		if live.rolloff and live.rolloff.side then
			decision.tie.side = true
		end
		if live.rolloff and live.rolloff.tier == "Roll" then
			decision.tie.tier = "Roll"
		end
		beginRolloff(live, decision.tie)
		return
	end
	if live.rolloff and live.rolloff.side and decision.winner and not decision.winner.pug and live.sideBase then
		local core = {}
		for i = 1, #live.sideBase do
			if not live.sideBase[i].pug then
				table.insert(core, live.sideBase[i])
			end
		end
		local coreDecision = SK.Rules.Priority.Decide(core, live.seeding, nil, nil)
		if coreDecision.tie then
			beginRolloff(live, coreDecision.tie)
			return
		end
	end
	live.state = "closed"
	local winner = decision.winner
	if winner then
		local roll = winner.roll and tostring(winner.roll) or ""
		db().note = winner.name .. " wins by " .. winner.choice .. (roll ~= "" and (" " .. roll) or "") .. ". Award, disenchant, or cancel."
		if winner.choice == "Bid" then
			local where = winner.position or (winner.unseeded and "unseeded")
			if where then
				say("Winner: " .. winner.name .. ", Bid position " .. where .. ".")
			else
				say("Winner: " .. winner.name .. ", Bid.")
			end
		elseif winner.choice == "Roll" then
			say("Winner: " .. winner.name .. ", roll " .. roll .. ".")
		else
			say("Winner: " .. winner.name .. ", " .. winner.choice .. (roll ~= "" and (", roll " .. roll) or "") .. ".")
		end
	else
		db().note = live.name .. " is closed. No response. Disenchant or cancel."
		say(live.name .. " closed with no winner.")
	end
	changed("close")
end

function SK.Session:EndEarly()
	if not self:IsOfficer() then
		return "Officer only"
	end
	local live = self:Live()
	if not live or (live.state ~= "open" and live.state ~= "rolloff") then
		return "The timer is already closed."
	end
	live.endsAt = time()
	self:CloseTimer()
	return nil
end

local enteredAt = 0

local function inGroup()
	if IsInRaid then
		local ok, raid = pcall(IsInRaid)
		if ok and not SK.Secret(raid) and raid then
			return true
		end
	end
	if IsInGroup then
		local ok, grouped = pcall(IsInGroup)
		if ok and not SK.Secret(grouped) and grouped then
			return true
		end
	end
	return false
end

local function instanceKind()
	if not GetInstanceInfo then
		return nil
	end
	local ok, _, kind = pcall(GetInstanceInfo)
	if not ok or SK.Secret(kind) or type(kind) ~= "string" then
		return nil
	end
	return kind
end

local function inInstance()
	local kind = instanceKind()
	return kind == "raid" or kind == "party"
end

local function inRaidZone()
	return instanceKind() == "raid"
end

local function raidIsOpen(session)
	if session.locked or (session.raidId and session.raidId ~= "") then
		return true
	end
	if not SK.Saved or not SK.Saved.List then
		return false
	end
	local list = SK.Saved:List()
	for i = 1, #list do
		if list[i].pug then
			return true
		end
	end
	return false
end

function SK.Session:CheckAway()
	if type(SKDB) ~= "table" or type(SKDB.session) ~= "table" then
		return
	end
	local now = time()
	if enteredAt == 0 then
		enteredAt = now
	end
	local session = SKDB.session
	local grouped = inGroup()
	local inside = inInstance()
	if grouped or inside then
		session.awaySince = nil
		if self:IsOfficer() then
			session.raidSawGroup = true
			local mine = UnitName("player")
			if not SK.Secret(mine) and type(mine) == "string" and mine ~= "" then
				session.raidOfficer = mine
			end
		end
		return
	end
	if not session.raidSawGroup or not session.raidOfficer then
		return
	end
	local officer = session.raidOfficer
	local mine = UnitName("player")
	if SK.Secret(officer) or SK.Secret(mine) or officer ~= mine then
		return
	end
	if not raidIsOpen(session) then
		session.awaySince = nil
		return
	end
	if not session.awaySince then
		session.awaySince = now
		return
	end
	if now - enteredAt < 15 then
		return
	end
	local awaySeconds = 600
	if SK.Settings and SK.Settings.AwaySeconds then
		awaySeconds = SK.Settings:AwaySeconds()
	end
	if now - session.awaySince < awaySeconds then
		return
	end
	session.awaySince = nil
	if not SK.List or not SK.List.EndRaid then
		return
	end
	local err = SK.List:EndRaid()
	if not err and SK.Print then
		SK.Print("Raid ended.")
	end
end

function SK.Session:Tick()
	if type(SKDB) ~= "table" or type(SKDB.session) ~= "table" then
		return
	end
	if not self:IsOfficer() then
		return
	end
	local live = self:Live()
	if not live or (live.state ~= "open" and live.state ~= "rolloff") then
		return
	end
	local remain = math.ceil((live.endsAt or 0) - time())
	if remain <= 0 then
		if time() - (live.endsAt or 0) > 3 then
			live.state = "closed"
			db().note = (live.name or "Item") .. " timer ended."
			changed("close")
			return
		end
		self:CloseTimer()
		return
	end
	local from = live.countdownFrom or 5
	if remain <= from then
		live.said = live.said or {}
		local key = tostring(remain)
		if not live.said[key] then
			live.said[key] = true
			say(tostring(remain))
		end
	end
end

local function bidders(live)
	local names = {}
	for i = 1, #live.responses do
		if live.responses[i].choice == "Bid" then
			table.insert(names, live.responses[i].name)
		end
	end
	return names
end

function SK.Session:Award()
	if not self:IsOfficer() then
		return "Officer only"
	end
	local live = self:Live()
	if not live or live.state == "open" or live.state == "rolloff" then
		return "Wait for the timer to close."
	end
	local winner = self:Chosen()
	if not winner then
		return "No winner."
	end
	local before, after
	local seedingWin = live.seeding and winner.unseeded and not winner.pug
	local drop = SK.Settings:ListBehavior(winner.choice) or SK.Settings:Get().bidDrop
	local function moveWinner()
		return SK.List:AwardMove(winner.name, winner.choice, bidders(live), drop, seedingWin)
	end
	if seedingWin or winner.choice == "Bid" or winner.choice == "MS" or winner.choice == "OS" then
		if SK.Teams and live.listId then
			before, after = SK.Teams:WithList(live.listId, moveWinner)
		else
			before, after = moveWinner()
		end
	else
		local row = (SK.Teams and live.listId) and SK.Teams:Row(live.listId, winner.name) or SK.List:Find(winner.name)
		before = row and row.position or nil
		after = before
	end
	local event = {
		type = "loot",
		action = winner.choice,
		name = winner.name,
		detail = SK.Item.Display(live),
		item = live.link,
		itemID = live.itemID,
		roll = winner.roll,
		bidPosition = winner.choice == "Bid" and (winner.unseeded and "unseeded" or (winner.position and tostring(winner.position) or "unseeded")) or nil,
		positionBefore = before,
		positionAfter = after,
		officer = UnitName("player"),
		delivered = false,
		teamId = live.teamId,
		teamName = live.teamName,
		listId = live.listId,
		listName = live.listName,
		raidId = self:EnsureRaid(),
	}
	self:AddPlus(winner.name)
	local given = SK.Trade and SK.Trade.GiveMasterLoot and SK.Trade:GiveMasterLoot(live, winner.name)
	local held = not given and SK.Trade and SK.Trade.WinnerHolds and SK.Trade:WinnerHolds(live, winner.name)
	if given or held then
		event.delivered = true
	end
	SK.History:Append(event)
	if given then
		say(winner.name .. " awarded " .. shownItem(live) .. ".")
		db().note = SK.Item.Display(live) .. " given to " .. winner.name .. " by master loot."
	elseif held then
		say(winner.name .. " awarded " .. shownItem(live) .. ".")
		db().note = SK.Item.Display(live) .. " awarded to " .. winner.name .. ". It is already in their bags."
	else
		table.insert(db().needsTrade, {
			id = live.id,
			link = live.link,
			name = live.name,
			winner = winner.name,
			method = winner.choice,
			roll = winner.roll,
			icon = live.icon,
			itemID = live.itemID,
			raw = live.raw,
			historyId = event.id,
		})
		say(winner.name .. " awarded " .. shownItem(live) .. ". Open trade.")
		if SK.Chat and SK.Chat.Whisper then
			SK.Chat:Whisper(winner.name, "You won " .. shownItem(live) .. ". Open trade.")
		end
		db().note = SK.Item.Display(live) .. " awarded to " .. winner.name .. ". It is in Needs Trade."
	end
	db().live = nil
	changed("award")
	return nil
end

function SK.Session:Disenchant()
	if not self:IsOfficer() then
		return "Officer only"
	end
	local live = self:Live()
	if not live or live.state == "open" or live.state == "rolloff" then
		return "Wait for the timer to close."
	end
	local enchanter = SK.Settings and SK.Settings.Get and SK.Settings:Get().disenchanter or ""
	enchanter = SK.ShortName(enchanter)
	if enchanter == "" then
		return "Assign a disenchanter in Settings."
	end
	local event = {
		type = "loot",
		action = "Disenchant",
		name = enchanter,
		detail = SK.Item.Display(live),
		item = live.link,
		itemID = live.itemID,
		officer = UnitName("player"),
		delivered = false,
		teamId = live.teamId,
		teamName = live.teamName,
		listId = live.listId,
		listName = live.listName,
		raidId = self:EnsureRaid(),
	}
	SK.History:Append(event)
	table.insert(db().needsTrade, {
		id = live.id,
		link = live.link,
		name = live.name,
		winner = enchanter,
		method = "Disenchant",
		icon = live.icon,
		itemID = live.itemID,
		raw = live.raw,
		historyId = event.id,
	})
	say(enchanter .. " disenchants " .. shownItem(live) .. ". Open trade.")
	local me = string.lower(SK.ShortName(UnitName("player")))
	if string.lower(enchanter) ~= me and SK.Chat and SK.Chat.Whisper then
		SK.Chat:Whisper(enchanter, "Disenchant " .. shownItem(live) .. ". Open trade.")
	end
	db().note = SK.Item.Display(live) .. " is in Needs Trade for " .. enchanter .. ". The list does not move."
	db().live = nil
	changed("disenchant")
	return nil
end

function SK.Session:Cancel()
	if not self:IsOfficer() then
		return "Officer only"
	end
	local live = self:Live()
	if not live then
		return "No live item."
	end
	if live.state == "open" or live.state == "rolloff" then
		return "Wait for the timer to close."
	end
	table.insert(db().waiting, 1, {
		id = live.id,
		link = live.link,
		name = live.name,
		icon = live.icon,
		itemID = live.itemID,
		raw = live.raw,
		listId = live.listId,
		listName = live.listName,
		listPick = true,
		corpseSlot = live.corpseSlot,
		corpseLink = live.corpseLink,
		raidId = live.raidId,
	})
	if live.corpseSlot and self.HoldCorpseSlot then
		self:HoldCorpseSlot(live.corpseSlot, live.corpseLink)
	end
	db().selected = live.id
	db().note = SK.Item.Display(live) .. " is back on Waiting."
	db().live = nil
	changed("cancel")
	return nil
end

function SK.Session:ApplyRemote(state, endsAt, tier, names, link)
	if self:IsOfficer() then
		return
	end
	if state == "clear" or not link or link == "" then
		db().live = nil
		self.pendingLeader = nil
		changed("remote")
		return
	end
	local map = {}
	if names and names ~= "" then
		for piece in string.gmatch(names, "[^;]+") do
			map[string.lower(piece)] = true
		end
	end
	local info = SK.Item.Describe(link)
	local listId, listName, teamId, realLink = string.match(link, "^([^\031]*)\031([^\031]*)\031([^\031]*)\031(.*)$")
	if realLink then
		link = realLink
		info = SK.Item.Describe(link)
	end
	local ends = tonumber(endsAt) or 0
	local shown = info.name
	if (type(shown) ~= "string" or shown == "") and type(link) == "string" and not string.find(link, "|H", 1, true) then
		shown = link
	end
	local pending = self.pendingLeader
	db().live = {
		link = info.link or link,
		name = shown or "Loading item...",
		icon = info.icon,
		itemID = info.itemID,
		raw = link,
		endsAt = ends,
		duration = math.max(1, ends - time()),
		state = state or "open",
		responses = {},
		seeding = (listId and listId ~= "" and SK.Teams and SK.Teams:IsSeeding(listId)) or self:IsSeeding(),
		rolloff = (tier and tier ~= "") and { tier = tier, names = map } or nil,
		listId = listId ~= "" and listId or nil,
		listName = listName ~= "" and listName or nil,
		teamId = teamId ~= "" and teamId or nil,
		teamName = SK.Teams and SK.Teams:TeamName() or nil,
	}
	if pending and tonumber(pending.endsAt) == ends then
		db().live.leaderView = pending
	end
	self.pendingLeader = nil
	changed("remote")
	if SK.UI and SK.UI.ShowRollPopup then
		SK.UI.ShowRollPopup("remote")
	end
end

function SK.Session:LockRaid()
	if not self:IsOfficer() then
		return "Officer only"
	end
	if self:IsLocked() then
		return "The raid is already locked."
	end
	if SK.Sync and SK.Sync.BeginBatch then
		SK.Sync:BeginBatch()
	end
	local grouped = IsInGroup and IsInGroup()
	local raid = SK.Roster and SK.Roster.Members and SK.Roster:Members() or {}
	local filled = {}
	if SK.Teams then
		SK.Teams:Flush()
		filled = SK.Teams:MatchRaid()
		SK.Teams:PullRaidIdentity()
	end
	local list = SK.Teams and SK.Teams:People() or SK.Saved:List()
	for i = 1, #list do
		local row = list[i]
		if row.pug then
			row.status = "Pug/fill"
			if not row.rolls or row.rolls == "" then
				row.rolls = "MS, OS"
			end
		elseif not row.status or row.status == "" or (filled[string.lower(row.name)] and row.status == "Absent") then
			local key = string.lower(row.name)
			if not grouped or raid[key] then
				row.status = "Present"
			else
				row.status = "Absent"
			end
			local rolls, hold = SK.Rules.Reconcile.Defaults(row.status)
			row.rolls = rolls
			row.hold = hold
		elseif not row.rolls or row.rolls == "" then
			local rolls, hold = SK.Rules.Reconcile.Defaults(row.status)
			row.rolls = rolls
			if row.hold == nil then
				row.hold = hold
			end
		end
	end
	local session = SK.Saved:Session()
	self:EnsureRaid()
	local teamId = SK.Teams and SK.Teams:TeamId() or ""
	local dropped = session.nocallRaid
	local already = type(dropped) == "table" and dropped[teamId] == session.raidId
	local notes
	if SK.Teams then
		SK.Teams:Materialize()
	end
	if already then
		notes = {}
	elseif SK.Teams then
		notes = SK.Teams:DropNoCallAll()
	else
		notes = SK.Rules.Reconcile.DropNoCalls(list)
	end
	if not already then
		if type(session.nocallRaid) ~= "table" then
			session.nocallRaid = {}
		end
		session.nocallRaid[teamId] = session.raidId
	end
	list = SK.Saved:List()
	session.locked = true
	session.lockedTeam = SK.Teams and SK.Teams:TeamId() or nil
	session.raidOfficer = UnitName("player")
	session.raidAtLock = {}
	for key in pairs(raid) do
		session.raidAtLock[key] = true
	end
	session.pendingJoins = {}
	session.joinAnswers = {}
	session.blocked = {}
	for i = 1, #list do
		local row = list[i]
		local rule = SK.Rules.Reconcile.Rule(row, notes)
		local where = SK.Teams and SK.Teams:PositionLine(row.name) or ""
		local event = {
			type = "reconcile",
			action = row.status or "",
			name = row.name,
			detail = (row.rolls or "") .. " / " .. rule .. " / raid " .. session.raidId .. " / " .. where,
			positionBefore = row.position,
			officer = UnitName("player"),
		}
		if SK.Teams then
			SK.Teams:Stamp(event)
		end
		SK.History:Append(event)
	end
	SK.List:SortInPlace()
	SK.List:ClearPosBase()
	SK.List:RebuildIndex()
	SK.Events:Fire("SK_LIST_CHANGED", "reconcile")
	if SK.Debug then
		SK.Debug:Line("Reconcile", "lock", session.raidId)
	end
	if SK.Sync and SK.Sync.EndBatch then
		SK.Sync:EndBatch()
	end
	return nil
end

function SK.Session:CheckJoins()
	if not SKDB or not SKDB.session then
		return
	end
	if not self:IsOfficer() or not self:IsLocked() then
		return
	end
	if not IsInRaid or not IsInRaid() or not inRaidZone() then
		return
	end
	if not SK.Roster or not SK.Roster.Members then
		return
	end
	local session = SK.Saved:Session()
	local raid = SK.Roster:Members()
	local atLock = session.raidAtLock or {}
	session.pendingJoins = session.pendingJoins or {}
	session.joinAnswers = session.joinAnswers or {}
	session.blocked = session.blocked or {}
	local queued = {}
	for i = 1, #session.pendingJoins do
		queued[string.lower(session.pendingJoins[i].name)] = true
	end
	local added = false
	for key, info in pairs(raid) do
		local person = SK.Teams and SK.Teams:Person(info.name) or nil
		local row = SK.List:Find(info.name)
		local onCore = person and not person.pug or (not person and row and not row.pug)
		local alreadyPug = (person and person.pug) or (row and row.pug)
		if not atLock[key] and not session.joinAnswers[key] and not queued[key] and not alreadyPug then
			table.insert(session.pendingJoins, {
				name = (person and person.name) or (row and row.name) or info.name,
				class = info.class,
				position = row and not row.pug and row.position or nil,
				onList = onCore and true or false,
				joinedAt = time(),
			})
			session.blocked[key] = true
			if SK.Sync and SK.Sync.BroadcastJoin then
				SK.Sync:BroadcastJoin(row and row.name or info.name, true)
			end
			added = true
		end
	end
	if added then
		SK.Events:Fire("SK_JOIN")
	end
end

function SK.Session:AbsorbRaidStart()
	if not self:IsOfficer() or not self:IsLocked() then
		return
	end
	if not SK.Roster or not SK.Roster.RaidMembers then
		return
	end
	local session = SK.Saved:Session()
	session.raidAtLock = session.raidAtLock or {}
	local raid = SK.Roster:RaidMembers()
	for i = 1, #raid do
		session.raidAtLock[string.lower(raid[i].name)] = true
	end
end

function SK.Session:DetectRaid()
	if not self:IsOfficer() then
		return
	end
	if not IsInRaid or not IsInRaid() then
		return
	end
	if not SK.Teams or not SK.Teams.MatchRaid then
		return
	end
	if self:IsLocked() and not self:TeamIsLocked() then
		return
	end
	local _, changed = SK.Teams:MatchRaid()
	if changed then
		SK.Teams:Materialize()
		SK.List:RebuildIndex()
		self:RefreshSeeding()
		SK.Events:Fire("SK_LIST_CHANGED", "roster")
	end
	self:CheckJoins()
end

function SK.Session:OnRoster()
	if not SK.Roster or not SK.Roster.Observe then
		return
	end
	local kind = SK.Roster:Observe()
	if kind == "boot" or kind == "away" then
		return
	end
	if kind == "formed" or kind == "settle" then
		self:AbsorbRaidStart()
		return
	end
	self:DetectRaid()
end

function SK.Session:AnswerJoin(allow)
	if not self:IsOfficer() then
		return
	end
	local session = SK.Saved:Session()
	local queue = session.pendingJoins or {}
	local entry = table.remove(queue, 1)
	if not entry then
		return
	end
	session.pendingJoins = queue
	session.joinAnswers = session.joinAnswers or {}
	session.joinAnswers[string.lower(entry.name)] = true
	session.blocked = session.blocked or {}
	session.blocked[string.lower(entry.name)] = nil
	local result = "still ineligible"
	if allow and entry.onList then
		local person = SK.Teams and SK.Teams:Person(entry.name) or nil
		local row = person or SK.List:Find(entry.name)
		if row and not row.pug then
			row.status = "Present"
			row.hold = false
			row.rolls = "Bid, MS, OS"
			if SK.Teams then
				SK.Teams:Materialize()
			end
			result = "Present"
		end
	elseif allow and not entry.onList then
		SK.List:AddPugQuiet(entry.name, entry.class)
		result = "pug/fill"
	end
	local when = date("%H:%M:%S", entry.joinedAt or time())
	local where = SK.Teams and SK.Teams:PositionLine(entry.name) or ""
	local event = {
		type = "latejoin",
		action = allow and "Allowed" or "Denied",
		name = entry.name,
		detail = result .. " / " .. where .. " / joined " .. when .. " / raid " .. (session.raidId or ""),
		positionBefore = entry.position,
		officer = UnitName("player"),
	}
	if SK.Teams then
		SK.Teams:Stamp(event)
	end
	SK.History:Append(event)
	if SK.Sync and SK.Sync.BroadcastJoin then
		SK.Sync:BroadcastJoin(entry.name, false)
	end
	SK.List:RebuildIndex()
	SK.Events:Fire("SK_LIST_CHANGED", "latejoin")
	SK.Events:Fire("SK_JOIN")
end

local autoOpen = false
local corpseSlots = {}
local corpseAssigned = {}
local corpseTaken = {}
local corpseHeld = {}
local pendingClear = {}
local pendingChat = {}
local wrappedGive = nil
local suppressBagAdd = false

local function masterLootOn()
	if IsMasterLooter then
		local ok, isMaster = pcall(IsMasterLooter)
		if ok and plainFlag(isMaster) == true then
			return true
		end
	end
	if C_PartyInfo and C_PartyInfo.GetLootMethod and Enum and Enum.LootMethod then
		local ok, method = pcall(C_PartyInfo.GetLootMethod)
		if ok and methodIsMaster(method) then
			return true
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

local function lootSlotIsItem(slot)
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

local function slotQuality(link, info)
	local quality = info and info.quality
	if quality then
		return quality
	end
	if type(link) ~= "string" then
		return nil
	end
	local hex = string.match(link, "|c(%x%x%x%x%x%x%x%x)")
	return hex and ({
		ff9d9d9d = 0,
		ffffffff = 1,
		ff1eff00 = 2,
		ff0070dd = 3,
		ffa335ee = 4,
		ffff8000 = 5,
	})[string.lower(hex)]
end

function SK.Session:LootThreshold()
	if GetLootThreshold then
		local ok, value = pcall(GetLootThreshold)
		value = ok and tonumber(value) or nil
		if value then
			if value < 0 then
				return 0
			end
			return value
		end
	end
	return 2
end

local function knownQuality(link, slot, known)
	if not SK.Secret(known) and type(known) == "number" then
		return known
	end
	if slot and GetLootSlotInfo then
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
			local quality = qualityNumber(fifth) or qualityNumber(fourth)
			if quality then
				return quality
			end
		end
	end
	local info = SK.Item and SK.Item.Describe and SK.Item.Describe(link)
	return slotQuality(link, info)
end

function SK.Session:MeetsLootThreshold(link, slot, known)
	local quality = knownQuality(link, slot, known)
	if type(quality) ~= "number" then
		return false
	end
	return quality >= self:LootThreshold()
end

local function lootingBoss()
	if not UnitExists or not UnitExists("target") then
		return false
	end
	if UnitIsDead and not UnitIsDead("target") then
		return false
	end
	local kind = UnitClassification and UnitClassification("target")
	if SK.Secret(kind) then
		return false
	end
	if kind == "worldboss" then
		return true
	end
	local level = UnitLevel and UnitLevel("target")
	if SK.Secret(level) then
		return false
	end
	return level == -1
end

function SK.Session:AnnounceBossLoot()
	if not self:IsOfficer() or not IsInRaid or not IsInRaid() then
		return
	end
	local settings = SK.Settings:Get()
	if not settings.announceBoss or not lootingBoss() then
		return
	end
	local slots = GetNumLootItems and GetNumLootItems() or 0
	for slot = 1, slots do
		if lootSlotIsItem(slot) then
			local link = plainLootLink(slot)
			local info = SK.Item.Describe(link)
			local shown = info.link or link
			if self:MeetsLootThreshold(link, slot) and type(shown) == "string" and shown ~= "" then
				SK.Chat:SayRaid(shown)
			end
		end
	end
end

local function itemNumber(link)
	if SK.Secret(link) or type(link) ~= "string" then
		return nil
	end
	return tonumber(string.match(link, "item:(%d+)"))
end

dropCopiesSeen = function(itemID)
	local seen = 0
	for _, known in pairs(corpseSlots) do
		if itemNumber(known) == itemID then
			seen = seen + 1
		end
	end
	return seen
end

local watchLoot
local lootWatchCount = nil
local lootWatchLinks = {}

local function rememberCorpse(fresh)
	if fresh then
		corpseSlots = {}
		corpseAssigned = {}
		corpseTaken = {}
		corpseHeld = {}
		pendingClear = {}
		pendingChat = {}
	end
	local slots = GetNumLootItems and GetNumLootItems() or 0
	for slot = 1, slots do
		if lootSlotIsItem(slot) and not corpseSlots[slot] then
			corpseSlots[slot] = plainLootLink(slot)
		end
	end
	watchLoot()
end

local function untakenSlot(itemID)
	for slot, known in pairs(corpseSlots) do
		if not corpseTaken[slot] and not corpseAssigned[slot] and itemNumber(known) == itemID then
			return slot
		end
	end
	return nil
end

local giveHooked = false

function watchLoot()
	lootWatchLinks = {}
	lootWatchCount = nil
	if type(GetNumLootItems) ~= "function" then
		return
	end
	local ok, count = pcall(GetNumLootItems)
	if not ok then
		return
	end
	lootWatchCount = count or 0
	if type(GetLootSlotLink) ~= "function" then
		return
	end
	for slot = 1, lootWatchCount do
		local link = plainLootLink(slot)
		if link then
			lootWatchLinks[slot] = link
		end
	end
end

local function readSlot(slot)
	local count = nil
	local link = nil
	if type(GetNumLootItems) == "function" then
		local ok, value = pcall(GetNumLootItems)
		if ok then
			count = value or 0
		end
	end
	if type(slot) == "number" and type(GetLootSlotLink) == "function" then
		link = plainLootLink(slot)
	end
	return count, link
end

local function giveSucceeded(slot, beforeCount, beforeLink)
	if type(slot) ~= "number" then
		return false
	end
	local afterCount, afterLink = readSlot(slot)
	if type(beforeCount) == "number" and type(afterCount) == "number" and afterCount < beforeCount then
		return true
	end
	local beforeItem = type(beforeLink) == "string" and beforeLink ~= ""
	local afterItem = type(afterLink) == "string" and afterLink ~= ""
	if beforeItem and not afterItem then
		return true
	end
	if beforeItem and afterItem and afterLink ~= beforeLink then
		return true
	end
	if type(GetNumLootItems) ~= "function" and type(GetLootSlotLink) ~= "function" then
		return true
	end
	return false
end

local function noteSuccessfulGive(slot, beforeCount, beforeLink)
	if giveSucceeded(slot, beforeCount, beforeLink) then
		corpseAssigned[slot] = true
	end
	watchLoot()
end

local hookedGive = nil

local function hookGiveMasterLoot()
	if type(GiveMasterLoot) ~= "function" or type(hooksecurefunc) ~= "function" then
		return
	end
	if hookedGive == GiveMasterLoot then
		return
	end
	hooksecurefunc("GiveMasterLoot", function(slot)
		noteSuccessfulGive(slot, lootWatchCount, lootWatchLinks[slot])
	end)
	hookedGive = GiveMasterLoot
end

function SK.Session:TakeInventoryLoot(link)
	if type(link) ~= "string" or link == "" then
		return
	end
	if not self:IsOfficer() or not masterLootOn() then
		return
	end
	if SK.Gargul and SK.Gargul:UseGargul() then
		return
	end
	local settings = SK.Settings:Get()
	if not settings.autoAdd then
		return
	end
	local info = SK.Item.Describe(link)
	if not self:MeetsLootThreshold(link) then
		return
	end
	local err = self:Queue(info.link or link, "drop")
	if err then
		return
	end
	if SK.UI and SK.UI.Open then
		SK.UI:Open("rolls")
	end
end

function SK.Session:HoldCorpseSlot(slot, link)
	if not slot then
		return
	end
	corpseHeld[slot] = link or true
end

function SK.Session:ReleaseCorpseSlot(slot)
	if slot then
		corpseHeld[slot] = nil
	end
end

function SK.Session:LootAll()
	if not self:IsOfficer() then
		return "Officer only"
	end
	if not SK.Trade or not SK.Trade.GiveAllToSelf then
		return "Master loot is not available."
	end
	suppressBagAdd = true
	local err, rows = SK.Trade:GiveAllToSelf(corpseHeld)
	suppressBagAdd = false
	if err then
		return err
	end
	if type(rows) == "table" then
		for i = 1, #rows do
			local row = rows[i]
			local link = row
			local quality = nil
			if type(row) == "table" then
				link = row.link
				quality = row.quality
				if row.slot then
					corpseTaken[row.slot] = true
					corpseAssigned[row.slot] = true
				end
			end
			if type(link) == "string" and link ~= "" and self:MeetsLootThreshold(link, nil, quality) then
				self:Queue(link, "drop")
			end
		end
	end
	db().note = "Looted the corpse to you."
	changed("queue")
	return nil
end

local function sameCorpse(row, slot, link)
	if not row or row.corpseSlot ~= slot then
		return false
	end
	local itemID = tonumber(string.match(link, "item:(%d+)"))
	local sameId = itemID and tonumber(row.itemID) == itemID
	return row.corpseLink == link or sameId
end

local function openRolls()
	if SK.UI and SK.UI.Open then
		SK.UI:Open("rolls")
	end
end

function SK.Session:RollCorpseSlot(slot)
	if not self:IsOfficer() then
		return "Officer only"
	end
	slot = tonumber(slot)
	if not slot or not GetLootSlotLink then
		return "That slot is empty."
	end
	local link = plainLootLink(slot)
	if not link then
		return "That slot is empty."
	end
	local live = self:Live()
	if sameCorpse(live, slot, link) then
		openRolls()
		return nil
	end
	local waiting = db().waiting
	local found = false
	for i = 1, #waiting do
		local row = waiting[i]
		if sameCorpse(row, slot, link) then
			db().selected = row.id
			self:HoldCorpseSlot(slot, link)
			found = true
			break
		end
	end
	if not found then
		local err = self:Queue(link, "corpse")
		if err then
			return err
		end
		local item = self:Selected()
		if item then
			item.corpseSlot = slot
			item.corpseLink = link
			self:HoldCorpseSlot(slot, link)
		end
	end
	openRolls()
	return self:Start()
end

local function takeSlot(slot)
	watchLoot()
	if corpseTaken[slot] or corpseAssigned[slot] then
		return
	end
	if suppressBagAdd then
		corpseTaken[slot] = true
		return
	end
	if corpseHeld[slot] then
		corpseTaken[slot] = true
		corpseHeld[slot] = nil
		return
	end
	local link = corpseSlots[slot]
	if not link then
		return
	end
	corpseTaken[slot] = true
	local id = itemNumber(link)
	if id and (pendingChat[id] or 0) > 0 then
		pendingChat[id] = pendingChat[id] - 1
		return
	end
	if id then
		pendingClear[id] = (pendingClear[id] or 0) + 1
	end
	SK.Session:TakeInventoryLoot(link)
end

local function takeReceived(message)
	if suppressBagAdd or type(message) ~= "string" then
		return
	end
	local lower = string.lower(message)
	if not string.find(lower, "you receive loot", 1, true) and not string.find(lower, "you receive item", 1, true) then
		return
	end
	local link = string.match(message, "(|c%x+|Hitem:.-|h%[.-%]|h|r)") or string.match(message, "(|Hitem:.-|h%[.-%]|h|r)")
	local id = itemNumber(link)
	if not id then
		return
	end
	if (pendingClear[id] or 0) > 0 then
		pendingClear[id] = pendingClear[id] - 1
		return
	end
	if (pendingChat[id] or 0) > 0 or not untakenSlot(id) then
		return
	end
	pendingChat[id] = 1
	SK.Session:TakeInventoryLoot(link)
end

SK.Events:Register("LOOT_OPENED", function()
	hookGiveMasterLoot()
	rememberCorpse(not autoOpen)
	if autoOpen then
		return
	end
	autoOpen = true
	SK.Session:AnnounceBossLoot()
end)
SK.Events:Register("LOOT_CLOSED", function()
	autoOpen = false
end)
SK.Events:Register("LOOT_SLOT_CLEARED", function(slot)
	takeSlot(tonumber(slot) or slot)
end)
SK.Events:Register("CHAT_MSG_LOOT", takeReceived)

local ticker = CreateFrame("Frame")
local acc = 0
ticker:SetScript("OnUpdate", function(_, elapsed)
	acc = acc + elapsed
	if acc < 0.25 then
		return
	end
	acc = 0
	if SK.Session.Tick then
		SK.Session:Tick()
	end
	if SK.Session.CheckAway then
		SK.Session:CheckAway()
	end
end)

SK.Events:Register("PLAYER_ENTERING_WORLD", function()
	if enteredAt == 0 then
		enteredAt = time()
	end
	if SK.Session.CheckJoins then
		SK.Session:CheckJoins()
	end
end)
SK.Events:Register("ZONE_CHANGED_NEW_AREA", function()
	if SK.Session.CheckJoins then
		SK.Session:CheckJoins()
	end
end)

local wasOfficer = nil

local function noteOfficer()
	local nowOfficer = SK.Session:IsOfficer()
	local changedRole = wasOfficer ~= nil and wasOfficer ~= nowOfficer
	wasOfficer = nowOfficer
	if not changedRole then
		return
	end
	local session = SK.Saved:Session()
	if nowOfficer then
		local mine = UnitName("player")
		if not SK.Secret(mine) and type(mine) == "string" and mine ~= "" then
			session.raidOfficer = mine
		end
		session.raidSawGroup = true
		if SK.Session:IsLocked() and SK.Sync and SK.Sync.Broadcast then
			SK.Sync:Broadcast()
		end
	elseif session.raidOfficer and samePlayer(session.raidOfficer) then
		session.raidOfficer = nil
	end
	SK.Events:Fire("SK_OFFICER")
end

SK.Events:Register("GROUP_ROSTER_UPDATE", noteOfficer)
SK.Events:Register("PARTY_LOOT_METHOD_CHANGED", noteOfficer)
SK.Events:On("SK_READY", noteOfficer)
