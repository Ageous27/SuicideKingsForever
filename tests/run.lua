local source = arg[0] or "tests/run.lua"
local root = string.gsub(source, "[/\\]tests[/\\]run%.lua$", "")
if root == source then
	root = "."
end

local failed = 0

local function report(line)
	io.write(line .. "\n")
end

local function test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		report("ok  " .. name)
	else
		failed = failed + 1
		report("FAIL " .. name)
		report("     " .. tostring(err))
	end
end

local now = 1700000000
function time()
	return now
end

local group = {
	inGroup = false,
	inRaid = false,
	leader = true,
	lootMethod = nil,
	lootParty = nil,
	lootRaid = nil,
	raidUnits = {},
	instance = "none",
}

local function applyGroup()
	IsInGroup = function()
		return group.inGroup
	end
	IsInRaid = function()
		return group.inRaid
	end
	UnitIsGroupLeader = function()
		return group.leader
	end
	GetLootMethod = function()
		if not group.lootMethod then
			return "freeforall"
		end
		return group.lootMethod, group.lootParty, group.lootRaid
	end
	UnitExists = function(unit)
		return group.raidUnits[unit] ~= nil
	end
	UnitIsUnit = function(a, b)
		return a == "player" and group.raidUnits[b] == true
	end
	GetInstanceInfo = function()
		return "Place", group.instance
	end
end

local function frame()
	local widget = {}
	function widget:RegisterEvent()
	end
	function widget:SetScript()
	end
	function widget:Hide()
	end
	function widget:Show()
	end
	function widget:SetSize()
	end
	function widget:SetPoint()
	end
	function widget:SetFrameStrata()
	end
	function widget:SetClampedToScreen()
	end
	function widget:EnableMouse()
	end
	function widget:SetBackdrop()
	end
	function widget:SetBackdropColor()
	end
	function widget:SetBackdropBorderColor()
	end
	return widget
end

CreateFrame = function()
	return frame()
end
UnitName = function()
	return "Ageous"
end
UnitClass = function()
	return "Warrior", "WARRIOR"
end
RandomRoll = function()
end
SendChatMessage = function()
end
ChatFrame_AddMessageEventFilter = function()
end
DEFAULT_CHAT_FRAME = {
	GetNumMessages = function()
		return 0
	end,
}
print = function()
end

applyGroup()

local files = {
	"Core/Namespace.lua",
	"Core/Saved.lua",
	"Core/Events.lua",
	"Core/Item.lua",
	"Core/Debug.lua",
	"State/Teams.lua",
	"State/List.lua",
	"State/Settings.lua",
	"State/History.lua",
	"State/Session.lua",
	"Rules/Priority.lua",
	"Rules/Placement.lua",
	"Rules/Reconcile.lua",
	"IO/Chat.lua",
	"IO/Sync.lua",
	"IO/Gargul.lua",
	"IO/Trade.lua",
	"IO/Roster.lua",
}

for i = 1, #files do
	local path = root .. "/" .. files[i]
	local chunk, err = loadfile(path)
	if not chunk then
		report("FAIL load " .. files[i] .. " " .. tostring(err))
		os.exit(1)
	end
	chunk()
end

io.open = function()
	return nil
end

SK.Saved:Init()

local function solo()
	group.inGroup = false
	group.inRaid = false
	group.leader = true
	group.lootMethod = nil
	group.lootParty = nil
	group.lootRaid = nil
	group.raidUnits = {}
	group.instance = "none"
	applyGroup()
end

local function clearList()
	solo()
	SK.Session:Unlock()
	local list = SK.Saved:List()
	for i = #list, 1, -1 do
		table.remove(list, i)
	end
	SK.Teams:Flush()
	SK.List:RebuildIndex()
	SK.Session:RefreshSeeding()
end

local function add(name, class, status)
	local err = SK.List:AddCore(name, class, status or "Present")
	assert(not err, err or "")
end

local function person(name)
	local team = SK.Teams:Team()
	return team and team.people[string.lower(name)]
end

local function peopleCount()
	local count = 0
	local team = SK.Teams:Team()
	for _ in pairs(team.people) do
		count = count + 1
	end
	return count
end

local function withRaid(members)
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = nil
	applyGroup()
	local previous = SK.Roster.RaidMembers
	SK.Roster.RaidMembers = function()
		return members
	end
	local filled, changed = SK.Teams:MatchRaid()
	SK.Roster.RaidMembers = previous
	return filled, changed
end

local function openLive()
	local session = SK.Saved:Session()
	session.live = {
		state = "open",
		endsAt = time() + 60,
		responses = {},
		listId = SK.Teams:ListId(),
		seeding = false,
	}
end

test("bid beats a higher MS roll", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "MS", roll = 100, position = 1 },
		{ name = "Bob", choice = "Bid", position = 4 },
	}, false, nil)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
end)

test("MS beats OS", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "OS", roll = 99 },
		{ name = "Bob", choice = "MS", roll = 4 },
	}, false, nil)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
end)

test("a duplicate roll cannot win", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Duplicate", roll = 100, duplicate = true },
		{ name = "Bob", choice = "MS", roll = 3 },
	}, false, nil)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
end)

test("an unseeded MS beats a placed MS while seeding", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "MS", roll = 1, unseeded = true },
		{ name = "Bob", choice = "MS", roll = 100, position = 1 },
	}, true, nil)
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
end)

test("an unseeded bid beats a seeded bid while seeding", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", roll = 4, unseeded = true },
		{ name = "Bob", choice = "Bid", position = 1 },
		{ name = "Cal", choice = "MS", roll = 100, position = 2 },
	}, true, nil)
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
	local names = {}
	for i = 1, #decision.ordered do
		names[i] = decision.ordered[i].name
	end
	assert(table.concat(names, ",") == "Ann,Bob,Cal", table.concat(names, ","))
end)

test("the highest unseeded bid roll wins and a tie becomes a roll-off", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", roll = 12, unseeded = true },
		{ name = "Bob", choice = "Bid", roll = 80, unseeded = true },
		{ name = "Cal", choice = "Bid", roll = 90, position = 1 },
	}, true, nil)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", roll = 40, unseeded = true },
		{ name = "Bob", choice = "Bid", roll = 40, unseeded = true },
	}, true, nil)
	assert(decision.tie and decision.tie.tier == "Bid", "expected an unseeded bid tie")
	assert(#decision.tie.names == 2, tostring(decision.tie and #decision.tie.names))
	clearList()
	add("Ann", "Warrior")
	add("Bob", "Shaman")
	SK.List:Find("Ann").position = nil
	SK.List:Find("Bob").position = nil
	SK.Teams:Flush()
	SK.Session:RefreshSeeding()
	openLive()
	local live = SK.Session:Live()
	live.seeding = true
	live.name = "Sword"
	assert(live.seeding == true)
	SK.Session:Respond("Ann", "Bid", 40, "roll")
	SK.Session:Respond("Bob", "Bid", 40, "roll")
	SK.Session:CloseTimer()
	assert(live.state == "rolloff", tostring(live.state))
	assert(live.rolloff.tier == "Roll", tostring(live.rolloff.tier))
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Ann rolls 70 (1-100).")
	assert(live.responses[1].choice == "Roll", tostring(live.responses[1].choice))
	assert(live.responses[1].roll == 70)
	local high
	local previous = RandomRoll
	RandomRoll = function(_, rolledHigh)
		high = rolledHigh
	end
	SK.Chat:RollFor("Roll")
	RandomRoll = previous
	assert(high == 100, tostring(high))
	now = now + 6
	SK.Session:Respond("Bob", "Pass", nil, "popup")
	SK.Session:CloseTimer()
	assert(live.state == "closed", tostring(live.state))
	local winner = SK.Session:Chosen()
	assert(winner and winner.name == "Ann", winner and winner.name)
	assert(SK.History:Outcome({ action = "Roll", roll = 70 }) == "Roll 70")
end)

test("the roll list sorts bids, then MS, then OS", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "OS", roll = 90 },
		{ name = "Bob", choice = "MS", roll = 12, position = 3 },
		{ name = "Cal", choice = "Bid", position = 4 },
		{ name = "Dee", choice = "MS", roll = 80, position = 2 },
		{ name = "Eve", choice = "Bid", position = 1 },
		{ name = "Fae", choice = "OS", roll = 20 },
	}, false, nil)
	assert(decision.winner.name == "Eve", decision.winner and decision.winner.name)
	local names = {}
	for i = 1, #decision.ordered do
		names[i] = decision.ordered[i].name
	end
	assert(table.concat(names, ",") == "Eve,Cal,Dee,Bob,Ann,Fae", table.concat(names, ","))
end)

test("bid drop sends the winner last and leaves a holder in place", function()
	local placed = {
		{ name = "Cal", position = 1 },
		{ name = "Ann", position = 2 },
		{ name = "Bob", position = 3, hold = true },
	}
	local moved = SK.Rules.Placement.BidDrop(placed, "Cal", { "Cal" }, "last")
	local byName = {}
	for i = 1, #moved do
		byName[moved[i].name] = moved[i].position
	end
	assert(byName.Ann == 1, tostring(byName.Ann))
	assert(byName.Bob == 3, tostring(byName.Bob))
	assert(byName.Cal == 4, tostring(byName.Cal))
end)

test("a sole bidder goes last", function()
	local placed = {
		{ name = "Cal", position = 1 },
		{ name = "Ann", position = 2 },
	}
	local moved = SK.Rules.Placement.BidDrop(placed, "Cal", { "Cal" }, "below")
	local byName = {}
	for i = 1, #moved do
		byName[moved[i].name] = moved[i].position
	end
	assert(byName.Cal == 2, tostring(byName.Cal))
	assert(byName.Ann == 1, tostring(byName.Ann))
end)

test("below lowest other bidder sits under that bidder", function()
	local placed = {
		{ name = "Ann", position = 1 },
		{ name = "Bob", position = 2 },
		{ name = "Cal", position = 3 },
	}
	local moved = SK.Rules.Placement.BidDrop(placed, "Ann", { "Ann", "Bob" }, "below")
	local byName = {}
	for i = 1, #moved do
		byName[moved[i].name] = moved[i].position
	end
	assert(byName.Ann == 2, tostring(byName.Ann))
	assert(byName.Bob == 1, tostring(byName.Bob))
	assert(byName.Cal == 3, tostring(byName.Cal))
end)

