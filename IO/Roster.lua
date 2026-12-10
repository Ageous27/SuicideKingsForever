SK = SK or {}
SK.Roster = SK.Roster or {}

local function className(displayName, classFile)
	local named = SK.ClassName(displayName)
	if named then
		return named
	end
	if classFile and not SK.Secret(classFile) then
		for label, file in pairs(SK.CLASS_FILE) do
			if file == classFile then
				return label
			end
		end
	end
	return ""
end

local function fromUnit(unit)
	local readName = UnitNameUnmodified or UnitName
	if type(readName) ~= "function" or type(unit) ~= "string" then
		return ""
	end
	local ok, first, second = pcall(readName, unit)
	if not ok then
		return ""
	end
	return SK.PersonName(first, second)
end

local function sameFirst(a, b)
	if a == "" or b == "" then
		return false
	end
	return string.lower(SK.FirstName(a)) == string.lower(SK.FirstName(b))
end

local function preferFull(primary, extra)
	if primary == "" then
		return extra
	end
	if extra == "" or not sameFirst(primary, extra) then
		return primary
	end
	if SK.HasSurname(extra) and not SK.HasSurname(primary) then
		return extra
	end
	return primary
end

local function guildFull(name)
	if name == "" or SK.HasSurname(name) or not GetNumGuildMembers or not GetGuildRosterInfo then
		return name
	end
	local count = GetNumGuildMembers()
	if type(count) ~= "number" or count < 1 then
		return name
	end
	local want = string.lower(SK.FirstName(name))
	local found = nil
	for i = 1, count do
		local full = SK.PersonName(GetGuildRosterInfo(i))
		if SK.HasSurname(full) and string.lower(SK.FirstName(full)) == want then
			if found and string.lower(found) ~= string.lower(full) then
				return name
			end
			found = full
		end
	end
	return found or name
end

local function identity(rosterName, unit)
	local fromRoster = SK.PersonName(rosterName)
	local named = preferFull(fromRoster, fromUnit(unit))
	return guildFull(named)
end

local function add(out, name, displayName, classFile)
	name = SK.PersonName(name)
	if name == "" then
		return
	end
	out[string.lower(name)] = {
		name = name,
		class = className(displayName, classFile),
	}
end

function SK.Roster:Resolve(name)
	name = SK.Trim(name)
	if name == "" then
		return nil, nil, nil
	end
	local members = self:Members()
	local exact = members[string.lower(name)]
	if exact then
		return exact.name, exact.class, nil
	end
	if SK.HasSurname(name) then
		return nil, nil, nil
	end
	local first = string.lower(SK.FirstName(name))
	local hits = {}
	for _, member in pairs(members) do
		local memberFirst = string.lower(SK.FirstName(member.name))
		if memberFirst == first then
			table.insert(hits, member)
		end
	end
	if #hits == 1 then
		return hits[1].name, hits[1].class, nil
	end
	if #hits > 1 then
		return nil, nil, "many"
	end
	return nil, nil, nil
end

function SK.Roster:PasteText()
	local members = {}
	if IsInRaid and IsInRaid() then
		members = self:RaidMembers()
	else
		local found = self:Members()
		for _, member in pairs(found) do
			table.insert(members, member)
		end
		table.sort(members, function(a, b)
			return (a.name or "") < (b.name or "")
		end)
	end
	local lines = {}
	for i = 1, #members do
		local member = members[i]
		local name = member.name or ""
		if name ~= "" then
			if member.class and member.class ~= "" then
				table.insert(lines, name .. " " .. member.class)
			else
				table.insert(lines, name)
			end
		end
	end
	return table.concat(lines, "\n")
end

function SK.Roster:RaidMembers()
	local list = {}
	if not IsInRaid or not IsInRaid() or not GetRaidRosterInfo or not GetNumGroupMembers then
		return list
	end
	for i = 1, GetNumGroupMembers() do
		local name, _, _, _, displayName, classFile = GetRaidRosterInfo(i)
		name = identity(name, "raid" .. i)
		if name ~= "" then
			table.insert(list, {
				name = name,
				class = className(displayName, classFile),
			})
		end
	end
	table.sort(list, function(a, b)
		return a.name < b.name
	end)
	return list
end

local rosterBooted = false
local wasInRaid = false
local formedUntil = 0

function SK.Roster:Observe()
	local inRaid = IsInRaid and IsInRaid() and true or false
	if not rosterBooted then
		rosterBooted = true
		wasInRaid = inRaid
		return "boot"
	end
	if not inRaid then
		wasInRaid = false
		formedUntil = 0
		return "away"
	end
	if not wasInRaid then
		wasInRaid = true
		formedUntil = time() + 3
		return "formed"
	end
	if formedUntil > 0 and time() <= formedUntil then
		return "settle"
	end
	formedUntil = 0
	return "raid"
end

function SK.Roster:Members()
	local out = {}
	if IsInRaid and IsInRaid() and GetRaidRosterInfo and GetNumGroupMembers then
		for i = 1, GetNumGroupMembers() do
			local name, _, _, _, displayName, classFile = GetRaidRosterInfo(i)
			add(out, identity(name, "raid" .. i), displayName, classFile)
		end
		return out
	end
	if IsInGroup and IsInGroup() and GetNumGroupMembers then
		local displayName, classFile = UnitClass("player")
		add(out, identity(nil, "player"), displayName, classFile)
		for i = 1, GetNumGroupMembers() - 1 do
			local unit = "party" .. i
			displayName, classFile = UnitClass(unit)
			add(out, identity(nil, unit), displayName, classFile)
		end
	end
	return out
end

local function check()
	if SK.Session and SK.Session.OnRoster then
		SK.Session:OnRoster()
	end
end

SK.Events:Register("GROUP_ROSTER_UPDATE", function()
	if SK.Debug then
		SK.Debug:Line("Roster", "update", IsInGroup and IsInGroup() and "grouped" or "solo")
	end
	check()
end)
SK.Events:On("SK_READY", check)
