SK = SK or {}
SK.Sync = SK.Sync or {}

local PREFIX = SK.PREFIX
local inbox = {}

local function channel()
	if not IsInGroup or not IsInGroup() then
		return nil
	end
	if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not IsInRaid() then
		return "INSTANCE_CHAT"
	end
	if IsInRaid() then
		return "RAID"
	end
	return "PARTY"
end

local BATCH_BURST = 4
local BATCH_INTERVAL = 0.3
local outbound = {}
local batching = false
local batch = nil
local pump = CreateFrame("Frame")
pump:Hide()

local function rawSend(text)
	local dest = channel()
	if not dest or not C_ChatInfo or not C_ChatInfo.SendAddonMessage then
		return
	end
	C_ChatInfo.SendAddonMessage(PREFIX, text, dest)
end

local function send(text)
	if batching then
		table.insert(batch, text)
		return
	end
	rawSend(text)
end

function SK.Sync:BeginBatch()
	if batching then
		return
	end
	batching = true
	batch = {}
end

function SK.Sync:EndBatch()
	if not batching then
		return
	end
	batching = false
	local rows = batch or {}
	batch = nil
	local first = BATCH_BURST
	if first > #rows then
		first = #rows
	end
	for i = 1, first do
		rawSend(rows[i])
	end
	for i = first + 1, #rows do
		table.insert(outbound, rows[i])
	end
	if #outbound > 0 then
		pump.wait = 0
		pump:Show()
	end
end

function SK.Sync:Pump(elapsed)
	if #outbound == 0 then
		pump:Hide()
		return 0
	end
	pump.wait = (pump.wait or 0) + (elapsed or 0)
	if pump.wait < BATCH_INTERVAL then
		return #outbound
	end
	pump.wait = 0
	rawSend(table.remove(outbound, 1))
	if #outbound == 0 then
		pump:Hide()
	end
	return #outbound
end

pump:SetScript("OnUpdate", function(_, elapsed)
	SK.Sync:Pump(elapsed)
end)

local function shortName(name)
	if SK.Secret(name) or type(name) ~= "string" or name == "" then
		return ""
	end
	return string.match(name, "^([^%-]+)") or name
end

local ROLL_TOKEN = {
	["Bid, MS, OS"] = "b",
	["MS, OS"] = "m",
	["Cannot Roll"] = "n",
}
local ROLL_NAME = {
	b = "Bid, MS, OS",
	m = "MS, OS",
	n = "Cannot Roll",
}

local function encode(row)
	local position = row.position and tostring(row.position) or ""
	local status = row.status or ""
	local pug = row.pug and "1" or "0"
	local rolls = ROLL_TOKEN[row.rolls or ""] or ""
	local hold = row.hold and "1" or "0"
	return table.concat({ row.name or "", row.class or "", position, status, pug, rolls, hold }, ",")
end

local function decode(piece)
	local name, class, position, status, pug, rolls, hold = string.match(piece, "^([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)$")
	if not name then
		name, class, position, status, pug = string.match(piece, "^([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)$")
	end
	if not name or name == "" then
		return nil
	end
	local pos = tonumber(position)
	return {
		name = name,
		class = class,
		position = pos,
		status = status ~= "" and status or nil,
		pug = pug == "1",
		rolls = ROLL_NAME[rolls or ""],
		hold = hold == "1",
	}
end

function SK.Sync.EncodeRow(row)
	return encode(row)
end

function SK.Sync.DecodeRow(piece)
	return decode(piece)
end