test("a gap in positions is rejected", function()
	local rows, errors = SK.Rules.Placement.ParseCSV("1\tAnn\tWarrior\n3\tBob\tMage\n")
	assert(#errors == 0, table.concat(errors, " "))
	local normalized, err = SK.Rules.Placement.Normalize(rows)
	assert(not normalized, "normalized a gapped list")
	assert(err and string.find(err, "Gap", 1, true), tostring(err))
end)

test("history export and import round-trip on tabs", function()
	SK.History:Clear()
	SK.History:Append({
		id = "evt-1",
		time = 10,
		type = "loot",
		action = "award",
		name = "Ann",
		detail = "Bid, MS, OS",
		officer = "Ageous",
		delivered = false,
	})
	local text = SK.History:ExportDiscord()
	assert(string.find(text, "\t", 1, true), "export has no tab")
	assert(not string.find(text, "id;time", 1, true), "export used semicolons")
	SK.History:Clear()
	local events, errors = SK.History:Parse(text)
	assert(#errors == 0, table.concat(errors, " "))
	local added = SK.History:Merge(events)
	assert(added == 1, tostring(added))
	assert(SK.History:Events()[1].name == "Ann")
	assert(SK.History:Events()[1].detail == "Bid, MS, OS")
end)

test("timer and countdown clamp", function()
	solo()
	SK.Settings:SetTimer(1)
	assert(SK.Settings:Get().timer == 5, tostring(SK.Settings:Get().timer))
	SK.Settings:SetTimer(500)
	assert(SK.Settings:Get().timer == 120, tostring(SK.Settings:Get().timer))
	SK.Settings:SetCountdown(-4)
	assert(SK.Settings:Get().countdown == 0, tostring(SK.Settings:Get().countdown))
	SK.Settings:SetStatusRule("No-call/no-show", "demote", 99)
	local _, steps = SK.Settings:StatusRule("No-call/no-show")
	assert(steps == 20, tostring(steps))
end)

test("opacity is not in the settings sync message and is not overwritten", function()
	local sent = {}
	C_ChatInfo = {
		SendAddonMessage = function(_, text)
			table.insert(sent, text)
		end,
	}
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "group"
	applyGroup()
	SK.Settings:Get().opacity = 0.37
	SK.Sync:BroadcastSettings()
	assert(#sent == 1, tostring(#sent))
	assert(not string.find(sent[1], "0.37", 1, true), sent[1])
	group.leader = false
	applyGroup()
	SK.Settings:ApplyRemote("below", "22", "4", "Thrall", "1", "3", "r1.h1.d2", "12")
	assert(SK.Settings:Get().opacity == 0.37, tostring(SK.Settings:Get().opacity))
	assert(SK.Settings:Get().bidDrop == "below")
	assert(SK.Settings:Get().timer == 22)
	solo()
	SK.Settings:SetBidDrop("last")
	SK.Settings:SetTimer(15)
end)

test("no-call demotes once per raid and again after the raid ends", function()
	clearList()
	SK.Settings:SetStatusRule("No-call/no-show", "demote", 1)
	add("Ann", "Warrior", "Present")
	add("Bob", "Mage", "Present")
	add("Cal", "Priest", "Present")
	local err = SK.List:SetDraft("Ann", { status = "No-call/no-show" })
	assert(not err, err or "")
	err = SK.Session:LockRaid()
	assert(not err, err or "")
	local function pos(name)
		local row = SK.List:Find(name)
		return row and row.position
	end
	assert(pos("Bob") == 1, "first lock Bob " .. tostring(pos("Bob")))
	assert(pos("Ann") == 2, "first lock Ann " .. tostring(pos("Ann")))
	assert(pos("Cal") == 3, "first lock Cal " .. tostring(pos("Cal")))
	err = SK.Session:UnlockRaid()
	assert(not err, err or "")
	err = SK.Session:LockRaid()
	assert(not err, err or "")
	assert(pos("Bob") == 1, "second lock Bob " .. tostring(pos("Bob")))
	assert(pos("Ann") == 2, "second lock Ann " .. tostring(pos("Ann")))
	assert(pos("Cal") == 3, "second lock Cal " .. tostring(pos("Cal")))
	err = SK.Session:UnlockRaid()
	assert(not err, err or "")
	err = SK.List:EndRaid()
	assert(not err, err or "")
	err = SK.Session:LockRaid()
	assert(not err, err or "")
	assert(pos("Bob") == 1, "next raid Bob " .. tostring(pos("Bob")))
	assert(pos("Cal") == 2, "next raid Cal " .. tostring(pos("Cal")))
	assert(pos("Ann") == 3, "next raid Ann " .. tostring(pos("Ann")))
	SK.Session:UnlockRaid()
end)

test("changing status resets rolls and changing rolls leaves status", function()
	clearList()
	add("Dizzy", "Mage", "Present")
	local err = SK.List:SetDraft("Dizzy", { status = "Absent" })
	assert(not err, err or "")
	local row = SK.List:Find("Dizzy")
	assert(row.status == "Absent", tostring(row.status))
	assert(row.rolls == "Cannot Roll", tostring(row.rolls))
	assert(row.hold == true)
	err = SK.List:SetDraft("Dizzy", { rolls = "MS, OS" })
	assert(not err, err or "")
	row = SK.List:Find("Dizzy")
	assert(row.rolls == "MS, OS", tostring(row.rolls))
	assert(row.status == "Absent", tostring(row.status))
end)

test("a short name and the same full name stay one row", function()
	clearList()
	add("John", "Warrior")
	add("John Smith", "Shaman")
	withRaid({ { name = "John Smith", class = "Shaman" } })
	assert(person("John Smith"), "John Smith missing")
	assert(not person("John"), "short name was left behind")
	assert(person("John Smith").pug ~= true)
	assert(peopleCount() == 1, tostring(peopleCount()))
end)

test("a unique first name updates the row and does not add a second", function()
	clearList()
	add("John", "Warrior")
	local row = SK.List:Find("John")
	row.class = ""
	SK.Teams:Flush()
	withRaid({ { name = "John Smith", class = "Shaman" } })
	assert(person("John Smith"), "John Smith missing")
	assert(not person("John"), "first-name row was left behind")
	assert(person("John Smith").class == "Shaman", tostring(person("John Smith").class))
	assert(person("John Smith").pug ~= true)
	assert(peopleCount() == 1, tostring(peopleCount()))
end)

test("two raiders with the same first name split the row and add a pug", function()
	clearList()
	add("John", "Warrior")
	withRaid({
		{ name = "John Smith", class = "Warlock" },
		{ name = "John Jones", class = "Mage" },
	})
	assert(person("John Jones") and person("John Jones").pug ~= true, "core row missing")
	assert(person("John Jones").class == "Mage", tostring(person("John Jones") and person("John Jones").class))
	assert(person("John Smith") and person("John Smith").pug == true, "second raider was not a pug")
	assert(person("John Smith").class == "Warlock")
	assert(not person("John"))
	assert(peopleCount() == 2, tostring(peopleCount()))
end)

test("an exact name keeps an existing class and fills a blank class", function()
	clearList()
	add("Eljer", "Shaman")
	add("Bob", "Warrior")
	SK.List:Find("Bob").class = ""
	SK.Teams:Flush()
	withRaid({
		{ name = "Eljer", class = "Priest" },
		{ name = "Bob", class = "Priest" },
	})
	assert(person("Eljer").class == "Shaman", tostring(person("Eljer").class))
	assert(person("Bob").class == "Priest", tostring(person("Bob").class))
	assert(peopleCount() == 2, tostring(peopleCount()))
end)

test("a raider with no class is added as a pug with a blank class", function()
	clearList()
	withRaid({ { name = "Newguy", class = "" } })
	assert(person("Newguy") and person("Newguy").pug == true)
	assert(person("Newguy").class == "", "[" .. tostring(person("Newguy").class) .. "]")
end)

test("a party does not rewrite the raid team", function()
	clearList()
	add("Ann", "Warrior")
	group.inGroup = true
	group.inRaid = false
	group.leader = true
	applyGroup()
	local _, changed = SK.Teams:MatchRaid()
	assert(changed == false)
	assert(person("Ann") and person("Ann").class == "Warrior")
	assert(peopleCount() == 1, tostring(peopleCount()))
end)

test("out of a group you are the officer", function()
	solo()
	assert(SK.Session:IsOfficer() == true)
end)

test("master loot uses the raid slot even when it arrives in the party id", function()
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	group.lootMethod = "master"
	group.lootParty = 2
	group.lootRaid = nil
	group.raidUnits = { raid2 = true, party2 = false }
	applyGroup()
	assert(SK.Session:IsOfficer() == true)
	group.raidUnits = { raid2 = false, party2 = false }
	applyGroup()
	GetRaidRosterInfo = function()
		return "Thrall"
	end
	assert(SK.Session:IsOfficer() == false)
end)

test("an unknown master looter leaves the leader as officer", function()
	group.inGroup = true
	group.inRaid = true
	group.lootMethod = "master"
	group.lootParty = nil
	group.lootRaid = nil
	group.raidUnits = {}
	group.leader = true
	applyGroup()
	assert(SK.Session:IsOfficer() == true)
	group.leader = false
	applyGroup()
	assert(SK.Session:IsOfficer() == false)
end)

test("system roll lines record MS, OS, and a player link", function()
	clearList()
	add("Ageous", "Warrior")
	add("Thrall", "Shaman")
	openLive()
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Thrall rolls 12 (1-99).")
	local live = SK.Session:Live()
	assert(#live.responses == 1, tostring(#live.responses))
	assert(live.responses[1].name == "Thrall", live.responses[1].name)
	assert(live.responses[1].choice == "OS", live.responses[1].choice)
	assert(live.responses[1].roll == 12)
	SK.Chat:RollFor("MS")
	SK.Events:Fire("CHAT_MSG_SYSTEM", "You rolls 47 (1-100).")
	assert(#live.responses == 2, tostring(#live.responses))
	assert(live.responses[2].name == "Ageous", live.responses[2].name)
	assert(live.responses[2].choice == "MS", live.responses[2].choice)
	assert(live.responses[2].roll == 47)
	live.responses = {}
	SK.Events:Fire("CHAT_MSG_SYSTEM", "|Hplayer:Thrall-Realm|h[Thrall]|h rolls 8 (1-100).")
	assert(#live.responses == 1, tostring(#live.responses))
	assert(live.responses[1].name == "Thrall")
	assert(live.responses[1].choice == "MS", live.responses[1].choice)
	assert(live.responses[1].roll == 8)
end)

test("a bid winner is announced with position", function()
	clearList()
	add("Garth", "Warrior", "Present")
	add("Kadd", "Druid", "Present")
	local said = {}
	SK.Events:On("SK_ANNOUNCE", function(text)
		table.insert(said, text)
	end)
	local session = SK.Saved:Session()
	session.live = {
		state = "open",
		name = "Plucked Feather",
		endsAt = time() - 1,
		responses = {
			{ name = "Garth", choice = "Bid", roll = 12, position = 1 },
			{ name = "Kadd", choice = "Bid", roll = 79, position = 5 },
		},
		seeding = false,
	}
	SK.Session:CloseTimer()
	assert(said[#said] == "Winner: Garth, Bid position 1.", tostring(said[#said]))
	session.live = {
		state = "open",
		name = "Plucked Feather",
		endsAt = time() - 1,
		responses = {
			{ name = "Garth", choice = "Bid", roll = 12, unseeded = true },
			{ name = "Kadd", choice = "MS", roll = 100, position = 1 },
		},
		seeding = true,
	}
	SK.Session:CloseTimer()
	assert(said[#said] == "Winner: Garth, Bid position unseeded.", tostring(said[#said]))
	session.live = nil
end)

test("a chat bid counts during the timer and a 101 does not", function()
	clearList()
	add("Ageous", "Warrior", "Present")
	add("Thrall", "Shaman", "Present")
	openLive()
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Thrall rolls 80 (1-100).")
	local live = SK.Session:Live()
	assert(live.responses[1].choice == "MS", live.responses[1].choice)
	SK.Events:Fire("CHAT_MSG_RAID", "bid", "Thrall-Realm")
	assert(#live.responses == 1, tostring(#live.responses))
	assert(live.responses[1].choice == "Bid", live.responses[1].choice)
	assert(live.responses[1].roll == 80, tostring(live.responses[1].roll))
	assert(live.responses[1].name == "Thrall")
	assert(live.responses[1].position == 2, tostring(live.responses[1].position))
	SK.Events:Fire("CHAT_MSG_RAID", "bid", "Ageous")
	assert(#live.responses == 2, tostring(#live.responses))
	assert(live.responses[2].choice == "Bid", live.responses[2].choice)
	assert(live.responses[2].roll == nil)
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Ageous rolls 33 (1-100).")
	assert(#live.responses == 2, tostring(#live.responses))
	assert(live.responses[2].choice == "Bid", live.responses[2].choice)
	assert(live.responses[2].roll == 33, tostring(live.responses[2].roll))
	SK.Events:Fire("CHAT_MSG_SYSTEM", "You rolls 12 (1-101).")
	assert(#live.responses == 2, tostring(#live.responses))
	live.endsAt = time() - 1
	SK.Events:Fire("CHAT_MSG_RAID", "bid", "Jaina")
	assert(#live.responses == 2, tostring(#live.responses))
end)

test("a whisper of sk returns a position and sk all returns the list", function()
	clearList()
	add("Kadd", "Druid", "Present")
	add("Garth", "Warrior", "Present")
	add("Ageous", "Mage", "Present")
	SK.List:Find("Kadd").position = 5
	SK.List:Find("Garth").position = 4
	SK.List:Find("Ageous").position = nil
	SK.Teams:Flush()
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = nil
	applyGroup()
	local sent = {}
	local previous = SendChatMessage
	SendChatMessage = function(text, kind, _, target)
		table.insert(sent, tostring(text) .. "|" .. tostring(kind) .. "|" .. tostring(target))
	end
	SK.Events:Fire("CHAT_MSG_WHISPER", "sk", "Kadd")
	assert(sent[1] == "5 Kadd|WHISPER|Kadd", tostring(sent[1]))
	sent = {}
	SK.Events:Fire("CHAT_MSG_WHISPER", "SK all", "Kadd")
	assert(sent[1] == "unseeded Ageous|WHISPER|Kadd", tostring(sent[1]))
	assert(sent[2] == "4 Garth|WHISPER|Kadd", tostring(sent[2]))
	assert(sent[3] == "5 Kadd|WHISPER|Kadd", tostring(sent[3]))
	group.leader = false
	applyGroup()
	sent = {}
	SK.Events:Fire("CHAT_MSG_WHISPER", "sk", "Jaina")
	assert(#sent == 0, tostring(sent[1]))
	group.lootMethod = "master"
	group.lootRaid = 2
	group.raidUnits = { raid2 = true }
	applyGroup()
	SK.Events:Fire("CHAT_MSG_WHISPER", "sk", "Arthas")
	assert(sent[1] == "Arthas is not on the list.|WHISPER|Arthas", tostring(sent[1]))
	SendChatMessage = previous
	solo()
end)

test("a group roll opens the gargul window for raiders who only have gargul", function()
	solo()
	local calls = {}
	local stopped = false
	Gargul = {
		RollOff = {
			announceStart = function(_, link, seconds)
				table.insert(calls, { link = link, seconds = seconds })
				return true
			end,
			announceStop = function()
				stopped = true
			end,
			inProgress = true,
		},
	}
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
	SK.Gargul.asking = false
	local link = "|cff0070dd|Hitem:12345::::::::1:::::::::|h[Plucked Feather]|h|r"
	SK.Saved:Session().live = {
		state = "open",
		link = link,
		raw = link,
		duration = 15,
		endsAt = time() + 15,
	}
	SK.Events:Fire("SK_SESSION", "start")
	assert(#calls == 1, tostring(#calls))
	assert(calls[1].seconds == 15, tostring(calls[1].seconds))
	assert(string.find(calls[1].link, "item:12345", 1, true), calls[1].link)
	SK.Events:Fire("GROUP_ROSTER_UPDATE")
	assert(stopped == false)
	assert(SK.Gargul.announced == true)
	SK.Events:Fire("SK_SESSION", "close")
	assert(stopped == true)
	Gargul = nil
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
	SK.Saved:Session().live = nil
end)

test("a raid roll tells gargul the group is a raid before it sends", function()
	solo()
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	applyGroup()
	local seen = nil
	local listeners = {}
	Gargul = {
		User = {
			isInRaid = false,
			isInGroup = true,
			isInParty = true,
		},
		Events = {
			register = function(_, _, event, callback)
				listeners[event] = callback
			end,
		},
		RollOff = {
			announceStart = function()
				seen = Gargul.User.isInRaid
				return true
			end,
			announceStop = function()
			end,
			inProgress = false,
		},
	}
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
	local link = "|cff0070dd|Hitem:12345::::::::1:::::::::|h[Plucked Feather]|h|r"
	SK.Saved:Session().live = {
		state = "open",
		link = link,
		raw = link,
		duration = 15,
		endsAt = time() + 15,
	}
	SK.Events:Fire("SK_SESSION", "start")
	assert(seen == true, tostring(seen))
	assert(Gargul.RollOff.inProgress == true)
	assert(type(listeners["GL.ROLLOFF_START_FAILED"]) == "function")
	SK.Gargul.announced = true
	listeners["GL.ROLLOFF_START_FAILED"]()
	assert(seen == true)
	SK.Events:Fire("SK_SESSION", "close")
	Gargul = nil
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
	SK.Saved:Session().live = nil
	solo()
end)

test("a failed gargul start is sent once more", function()
	solo()
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	applyGroup()
	local calls = 0
	local listeners = {}
	Gargul = {
		User = { isInRaid = false },
		Events = {
			register = function(_, _, event, callback)
				listeners[event] = callback
			end,
		},
		RollOff = {
			announceStart = function()
				calls = calls + 1
				return true
			end,
			announceStop = function()
			end,
			inProgress = true,
		},
	}
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
	local link = "|cff0070dd|Hitem:12345::::::::1:::::::::|h[Plucked Feather]|h|r"
	SK.Saved:Session().live = {
		state = "open",
		link = link,
		raw = link,
		duration = 15,
		endsAt = time() + 15,
	}
	SK.Events:Fire("SK_SESSION", "start")
	assert(calls == 1, tostring(calls))
	listeners["GL.ROLLOFF_START_FAILED"]()
	assert(calls == 2, tostring(calls))
	listeners["GL.ROLLOFF_START_FAILED"]()
	assert(calls == 2, tostring(calls))
	SK.Events:Fire("SK_SESSION", "close")
	Gargul = nil
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
	SK.Saved:Session().live = nil
	solo()
end)

test("blocking gargul's roll window stops that window until the raid ends", function()
	solo()
	local draws = 0
	Gargul = {
		RollOff = {},
		MasterLooterUI = {
			draw = function()
				draws = draws + 1
			end,
			close = function()
			end,
		},
	}
	SK.Gargul:Install()
	SK.Gargul:SetBlockRollOff(true)
	assert(SK.Saved:Session().blockGargul == true)
	Gargul.MasterLooterUI:draw("item:1")
	assert(draws == 0, tostring(draws))
	SK.Gargul:SetBlockRollOff(false)
	assert(SK.Saved:Session().blockGargul == nil)
	Gargul.MasterLooterUI:draw("item:1")
	assert(draws == 1, tostring(draws))
	SK.Gargul:SetBlockRollOff(0)
	Gargul.MasterLooterUI:draw("item:1")
	assert(draws == 2, tostring(draws))
	SK.Gargul:SetBlockRollOff(true)
	local err = SK.List:EndRaid()
	assert(not err, err or "")
	assert(SK.Saved:Session().blockGargul == nil)
	Gargul.MasterLooterUI:draw("item:1")
	assert(draws == 3, tostring(draws))
	Gargul = nil
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
end)

test("an addon bid rolls 1-100 and a 101 is not a bid", function()
	clearList()
	add("Ageous", "Warrior")
	add("Thrall", "Shaman")
	add("Jaina", "Mage")
	openLive()
	local high
	local previous = RandomRoll
	RandomRoll = function(_, rolledHigh)
		high = rolledHigh
	end
	SK.Chat:RollFor("Bid")
	RandomRoll = previous
	assert(high == 100, tostring(high))
	SK.Events:Fire("CHAT_MSG_SYSTEM", "You rolls 64 (1-100).")
	local live = SK.Session:Live()
	assert(live.responses[1].choice == "Bid", live.responses[1].choice)
	assert(live.responses[1].roll == 64)
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Thrall rolls 12 (1-101).")
	assert(#live.responses == 1, tostring(#live.responses))
	SK.Events:Fire("CHAT_MSG_RAID", "bid", "Thrall")
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Thrall rolls 12 (1-100).")
	assert(live.responses[2].name == "Thrall")
	assert(live.responses[2].choice == "Bid", live.responses[2].choice)
	assert(live.responses[2].roll == 12)
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Jaina rolls 40 (1-100).")
	assert(live.responses[3].choice == "MS", live.responses[3].choice)
	assert(live.responses[3].roll == 40)
end)

test("a pug in the raid wins the high 100 or the core side follows suicide kings", function()
	local contest = { active = true, plus = {} }
	local decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 90, pug = true },
		{ name = "Ann", choice = "Bid", roll = 40, position = 1 },
		{ name = "Bob", choice = "MS", roll = 80, position = 2 },
	}, false, nil, contest)
	assert(decision.winner.name == "Pug", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 40, pug = true },
		{ name = "Ann", choice = "Bid", roll = 10, position = 4 },
		{ name = "Bob", choice = "MS", roll = 80, position = 1 },
	}, false, nil, contest)
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 40, pug = true },
		{ name = "Bob", choice = "MS", roll = 80, position = 2 },
		{ name = "Cal", choice = "MS", roll = 70, position = 1 },
	}, false, nil, contest)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
	contest.plus.pug = 1
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 99, pug = true },
		{ name = "Bob", choice = "MS", roll = 10, position = 1 },
	}, false, nil, contest)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 20, pug = true },
		{ name = "Fill", choice = "MS", roll = 70, pug = true },
	}, false, nil, contest)
	assert(decision.winner.name == "Fill", decision.winner and decision.winner.name)
	contest.plus.pug = nil
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 80, pug = true },
		{ name = "Ann", choice = "MS", roll = 80, position = 1 },
	}, false, nil, contest)
	assert(decision.tie and decision.tie.side, "expected a side rolloff")
	assert(#decision.tie.names == 2, tostring(#decision.tie.names))
	decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", position = 1 },
		{ name = "Bob", choice = "MS", roll = 50, position = 2 },
	}, false, nil, contest)
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
end)

test("several pugs contest the high roll and a plus pug sits out", function()
	local contest = { active = true, plus = {} }
	local decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 40, pug = true },
		{ name = "Fill", choice = "MS", roll = 70, pug = true },
		{ name = "Ann", choice = "MS", roll = 55, position = 1 },
	}, false, nil, contest)
	assert(decision.winner.name == "Fill", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 80, pug = true },
		{ name = "Fill", choice = "MS", roll = 80, pug = true },
		{ name = "Ann", choice = "MS", roll = 10, position = 1 },
	}, false, nil, contest)
	assert(decision.tie and not decision.tie.side, "pug tie should be a normal roll-off")
	assert(#decision.tie.names == 2, tostring(#decision.tie.names))
	contest.plus.pug = 1
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 99, pug = true },
		{ name = "Fill", choice = "MS", roll = 30, pug = true },
		{ name = "Ann", choice = "Bid", roll = 10, position = 1 },
	}, false, nil, contest)
	assert(decision.winner.name == "Fill", decision.winner and decision.winner.name)
	contest.plus = { pug = 1, fill = 1 }
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 99, pug = true },
		{ name = "Ann", choice = "MS", roll = 10, position = 1 },
	}, false, nil, contest)
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
	contest.plus = { pug = 1, fill = 2 }
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 40, pug = true },
		{ name = "Fill", choice = "MS", roll = 70, pug = true },
	}, false, nil, contest)
	assert(decision.winner.name == "Fill", decision.winner and decision.winner.name)
	contest.plus = {}
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "OS", roll = 99, pug = true },
		{ name = "Ann", choice = "Bid", position = 4 },
		{ name = "Bob", choice = "MS", roll = 80, position = 1 },
	}, false, nil, contest)
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 5, pug = true },
		{ name = "Ann", choice = "Bid", position = 1 },
		{ name = "Bob", choice = "MS", roll = 4, position = 2 },
	}, false, nil, contest)
	assert(decision.winner.name == "Pug", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 80, pug = true },
		{ name = "Fill", choice = "MS", roll = 80, pug = true },
		{ name = "Ann", choice = "MS", roll = 80, position = 1 },
	}, false, nil, contest)
	assert(decision.tie and decision.tie.side, "expected a side rolloff")
	assert(#decision.tie.names == 3, tostring(#decision.tie.names))
end)