function SK.Sync:Broadcast()
	if not SK.Session:IsOfficer() then
		return
	end
	if not channel() then
		return
	end
	if not SK.Session:IsLocked() then
		return
	end
	if SK.Teams then
		self:BroadcastTeam()
		return
	end
	local chunks = {}
	local buf = ""
	local function push(piece)
		if buf ~= "" and (#buf + #piece + 1) > 160 then
			table.insert(chunks, buf)
			buf = piece
		elseif buf == "" then
			buf = piece
		else
			buf = buf .. ";" .. piece
		end
	end
	local list = SK.Saved:List()
	for i = 1, #list do
		push(encode(list[i]))
	end
	if buf ~= "" or #chunks == 0 then
		table.insert(chunks, buf)
	end
	self.token = (self.token or 0) + 1
	local token = tostring(self.token)
	local seeding = SK.Session:IsSeeding() and "1" or "0"
	local locked = SK.Session:IsLocked() and "1" or "0"
	for i = 1, #chunks do
		send(string.format("L,%s,%d,%d,%s,%s,%s", token, i, #chunks, seeding, locked, chunks[i]))
	end
	SK.Debug:Line("Sync", "broadcast", #list .. " rows in " .. #chunks .. " chunks")
end

local bankInbox = {}

function SK.Sync:BroadcastTeam(lockedFlag)
	if not SK.Session:IsOfficer() or not channel() or not SK.Teams then
		return
	end
	if lockedFlag == nil and not SK.Session:IsLocked() then
		return
	end
	local pieces = SK.Teams:Pieces(lockedFlag)
	local chunks = {}
	local buf = ""
	local function push(piece)
		if buf ~= "" and (#buf + #piece + 1) > 160 then
			table.insert(chunks, buf)
			buf = piece
		elseif buf == "" then
			buf = piece
		else
			buf = buf .. ";" .. piece
		end
	end
	for i = 1, #pieces do
		push(pieces[i])
	end
	if buf ~= "" or #chunks == 0 then
		table.insert(chunks, buf)
	end
	self.bankToken = (self.bankToken or 0) + 1
	local token = tostring(self.bankToken)
	local locked = lockedFlag or (SK.Session:IsLocked() and "1" or "0")
	for i = 1, #chunks do
		send(string.format("B,%s,%d,%d,%s,%s", token, i, #chunks, locked, chunks[i]))
	end
	SK.Debug:Line("Sync", "team", #pieces .. " pieces in " .. #chunks .. " chunks")
end

local function applyBank(bucket)
	local parts = {}
	for i = 1, bucket.n do
		local payload = bucket.parts[i]
		if not payload then
			return
		end
		if payload ~= "" then
			for piece in string.gmatch(payload, "([^;]+)") do
				table.insert(parts, piece)
			end
		end
	end
	if SK.Teams then
		SK.Teams:ApplyPieces(parts, bucket.locked, true)
	end
	SK.Debug:Line("Sync", "team", #parts .. " pieces")
end

function SK.Sync:Request()
	if self.pending then
		return
	end
	self.pending = true
	local function go()
		self.pending = false
		self:AnnounceVersion()
		if SK.Session:IsOfficer() then
			self:Broadcast()
		else
			send("Q")
		end
	end
	if C_Timer and C_Timer.After then
		C_Timer.After(1, go)
	else
		go()
	end
end

local function apply(bucket)
	local rows = {}
	for i = 1, bucket.n do
		local payload = bucket.parts[i]
		if not payload then
			return
		end
		if payload ~= "" then
			for piece in string.gmatch(payload, "([^;]+)") do
				local row = decode(piece)
				if row then
					table.insert(rows, row)
				end
			end
		end
	end
	SK.List:ApplySnapshot(rows)
	if SK.Session and SK.Session.ApplyLock then
		SK.Session:ApplyLock(bucket.locked)
	end
	SK.Debug:Line("Sync", "snapshot", #rows .. " rows")
end

local seenVersion = {}
local warnedOld = {}
local warnedBehind = nil
local announcedAt = 0

local function versionParts(text)
	local parts = {}
	if type(text) ~= "string" then
		return parts
	end
	for piece in string.gmatch(text, "%d+") do
		table.insert(parts, tonumber(piece))
	end
	return parts
end

function SK.Sync.CompareVersion(a, b)
	local left = versionParts(a)
	local right = versionParts(b)
	if #left == 0 or #right == 0 then
		return nil
	end
	local n = #left
	if #right > n then
		n = #right
	end
	for i = 1, n do
		local da = left[i] or 0
		local db = right[i] or 0
		if da < db then
			return -1
		end
		if da > db then
			return 1
		end
	end
	return 0
end

function SK.Sync:ResetVersionCheck()
	seenVersion = {}
	warnedOld = {}
	warnedBehind = nil
	announcedAt = 0
end

function SK.Sync:AnnounceVersion()
	announcedAt = time()
	send("U," .. tostring(SK.VERSION or ""))
end

local function displayName(name)
	if SK.Roster and SK.Roster.Resolve then
		local resolved = SK.Roster:Resolve(name)
		if type(resolved) == "string" and resolved ~= "" then
			return resolved
		end
	end
	local full = SK.ShortName and SK.ShortName(name) or name
	if type(full) ~= "string" or full == "" then
		return name
	end
	return full
end

function SK.Sync:NoteVersion(name, version)
	if type(name) ~= "string" or name == "" or type(version) ~= "string" then
		return
	end
	local order = SK.Sync.CompareVersion(version, SK.VERSION)
	if order == nil then
		return
	end
	seenVersion[name] = version
	local who = displayName(name)
	if order < 0 and warnedOld[name] ~= version then
		warnedOld[name] = version
		if SK.Print then
			SK.Print("Warning: " .. who .. " is running Suicide Kings Forever " .. version .. ". This copy is " .. tostring(SK.VERSION) .. ".")
		end
	elseif order > 0 and (not warnedBehind or (SK.Sync.CompareVersion(version, warnedBehind) or 0) > 0) then
		warnedBehind = version
		if SK.Print then
			SK.Print("Warning: your Suicide Kings Forever is " .. tostring(SK.VERSION) .. ". " .. who .. " is running " .. version .. ".")
		end
	end
	if time() - announcedAt >= 5 then
		self:AnnounceVersion()
	end
end

local function onAddon(prefix, text, _, sender)
	if SK.Secret(prefix) or SK.Secret(text) then
		return
	end
	if prefix ~= PREFIX or type(text) ~= "string" then
		return
	end
	sender = shortName(sender)
	local me = shortName(UnitName("player"))
	local fromOfficer = SK.Session and SK.Session.SenderIsOfficer and SK.Session:SenderIsOfficer(sender)
	if string.sub(text, 1, 2) == "H|" then
		if sender ~= me and fromOfficer then
			local id, eventType, action, name, detail, roll, beforePos, afterPos = string.match(text, "^H|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)")
			local delivered = string.match(text, "^H|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|([01])")
			local teamId, teamName, listId, listName = string.match(text, "^H|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[01]|([^|]*)|([^|]*)|([^|]*)|([^|]*)")
			if id and id ~= "" then
				SK.History:Append({
					id = id,
					type = eventType,
					action = action,
					name = name,
					detail = detail,
					roll = tonumber(roll),
					positionBefore = tonumber(beforePos),
					positionAfter = tonumber(afterPos),
					officer = sender,
					delivered = delivered == "1",
					teamId = teamId ~= "" and teamId or nil,
					teamName = teamName ~= "" and teamName or nil,
					listId = listId ~= "" and listId or nil,
					listName = listName ~= "" and listName or nil,
					raidId = (function()
						local stamped = string.match(text, "^H|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[^|]*|[01]|[^|]*|[^|]*|[^|]*|[^|]*|([^|]*)$")
						if type(stamped) == "string" and stamped ~= "" then
							return stamped
						end
						if eventType == "loot" and SK.Session and SK.Session.RaidId then
							return SK.Session:RaidId()
						end
						return nil
					end)(),
				})
			end
		end
		return
	end
	local kind = string.match(text, "^([^,]+)")
	if kind == "U" then
		if sender ~= me then
			local version = string.match(text, "^U,(.*)$")
			SK.Sync:NoteVersion(sender, version)
		end
		return
	end
	if kind == "D" then
		if sender ~= me and fromOfficer then
			local id = string.match(text, "^D,(.+)$")
			if id and id ~= "" then
				SK.History:MarkDelivered(id)
			end
		end
		return
	end
	if kind == "Q" then
		if sender ~= me and SK.Session:IsOfficer() then
			SK.Sync:Broadcast()
			SK.Sync:BroadcastSettings()
			SK.Sync:BroadcastRaid()
			SK.Sync:BroadcastPending()
			if SK.Gargul then
				SK.Gargul:Broadcast()
			end
		end
		return
	end
	if kind == "P" then
		if sender ~= me and not SK.Session:IsOfficer() then
			SK.Session:ApplyPendingMessage(text)
		end
		return
	end
	if kind == "N" then
		if sender ~= me and not SK.Session:IsOfficer() then
			local id = string.match(text, "^N,(.*)$") or ""
			SK.Session:SetRaidId(id)
		end
		return
	end
	if kind == "M" then
		if sender ~= me and not SK.Session:IsOfficer() and SK.Gargul then
			local engine = string.match(text, "^M,(%a+)$")
			SK.Gargul:ApplyRemote(engine)
		end
		return
	end
	if kind == "G" then
		if sender ~= me and fromOfficer then
			local drop, timer, countdown, disenchanter, autoAdd, autoQuality, statusRules, awayMinutes, announceBoss, listBehavior = string.match(text, "^G,([^,]+),([^,]+),([^,]+),([^,]*),([01]),(%d+),([^,]*),(%d+),([01]),([ldbn][ldbn][ldbn])$")
			if not drop then
				drop, timer, countdown, disenchanter, autoAdd, autoQuality, statusRules, awayMinutes, announceBoss = string.match(text, "^G,([^,]+),([^,]+),([^,]+),([^,]*),([01]),(%d+),([^,]*),(%d+),([01])$")
			end
			if not drop then
				drop, timer, countdown, disenchanter, autoAdd, autoQuality, statusRules, awayMinutes = string.match(text, "^G,([^,]+),([^,]+),([^,]+),([^,]*),([01]),(%d+),([^,]*),(%d+)$")
			end
			if not drop then
				drop, timer, countdown, disenchanter, autoAdd, autoQuality, statusRules = string.match(text, "^G,([^,]+),([^,]+),([^,]+),([^,]*),([01]),(%d+),([^,]*)$")
			end
			if not drop then
				drop, timer, countdown, disenchanter, autoAdd, autoQuality = string.match(text, "^G,([^,]+),([^,]+),([^,]+),([^,]*),([01]),(%d+)$")
			end
			if not drop then
				drop, timer, countdown = string.match(text, "^G,([^,]+),([^,]+),([^,]+)$")
			end
			if drop then
				SK.Settings:ApplyRemote(drop, timer, countdown, disenchanter, autoAdd, autoQuality, statusRules, awayMinutes, announceBoss, listBehavior)
			end
		end
		return
	end
	if kind == "V" then
		if sender ~= me and fromOfficer then
			local state, endsAt, tier, names, link = string.match(text, "^V,([^,]+),([^,]*),([^,]*),([^,]*),(.*)$")
			if state == "clear" then
				SK.Session:ApplyRemote("clear")
			elseif state then
				SK.Session:ApplyRemote(state, endsAt, tier, names, link)
			end
		end
		return
	end
	if kind == "J" then
		if sender ~= me and fromOfficer then
			local waiting, name = string.match(text, "^J,([01]),(.+)$")
			if name and name ~= "" then
				SK.Session:SetBlocked(name, waiting == "1")
			end
		end
		return
	end
	if kind == "W" then
		if sender ~= me and not SK.Session:IsOfficer() then
			local endsAt, name, choice, detail, class = string.match(text, "^W,([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)$")
			if endsAt then
				SK.Session:NoteLeader(endsAt, name, choice, detail, class)
			end
		end
		return
	end
	if kind == "R" then
		if sender ~= me then
			local choice, roll, rest = string.match(text, "^R,([^,]*),([^,]*),(.*)$")
			if not choice then
				choice, roll = string.match(text, "^R,([^,]*),([^,]*)$")
				rest = ""
			end
			if choice and choice ~= "" then
				local _, flag = string.match(rest or "", "^(.*),([01])$")
				if not flag then
					flag = "0"
				end
				local source = flag == "1" and "change" or "popup"
				SK.Session:Respond(sender, choice, tonumber(roll), source)
			end
		end
		return
	end
	if kind == "B" then
		if sender == me or not fromOfficer then
			return
		end
		local token, index, count, locked, payload = string.match(text, "^B,([^,]+),(%d+),(%d+),([01]),(.*)$")
		if not token then
			return
		end
		index = tonumber(index)
		count = tonumber(count)
		local bucket = bankInbox[token]
		if not bucket then
			bucket = { n = count, parts = {}, locked = locked == "1" }
			bankInbox[token] = bucket
		end
		bucket.parts[index] = payload or ""
		local got = 0
		for i = 1, bucket.n do
			if bucket.parts[i] ~= nil then
				got = got + 1
			end
		end
		if got == bucket.n then
			applyBank(bucket)
			bankInbox[token] = nil
		end
		return
	end
	if kind ~= "L" or sender == me or SK.Session:IsOfficer() then
		return
	end
	local token, index, count, _, locked, payload = string.match(text, "^L,([^,]+),(%d+),(%d+),([01]),([01]),(.*)$")
	if not token then
		return
	end
	index = tonumber(index)
	count = tonumber(count)
	local bucket = inbox[token]
	if not bucket then
		bucket = { n = count, parts = {}, locked = locked == "1" }
		inbox[token] = bucket
	end
	bucket.parts[index] = payload or ""
	local got = 0
	for i = 1, bucket.n do
		if bucket.parts[i] ~= nil then
			got = got + 1
		end
	end
	if got == bucket.n then
		apply(bucket)
		inbox[token] = nil
	end
end

SK.Events:Register("CHAT_MSG_ADDON", onAddon)

SK.Events:Register("PLAYER_LOGIN", function()
	if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	end
	SK.Sync:Request()
end)

SK.Events:On("SK_LIST_CHANGED", function(source)
	if source ~= "snapshot" and SK.Teams then
		SK.Teams:Flush()
	end
	if source == "snapshot" or source == "view" then
		return
	end
	SK.Sync:Broadcast()
end)

function SK.Sync:BroadcastLootEngine(engine)
	if not SK.Session:IsOfficer() or not channel() then
		return
	end
	if engine ~= "skf" and engine ~= "gargul" then
		return
	end
	send("M," .. engine)
end

function SK.Sync:BroadcastSettings()
	if not SK.Session:IsOfficer() or not channel() then
		return
	end
	local settings = SK.Settings:Get()
	send(string.format(
		"G,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s",
		settings.bidDrop or "last",
		tostring(settings.timer or 15),
		tostring(settings.countdown or 5),
		settings.disenchanter or "",
		settings.autoAdd and "1" or "0",
		tostring(settings.autoQuality or 2),
		SK.Settings:PackStatusRules(),
		tostring(settings.awayMinutes or 10),
		settings.announceBoss and "1" or "0",
		SK.Settings:PackListBehavior()
	))
end

function SK.Sync:BroadcastPending()
	if not SK.Session:IsOfficer() or not channel() then
		return
	end
	local items = SK.Session:PendingItems()
	local parts = {}
	for i = 1, #items do
		local id = tostring(items[i].itemID)
		local value = items[i].link
		if type(value) ~= "string" or not string.find(value, "|Hitem", 1, true) then
			value = tostring(items[i].name or "")
			value = string.gsub(value, "[,;|=]", " ")
			if #value > 40 then
				value = string.sub(value, 1, 40)
			end
		else
			value = string.gsub(value, "[;\r\n]", "")
		end
		table.insert(parts, id .. "=" .. value)
	end
	local body = table.concat(parts, ";")
	if #("P," .. body) <= 240 then
		send("P," .. body)
		return
	end
	self.pendingGen = (self.pendingGen or 0) + 1
	local gen = self.pendingGen
	local chunks = {}
	local buf = ""
	for i = 1, #parts do
		local piece = parts[i]
		if buf ~= "" and (#buf + 1 + #piece) > 200 then
			table.insert(chunks, buf)
			buf = piece
		elseif buf == "" then
			buf = piece
		else
			buf = buf .. ";" .. piece
		end
	end
	if buf ~= "" or #chunks == 0 then
		table.insert(chunks, buf)
	end
	local count = #chunks
	for i = 1, count do
		send(string.format("P,%d,%d,%d,%s", gen, i, count, chunks[i]))
	end
end

function SK.Sync:BroadcastSession(reason)
	if not SK.Session:IsOfficer() or not channel() then
		return
	end
	local live = SK.Session:Live()
	if (reason == "start" or reason == "rolloff" or reason == "item") and live then
		local tier = ""
		local names = ""
		if live.rolloff and live.rolloff.names then
			tier = live.rolloff.tier or ""
			local list = {}
			for key in pairs(live.rolloff.names) do
				table.insert(list, key)
			end
			names = table.concat(list, ";")
		end
		local linkBody = live.link or live.name or ""
		linkBody = string.gsub(linkBody, "\031", "")
		local packed = table.concat({
			live.listId or "",
			live.listName or "",
			live.teamId or "",
			linkBody,
		}, "\031")
		local payload = string.format("V,%s,%s,%s,%s,%s", live.state or "open", tostring(live.endsAt or 0), tier, names, packed)
		if #payload > 240 then
			local shortPacked = table.concat({
				live.listId or "",
				live.listName or "",
				live.teamId or "",
				live.name or "item",
			}, "\031")
			payload = string.format("V,%s,%s,%s,%s,%s", live.state or "open", tostring(live.endsAt or 0), tier, names, shortPacked)
		end
		send(payload)
		return
	end
	send("V,clear,,,,,")
end

function SK.Sync:SendResponse(choice, roll, name, replaces)
	if not channel() then
		return
	end
	local who = name
	if type(who) ~= "string" or who == "" then
		who = SK.ShortName(UnitName("player") or "")
	end
	who = string.gsub(who, ",", " ")
	local flag = replaces and "1" or "0"
	send(string.format("R,%s,%s,%s,%s", choice or "", roll and tostring(roll) or "", who, flag))
end

function SK.Sync:BroadcastHistory(event)
	if not SK.Session:IsOfficer() or not channel() or not event then
		return
	end
	local function clean(value)
		value = tostring(value or "")
		value = string.gsub(value, "|", "/")
		return value
	end
	local payload = table.concat({
		"H",
		clean(event.id),
		clean(event.type),
		clean(event.action),
		clean(event.name),
		clean(event.detail),
		clean(event.roll),
		clean(event.positionBefore),
		clean(event.positionAfter),
		event.delivered and "1" or "0",
		clean(event.teamId),
		clean(event.teamName),
		clean(event.listId),
		clean(event.listName),
	}, "|")
	if #payload > 240 then
		payload = table.concat({
			"H",
			clean(event.id),
			clean(event.type),
			clean(event.action),
			clean(event.name),
			clean(event.detail),
			clean(event.roll),
			clean(event.positionBefore),
			clean(event.positionAfter),
			event.delivered and "1" or "0",
		}, "|")
	end
	send(payload .. "|" .. clean(event.raidId))
end

function SK.Sync:BroadcastRaid()
	if not SK.Session:IsOfficer() or not channel() then
		return
	end
	send("N," .. (SK.Session:RaidId() or ""))
end

function SK.Sync:BroadcastJoin(name, waiting)
	if not name or name == "" or not SK.Session:IsOfficer() or not channel() then
		return
	end
	send("J," .. (waiting and "1" or "0") .. "," .. name)
end

function SK.Sync:BroadcastLeader()
	if not SK.Session:IsOfficer() or not channel() then
		return
	end
	local live = SK.Session:Live()
	if not live or (live.state ~= "open" and live.state ~= "rolloff") then
		self.leaderSig = nil
		return
	end
	local view = SK.Session:LeaderView()
	local function clean(value)
		value = tostring(value or "")
		value = string.gsub(value, ",", " ")
		return value
	end
	local sig
	local payload
	if not view then
		sig = tostring(live.endsAt or 0) .. "|-"
		payload = string.format("W,%s,,,,", tostring(live.endsAt or 0))
	else
		sig = table.concat({
			tostring(live.endsAt or 0),
			view.name or "",
			view.choice or "",
			view.detail or "",
		}, "|")
		payload = string.format(
			"W,%s,%s,%s,%s,%s",
			tostring(live.endsAt or 0),
			clean(view.name),
			clean(view.choice),
			clean(view.detail),
			clean(view.class)
		)
	end
	if sig == self.leaderSig then
		return
	end
	self.leaderSig = sig
	send(payload)
end

function SK.Sync:BroadcastDelivered(id)
	if not id or id == "" or not SK.Session:IsOfficer() or not channel() then
		return
	end
	send("D," .. id)
end

SK.Events:On("SK_SETTINGS", function()
	if SK.Session:IsOfficer() then
		SK.Sync:BroadcastSettings()
	end
end)

local PENDING_REASONS = {
	queue = true,
	start = true,
	rolloff = true,
	close = true,
	award = true,
	cancel = true,
	disenchant = true,
}

SK.Events:On("SK_SESSION", function(reason)
	if reason == "start" or reason == "rolloff" or reason == "item" or reason == "close" or reason == "award" or reason == "cancel" or reason == "disenchant" then
		SK.Sync:BroadcastSession(reason)
	end
	if reason == "close" or reason == "award" or reason == "cancel" or reason == "disenchant" then
		SK.Sync.leaderSig = nil
	end
	if reason == "start" or reason == "rolloff" or reason == "response" then
		SK.Sync:BroadcastLeader()
	end
	if reason == "raid" then
		SK.Sync:BroadcastRaid()
	end
	if PENDING_REASONS[reason] then
		SK.Sync:BroadcastPending()
	end
end)

SK.Events:On("SK_LIST_CHANGED", function(action)
	if action == "endraid" then
		SK.Sync:BroadcastRaid()
		SK.Sync:BroadcastPending()
	end
end)

local function broadcastOpenLoot()
	SK.Sync:BroadcastPending()
end

SK.Events:Register("LOOT_OPENED", broadcastOpenLoot)
SK.Events:Register("LOOT_READY", broadcastOpenLoot)
SK.Events:Register("LOOT_SLOT_CLEARED", broadcastOpenLoot)
SK.Events:Register("LOOT_CLOSED", broadcastOpenLoot)

SK.Events:On("SK_DELIVERED", function(id)
	if SK.Session:IsOfficer() then
		SK.Sync:BroadcastDelivered(id)
	end
end)

SK.Events:On("SK_HISTORY", function(event)
	if event and (event.type == "loot" or event.type == "reconcile" or event.type == "latejoin") and SK.Session:IsOfficer() then
		SK.Sync:BroadcastHistory(event)
	end
end)

SK.Events:Register("GROUP_ROSTER_UPDATE", function()
	SK.Sync:Request()
end)