test("a duplicate roll stays out of a pug contest", function()
	local contest = { active = true, plus = {} }
	local decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "Duplicate", roll = 100, duplicate = true, pug = true },
		{ name = "Ann", choice = "MS", roll = 40, position = 1 },
	}, false, nil, contest)
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
	assert(not decision.tie)
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 30, pug = true },
		{ name = "Ann", choice = "Duplicate", roll = 100, duplicate = true, position = 1 },
		{ name = "Bob", choice = "MS", roll = 20, position = 2 },
	}, false, nil, contest)
	assert(decision.winner.name == "Pug", decision.winner and decision.winner.name)
	clearList()
	add("Ann", "Warrior")
	openLive()
	SK.Session:Respond("Ann", "Bid", 40, "roll")
	now = now + 4
	SK.Session:Respond("Ann", "MS", 90, "roll")
	local rows = SK.Session:Live().responses
	assert(#rows == 2, tostring(#rows))
	assert(rows[1].choice == "Bid" and rows[1].roll == 40, rows[1].choice)
	assert(rows[2].choice == "Duplicate" and rows[2].roll == 90, rows[2].choice)
	clearList()
	add("Ann", "Warrior")
	add("Bob", "Shaman")
	SK.List:Find("Ann").position = nil
	SK.List:Find("Bob").position = nil
	SK.Teams:Flush()
	openLive()
	SK.Session:Respond("Ann", "MS", 80, "roll")
	SK.Session:Respond("Bob", "MS", 80, "roll")
	rows = SK.Session:Live().responses
	assert(rows[1].choice == "MS" and rows[2].choice == "MS")
	decision = SK.Session:Decision()
	assert(decision.tie and not decision.tie.side, "same roll from two people")
	assert(#decision.tie.names == 2, tostring(#decision.tie.names))
end)

local function raidRoster(members)
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = nil
	applyGroup()
	local previous = SK.Roster.RaidMembers
	SK.Roster.RaidMembers = function()
		return members
	end
	return function()
		SK.Roster.RaidMembers = previous
		solo()
	end
end

test("a pug in the raid turns on the contest and only the awarded player gains a plus", function()
	clearList()
	add("Ann", "Warrior")
	add("Bob", "Shaman")
	local err = SK.List:AddPug("Fill", "Mage")
	assert(not err, err or "")
	SK.List:Find("Ann").position = 1
	SK.List:Find("Bob").position = 2
	SK.Teams:Flush()
	SK.Saved:Session().plus = nil
	SK.Session:AddPlus("Ann")
	assert(SK.Session:PlusCount("Ann") == 0, "plus tracked with no pug in the raid")
	local restore = raidRoster({
		{ name = "Ann" },
		{ name = "Bob" },
	})
	assert(SK.Session:PugInRaid() ~= true)
	assert(SK.Session:Contest() == nil)
	err = SK.List:SetDraft("Ann", { status = "Pug/fill" })
	assert(not err, err or "")
	assert(SK.List:Find("Ann").pug ~= true)
	assert(SK.Session:PugInRaid() == true)
	openLive()
	local live = SK.Session:Live()
	live.name = "Sword"
	SK.Session:Respond("Ann", "MS", 90, "roll")
	SK.Session:Respond("Fill", "MS", 40, "roll")
	assert(live.responses[1].pug ~= true, "core pug/fill stayed core")
	assert(live.responses[2].pug == true)
	local decision = SK.Session:Decision()
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
	assert(decision.winner.pug ~= true)
	SK.Session:CloseTimer()
	err = SK.Session:Award()
	assert(not err, err or "")
	assert(SK.Session:PlusCount("Ann") == 1)
	assert(SK.Session:PlusCount("Fill") == 0)
	assert(SK.Session:PlusCount("Bob") == 0)
	assert(SK.List:Find("Ann").position == 1)
	openLive()
	live = SK.Session:Live()
	live.name = "Sword"
	SK.Session:Respond("Fill", "MS", 99, "roll")
	SK.Session:Respond("Bob", "MS", 10, "roll")
	SK.Session:CloseTimer()
	err = SK.Session:Award()
	assert(not err, err or "")
	assert(SK.Session:PlusCount("Fill") == 1)
	assert(SK.Session:PlusCount("Ann") == 1)
	assert(SK.Session:PlusCount("Bob") == 0)
	local fill = SK.List:Find("Fill")
	assert(fill and fill.pug == true)
	assert(fill.position == nil)
	openLive()
	live = SK.Session:Live()
	live.name = "Sword"
	SK.Session:Respond("Bob", "MS", 50, "roll")
	SK.Session:CloseTimer()
	SK.Settings:Get().disenchanter = "Bob"
	err = SK.Session:Disenchant()
	assert(not err, err or "")
	assert(SK.Session:PlusCount("Bob") == 0)
	assert(SK.Session:PlusCount("Ann") == 1)
	SK.Settings:Get().disenchanter = ""
	err = SK.List:EndRaid()
	assert(not err, err or "")
	assert(SK.Saved:Session().plus == nil)
	restore()
end)

test("bid chat accepts a bid word or a position line and ignores nearby words", function()
	clearList()
	add("Ann", "Warrior")
	add("Thrall", "Shaman")
	add("Ageous", "Warrior")
	local err = SK.List:AddPug("Fill", "Mage")
	assert(not err, err or "")
	openLive()
	local accept = { "bid", "Bid", "BID", "bid.", "bid please", "  bid  ", "Bids position 4", "bids position unseeded" }
	for i = 1, #accept do
		local line = accept[i]
		local live = SK.Session:Live()
		live.responses = {}
		SK.Events:Fire("CHAT_MSG_RAID", line, "Ann")
		assert(#live.responses == 1, line .. " count " .. tostring(#live.responses))
		assert(live.responses[1].choice == "Bid", line .. " " .. tostring(live.responses[1].choice))
		assert(live.responses[1].name == "Ann", line .. " speaker " .. tostring(live.responses[1].name))
	end
	local reject = { "bidder", "I bid", "bidding", "bid!", "/roll 100" }
	for i = 1, #reject do
		local line = reject[i]
		local live = SK.Session:Live()
		live.responses = {}
		SK.Events:Fire("CHAT_MSG_RAID", line, "Ann")
		assert(#live.responses == 0, line .. " recorded " .. tostring(#live.responses))
	end
	local live = SK.Session:Live()
	live.responses = {}
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Ann rolls 50 (1-101).")
	assert(#live.responses == 0, "101 recorded")
	local said = {}
	local previous = SendChatMessage
	SendChatMessage = function(text)
		table.insert(said, text)
	end
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = nil
	applyGroup()
	SK.Chat:AnnounceBid("Thrall", 4)
	SendChatMessage = previous
	assert(said[1] == "Thrall Bids position 4", tostring(said[1]))
	live.responses = {}
	SK.Events:Fire("CHAT_MSG_RAID", said[1], "Ageous")
	assert(live.responses[1].name == "Ageous", tostring(live.responses[1].name))
	assert(live.responses[1].choice == "Bid")
	assert(live.responses[1].name ~= "Thrall")
	live.responses = {}
	SK.Events:Fire("CHAT_MSG_RAID", "bid", "Fill")
	assert(#live.responses == 0, "pug bid recorded")
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Fill rolls 15 (1-100).")
	assert(live.responses[1].choice == "MS" and live.responses[1].pug == true, tostring(live.responses[1].choice))
	solo()
end)

test("a secret system line does not throw or record a roll", function()
	clearList()
	add("Ageous", "Warrior")
	openLive()
	issecretvalue = function(value)
		return value == "secret"
	end
	SK.Events:Fire("CHAT_MSG_SYSTEM", "secret")
	assert(#SK.Session:Live().responses == 0)
	issecretvalue = nil
end)

test("the same roll within 3 seconds is ignored and a later roll is a duplicate", function()
	clearList()
	add("Ageous", "Warrior")
	openLive()
	SK.Session:Respond("Ageous", "MS", 40, "roll")
	SK.Session:Respond("Ageous", "MS", 40, "roll")
	assert(#SK.Session:Live().responses == 1, tostring(#SK.Session:Live().responses))
	now = now + 4
	SK.Session:Respond("Ageous", "MS", 41, "roll")
	local rows = SK.Session:Live().responses
	assert(#rows == 2, tostring(#rows))
	assert(rows[2].choice == "Duplicate", rows[2].choice)
	assert(rows[2].roll == 41)
end)

test("late join waits for a locked raid inside a raid instance", function()
	clearList()
	add("Late", "Warrior")
	add("Fill", "Mage")
	local fill = SK.List:Find("Fill")
	fill.pug = true
	SK.Teams:Flush()
	local session = SK.Saved:Session()
	session.locked = true
	session.lockedTeam = SK.Teams:TeamId()
	session.raidAtLock = {}
	session.pendingJoins = {}
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "group"
	group.instance = "party"
	group.members = 1
	applyGroup()
	GetNumGroupMembers = function()
		return 1
	end
	GetRaidRosterInfo = function()
		return "Late", nil, nil, nil, "Warrior", "WARRIOR"
	end
	SK.Session:CheckJoins()
	assert(#session.pendingJoins == 0, "party instance queued a join")
	group.instance = "raid"
	applyGroup()
	session.raidAtLock = { late = true }
	SK.Session:CheckJoins()
	assert(#session.pendingJoins == 0, "someone at lock was queued")
	session.raidAtLock = {}
	GetRaidRosterInfo = function()
		return "Fill", nil, nil, nil, "Mage", "MAGE"
	end
	SK.Session:CheckJoins()
	assert(#session.pendingJoins == 0, "a pug was queued")
	GetRaidRosterInfo = function()
		return "Late", nil, nil, nil, "Warrior", "WARRIOR"
	end
	SK.Session:CheckJoins()
	assert(#session.pendingJoins == 1, tostring(#session.pendingJoins))
	assert(session.pendingJoins[1].name == "Late")
	SK.Session:Unlock()
	solo()
end)

test("anyone can view another team and lock stays on the locked team", function()
	clearList()
	local home = SK.Teams:TeamId()
	local err = SK.Teams:AddTeam("Alt Team")
	assert(not err, err or "")
	local alt = SK.Teams:TeamId()
	assert(alt ~= home)
	local session = SK.Saved:Session()
	session.locked = true
	session.lockedTeam = home
	assert(SK.Session:TeamIsLocked(home) == true)
	assert(SK.Session:TeamIsLocked(alt) == false)
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	group.lootMethod = "group"
	applyGroup()
	assert(SK.Session:IsOfficer() == false)
	err = SK.Teams:SelectTeam(home)
	assert(not err, err or "")
	assert(SK.Teams:TeamId() == home)
	err = SK.Teams:SelectTeam(alt)
	assert(not err, err or "")
	assert(SK.Teams:TeamId() == alt)
	local catalog = SK.Teams:Catalog()
	local foundHome = false
	for i = 1, #catalog do
		if catalog[i].id == home then
			foundHome = true
		end
	end
	assert(foundHome)
	local listId
	for i = 1, #catalog do
		if catalog[i].id == home then
			SK.Teams:SelectTeam(home)
			listId = SK.Teams:ListId()
			SK.Teams:SelectTeam(alt)
		end
	end
	local parts = {
		"#T," .. home .. ",Home,1",
		"#L," .. listId .. ",Main,1",
		"#P," .. SK.Sync.EncodeRow({
			name = "Snap",
			class = "Mage",
			position = 1,
			status = "Present",
			pug = false,
			rolls = "Bid, MS, OS",
			hold = false,
		}),
	}
	SK.Teams:ApplyPieces(parts, true)
	assert(SK.Teams:TeamId() == alt, SK.Teams:TeamName())
	foundHome = false
	catalog = SK.Teams:Catalog()
	for i = 1, #catalog do
		if catalog[i].id == home then
			foundHome = true
		end
	end
	assert(foundHome, "locked team was removed")
	assert(SK.Session:TeamIsLocked(home) == true)
	solo()
	SK.Session:Unlock()
end)

local WALK_SEED = 20261019
local walkState = WALK_SEED
local trace = {}

local function reseed(seed)
	walkState = seed
end

local function draw(n)
	walkState = (walkState * 214013 + 2531011) % 2147483648
	return (walkState % n) + 1
end

local FIRST_NAMES = { "Ann", "Bob", "Cal", "John", "Johnny", "Eljer", "Thrall", "Jaina", "Valeera", "Anduin" }
local LAST_NAMES = { "", "", "Smith", "Jones", "Proudmoore" }
local STATUSES = SK.Rules.Reconcile.STATUSES
local ROLL_CHOICES = SK.Rules.Reconcile.ROLLS

local function randomName()
	local name = FIRST_NAMES[draw(#FIRST_NAMES)]
	local last = LAST_NAMES[draw(#LAST_NAMES)]
	if last ~= "" then
		name = name .. " " .. last
	end
	return name
end

local function resetWorld()
	solo()
	C_PartyInfo = nil
	SK.Session:Unlock()
	SK.History:Clear()
	SKDB.list = {}
	SKDB.bank = { team = nil, list = nil, teamOrder = {}, teams = {} }
	SK.Teams:Ensure()
	SK.Teams:Materialize()
	SK.List:RebuildIndex()
	SK.Session:RefreshSeeding()
end

local function bankText()
	local db = SKDB.bank
	local lines = {}
	table.insert(lines, "view=" .. tostring(db.team) .. "/" .. tostring(db.list))
	for i = 1, #db.teamOrder do
		local team = db.teams[db.teamOrder[i]]
		table.insert(lines, "T " .. team.id .. " " .. team.name)
		local peopleKeys = {}
		for key in pairs(team.people) do
			table.insert(peopleKeys, key)
		end
		table.sort(peopleKeys)
		for n = 1, #peopleKeys do
			local person = team.people[peopleKeys[n]]
			table.insert(lines, table.concat({
				"P",
				peopleKeys[n],
				person.name or "",
				person.class or "",
				person.status or "",
				person.rolls or "",
				person.hold and "1" or "0",
				person.pug and "1" or "0",
			}, " "))
		end
		for n = 1, #team.listOrder do
			local list = team.lists[team.listOrder[n]]
			table.insert(lines, "L " .. list.id .. " " .. list.name .. " " .. (list.fixed and "1" or "0"))
			local members = {}
			for key, on in pairs(list.members) do
				if on then
					table.insert(members, key .. ":" .. tostring(list.pos[key] or ""))
				end
			end
			table.sort(members)
			table.insert(lines, "M " .. table.concat(members, ","))
		end
	end
	return table.concat(lines, "\n")
end

local function checkWorld()
	local db = SKDB.bank
	SK.Teams:Flush()
	local seenTeam = {}
	for i = 1, #db.teamOrder do
		local id = db.teamOrder[i]
		assert(not seenTeam[id], "duplicate team id " .. tostring(id))
		seenTeam[id] = true
		local team = db.teams[id]
		assert(team, "missing team")
		local seenName = {}
		for key, person in pairs(team.people) do
			assert(type(person.name) == "string" and person.name ~= "", "blank name")
			assert(key == string.lower(person.name), "person key " .. tostring(key))
			assert(not seenName[key], "duplicate name " .. person.name)
			seenName[key] = true
			local class = person.class or ""
			if class ~= "" then
				assert(SK.ClassName(class) == class, "class " .. class)
			end
			if person.rolls and person.rolls ~= "" then
				local known = false
				for r = 1, #ROLL_CHOICES do
					if ROLL_CHOICES[r] == person.rolls then
						known = true
					end
				end
				assert(known, "rolls " .. tostring(person.rolls))
			end
		end
		for n = 1, #team.listOrder do
			local list = team.lists[team.listOrder[n]]
			assert(list, "missing list")
			local positions = {}
			local unseeded = 0
			local placed = 0
			for key, on in pairs(list.members) do
				if on then
					local person = team.people[key]
					assert(person, "member without a person")
					assert(not person.pug, "pug stored as a member")
					local pos = list.pos[key]
					if pos then
						assert(pos >= 1 and pos == math.floor(pos), "bad position")
						assert(not positions[pos], "duplicate position " .. pos)
						positions[pos] = true
						placed = placed + 1
					else
						unseeded = unseeded + 1
					end
				end
			end
			if placed > 0 then
				local startAt = unseeded + 1
				for pos = startAt, startAt + placed - 1 do
					assert(positions[pos], "gap at position " .. pos)
				end
			end
		end
	end
	if SK.Session:IsLocked() then
		local lockedId = SK.Session:LockedTeam()
		if lockedId then
			assert(db.teams[lockedId], "locked team is missing")
		end
	end
	SK.Teams:Materialize()
	SK.List:RebuildIndex()
	SK.Session:RefreshSeeding()
end

local function piecesRound()
	local before = bankText()
	local locked = SK.Session:IsLocked()
	local lockedTeam = SK.Session:LockedTeam()
	local pieces = SK.Teams:Pieces()
	SK.Teams:ApplyPieces(pieces, locked)
	SK.Teams:Materialize()
	SK.List:RebuildIndex()
	local after = bankText()
	if before ~= after then
		error("pieces round trip\n" .. before .. "\n--\n" .. after)
	end
	assert(SK.Session:IsLocked() == locked, "lock changed")
	assert(SK.Session:LockedTeam() == lockedTeam, "locked team changed")
end

local function exportRound()
	local core = SK.List:Core()
	local text = SK.List:ExportDiscord()
	assert(string.find(text, "\t", 1, true), "list export has no tab")
	local rows, errors = SK.Rules.Placement.ParseCSV(text)
	if #core == 0 then
		assert(#errors > 0, "empty export parsed as a list")
		return
	end
	assert(#errors == 0, table.concat(errors, " "))
	local normalized, err = SK.Rules.Placement.Normalize(rows)
	assert(normalized, err or "normalize failed")
	assert(#normalized == #core, "export count")
	local expect = {}
	for i = 1, #core do
		expect[string.lower(core[i].name)] = core[i]
	end
	for i = 1, #normalized do
		local row = normalized[i]
		local was = expect[string.lower(row.name)]
		assert(was, "missing " .. row.name)
		assert((was.class or "") == (row.class or ""), row.name)
		assert(was.position == row.position, row.name .. " position")
	end
end

local function exactRaidTwice()
	local members = {}
	local team = SK.Teams:Team()
	for _, person in pairs(team.people) do
		table.insert(members, { name = person.name, class = person.class or "" })
	end
	table.sort(members, function(a, b)
		return a.name < b.name
	end)
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = nil
	group.lootParty = nil
	group.lootRaid = nil
	applyGroup()
	local previous = SK.Roster.RaidMembers
	SK.Roster.RaidMembers = function()
		return members
	end
	local before = bankText()
	local _, changed = SK.Teams:MatchRaid()
	assert(changed == false, "exact raid rewrote the team")
	assert(bankText() == before, "exact raid changed saved data")
	_, changed = SK.Teams:MatchRaid()
	assert(changed == false, "second exact raid rewrote the team")
	assert(bankText() == before, "second exact raid changed saved data")
	SK.Roster.RaidMembers = previous
	solo()
end

local function actAdd()
	if SK.Session:TeamIsLocked() then
		return "add skipped"
	end
	local name = randomName()
	local err = SK.List:AddCore(name, SK.CLASSES[draw(#SK.CLASSES)], STATUSES[draw(#STATUSES)])
	if err then
		return "add " .. err
	end
	return "add " .. name
end

local function actPug()
	if SK.Session:TeamIsLocked() then
		return "pug skipped"
	end
	local name = "Fill" .. draw(100000)
	local err = SK.List:AddPug(name, SK.CLASSES[draw(#SK.CLASSES)])
	if err then
		return "pug " .. err
	end
	return "pug " .. name
end

local function actStatus()
	if SK.Session:TeamIsLocked() then
		return "status skipped"
	end
	local core = SK.List:Core()
	if #core == 0 then
		return "status skipped"
	end
	local row = core[draw(#core)]
	local status = STATUSES[draw(#STATUSES)]
	local err = SK.List:SetDraft(row.name, { status = status })
	assert(not err, err or "")
	row = SK.List:Find(row.name)
	local rolls, hold = SK.Rules.Reconcile.Defaults(status)
	assert(row.status == status, tostring(row.status))
	assert(row.rolls == rolls, tostring(row.rolls))
	assert((row.hold and true or false) == (hold and true or false))
	if draw(2) == 1 then
		local rolls2 = ROLL_CHOICES[draw(#ROLL_CHOICES)]
		err = SK.List:SetDraft(row.name, { rolls = rolls2 })
		assert(not err, err or "")
		row = SK.List:Find(row.name)
		assert(row.rolls == rolls2, tostring(row.rolls))
		assert(row.status == status, tostring(row.status))
	end
	return "status " .. status
end

local function actRemove()
	if SK.Session:TeamIsLocked() then
		return "remove skipped"
	end
	local list = SK.Saved:List()
	if #list == 0 then
		return "remove skipped"
	end
	local row = list[draw(#list)]
	local err = SK.List:Remove(row.name)
	assert(not err, err or "")
	return "remove " .. row.name
end

local function actLock()
	if SK.Session:IsLocked() then
		local err = SK.Session:UnlockRaid()
		assert(not err, err or "")
		return "unlock"
	end
	local err = SK.Session:LockRaid()
	assert(not err, err or "")
	return "lock"
end

local function actTeam()
	local err = SK.Teams:AddTeam("Crew " .. draw(100000))
	assert(not err, err or "")
	local catalog = SK.Teams:Catalog()
	err = SK.Teams:SelectTeam(catalog[draw(#catalog)].id)
	assert(not err, err or "")
	return "team"
end

local function actList()
	if SK.Session:TeamIsLocked() then
		return "list skipped"
	end
	local err = SK.Teams:AddList("Side " .. draw(100000))
	if err then
		return "list " .. err
	end
	return "list"
end

local function actMatch()
	local before = {}
	local team = SK.Teams:Team()
	for key in pairs(team.people) do
		before[key] = true
	end
	local members = {}
	local seen = {}
	local function push(member)
		local key = string.lower(member.name)
		if member.name ~= "" and not seen[key] then
			seen[key] = true
			table.insert(members, member)
		end
	end
	for _, person in pairs(team.people) do
		if draw(3) ~= 1 then
			local class = person.class or ""
			if draw(5) == 1 then
				class = ""
			end
			if draw(4) == 1 and not string.find(person.name, " ", 1, true) then
				push({ name = person.name .. " Smith", class = SK.CLASSES[draw(#SK.CLASSES)] })
				if draw(2) == 1 then
					push({ name = person.name .. " Jones", class = SK.CLASSES[draw(#SK.CLASSES)] })
				end
			else
				push({ name = person.name, class = class })
			end
		end
	end
	if draw(2) == 1 then
		local class = ""
		if draw(2) == 1 then
			class = SK.CLASSES[draw(#SK.CLASSES)]
		end
		push({ name = "Stranger" .. draw(100000), class = class })
	end
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = nil
	group.lootParty = nil
	group.lootRaid = nil
	applyGroup()
	local previous = SK.Roster.RaidMembers
	SK.Roster.RaidMembers = function()
		return members
	end
	SK.Teams:MatchRaid()
	for i = 1, #members do
		if members[i].class == "" then
			local key = string.lower(members[i].name)
			local person = SK.Teams:Team().people[key]
			if person and not before[key] then
				assert(person.class == "" or person.class == nil, "blank class became " .. tostring(person.class))
			end
		end
	end
	SK.Roster.RaidMembers = previous
	SK.Teams:Materialize()
	SK.List:RebuildIndex()
	solo()
	return "match " .. #members
end

local actions = { actAdd, actPug, actStatus, actRemove, actLock, actTeam, actList, actMatch }

test("random walks keep the saved-data invariants", function()
	reseed(WALK_SEED)
	for walk = 1, 200 do
		resetWorld()
		trace = { "walk " .. walk .. " seed " .. WALK_SEED }
		local historyCount = #SK.History:Events()
		for _ = 1, 8 do
			local ok, err = pcall(function()
				local label = actions[draw(#actions)]()
				table.insert(trace, label)
				checkWorld()
				local nowCount = #SK.History:Events()
				assert(nowCount >= historyCount, "history shrank")
				historyCount = nowCount
			end)
			if not ok then
				error(tostring(err) .. "\n  " .. table.concat(trace, " > "))
			end
		end
		local ok, err = pcall(function()
			piecesRound()
			exportRound()
			exactRaidTwice()
		end)
		if not ok then
			error(tostring(err) .. "\n  " .. table.concat(trace, " > "))
		end
	end
end)

test("list text round-trips through random separators", function()
	reseed(WALK_SEED + 1)
	local separators = { "\t", ";", "|" }
	for _ = 1, 40 do
		local sep = separators[draw(#separators)]
		local openCount = draw(3) - 1
		local placedCount = draw(4)
		local lines = { "```" }
		local expect = {}
		local used = {}
		local function takeName()
			local name = randomName()
			local guard = 0
			while used[string.lower(name)] and guard < 20 do
				name = randomName()
				guard = guard + 1
			end
			if used[string.lower(name)] then
				name = name .. " " .. draw(1000)
			end
			used[string.lower(name)] = true
			return name
		end
		for _ = 1, openCount do
			local name = takeName()
			local class = SK.CLASSES[draw(#SK.CLASSES)]
			table.insert(lines, "" .. sep .. name .. sep .. class)
			expect[string.lower(name)] = { class = class, position = nil }
		end
		for i = 1, placedCount do
			local name = takeName()
			local class = SK.CLASSES[draw(#SK.CLASSES)]
			local position = openCount + i
			table.insert(lines, position .. sep .. name .. sep .. class)
			expect[string.lower(name)] = { class = class, position = position }
		end
		table.insert(lines, "```")
		local rows, errors = SK.Rules.Placement.ParseCSV(table.concat(lines, "\n"))
		assert(#errors == 0, table.concat(errors, " ") .. " / " .. sep)
		local normalized, err = SK.Rules.Placement.Normalize(rows)
		assert(normalized, tostring(err))
		assert(#normalized == openCount + placedCount)
		for i = 1, #normalized do
			local row = normalized[i]
			local was = expect[string.lower(row.name)]
			assert(was, row.name)
			assert(was.class == row.class, row.name)
			assert(was.position == row.position, row.name)
		end
	end
end)

test("junk parser input does not throw", function()
	reseed(WALK_SEED + 2)
	local junk = {
		"",
		"```",
		"Position\tName\tClass",
		"1\tJohn\tWarrior\n2\tJohnny\tMage",
		"1\tJohn\tWarrior\n3\tBob\tMage",
		"1\tAnn\tWarrior\n1\tAnn\tMage",
		"1|Ann|NotAClass",
		";;;",
		"|Hplayer:Thrall|h[Thrall]|h",
		"1\t\tWarrior",
		"Name,Class\nEljer,Shaman",
	}
	for i = 1, 30 do
		table.insert(junk, randomName() .. "\t" .. draw(5) .. "\t" .. FIRST_NAMES[draw(#FIRST_NAMES)])
		table.insert(junk, string.rep(";", draw(6)) .. "\n" .. draw(4))
	end
	for i = 1, #junk do
		local ok, err = pcall(function()
			local rows, errors = SK.Rules.Placement.ParseCSV(junk[i])
			if #errors == 0 then
				SK.Rules.Placement.Normalize(rows)
			end
			SK.History:Parse(junk[i])
		end)
		if not ok then
			error(tostring(err) .. "\n  junk: " .. junk[i])
		end
	end
	local rows, errors = SK.Rules.Placement.ParseCSV("1\tJohn\tWarrior\n2\tJohnny\tMage\n")
	assert(#errors == 0, table.concat(errors, " "))
	local normalized = SK.Rules.Placement.Normalize(rows)
	assert(normalized and #normalized == 2)
	rows, errors = SK.Rules.Placement.ParseCSV("1\tAnn\tWarrior\n3\tBob\tMage\n")
	assert(#errors == 0)
	local _, gapErr = SK.Rules.Placement.Normalize(rows)
	assert(gapErr and string.find(gapErr, "Gap", 1, true), tostring(gapErr))
	rows, errors = SK.Rules.Placement.ParseCSV("1\tAnn\tWarrior\n2\tAnn\tMage\n")
	assert(#errors == 0)
	local _, dupErr = SK.Rules.Placement.Normalize(rows)
	assert(dupErr and string.find(dupErr, "Duplicate", 1, true), tostring(dupErr))
end)

test("junk roll lines and random decisions stay inside the rules", function()
	reseed(WALK_SEED + 3)
	resetWorld()
	assert(not SK.List:AddCore("Ageous", "Warrior", "Present"))
	assert(not SK.List:AddCore("Thrall", "Shaman", "Present"))
	assert(not SK.List:AddCore("Jaina", "Mage", "Present"))
	openLive()
	local savedFire = SK.Events.Fire
	SK.Events.Fire = function(self, event, ...)
		local list = self.handlers[event]
		if not list then
			return
		end
		for i = 1, #list do
			list[i](...)
		end
	end
	local lines = {
		"",
		"You rolls 47 (1-100).",
		"You roll 8 (1-99).",
		"Thrall rolls 12 (1-99).",
		"|Hplayer:Thrall-Realm|h[Thrall]|h rolls 8 (1-100).",
		"|cffff0000Jaina|r rolls 3 (1-100).",
		"nobody rolled",
		"Thrall rolls 0 (1-100).",
		"Thrall rolls 100 (1-100).",
	}
	issecretvalue = function(value)
		return value == "secret"
	end
	table.insert(lines, "secret")
	for i = 1, 20 do
		local name = FIRST_NAMES[draw(#FIRST_NAMES)]
		table.insert(lines, name .. " rolls " .. draw(100) .. " (1-" .. (draw(2) == 1 and "100" or "99") .. ").")
	end
	local talk = {
		"bid",
		"Bid",
		"BID",
		"bid.",
		"bid please",
		"bidder",
		"I bid",
		"bidding",
		"bid!",
		"/roll 100",
		"Bids position",
		"Bids position 4",
		"bids position unseeded",
		"",
	}
	for i = 1, #talk do
		SK.Events:Fire("CHAT_MSG_RAID", talk[i], "Thrall")
	end
	for i = 1, 12 do
		SK.Events:Fire("CHAT_MSG_RAID", FIRST_NAMES[draw(#FIRST_NAMES)] .. " " .. draw(40), "Jaina")
	end
	for i = 1, #lines do
		SK.Events:Fire("CHAT_MSG_SYSTEM", lines[i])
	end
	issecretvalue = nil
	SK.Events.Fire = savedFire
	local live = SK.Session:Live()
	for i = 1, #live.responses do
		local row = live.responses[i]
		assert(type(row.name) == "string" and row.name ~= "")
		assert(row.choice == "MS" or row.choice == "OS" or row.choice == "Duplicate" or row.choice == "Bid", tostring(row.choice))
	end
	local function sameNames(left, right)
		if not left or not right or #left ~= #right then
			return false
		end
		local seen = {}
		for i = 1, #left do
			seen[string.lower(left[i].name)] = true
		end
		for i = 1, #right do
			if not seen[string.lower(right[i].name)] then
				return false
			end
		end
		return true
	end
	local function label(decision)
		if decision.winner then
			return decision.winner.name .. " " .. tostring(decision.winner.choice)
		end
		if decision.tie then
			local names = {}
			for i = 1, #decision.tie.names do
				names[i] = decision.tie.names[i].name
			end
			return "tie " .. table.concat(names, ",") .. (decision.tie.side and " side" or "")
		end
		return "none"
	end
	local function sameSide(decision, expect)
		local gotWinner = decision.winner
		local wantWinner = expect.winner
		if (gotWinner ~= nil) ~= (wantWinner ~= nil) then
			return false
		end
		if gotWinner and string.lower(gotWinner.name) ~= string.lower(wantWinner.name) then
			return false
		end
		local gotTie = decision.tie
		local wantTie = expect.tie
		if (gotTie ~= nil) ~= (wantTie ~= nil) then
			return false
		end
		if gotTie then
			local gotSide = gotTie.side and true or false
			local wantSide = wantTie.side and true or false
			if gotSide ~= wantSide or not sameNames(gotTie.names, wantTie.names) then
				return false
			end
		end
		return true
	end
	local function coreRows(responses)
		local core = {}
		for i = 1, #responses do
			local row = responses[i]
			if not row.pug and row.choice ~= "Duplicate" and not row.duplicate then
				table.insert(core, row)
			end
		end
		return core
	end
	local function contestExpect(responses, seeding, contest)
		local pugMs = {}
		local coreMs = {}
		local coreBids = {}
		for i = 1, #responses do
			local row = responses[i]
			if row.choice ~= "Duplicate" and not row.duplicate then
				if row.choice == "Bid" and (row.position or row.unseeded) and not row.pug then
					table.insert(coreBids, row)
				elseif row.choice == "MS" and row.pug then
					table.insert(pugMs, row)
				elseif row.choice == "MS" then
					table.insert(coreMs, row)
				end
			end
		end
		if not (contest and contest.active and #pugMs > 0) then
			return SK.Rules.Priority.Decide(responses, seeding, nil)
		end
		local plus = contest.plus
		local function plusCount(person)
			if type(plus) ~= "table" then
				return 0
			end
			return plus[string.lower(person.name or "")] or 0
		end
		local plus0 = false
		for i = 1, #pugMs do
			if plusCount(pugMs[i]) < 1 then
				plus0 = true
			end
		end
		local blocked = plus0 or #coreBids > 0 or #coreMs > 0
		local eligible = {}
		for i = 1, #coreMs do
			if coreMs[i].roll then
				table.insert(eligible, coreMs[i])
			end
		end
		for i = 1, #coreBids do
			if coreBids[i].roll then
				table.insert(eligible, coreBids[i])
			end
		end
		for i = 1, #pugMs do
			if pugMs[i].roll and (plusCount(pugMs[i]) < 1 or not blocked) then
				table.insert(eligible, pugMs[i])
			end
		end
		if #eligible == 0 then
			return SK.Rules.Priority.Decide(coreRows(responses), seeding, nil)
		end
		local top = eligible[1].roll or 0
		for i = 2, #eligible do
			local roll = eligible[i].roll or 0
			if roll > top then
				top = roll
			end
		end
		local tied = {}
		local pugTied = false
		local coreTied = false
		for i = 1, #eligible do
			if (eligible[i].roll or 0) == top then
				table.insert(tied, eligible[i])
				if eligible[i].pug then
					pugTied = true
				else
					coreTied = true
				end
			end
		end
		if pugTied and coreTied then
			return { winner = nil, tie = { tier = "MS", names = tied, side = true } }
		end
		if pugTied then
			return SK.Rules.Priority.Decide(tied, false, nil)
		end
		return SK.Rules.Priority.Decide(coreRows(responses), seeding, nil)
	end
	for _ = 1, 100 do
		local responses = {}
		local plus = {}
		local count = draw(6)
		local pugMain = false
		for i = 1, count do
			local choice = ({ "MS", "OS", "Bid", "Pass", "Duplicate" })[draw(5)]
			local roll = draw(100)
			if draw(5) == 1 then
				roll = nil
			end
			local row = {
				name = FIRST_NAMES[draw(#FIRST_NAMES)] .. i,
				choice = choice,
				roll = roll,
				position = draw(3) == 1 and nil or i,
				unseeded = draw(3) == 1,
				duplicate = choice == "Duplicate",
				pug = draw(4) == 1,
			}
			if row.pug and row.choice == "MS" and not row.duplicate then
				pugMain = true
			end
			if row.pug and draw(3) == 1 then
				plus[string.lower(row.name)] = draw(2)
			end
			table.insert(responses, row)
		end
		local seeding = draw(2) == 1
		local contest = draw(2) == 1 and { active = true, plus = plus } or nil
		local decision = SK.Rules.Priority.Decide(responses, seeding, nil, contest)
		if decision.winner then
			assert(decision.winner.choice ~= "Duplicate" and not decision.winner.duplicate)
		end
		local expect = contestExpect(responses, seeding, contest)
		assert(sameSide(decision, expect), label(decision) .. " vs " .. label(expect))
		if not (contest and contest.active and pugMain) then
			local unseededBids = 0
			local unseededMs = 0
			local unseededOs = 0
			local bids = 0
			for i = 1, #responses do
				local row = responses[i]
				if row.choice ~= "Duplicate" and not row.duplicate then
					if row.choice == "Bid" and row.unseeded then
						unseededBids = unseededBids + 1
					elseif row.choice == "MS" and row.unseeded then
						unseededMs = unseededMs + 1
					elseif row.choice == "OS" and row.unseeded then
						unseededOs = unseededOs + 1
					elseif row.choice == "Bid" and row.position then
						bids = bids + 1
					end
				end
			end
			if decision.winner and seeding and unseededBids > 0 then
				assert(decision.winner.choice == "Bid" and decision.winner.unseeded)
			elseif decision.winner and seeding and unseededMs > 0 then
				assert(decision.winner.choice == "MS" and decision.winner.unseeded)
			elseif decision.winner and seeding and unseededOs > 0 then
				assert(decision.winner.choice == "OS" and decision.winner.unseeded)
			elseif decision.winner and bids > 0 then
				assert(decision.winner.choice == "Bid")
			end
		end
	end
end)

test("random bid drops leave holders in place", function()
	reseed(WALK_SEED + 4)
	for _ = 1, 60 do
		local count = draw(6) + 1
		local placed = {}
		for i = 1, count do
			placed[i] = {
				name = "P" .. i,
				position = i,
				hold = i > 1 and draw(4) == 1,
			}
		end
		local winner = "P" .. draw(count)
		local bidders = { winner }
		for i = 1, count do
			if placed[i].name ~= winner and draw(2) == 1 then
				table.insert(bidders, placed[i].name)
			end
		end
		local mode = draw(2) == 1 and "last" or "below"
		local before = {}
		for i = 1, #placed do
			before[placed[i].name] = { position = placed[i].position, hold = placed[i].hold }
		end
		local moved = SK.Rules.Placement.BidDrop(placed, winner, bidders, mode)
		local seen = {}
		local maxPos = 0
		local winnerPos = nil
		for i = 1, #moved do
			local row = moved[i]
			assert(not seen[row.name], "duplicate " .. row.name)
			seen[row.name] = true
			assert(before[row.name], row.name)
			assert(row.position and row.position >= 1, row.name)
			if row.position > maxPos then
				maxPos = row.position
			end
			if before[row.name].hold and row.name ~= winner then
				assert(row.position == before[row.name].position, row.name .. " holder moved")
			end
			if row.name == winner then
				winnerPos = row.position
			end
		end
		assert(#moved == count)
		if mode ~= "below" or #bidders == 1 then
			assert(winnerPos == maxPos, "winner " .. tostring(winnerPos) .. " max " .. tostring(maxPos))
		end
	end
end)

test("history round-trips random events and ignores a repeated id", function()
	reseed(WALK_SEED + 5)
	for round = 1, 25 do
		SK.History:Clear()
		local count = draw(4) + 1
		local made = {}
		for i = 1, count do
			made[i] = {
				id = "h" .. round .. "-" .. i,
				time = 5000 + i,
				type = "loot",
				action = "award",
				name = randomName(),
				detail = "Bid MS OS",
				officer = "Ageous",
				delivered = draw(2) == 1,
				item = draw(2) == 1 and "Sword" or nil,
				roll = draw(100),
				teamId = "t1",
				teamName = "Main",
				listId = "l1",
				listName = "Main",
			}
			assert(SK.History:Append(made[i]) == true)
		end
		local size = #SK.History:Events()
		assert(SK.History:Append(made[1]) == false)
		assert(#SK.History:Events() == size, "repeat id grew history")
		local text = SK.History:ExportDiscord()
		assert(string.find(text, "\t", 1, true), "history export has no tab")
		SK.History:Clear()
		local events, errors = SK.History:Parse(text)
		assert(#errors == 0, table.concat(errors, " "))
		assert(SK.History:Merge(events) == count)
		local got = {}
		local restored = SK.History:Events()
		assert(#restored == count)
		for i = 1, #restored do
			got[restored[i].id] = restored[i]
		end
		for i = 1, #made do
			local event = got[made[i].id]
			assert(event, made[i].id)
			assert(event.name == made[i].name)
			assert(event.detail == made[i].detail)
			assert(event.time == made[i].time)
			assert((event.delivered and true or false) == made[i].delivered)
			assert(event.teamId == made[i].teamId)
			assert(event.listName == made[i].listName)
		end
	end
end)

test("officer follows the group and opacity stays off the sync line", function()
	reseed(WALK_SEED + 6)
	for _ = 1, 40 do
		solo()
		C_PartyInfo = nil
		local expect
		local slot = draw(8)
		local shape = draw(6)
		GetRaidRosterInfo = function()
			return "Thrall"
		end
		if shape == 1 then
			expect = true
		elseif shape == 2 then
			group.inGroup = true
			group.inRaid = true
			group.leader = true
			group.lootMethod = "group"
			expect = true
		elseif shape == 3 then
			group.inGroup = true
			group.inRaid = false
			group.leader = false
			group.lootMethod = "freeforall"
			expect = false
		elseif shape == 4 then
			group.inGroup = true
			group.inRaid = true
			group.leader = false
			group.lootMethod = "master"
			group.lootParty = slot
			group.lootRaid = nil
			group.raidUnits = { ["raid" .. slot] = true }
			expect = true
		elseif shape == 5 then
			group.inGroup = true
			group.inRaid = true
			group.leader = draw(2) == 1
			group.lootMethod = "master"
			group.lootParty = slot
			group.lootRaid = nil
			group.raidUnits = { ["raid" .. slot] = false }
			expect = false
		else
			group.inGroup = true
			group.inRaid = true
			group.leader = draw(2) == 1
			group.lootMethod = "master"
			group.lootParty = nil
			group.lootRaid = nil
			group.raidUnits = {}
			expect = group.leader
		end
		applyGroup()
		assert(SK.Session:IsOfficer() == expect, "shape " .. shape .. " slot " .. slot)
	end
	solo()
	local markers = { 0.13, 0.27, 0.31, 0.41, 0.73 }
	for i = 1, #markers do
		local sent = {}
		C_ChatInfo = {
			SendAddonMessage = function(_, text)
				table.insert(sent, text)
			end,
		}
		group.inGroup = true
		group.inRaid = true
		group.leader = true
		group.lootMethod = "group"
		applyGroup()
		SK.Settings:Get().opacity = markers[i]
		SK.Sync:BroadcastSettings()
		assert(#sent == 1, tostring(#sent))
		assert(not string.find(sent[1], tostring(markers[i]), 1, true), sent[1])
		group.leader = false
		applyGroup()
		SK.Settings:ApplyRemote("last", "15", "5", "", "0", "2", "", "10")
		assert(SK.Settings:Get().opacity == markers[i], tostring(SK.Settings:Get().opacity))
	end
	solo()
end)

test("boss loot announce sends one raid line per item at the auto add quality", function()
	solo()
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "group"
	applyGroup()
	SK.Settings:Get().announceBoss = true
	SK.Settings:Get().autoQuality = 2
	local green = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	local grey = "|cff9d9d9d|Hitem:1|h[Grey Scrap]|h|r"
	local sent = {}
	local previous = SendChatMessage
	SendChatMessage = function(text, kind)
		table.insert(sent, text .. "|" .. kind)
	end
	GetNumLootItems = function()
		return 2
	end
	GetLootSlotLink = function(slot)
		if slot == 1 then
			return grey
		end
		return green
	end
	GetLootSlotType = nil
	UnitExists = function(unit)
		return unit == "target" or group.raidUnits[unit] ~= nil
	end
	UnitIsDead = function()
		return true
	end
	UnitClassification = function()
		return "worldboss"
	end
	UnitLevel = function()
		return -1
	end
	SK.Events:Fire("LOOT_OPENED")
	assert(#sent == 1, tostring(#sent))
	assert(sent[1] == green .. "|RAID", sent[1])
	SK.Events:Fire("LOOT_CLOSED")
	sent = {}
	UnitClassification = function()
		return "elite"
	end
	UnitLevel = function()
		return 60
	end
	SK.Events:Fire("LOOT_OPENED")
	assert(#sent == 0, tostring(#sent))
	SK.Events:Fire("LOOT_CLOSED")
	UnitClassification = function()
		return "worldboss"
	end
	SK.Settings:Get().announceBoss = false
	SK.Events:Fire("LOOT_OPENED")
	assert(#sent == 0, tostring(#sent))
	SK.Events:Fire("LOOT_CLOSED")
	SendChatMessage = previous
	applyGroup()
	solo()
end)

test("award history records bid position and the winning roll", function()
	assert(SK.History:Outcome({ action = "Bid", bidPosition = "4" }) == "Bid position 4")
	assert(SK.History:Outcome({ action = "Bid", positionBefore = 2 }) == "Bid position 2")
	assert(SK.History:Outcome({ action = "Bid", bidPosition = "unseeded", roll = 88 }) == "Bid position unseeded roll 88")
	assert(SK.History:Outcome({ action = "MS", roll = 87 }) == "MS roll 87")
	assert(SK.History:Outcome({ action = "OS", roll = 42 }) == "OS roll 42")
	assert(SK.History:Outcome({ action = "Disenchant" }) == "Disenchant")
	SK.History:Clear()
	SK.History:Append({
		id = "award-bid",
		time = 20,
		type = "loot",
		action = "Bid",
		name = "Garth",
		detail = "Sword",
		bidPosition = "unseeded",
		roll = 90,
		officer = "Ageous",
		delivered = false,
	})
	local text = SK.History:ExportDiscord()
	SK.History:Clear()
	local events, errors = SK.History:Parse(text)
	assert(#errors == 0, table.concat(errors, " "))
	assert(SK.History:Merge(events) == 1)
	local restored = SK.History:Events()[1]
	assert(restored.bidPosition == "unseeded", tostring(restored.bidPosition))
	assert(SK.History:Outcome(restored) == "Bid position unseeded roll 90")
end)

test("insert and add pug fill the raid name and class and allow a blank class", function()
	clearList()
	local err = SK.List:Insert("Walkin")
	assert(not err, err or "")
	local row = SK.List:Find("Walkin")
	assert(row and row.class == "", "blank class " .. tostring(row and row.class))
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "group"
	applyGroup()
	local previousNum = GetNumGroupMembers
	local previousInfo = GetRaidRosterInfo
	GetNumGroupMembers = function()
		return 2
	end
	GetRaidRosterInfo = function(index)
		if index == 1 then
			return "Garth Skymane", nil, nil, nil, "Warrior", "WARRIOR"
		end
		return "Kadd Feral", nil, nil, nil, "Druid", "DRUID"
	end
	err = SK.List:Insert("Garth")
	assert(not err, err or "")
	row = SK.List:Find("Garth Skymane")
	assert(row and row.class == "Warrior", "garth " .. tostring(row and row.name) .. " " .. tostring(row and row.class))
	err = SK.List:AddPug("Kadd")
	assert(not err, err or "")
	row = SK.List:Find("Kadd Feral")
	assert(row and row.pug and row.class == "Druid", "kadd " .. tostring(row and row.class))
	GetNumGroupMembers = function()
		return 2
	end
	GetRaidRosterInfo = function(index)
		if index == 1 then
			return "Twin Mage", nil, nil, nil, "Mage", "MAGE"
		end
		return "Twin Rogue", nil, nil, nil, "Rogue", "ROGUE"
	end
	err = SK.List:Insert("Twin")
	assert(err == "More than one person in the group has that name.", tostring(err))
	GetNumGroupMembers = previousNum
	GetRaidRosterInfo = previousInfo
	solo()
end)

test("locking the raid pulls the raid name and class", function()
	clearList()
	add("John", "Warrior")
	add("Eljer", "Mage")
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "group"
	applyGroup()
	local previousMembers = SK.Roster.RaidMembers
	local previousNum = GetNumGroupMembers
	local previousInfo = GetRaidRosterInfo
	SK.Roster.RaidMembers = function()
		return {
			{ name = "John Smith", class = "Shaman" },
			{ name = "Eljer", class = "Priest" },
		}
	end
	GetNumGroupMembers = function()
		return 2
	end
	GetRaidRosterInfo = function(index)
		if index == 1 then
			return "John Smith", nil, nil, nil, "Shaman", "SHAMAN"
		end
		return "Eljer", nil, nil, nil, "Priest", "PRIEST"
	end
	local err = SK.Session:LockRaid()
	assert(not err, err or "")
	assert(person("John Smith") and person("John Smith").class == "Shaman", tostring(person("John Smith") and person("John Smith").class))
	assert(not person("John"), "first name was left behind")
	assert(person("Eljer").class == "Priest", tostring(person("Eljer").class))
	local row = SK.List:Find("John Smith")
	assert(row and row.class == "Shaman", tostring(row and row.class))
	row = SK.List:Find("Eljer")
	assert(row and row.class == "Priest", tostring(row and row.class))
	SK.Roster.RaidMembers = previousMembers
	GetNumGroupMembers = previousNum
	GetRaidRosterInfo = previousInfo
	SK.Session:Unlock()
	solo()
end)

local function resetLoot()
	local session = SK.Saved:Session()
	session.waiting = {}
	session.live = nil
	session.picks = {}
	session.selected = nil
	SK.Events:Fire("LOOT_CLOSED")
end

test("opening a corpse queues items at or above the auto-add quality", function()
	solo()
	resetLoot()
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "master"
	group.lootRaid = 1
	group.raidUnits = { raid1 = true }
	applyGroup()
	SK.Settings:Get().autoAdd = true
	SK.Settings:Get().autoQuality = 2
	local green = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	local grey = "|cff9d9d9d|Hitem:1|h[Grey Scrap]|h|r"
	local sent = {}
	C_ChatInfo = {
		SendAddonMessage = function(_, text)
			table.insert(sent, text)
		end,
	}
	GetNumLootItems = function()
		return 2
	end
	GetLootSlotLink = function(slot)
		if slot == 1 then
			return grey
		end
		return green
	end
	GetLootSlotType = nil
	SK.Events:Fire("LOOT_OPENED")
	local waiting = SK.Session:Waiting()
	assert(#waiting == 1, tostring(#waiting))
	assert(waiting[1].name == "Green Sword", tostring(waiting[1].name))
	assert(waiting[1].itemID == 12345, tostring(waiting[1].itemID))
	local sawClear, sawAdd, sawGrey = false, false, false
	for i = 1, #sent do
		if sent[i] == "W,clear,1" then
			sawClear = true
		end
		if string.sub(sent[i], 1, 6) == "W,add," and string.find(sent[i], waiting[1].id, 1, true) then
			sawAdd = true
		end
		if string.find(sent[i], "Grey Scrap", 1, true) then
			sawGrey = true
		end
	end
	assert(sawClear, "missing waiting clear")
	assert(sawAdd, "missing waiting add")
	assert(not sawGrey, "grey was broadcast")
	SK.Events:Fire("LOOT_CLOSED")
	sent = {}
	SK.Events:Fire("LOOT_OPENED")
	assert(#SK.Session:Waiting() == 1, tostring(#SK.Session:Waiting()))
	SK.Events:Fire("LOOT_CLOSED")
	local kept = waiting[1]
	SK.Saved:Session().waiting = {}
	SK.Saved:Session().live = { itemID = kept.itemID, raw = green, link = green, state = "closed" }
	SK.Events:Fire("LOOT_OPENED")
	assert(#SK.Session:Waiting() == 0, tostring(#SK.Session:Waiting()))
	SK.Events:Fire("LOOT_CLOSED")
	SK.Saved:Session().live = nil
	GetNumLootItems = function()
		return 2
	end
	GetLootSlotLink = function()
		return green
	end
	SK.Events:Fire("LOOT_OPENED")
	assert(#SK.Session:Waiting() == 2, tostring(#SK.Session:Waiting()))
	GetNumLootItems = nil
	GetLootSlotLink = nil
	C_ChatInfo = nil
	resetLoot()
	solo()
end)

test("a popup choice replaces the current response until the roll ends", function()
	clearList()
	add("Ageous", "Warrior")
	openLive()
	SK.Session:Respond("Ageous", "Bid", nil, "chat")
	SK.Session:Respond("Ageous", "Pass", nil, "popup")
	local rows = SK.Session:Live().responses
	assert(#rows == 1, tostring(#rows))
	assert(rows[1].choice == "Pass", rows[1].choice)
	assert(rows[1].roll == nil)
	SK.Session:Respond("Ageous", "MS", 40, "popup")
	SK.Session:Respond("Ageous", "OS", 22, "popup")
	rows = SK.Session:Live().responses
	assert(#rows == 1, tostring(#rows))
	assert(rows[1].choice == "OS", rows[1].choice)
	assert(rows[1].roll == 22, tostring(rows[1].roll))
	now = now + 4
	SK.Session:Respond("Ageous", "MS", 10, "roll")
	rows = SK.Session:Live().responses
	assert(#rows == 2, tostring(#rows))
	assert(rows[1].choice == "OS", rows[1].choice)
	assert(rows[2].choice == "Duplicate", rows[2].choice)
	solo()
end)

test("a stored choice is submitted when the roll starts", function()
	clearList()
	add("Ageous", "Warrior", "Present")
	solo()
	resetLoot()
	local err = SK.Session:Queue("|cff1eff00|Hitem:12345|h[Green Sword]|h|r")
	assert(not err, tostring(err))
	local item = SK.Session:Selected()
	assert(item and item.listId, "waiting item has no list")
	SK.Session:SetPreselect(item.id, "Pass")
	err = SK.Session:Start()
	assert(not err, tostring(err))
	local live = SK.Session:Live()
	assert(live.id == item.id, tostring(live.id))
	assert(#live.responses == 1, tostring(#live.responses))
	assert(live.responses[1].choice == "Pass", live.responses[1].choice)
	assert(live.responses[1].name == "Ageous", live.responses[1].name)
	SK.Session:Cancel()
	resetLoot()
	err = SK.Session:Queue("|cff1eff00|Hitem:12345|h[Green Sword]|h|r")
	assert(not err, tostring(err))
	item = SK.Session:Selected()
	SK.Session:SetPreselect(item.id, "MS")
	local rolled
	local previous = RandomRoll
	RandomRoll = function(_, high)
		rolled = high
	end
	err = SK.Session:Start()
	RandomRoll = previous
	assert(not err, tostring(err))
	assert(rolled == 100, tostring(rolled))
	SK.Events:Fire("CHAT_MSG_SYSTEM", "You rolls 55 (1-100).")
	live = SK.Session:Live()
	assert(live.responses[1].choice == "MS", live.responses[1].choice)
	assert(live.responses[1].roll == 55, tostring(live.responses[1].roll))
	resetLoot()
	solo()
end)

test("a disallowed preselect is ignored and a roll-off does not use it", function()
	clearList()
	add("Ageous", "Warrior", "Bench")
	solo()
	resetLoot()
	local err = SK.Session:Queue("|cff1eff00|Hitem:99|h[Bench Sword]|h|r")
	assert(not err, tostring(err))
	local item = SK.Session:Selected()
	SK.Session:SetPreselect(item.id, "MS")
	local rolled = false
	local previous = RandomRoll
	RandomRoll = function()
		rolled = true
	end
	err = SK.Session:Start()
	RandomRoll = previous
	assert(not err, tostring(err))
	assert(not rolled, "bench preselect rolled")
	assert(#SK.Session:Live().responses == 0, tostring(#SK.Session:Live().responses))
	resetLoot()
	clearList()
	add("Ageous", "Warrior", "Present")
	openLive()
	local live = SK.Session:Live()
	live.id = "i-roll"
	live.state = "rolloff"
	live.rolloff = { tier = "Roll", names = { ageous = true } }
	SK.Session:SetPreselect(live.id, "MS")
	assert(SK.Session:CommitPreselect() == nil)
	assert(#live.responses == 0, tostring(#live.responses))
	resetLoot()
	solo()
end)

test("a cancelled popup roll does not record the late dice line", function()
	clearList()
	add("Ageous", "Warrior")
	openLive()
	SK.Chat:RollFor("MS")
	SK.Chat:CancelPendingRoll()
	SK.Session:Respond("Ageous", "Pass", nil, "popup")
	SK.Events:Fire("CHAT_MSG_SYSTEM", "You rolls 47 (1-100).")
	local rows = SK.Session:Live().responses
	assert(#rows == 1, tostring(#rows))
	assert(rows[1].choice == "Pass", rows[1].choice)
	assert(rows[1].roll == nil)
	solo()
end)

if failed > 0 then
	report(tostring(failed) .. " failed")
	os.exit(1)
end
report("all passed")
