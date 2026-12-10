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

hooksecurefunc = function(target, method, fn)
	if type(target) == "string" and type(method) == "function" then
		fn = method
		method = target
		target = _G
	end
	if type(target) ~= "table" or type(method) ~= "string" or type(fn) ~= "function" then
		return
	end
	local original = target[method]
	if type(original) ~= "function" then
		return
	end
	target[method] = function(...)
		local results = { pcall(original, ...) }
		if not results[1] then
			error(results[2], 0)
		end
		fn(...)
		return unpack(results, 2)
	end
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
	"IO/Preselect.lua",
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

test("the roll popup names the current highest roll", function()
	local session = SK.Saved:Session()
	session.live = {
		state = "open",
		endsAt = time() + 60,
		responses = {
			{ name = "Rust Bolt", choice = "MS", roll = 94 },
			{ name = "Ageous Stabstrong", choice = "MS", roll = 92 },
			{ name = "Mega Carry", choice = "MS", roll = 91 },
			{ name = "Kadd Feral", choice = "MS", roll = 86 },
		},
		seeding = false,
	}
	assert(SK.Session:LeadingLine() == "Winning: Rust Bolt, MS, roll 94", SK.Session:LeadingLine())
	session.live.responses[2].roll = 99
	assert(SK.Session:LeadingLine() == "Winning: Ageous Stabstrong, MS, roll 99", SK.Session:LeadingLine())
	session.live.responses[1].choice = "OS"
	session.live.responses[1].roll = 100
	assert(SK.Session:LeadingLine() == "Winning: Ageous Stabstrong, MS, roll 99", SK.Session:LeadingLine())
	session.live.responses[1].choice = "MS"
	session.live.responses[1].roll = 94
	session.live.responses[2].roll = 94
	assert(SK.Session:LeadingLine() == "Tie: Ageous Stabstrong, Rust Bolt, MS, roll 94", SK.Session:LeadingLine())
	session.live = nil
	assert(SK.Session:LeadingLine() == "", SK.Session:LeadingLine())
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

test("a tied OS starts a re-roll and a lower roll stays out", function()
	local said = {}
	SK.Events:On("SK_ANNOUNCE", function(text)
		table.insert(said, text)
	end)
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ageous Stabstrong", choice = "OS", roll = 75, position = 4 },
		{ name = "Dizzy Ishungry", choice = "OS", roll = 75, position = 5 },
		{ name = "Thefahnz Dafahnz", choice = "OS", roll = 64, unseeded = true },
		{ name = "Taught Rootbloom", choice = "OS", roll = 63 },
		{ name = "Kadd Feral", choice = "OS", roll = 41 },
	}, true, nil)
	assert(decision.winner and decision.winner.name == "Thefahnz Dafahnz", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Ageous Stabstrong", choice = "OS", roll = 75, position = 4 },
		{ name = "Dizzy Ishungry", choice = "OS", roll = 75, position = 5 },
		{ name = "Taught Rootbloom", choice = "OS", roll = 63 },
		{ name = "Kadd Feral", choice = "OS", roll = 41 },
	}, true, nil)
	assert(not decision.winner, decision.winner and decision.winner.name)
	assert(decision.tie and decision.tie.tier == "OS", decision.tie and decision.tie.tier)
	local tied = {}
	for i = 1, #decision.tie.names do
		tied[decision.tie.names[i].name] = true
	end
	assert(tied["Ageous Stabstrong"] and tied["Dizzy Ishungry"], "the 75s were not both in the re-roll")
	assert(not tied["Taught Rootbloom"], "the 63 joined the re-roll")
	local session = SK.Saved:Session()
	session.live = {
		state = "open",
		name = "Chitinous Plate Legguards",
		endsAt = time() + 5,
		duration = 15,
		seeding = true,
		responses = {
			{ name = "Ageous Stabstrong", choice = "OS", roll = 75, position = 4 },
			{ name = "Dizzy Ishungry", choice = "OS", roll = 75, position = 5 },
			{ name = "Taught Rootbloom", choice = "OS", roll = 63 },
			{ name = "Kadd Feral", choice = "OS", roll = 41 },
		},
	}
	SK.Session:CloseTimer()
	local live = SK.Session:Live()
	assert(live.state == "rolloff", tostring(live.state))
	assert(said[#said] == "Tie: Ageous Stabstrong, Dizzy Ishungry, OS, roll 75. Re-roll. 15 seconds.", tostring(said[#said]))
	SK.Session:Respond("Ageous Stabstrong", "OS", 20, "roll")
	SK.Session:Respond("Dizzy Ishungry", "OS", 40, "roll")
	SK.Session:CloseTimer()
	local chosen = SK.Session:Chosen()
	assert(chosen and chosen.name == "Dizzy Ishungry", chosen and chosen.name)
	assert(chosen.roll == 40, tostring(chosen and chosen.roll))
	assert(said[#said - 2] == "Re-roll: Ageous Stabstrong, OS, roll 20.", tostring(said[#said - 2]))
	assert(said[#said - 1] == "Re-roll: Dizzy Ishungry, OS, roll 40.", tostring(said[#said - 1]))
	assert(said[#said] == "Winner: Dizzy Ishungry, OS, roll 40.", tostring(said[#said]))
	session.live = nil
end)

test("an unseeded roll beats a seeded roll of the same tier", function()
	local bid = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", roll = 4, unseeded = true },
		{ name = "Bob", choice = "Bid", position = 1 },
		{ name = "Cal", choice = "MS", roll = 100, position = 2 },
	}, true, nil)
	assert(bid.winner.name == "Ann", bid.winner and bid.winner.name)
	local names = {}
	for i = 1, #bid.ordered do
		names[i] = bid.ordered[i].name
	end
	assert(table.concat(names, ",") == "Ann,Bob,Cal", table.concat(names, ","))
	local ms = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "MS", roll = 1, unseeded = true },
		{ name = "Bob", choice = "MS", roll = 100, position = 1 },
	}, false, nil)
	assert(ms.winner.name == "Ann", ms.winner and ms.winner.name)
	local os = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "OS", roll = 2, unseeded = true },
		{ name = "Bob", choice = "OS", roll = 99, position = 1 },
	}, false, nil)
	assert(os.winner.name == "Ann", os.winner and os.winner.name)
	local seededBids = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", position = 4 },
		{ name = "Bob", choice = "Bid", position = 1 },
	}, false, nil)
	assert(seededBids.winner.name == "Bob", seededBids.winner and seededBids.winner.name)
end)

test("an unseeded bid beats a seeded bid and a seeded bid still beats MS", function()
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
	decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "MS", roll = 100, unseeded = true },
		{ name = "Bob", choice = "Bid", position = 4 },
	}, true, nil)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
	assert(decision.winner.choice == "Bid")
end)

test("a bid beats MS, a bid beats OS, the highest MS beats OS, and the highest OS wins alone", function()
	local bidMs = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", position = 3 },
		{ name = "Bob", choice = "MS", roll = 100, position = 1 },
	}, false, nil)
	assert(bidMs.winner.name == "Ann", bidMs.winner and bidMs.winner.name)
	assert(SK.Session:ResultLabel(bidMs.winner, bidMs.winner) == "Wins - Best Bid")
	assert(SK.Session:ResultLabel(bidMs.ordered[2], bidMs.winner) == "Bid beats MS")
	local bidOs = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "OS", roll = 100 },
		{ name = "Bob", choice = "Bid", position = 8 },
	}, false, nil)
	assert(bidOs.winner.name == "Bob", bidOs.winner and bidOs.winner.name)
	assert(SK.Session:ResultLabel(bidOs.ordered[2], bidOs.winner) == "Bid beats OS")
	local msOs = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "OS", roll = 99, position = 1 },
		{ name = "Bob", choice = "MS", roll = 4, position = 9 },
	}, false, nil)
	assert(msOs.winner.name == "Bob", msOs.winner and msOs.winner.name)
	assert(msOs.winner.choice == "MS")
	assert(SK.Session:ResultLabel(msOs.winner, msOs.winner) == "Wins - Best MS")
	local osOnly = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "OS", roll = 12 },
		{ name = "Bob", choice = "OS", roll = 88 },
		{ name = "Cal", choice = "Pass" },
	}, false, nil)
	assert(osOnly.winner.name == "Bob", osOnly.winner and osOnly.winner.name)
	assert(SK.Session:ResultLabel(osOnly.winner, osOnly.winner) == "Wins - Best OS")
	assert(SK.Session:ResultLabel(osOnly.ordered[2], osOnly.winner) == "Lower roll")
end)

test("the highest unseeded bid roll wins and a tie becomes a roll-off", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", roll = 12, unseeded = true },
		{ name = "Bob", choice = "Bid", roll = 80, unseeded = true },
		{ name = "Cal", choice = "Bid", roll = 90, position = 1 },
	}, true, nil)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", roll = 12, unseeded = true },
		{ name = "Bob", choice = "Bid", roll = 80, unseeded = true },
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
	assert(byName.Cal == 2, tostring(byName.Cal))
	local seen = {}
	for i = 1, #moved do
		assert(not seen[moved[i].position], "duplicate position")
		seen[moved[i].position] = true
	end
	for pos = 1, #moved do
		assert(seen[pos], "gap at " .. pos)
	end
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

test("minus one swaps with the next person and a holder stays put", function()
	local placed = {
		{ name = "Ann", position = 1 },
		{ name = "Bob", position = 2 },
		{ name = "Cal", position = 3, hold = true },
	}
	local moved = SK.Rules.Placement.BidDrop(placed, "Ann", {}, "down")
	local byName = {}
	for i = 1, #moved do
		byName[moved[i].name] = moved[i].position
	end
	assert(byName.Ann == 2, tostring(byName.Ann))
	assert(byName.Bob == 1, tostring(byName.Bob))
	assert(byName.Cal == 3, tostring(byName.Cal))
	placed = {
		{ name = "Ann", position = 1 },
		{ name = "Bob", position = 2 },
		{ name = "Cal", position = 3, hold = true },
	}
	moved = SK.Rules.Placement.BidDrop(placed, "Bob", {}, "down")
	byName = {}
	for i = 1, #moved do
		byName[moved[i].name] = moved[i].position
	end
	assert(byName.Bob == 2, tostring(byName.Bob))
	assert(byName.Cal == 3, tostring(byName.Cal))
end)

test("an MS win uses that roll's list behavior", function()
	clearList()
	add("Ann", "Warrior")
	add("Bob", "Mage")
	SK.List:Find("Ann").position = 1
	SK.List:Find("Bob").position = 2
	SK.Teams:Flush()
	assert(SK.Settings:ListBehavior("Bid") == "last")
	assert(SK.Settings:ListBehavior("MS") == "none")
	assert(SK.Settings:ListBehavior("OS") == "none")
	SK.Settings:SetListBehavior("MS", "down")
	assert(SK.Settings:ListBehavior("MS") == "down")
	assert(SK.Settings:PackListBehavior() == "ldn", SK.Settings:PackListBehavior())
	openLive()
	local live = SK.Session:Live()
	live.name = "Sword"
	SK.Session:Respond("Ann", "MS", 90, "roll")
	SK.Session:CloseTimer()
	local err = SK.Session:Award()
	assert(not err, err or "")
	assert(SK.List:Find("Ann").position == 2, tostring(SK.List:Find("Ann").position))
	assert(SK.List:Find("Bob").position == 1, tostring(SK.List:Find("Bob").position))
	SK.Settings:SetListBehavior("MS", "last")
	SK.Settings:SetListBehavior("Bid", "below")
	openLive()
	live = SK.Session:Live()
	live.name = "Shield"
	SK.Session:Respond("Bob", "Bid", nil, "popup")
	SK.Session:Respond("Ann", "Bid", nil, "popup")
	SK.Session:CloseTimer()
	err = SK.Session:Award()
	assert(not err, err or "")
	assert(SK.List:Find("Bob").position == 2, tostring(SK.List:Find("Bob").position))
	assert(SK.List:Find("Ann").position == 1, tostring(SK.List:Find("Ann").position))
	SK.Settings:SetListBehavior("Bid", "last")
	SK.Settings:SetListBehavior("OS", "last")
	openLive()
	live = SK.Session:Live()
	live.name = "Helm"
	SK.Session:Respond("Ann", "OS", 40, "roll")
	SK.Session:CloseTimer()
	err = SK.Session:Award()
	assert(not err, err or "")
	assert(SK.List:Find("Ann").position == 2, tostring(SK.List:Find("Ann").position))
	assert(SK.List:Find("Bob").position == 1, tostring(SK.List:Find("Bob").position))
	SK.Settings:SetListBehavior("OS", "none")
	openLive()
	live = SK.Session:Live()
	live.name = "Gloves"
	SK.Session:Respond("Ann", "OS", 40, "roll")
	SK.Session:CloseTimer()
	err = SK.Session:Award()
	assert(not err, err or "")
	assert(SK.List:Find("Ann").position == 2, tostring(SK.List:Find("Ann").position))
	assert(SK.List:Find("Bob").position == 1, tostring(SK.List:Find("Bob").position))
	SK.Settings:SetListBehavior("MS", "none")
end)

test("a waiting item can be awarded to a named raider", function()
	clearList()
	add("Ann", "Mage")
	add("Bob", "Warrior")
	SK.List:Find("Ann").position = 1
	SK.List:Find("Bob").position = 2
	SK.Teams:Flush()
	local session = SK.Saved:Session()
	session.needsTrade = {}
	local said = {}
	SK.Events:On("SK_ANNOUNCE", function(text)
		table.insert(said, text)
	end)
	local err = SK.Session:Queue("|cff0070dd|Hitem:12345|h[Test Sword]|h|r")
	assert(not err, err or "")
	local item = SK.Session:Waiting()[1]
	assert(SK.Session:AwardWaiting("missing", "Ann") == "That item is not waiting.")
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	applyGroup()
	assert(SK.Session:AwardWaiting(item.id, "Ann") == "Officer only")
	solo()
	err = SK.Session:AwardWaiting(item.id, "Ann")
	assert(not err, err or "")
	assert(#SK.Session:Waiting() == 0, tostring(#SK.Session:Waiting()))
	assert(#session.needsTrade == 1, tostring(#session.needsTrade))
	assert(session.needsTrade[1].winner == "Ann", session.needsTrade[1].winner)
	assert(session.needsTrade[1].method == "Award", session.needsTrade[1].method)
	assert(string.find(said[#said], "Ann awarded ", 1, true), tostring(said[#said]))
	assert(string.find(said[#said], "Open trade.", 1, true), tostring(said[#said]))
	assert(SK.List:Find("Ann").position == 1, tostring(SK.List:Find("Ann").position))
	assert(SK.List:Find("Bob").position == 2, tostring(SK.List:Find("Bob").position))
	local awards = SK.History:LootAwards()
	assert(awards[1].winner == "Ann", awards[1].winner)
	assert(awards[1].how == "Award", awards[1].how)
	session.needsTrade = {}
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

test("the game master looter is the officer when the loot api omits the slot", function()
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	group.lootMethod = "master"
	group.lootParty = nil
	group.lootRaid = nil
	group.raidUnits = {}
	applyGroup()
	local previousParty = C_PartyInfo
	local previousEnum = Enum
	local previousIsMaster = IsMasterLooter
	C_PartyInfo = {
		GetLootMethod = function()
			return 2
		end,
	}
	Enum = { LootMethod = { Masterlooter = 2 } }
	IsMasterLooter = function()
		return true
	end
	assert(SK.Session:IsOfficer() == true)
	IsMasterLooter = function()
		return false
	end
	assert(SK.Session:IsOfficer() == false)
	C_PartyInfo = previousParty
	Enum = previousEnum
	IsMasterLooter = previousIsMaster
	solo()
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

local function chatWinnerName(line)
	if type(line) ~= "string" then
		return nil
	end
	return string.match(line, "^Winner: ([^,]+),")
end

local function assertChatMatchesWindow(said, expectName, expectRoll)
	local window = SK.Session:Chosen()
	local windowName = window and window.name or nil
	local line = said[#said]
	local chatName = chatWinnerName(line)
	assert(windowName == expectName, "rolls window named " .. tostring(windowName))
	assert(window and window.roll == expectRoll, "rolls window roll " .. tostring(window and window.roll))
	assert(chatName == windowName, "chat [" .. tostring(line) .. "] disagrees with the rolls window [" .. tostring(windowName) .. "]")
	assert(string.find(line, "roll " .. tostring(expectRoll), 1, true), tostring(line))
end

test("chat names the same winner as the rolls window", function()
	local said = {}
	SK.Events:On("SK_ANNOUNCE", function(text)
		table.insert(said, text)
	end)
	local session = SK.Saved:Session()
	session.live = {
		state = "open",
		name = "Onyxia Hide Backpack",
		endsAt = time() + 10,
		duration = 15,
		seeding = false,
		responses = {
			{ name = "Rust Bolt", choice = "MS", roll = 94 },
			{ name = "Ageous Stabstrong", choice = "MS", roll = 92 },
			{ name = "Mega Carry", choice = "MS", roll = 91 },
			{ name = "Kadd Feral", choice = "MS", roll = 86 },
		},
	}
	assert(SK.Session:Chosen().name == "Rust Bolt", SK.Session:Chosen().name)
	SK.Session:CloseTimer()
	assertChatMatchesWindow(said, "Rust Bolt", 94)
	session.live = {
		state = "open",
		name = "Meat",
		endsAt = time() + 10,
		duration = 15,
		seeding = false,
		responses = {
			{ name = "Ageous Stabstrong", choice = "OS", roll = 99 },
			{ name = "Dizzy Ishungry", choice = "MS", roll = 46 },
		},
	}
	local before = #said
	SK.Session:CloseTimer()
	assertChatMatchesWindow(said, "Dizzy Ishungry", 46)
	assert(chatWinnerName(said[#said]) ~= "Ageous Stabstrong", said[#said])
	session.live = {
		state = "open",
		name = "Chitinous Plate Legguards",
		endsAt = time() + 5,
		duration = 15,
		seeding = true,
		responses = {
			{ name = "Ageous Stabstrong", choice = "OS", roll = 75, position = 4 },
			{ name = "Dizzy Ishungry", choice = "OS", roll = 75, position = 5 },
			{ name = "Thefahnz Dafahnz", choice = "OS", roll = 64, unseeded = true },
		},
	}
	SK.Session:CloseTimer()
	assert(said[#said] == "Winner: Thefahnz Dafahnz, OS, roll 64.", tostring(said[#said]))
	assertChatMatchesWindow(said, "Thefahnz Dafahnz", 64)
	assert(#said > before)
	session.live = nil
end)

test("selecting a row does not change the result column", function()
	local said = {}
	SK.Events:On("SK_ANNOUNCE", function(text)
		table.insert(said, text)
	end)
	local session = SK.Saved:Session()
	session.live = {
		state = "open",
		name = "Rootbloom",
		endsAt = time() + 10,
		duration = 15,
		seeding = false,
		responses = {
			{ name = "Taught Rootbloom", choice = "Bid", position = 2 },
			{ name = "Ageous Stabstrong", choice = "MS", roll = 76, position = 1 },
		},
	}
	session.live.override = "Ageous Stabstrong"
	assert(SK.Session:LeadingLine() == "Winning: Taught Rootbloom, Bid", SK.Session:LeadingLine())
	assert(SK.Session:RulesWinner().name == "Taught Rootbloom", SK.Session:RulesWinner().name)
	local view = SK.Session:LeaderView()
	assert(view and view.name == "Taught Rootbloom", view and view.name)
	assert(SK.Session:Chosen().name == "Ageous Stabstrong", SK.Session:Chosen().name)
	session.live.override = nil
	SK.Session:CloseTimer()
	local chatName = chatWinnerName(said[#said])
	local function labels()
		local chosen, decision = SK.Session:Chosen()
		local winner = decision and decision.winner
		local taught, ageous
		for i = 1, #decision.ordered do
			local row = decision.ordered[i]
			local text = SK.Session:ResultLabel(row, winner)
			if row.name == "Taught Rootbloom" then
				taught = text
			elseif row.name == "Ageous Stabstrong" then
				ageous = text
			end
		end
		return chosen, winner, taught, ageous
	end
	local chosen, winner, taught, ageous = labels()
	assert(chatName == "Taught Rootbloom", tostring(said[#said]))
	assert(winner and winner.name == chatName, winner and winner.name)
	assert(chosen and chosen.name == chatName, chosen and chosen.name)
	assert(taught == "Wins - Best Bid", tostring(taught))
	assert(ageous == "Bid beats MS", tostring(ageous))
	SK.Session:SetOverride("Ageous Stabstrong")
	chosen, winner, taught, ageous = labels()
	assert(chosen and chosen.name == "Ageous Stabstrong", chosen and chosen.name)
	assert(winner and winner.name == "Taught Rootbloom", winner and winner.name)
	assert(taught == "Wins - Best Bid", tostring(taught))
	assert(ageous == "Bid beats MS", tostring(ageous))
	assert(chatWinnerName(said[#said]) == "Taught Rootbloom", tostring(said[#said]))
	session.live = nil
end)

test("the winner line matches the closed roll window", function()
	local said = {}
	SK.Events:On("SK_ANNOUNCE", function(text)
		table.insert(said, text)
	end)
	local session = SK.Saved:Session()
	session.live = {
		state = "rolloff",
		name = "Meat",
		endsAt = time() + 5,
		seeding = false,
		rolloff = { tier = "OS", names = { ["dizzy ishungry"] = true, ["ageous stabstrong"] = true } },
		responses = {
			{ name = "Kadd Feral", choice = "OS", roll = 90 },
			{ name = "Ageous Stabstrong", choice = "OS", roll = 30 },
			{ name = "Taught Rootbloom", choice = "OS", roll = 15 },
			{ name = "Dizzy Ishungry", choice = "OS", roll = 46 },
		},
	}
	SK.Session:CloseTimer()
	local chosen = SK.Session:Chosen()
	assert(chosen and chosen.name == "Dizzy Ishungry", chosen and chosen.name)
	assert(chosen.roll == 46, tostring(chosen.roll))
	assert(said[#said] == "Winner: Dizzy Ishungry, OS, roll 46.", tostring(said[#said]))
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

test("choosing skf closes gargul's master looter window and does not reopen it", function()
	solo()
	local draws = 0
	local reopens = 0
	local closed = 0
	local reopenClosed = 0
	Gargul = {
		RollOff = {
			announceStop = function()
			end,
			inProgress = true,
		},
		MasterLooterUI = {
			draw = function()
				draws = draws + 1
			end,
			drawReopenMasterLooterUIButton = function()
				reopens = reopens + 1
			end,
			close = function()
				closed = closed + 1
				if Gargul.RollOff.inProgress then
					Gargul.MasterLooterUI:drawReopenMasterLooterUIButton()
				end
			end,
			closeReopenMasterLooterUIButton = function()
				reopenClosed = reopenClosed + 1
			end,
		},
	}
	SK.Gargul.engine = nil
	SK.Gargul:Install()
	SK.Gargul:Choose("skf")
	assert(closed == 1, tostring(closed))
	assert(reopenClosed == 1, tostring(reopenClosed))
	assert(reopens == 0, tostring(reopens))
	Gargul.MasterLooterUI:draw("item:1")
	Gargul.MasterLooterUI:drawReopenMasterLooterUIButton()
	assert(draws == 0, tostring(draws))
	assert(reopens == 0, tostring(reopens))
	SK.Gargul:Choose("gargul")
	Gargul.MasterLooterUI:draw("item:1")
	Gargul.MasterLooterUI:drawReopenMasterLooterUIButton()
	assert(draws == 1, tostring(draws))
	assert(reopens == 1, tostring(reopens))
	Gargul = nil
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
end)

test("a missing gargul start button is not touched when the roll stops", function()
	solo()
	local updates = 0
	local legendDraws = 0
	local legendCloses = 0
	local ready = false
	Gargul = {
		Interface = {
			get = function()
				if not ready then
					return nil
				end
				return {
					SetDisabled = function()
					end,
				}
			end,
			ShortcutKeysLegend = {
				draw = function()
					legendDraws = legendDraws + 1
				end,
				close = function()
					legendCloses = legendCloses + 1
				end,
			},
		},
		RollOff = {
			inProgress = true,
			startedByMe = function()
				return true
			end,
			stop = function()
				Gargul.MasterLooterUI:updateWidgets()
			end,
		},
		MasterLooterUI = {
			updateWidgets = function()
				local button = Gargul.Interface:get(Gargul.MasterLooterUI, "Button.Start")
				button:SetDisabled(true)
				updates = updates + 1
			end,
			close = function()
			end,
			closeReopenMasterLooterUIButton = function()
			end,
		},
	}
	SK.Gargul.engine = "skf"
	SK.Gargul:Install()
	Gargul.RollOff:stop()
	assert(updates == 0, tostring(updates))
	Gargul.Interface.ShortcutKeysLegend:draw()
	assert(legendDraws == 0, tostring(legendDraws))
	assert(legendCloses == 1, tostring(legendCloses))
	SK.Gargul.engine = "gargul"
	Gargul.Interface.ShortcutKeysLegend:draw()
	assert(legendDraws == 1, tostring(legendDraws))
	ready = true
	Gargul.MasterLooterUI:updateWidgets()
	assert(updates == 1, tostring(updates))
	Gargul = nil
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
end)

test("skf hides gargul's trade timer bar", function()
	solo()
	local opened = 0
	local closed = 0
	local refreshed = 0
	Gargul = {
		RollOff = {},
		Interface = {
			TradeTime = {
				Overview = {
					open = function()
						opened = opened + 1
					end,
					close = function()
						closed = closed + 1
					end,
					refreshNow = function()
						refreshed = refreshed + 1
						Gargul.Interface.TradeTime.Overview:open()
					end,
				},
			},
		},
	}
	SK.Gargul.engine = "skf"
	SK.Gargul:Install()
	assert(closed >= 1, tostring(closed))
	local afterInstall = closed
	Gargul.Interface.TradeTime.Overview:open()
	Gargul.Interface.TradeTime.Overview:refreshNow()
	assert(opened == 0, tostring(opened))
	assert(refreshed == 0, tostring(refreshed))
	assert(closed > afterInstall, tostring(closed))
	SK.Gargul.engine = "gargul"
	Gargul.Interface.TradeTime.Overview:open()
	assert(opened == 1, tostring(opened))
	Gargul.Interface.TradeTime.Overview:refreshNow()
	assert(refreshed == 1, tostring(refreshed))
	assert(opened == 2, tostring(opened))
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
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
	decision = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 90, pug = true },
		{ name = "Ann", choice = "Bid", roll = 20, position = 1 },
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
	assert(live.responses[1].pug == true, "pug/fill did not enter the contest")
	assert(live.responses[2].pug == true)
	local decision = SK.Session:Decision()
	assert(decision.winner.name == "Ann", decision.winner and decision.winner.name)
	assert(decision.winner.pug == true)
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

test("intended rule 1 smallest bid position beats MS and OS", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", position = 4 },
		{ name = "Bob", choice = "Bid", position = 1 },
		{ name = "Cal", choice = "MS", roll = 100, position = 2 },
		{ name = "Dee", choice = "OS", roll = 100, position = 3 },
	}, false, nil)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
	assert(decision.winner.choice == "Bid")
	assert(decision.winner.position == 1)
end)

test("intended rule 2 highest MS beats OS when nobody bid", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "OS", roll = 99, position = 1 },
		{ name = "Bob", choice = "MS", roll = 4, position = 9 },
		{ name = "Cal", choice = "MS", roll = 20, position = 3 },
	}, false, nil)
	assert(decision.winner.name == "Cal", decision.winner and decision.winner.name)
	assert(decision.winner.choice == "MS")
end)

test("intended rule 3 highest OS wins when nobody bid or rolled MS", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "OS", roll = 12, position = 1 },
		{ name = "Bob", choice = "OS", roll = 88, position = 4 },
		{ name = "Cal", choice = "Pass" },
	}, false, nil)
	assert(decision.winner.name == "Bob", decision.winner and decision.winner.name)
	assert(decision.winner.choice == "OS")
end)

test("intended rule 4 unseeded beats seeded inside the same tier", function()
	local bid = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", roll = 4, unseeded = true },
		{ name = "Bob", choice = "Bid", position = 1 },
	}, false, nil)
	assert(bid.winner.name == "Ann", bid.winner and bid.winner.name)
	local ms = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "MS", roll = 1, unseeded = true },
		{ name = "Bob", choice = "MS", roll = 100, position = 1 },
	}, false, nil)
	assert(ms.winner.name == "Ann", ms.winner and ms.winner.name)
	local os = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "OS", roll = 2, unseeded = true },
		{ name = "Bob", choice = "OS", roll = 99, position = 1 },
	}, false, nil)
	assert(os.winner.name == "Ann", os.winner and os.winner.name)
end)

test("intended rule 5 pug MS is compared with the position bid roll", function()
	local contest = { active = true, plus = {} }
	local higher = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 90, pug = true },
		{ name = "Ann", choice = "Bid", roll = 48, position = 1 },
	}, false, nil, contest)
	assert(higher.winner.name == "Pug", higher.winner and higher.winner.name)
	local lower = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 20, pug = true },
		{ name = "Ann", choice = "Bid", roll = 48, position = 1 },
	}, false, nil, contest)
	assert(lower.winner.name == "Ann", lower.winner and lower.winner.name)
	local missing = SK.Rules.Priority.Decide({
		{ name = "Pug", choice = "MS", roll = 90, pug = true },
		{ name = "Ann", choice = "Bid", position = 1 },
	}, false, nil, contest)
	assert(missing.winner.name == "Ann", missing.winner and missing.winner.name)
	clearList()
	add("Ann", "Warrior")
	local err = SK.List:AddPug("Fill", "Mage")
	assert(not err, err or "")
	SK.List:Find("Ann").position = 1
	SK.Teams:Flush()
	local restore = raidRoster({
		{ name = "Ann" },
		{ name = "Fill" },
	})
	openLive()
	local rolled
	local previousRoll = RandomRoll
	RandomRoll = function(low, high)
		rolled = { low = low, high = high }
	end
	local previousName = UnitName
	UnitName = function()
		return "Ann"
	end
	SK.Events:Fire("CHAT_MSG_RAID", "bid", "Ann")
	assert(rolled and rolled.low == 1 and rolled.high == 100, "position bid did not /roll 100")
	RandomRoll = previousRoll
	UnitName = previousName
	SK.Chat:CancelPendingRoll()
	restore()
end)

test("intended rule 6 Taught pug/fill MS 58 beats Ageous bid 48", function()
	clearList()
	add("Ageous Stabstrong", "Rogue")
	add("Taught Rootbloom", "Druid")
	SK.List:Find("Ageous Stabstrong").position = 1
	SK.List:Find("Taught Rootbloom").position = 2
	local restore = raidRoster({
		{ name = "Ageous Stabstrong" },
		{ name = "Taught Rootbloom" },
	})
	local err = SK.List:SetDraft("Taught Rootbloom", { status = "Pug/fill" })
	assert(not err, err or "")
	assert(SK.List:Find("Taught Rootbloom").pug ~= true, "the list row became a real pug")
	SK.Teams:Flush()
	local locked = SK.Session:LockRaid()
	assert(not locked, locked or "")
	assert(SK.Session:IsLocked() == true)
	assert(SK.Session:PugInRaid() == true)
	openLive()
	SK.Session:Respond("Ageous Stabstrong", "Bid", 48, "roll")
	SK.Session:Respond("Taught Rootbloom", "MS", 58, "roll")
	local live = SK.Session:Live()
	assert(live.responses[2].pug == true, "Taught was not in the pug contest")
	local winner = SK.Session:RulesWinner()
	assert(winner and winner.name == "Taught Rootbloom", winner and winner.name)
	assert(SK.Session:ResultLabel(winner, winner) == "Wins - Best MS")
	assert(SK.Session:ResultLabel(live.responses[1], winner) ~= "Wins - Best Bid")
	assert(SK.Session:LeadingLine() == "Winning: Taught Rootbloom, MS, roll 58", SK.Session:LeadingLine())
	local said = {}
	SK.Events:On("SK_ANNOUNCE", function(text)
		table.insert(said, text)
	end)
	SK.Session:CloseTimer()
	assert(said[#said] == "Winner: Taught Rootbloom, MS, roll 58.", tostring(said[#said]))
	SK.Session:SetOverride("Ageous Stabstrong")
	assert(SK.Session:RulesWinner().name == "Taught Rootbloom", SK.Session:RulesWinner().name)
	assert(SK.Session:Chosen().name == "Ageous Stabstrong", SK.Session:Chosen().name)
	assert(SK.Session:ResultLabel(winner, SK.Session:RulesWinner()) == "Wins - Best MS")
	err = SK.Session:Award()
	assert(not err, err or "")
	local session = SK.Saved:Session()
	local awarded = session.needsTrade[#session.needsTrade]
	assert(awarded and awarded.winner == "Ageous Stabstrong", awarded and awarded.winner)
	restore()
end)

test("intended rule 7 a pug cannot bid and plus clears at end of raid", function()
	local guest = SK.Rules.Priority.Choices({ pug = true, status = "Pug/fill" }, false, false)
	assert(not SK.Rules.Priority.Allows(guest, "Bid"), "a pug could bid")
	assert(SK.Rules.Priority.Allows(guest, "MS"))
	local fill = SK.Rules.Priority.Choices({ pug = false, status = "Pug/fill", rolls = "Bid, MS, OS" }, false, true)
	assert(not SK.Rules.Priority.Allows(fill, "Bid"), "pug/fill could bid")
	clearList()
	add("Ann", "Warrior")
	local err = SK.List:AddPug("Fill", "Mage")
	assert(not err, err or "")
	local restore = raidRoster({
		{ name = "Ann" },
		{ name = "Fill" },
	})
	SK.Session:AddPlus("Ann")
	assert(SK.Session:PlusCount("Ann") == 1, tostring(SK.Session:PlusCount("Ann")))
	err = SK.List:EndRaid()
	assert(not err, err or "")
	assert(SK.Saved:Session().plus == nil, "plus counts stayed after end raid")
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
	local function contestPug(row)
		return row.pug or row.status == "Pug/fill"
	end
	local function coreRows(responses)
		local core = {}
		for i = 1, #responses do
			local row = responses[i]
			if not contestPug(row) and row.choice ~= "Duplicate" and not row.duplicate then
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
				if row.choice == "Bid" and (row.position or row.unseeded) and not contestPug(row) then
					table.insert(coreBids, row)
				elseif row.choice == "MS" and contestPug(row) then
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
		local pendingPositionBid = false
		for i = 1, #coreBids do
			if coreBids[i].position and not coreBids[i].roll then
				pendingPositionBid = true
			end
		end
		if pendingPositionBid then
			return SK.Rules.Priority.Decide(coreRows(responses), seeding, nil)
		end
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
				if contestPug(eligible[i]) then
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
			local seededBids = 0
			local bids = 0
			for i = 1, #responses do
				local row = responses[i]
				if row.choice ~= "Duplicate" and not row.duplicate then
					if row.choice == "Bid" and row.position and not row.unseeded then
						seededBids = seededBids + 1
						bids = bids + 1
					elseif row.choice == "Bid" and row.unseeded then
						unseededBids = unseededBids + 1
					elseif row.choice == "MS" and row.unseeded then
						unseededMs = unseededMs + 1
					elseif row.choice == "Bid" and row.position then
						bids = bids + 1
					end
				end
			end
			if decision.winner and unseededBids > 0 then
				assert(decision.winner.choice == "Bid" and decision.winner.unseeded, label(decision))
			elseif decision.winner and seededBids > 0 then
				assert(decision.winner.choice == "Bid" and decision.winner.position, label(decision))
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
		if mode == "below" then
			if #bidders == 1 then
				assert(winnerPos == maxPos, "winner " .. tostring(winnerPos) .. " max " .. tostring(maxPos))
			end
		else
			local minPos = maxPos
			for i = 1, #moved do
				if moved[i].position < minPos then
					minPos = moved[i].position
				end
			end
			local occupied = {}
			for i = 1, #moved do
				occupied[moved[i].position] = true
			end
			for pos = minPos, maxPos do
				assert(occupied[pos], "gap at " .. pos)
			end
			local old = before[winner].position
			local stop
			for name, info in pairs(before) do
				if info.hold and name ~= winner and info.position > old and (not stop or info.position < stop) then
					stop = info.position
				end
			end
			if stop then
				assert(winnerPos == stop - 1, winner .. " stopped at " .. tostring(winnerPos) .. " holder " .. tostring(stop))
			else
				assert(winnerPos == maxPos, "winner " .. tostring(winnerPos) .. " max " .. tostring(maxPos))
			end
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

test("master looter auto add waits until the item is looted into bags", function()
	solo()
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "master"
	applyGroup()
	local session = SK.Saved:Session()
	session.waiting = {}
	session.live = nil
	SK.Settings:Get().autoAdd = true
	SK.Settings:Get().autoQuality = 2
	local green = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	local grey = "|cff9d9d9d|Hitem:1|h[Grey Scrap]|h|r"
	local epic = "|cffa335ee|Hitem:99|h[Epic Staff]|h|r"
	local previousNum = GetNumLootItems
	local previousLink = GetLootSlotLink
	local previousType = GetLootSlotType
	local previousGive = GiveMasterLoot
	local previousMaster = IsMasterLooter
	GetLootSlotType = nil
	IsMasterLooter = function()
		return true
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
	GiveMasterLoot = function()
	end
	SK.Events:Fire("LOOT_OPENED")
	assert(#session.waiting == 0, "opening the corpse added items")
	SK.Events:Fire("LOOT_SLOT_CLEARED", 1)
	assert(#session.waiting == 0, "grey item was added")
	SK.Events:Fire("LOOT_SLOT_CLEARED", 2)
	assert(#session.waiting == 1, tostring(#session.waiting))
	assert(string.find(session.waiting[1].link, "item:12345", 1, true), session.waiting[1].link)
	SK.Events:Fire("CHAT_MSG_LOOT", "You receive loot: " .. green .. ".")
	assert(#session.waiting == 1, "the same loot was added twice")
	SK.Events:Fire("LOOT_CLOSED")
	GetNumLootItems = function()
		return 1
	end
	GetLootSlotLink = function()
		return epic
	end
	GiveMasterLoot = function(slot)
		GetNumLootItems = function()
			return 0
		end
		GetLootSlotLink = function(asked)
			if asked == slot then
				return nil
			end
			return epic
		end
	end
	SK.Events:Fire("LOOT_OPENED")
	GiveMasterLoot(1, 2)
	SK.Events:Fire("LOOT_SLOT_CLEARED", 1)
	SK.Events:Fire("CHAT_MSG_LOOT", "Thrall receives loot: " .. epic .. ".")
	assert(#session.waiting == 1, "master loot assign was added")
	SK.Events:Fire("LOOT_CLOSED")
	GetNumLootItems = function()
		return 1
	end
	GetLootSlotLink = function()
		return epic
	end
	SK.Events:Fire("LOOT_OPENED")
	SK.Events:Fire("CHAT_MSG_LOOT", "You receive loot: " .. epic .. ".")
	assert(#session.waiting == 2, tostring(#session.waiting))
	assert(string.find(session.waiting[2].link, "item:99", 1, true), session.waiting[2].link)
	SK.Settings:Get().autoAdd = false
	SK.Events:Fire("LOOT_CLOSED")
	SK.Events:Fire("LOOT_OPENED")
	SK.Events:Fire("LOOT_SLOT_CLEARED", 1)
	assert(#session.waiting == 2, "auto add off still added")
	session.waiting = {}
	GetNumLootItems = previousNum
	GetLootSlotLink = previousLink
	GetLootSlotType = previousType
	GiveMasterLoot = previousGive
	IsMasterLooter = previousMaster
	SK.Settings:Get().autoAdd = true
	applyGroup()
	solo()
end)

test("one drop is one row and a second copy of that drop is another row", function()
	solo()
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "master"
	applyGroup()
	local session = SK.Saved:Session()
	session.waiting = {}
	session.live = nil
	SK.Settings:Get().autoAdd = true
	SK.Settings:Get().autoQuality = 2
	local green = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	local previousNum = GetNumLootItems
	local previousLink = GetLootSlotLink
	local previousCount = GetItemCount
	local previousMaster = IsMasterLooter
	IsMasterLooter = function()
		return true
	end
	GetNumLootItems = function()
		return 2
	end
	GetLootSlotLink = function()
		return green
	end
	SK.Events:Fire("LOOT_CLOSED")
	SK.Events:Fire("LOOT_OPENED")
	SK.Events:Fire("LOOT_SLOT_CLEARED", 1)
	SK.Events:Fire("CHAT_MSG_LOOT", "You receive loot: " .. green .. ".")
	SK.Events:Fire("LOOT_OPENED")
	assert(#session.waiting == 1, "one sword became " .. tostring(#session.waiting))
	SK.Events:Fire("LOOT_SLOT_CLEARED", 2)
	SK.Events:Fire("CHAT_MSG_LOOT", "You receive loot: " .. green .. ".")
	assert(#session.waiting == 2, "the second sword was " .. tostring(#session.waiting))
	GetItemCount = function()
		return 2
	end
	local err = SK.Session:Queue(green)
	assert(err == "That item is already waiting.", tostring(err))
	assert(#session.waiting == 2, "clicking the same swords added another")
	GetItemCount = function()
		return 3
	end
	err = SK.Session:Queue(green)
	assert(not err, err or "")
	assert(#session.waiting == 3, "a third copy in bags was refused")
	session.waiting = {}
	session.live = nil
	GetNumLootItems = previousNum
	GetLootSlotLink = previousLink
	GetItemCount = previousCount
	IsMasterLooter = previousMaster
	SK.Events:Fire("LOOT_CLOSED")
	applyGroup()
	solo()
end)

test("the master looter keeps an awarded item they already hold out of needs trade", function()
	solo()
	clearList()
	add("Ageous", "Warrior")
	add("Bob", "Mage")
	openLive()
	local session = SK.Saved:Session()
	local live = SK.Session:Live()
	live.name = "Sword"
	live.link = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	live.itemID = 12345
	SK.Session:Respond("Ageous", "MS", 90, "roll")
	live.state = "closed"
	local previousCount = GetItemCount
	local previousNum = GetNumLootItems
	GetItemCount = function(id)
		if id == 12345 then
			return 1
		end
		return 0
	end
	GetNumLootItems = function()
		return 0
	end
	local before = #session.needsTrade
	local err = SK.Session:Award()
	assert(not err, err or "")
	assert(#session.needsTrade == before, "the master looter's own item went to Needs Trade")
	openLive()
	live = SK.Session:Live()
	live.name = "Sword"
	live.link = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	live.itemID = 12345
	SK.Session:Respond("Bob", "MS", 80, "roll")
	live.state = "closed"
	err = SK.Session:Award()
	assert(not err, err or "")
	assert(#session.needsTrade == before + 1, "another winner skipped Needs Trade")
	session.needsTrade = {}
	openLive()
	live = SK.Session:Live()
	live.name = "Sword"
	live.link = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	live.itemID = 12345
	local previousName = UnitName
	UnitName = function()
		return "Ageous", "Deadheart"
	end
	local team = SK.Teams:Team()
	local person = team.people["ageous"]
	person.name = "Ageous Deadheart"
	team.people["ageous deadheart"] = person
	team.people["ageous"] = nil
	local listed = team.lists[live.listId]
	if listed then
		listed.members["ageous deadheart"] = listed.members["ageous"]
		listed.members["ageous"] = nil
		listed.pos["ageous deadheart"] = listed.pos["ageous"]
		listed.pos["ageous"] = nil
	end
	SK.Session:Respond("Ageous Deadheart", "MS", 70, "roll")
	live.state = "closed"
	err = SK.Session:Award()
	assert(not err, err or "")
	assert(#session.needsTrade == before, "a surnamed master looter's own item went to Needs Trade")
	UnitName = previousName
	session.needsTrade = {}
	GetItemCount = previousCount
	GetNumLootItems = previousNum
	session.live = nil
end)

test("clear waiting removes every queued item", function()
	solo()
	local session = SK.Saved:Session()
	session.waiting = {}
	session.live = nil
	local trades = #session.needsTrade
	assert(not SK.Session:Queue("|cffa335ee|Hitem:19019|h[Thunderfury]|h|r"))
	assert(not SK.Session:Queue("|cff1eff00|Hitem:12345|h[Green Sword]|h|r"))
	assert(#session.waiting == 2)
	assert(session.selected ~= nil)
	assert(not SK.Session:ClearWaiting())
	assert(#session.waiting == 0, tostring(#session.waiting))
	assert(session.selected == nil)
	assert(#session.needsTrade == trades)
	assert(not SK.Session:ClearWaiting())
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

test("the list pulls a surname from the unit, a hyphen, or the guild", function()
	clearList()
	add("John", "Warrior")
	add("Eljer", "Shaman")
	add("Bob", "Mage")
	add("Ann", "Priest")
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "group"
	applyGroup()
	local previousNum = GetNumGroupMembers
	local previousInfo = GetRaidRosterInfo
	local previousUnit = UnitNameUnmodified
	local previousRealm = GetRealmName
	local previousGuildNum = GetNumGuildMembers
	local previousGuild = GetGuildRosterInfo
	GetNumGroupMembers = function()
		return 4
	end
	GetRealmName = function()
		return "Area 52"
	end
	GetRaidRosterInfo = function(index)
		if index == 1 then
			return "John", nil, nil, nil, "Warrior", "WARRIOR"
		end
		if index == 2 then
			return "Eljer-Moon", nil, nil, nil, "Shaman", "SHAMAN"
		end
		if index == 3 then
			return "Bob", nil, nil, nil, "Mage", "MAGE"
		end
		return "Ann", nil, nil, nil, "Priest", "PRIEST"
	end
	UnitNameUnmodified = function(unit)
		if unit == "raid1" then
			return "John", "Smith"
		end
		if unit == "raid2" then
			return "Eljer"
		end
		if unit == "raid3" then
			return "Bob"
		end
		return "Ann"
	end
	GetNumGuildMembers = function()
		return 3
	end
	GetGuildRosterInfo = function(index)
		if index == 1 then
			return "Bob-Stone"
		end
		if index == 2 then
			return "Ann-West"
		end
		return "Ann-East"
	end
	assert(SK.PersonName("John-Smith") == "John Smith")
	assert(SK.PersonName("John", "Smith") == "John Smith")
	assert(SK.PersonName("John-Area 52") == "John")
	assert(SK.PersonName("John Smith-Area 52") == "John Smith")
	SK.Session:DetectRaid()
	assert(person("John Smith"), "unit surname missing")
	assert(not person("John"), "first name was left behind")
	assert(person("Eljer Moon"), "hyphen surname missing")
	assert(person("Bob Stone"), "guild surname missing")
	assert(person("Ann") and not person("Ann West") and not person("Ann East"), "two guild surnames were guessed")
	GetNumGroupMembers = previousNum
	GetRaidRosterInfo = previousInfo
	UnitNameUnmodified = previousUnit
	GetRealmName = previousRealm
	GetNumGuildMembers = previousGuildNum
	GetGuildRosterInfo = previousGuild
	solo()
end)

test("a preselect is kept until that item's roll and can be changed", function()
	local session = SK.Saved:Session()
	session.live = nil
	assert(SK.Preselect:Set(12345, "MS") == "MS")
	assert(SK.Preselect:Set(12345, "MS") == "MS", "the same choice cleared")
	assert(SK.Preselect:Get(12345) == "MS")
	assert(SK.Preselect:Set(12345, "OS") == "OS")
	assert(SK.Preselect:Get(12345) == "OS")
	session.live = {
		state = "open",
		itemID = 99,
		nonce = "other",
		endsAt = time() + 15,
	}
	assert(SK.Preselect:ForLive(session.live) == nil, "a different item used the preselect")
	assert(SK.Preselect:Get(12345) == "OS")
	session.live = {
		state = "open",
		itemID = 12345,
		link = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r",
		nonce = "sword",
		endsAt = time() + 15,
	}
	assert(SK.Preselect:ForLive(session.live) == "OS")
	SK.Preselect:Set(12345, "Pass")
	assert(SK.Preselect:ForLive(session.live) == "Pass")
	session.live = {
		state = "open",
		itemID = 12345,
		nonce = "next",
		endsAt = time() + 15,
	}
	assert(SK.Preselect:ForLive(session.live) == nil, "a finished roll was reused")
	SK.Preselect:Set("item:50", "Bid")
	session.live = nil
	session.live = {
		state = "open",
		itemID = nil,
		link = "|cffa335ee|Hitem:50|h[Staff]|h|r",
		nonce = "staff",
		endsAt = time() + 15,
	}
	assert(SK.Preselect:ForLive(session.live) == "Bid")
	session.live = nil
end)

test("pending loot lists waiting, the live item, and the open corpse", function()
	solo()
	local session = SK.Saved:Session()
	session.raidId = "raid-test"
	session.waiting = {
		{ itemID = 10, name = "Sword", link = "item:10", raidId = "raid-test" },
	}
	session.live = { itemID = 20, name = "Staff", link = "item:20", state = "open", endsAt = time() + 10, raidId = "raid-test" }
	session.pendingRemote = { { itemID = 99, name = "Remote" } }
	local previousNum = GetNumLootItems
	local previousLink = GetLootSlotLink
	GetNumLootItems = function()
		return 2
	end
	GetLootSlotLink = function(index)
		if index == 1 then
			return "|cff9d9d9d|Hitem:30|h[Meat]|h|r"
		end
		return "|cff1eff00|Hitem:40|h[Green Helm]|h|r"
	end
	local items = SK.Session:PendingItems()
	assert(#items == 3, tostring(#items))
	assert(items[1].itemID == 10 and items[1].name == "Sword")
	assert(items[2].itemID == 20 and items[2].name == "Staff")
	assert(items[3].itemID == 40, tostring(items[3] and items[3].itemID))
	GetNumLootItems = previousNum
	GetLootSlotLink = previousLink
	session.waiting = {}
	session.live = nil
	session.pendingRemote = nil
	session.raidId = nil
end)

test("a raider stores the officer pending list", function()
	group.inGroup = true
	group.inRaid = false
	group.leader = false
	group.lootMethod = "master"
	group.lootParty = 2
	group.lootRaid = nil
	applyGroup()
	assert(SK.Session:IsOfficer() == false)
	local session = SK.Saved:Session()
	session.waiting = {}
	session.live = nil
	GetNumLootItems = nil
	GetLootSlotLink = nil
	SK.Session:ApplyPendingMessage("P,10=Sword;20=Staff")
	local items = SK.Session:PendingItems()
	assert(#items == 2, tostring(#items))
	assert(items[1].name == "Sword" and items[2].name == "Staff")
	SK.Session:ApplyPendingMessage("P,")
	assert(#SK.Session:PendingItems() == 0)
	local link = "|cff0070dd|Hitem:770::::::::1:::::::::|h[Razor Axe]|h|r"
	SK.Session:ApplyPendingMessage("P,770=" .. link)
	local linked = SK.Session:PendingItems()
	assert(#linked == 1, tostring(#linked))
	assert(linked[1].link == link, tostring(linked[1].link))
	assert(linked[1].name == "Razor Axe", tostring(linked[1].name))
	assert(linked[1].itemID == 770)
	solo()
end)

test("pending loot sends the item link to raiders", function()
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = nil
	applyGroup()
	local session = SK.Saved:Session()
	session.raidId = "raid-test"
	session.live = nil
	session.pendingRemote = nil
	session.waiting = {}
	for i = 1, 6 do
		local id = 770 + i
		session.waiting[i] = {
			itemID = id,
			name = "Razor Axe " .. i,
			link = "|cff0070dd|Hitem:" .. id .. "::::::::1:::::::::|h[Razor Axe " .. i .. "]|h|r",
			raidId = "raid-test",
		}
	end
	local sent = {}
	local previousChat = C_ChatInfo
	C_ChatInfo = {
		SendAddonMessage = function(_, text)
			table.insert(sent, text)
		end,
	}
	SK.Sync:BroadcastPending()
	assert(#sent >= 2, tostring(#sent))
	for i = 1, #sent do
		assert(string.find(sent[i], "|Hitem:", 1, true), sent[i])
		assert(not string.find(sent[i], "=item:", 1, true), sent[i])
	end
	group.leader = false
	applyGroup()
	assert(SK.Session:IsOfficer() == false)
	session.waiting = {}
	session.live = nil
	GetNumLootItems = nil
	GetLootSlotLink = nil
	for i = 1, #sent do
		SK.Session:ApplyPendingMessage(sent[i])
	end
	local items = SK.Session:PendingItems()
	assert(#items == 6, tostring(#items))
	assert(string.find(items[1].link, "|Hitem:771", 1, true), tostring(items[1].link))
	assert(items[6].name == "Razor Axe 6", tostring(items[6].name))
	C_ChatInfo = previousChat
	solo()
end)

test("awarded loot names who won and how", function()
	SK.History:Append({
		id = "loot-award-ms",
		type = "loot",
		action = "MS",
		name = "Ann",
		detail = "Sword",
		item = "item:1",
		roll = 87,
	})
	SK.History:Append({
		id = "loot-award-de",
		type = "loot",
		action = "Disenchant",
		name = "Bob",
		detail = "Dust",
	})
	SK.History:Append({
		id = "loot-award-move",
		type = "move",
		action = "MS",
		name = "Nope",
	})
	local rows = SK.History:LootAwards()
	assert(rows[1].winner == "Bob" and rows[1].how == "Disenchant", rows[1].winner .. " " .. rows[1].how)
	assert(rows[2].winner == "Ann" and string.find(rows[2].how, "MS", 1, true), rows[2].how)
	assert(rows[2].item == "item:1")
	assert(rows[2].itemID == 1, tostring(rows[2].itemID))
	assert(rows[2].link == "item:1")
end)

test("a new raid hides the previous raid's loot", function()
	solo()
	local session = SK.Saved:Session()
	session.raidId = nil
	session.raidSerial = nil
	session.waiting = {}
	session.live = nil
	GetNumLootItems = nil
	GetLootSlotLink = nil
	local err = SK.Session:Queue("|cff9d9d9d|Hitem:10|h[Old Sword]|h|r")
	assert(not err, err or "")
	local raid = SK.Session:RaidId()
	assert(type(raid) == "string" and raid ~= "", tostring(raid))
	assert(#SK.Session:PendingItems() == 1, tostring(#SK.Session:PendingItems()))
	SK.History:Append({
		id = "raid-loot-old",
		type = "loot",
		action = "OS",
		name = "OldWinner",
		detail = "Old Sword",
		raidId = raid,
		roll = 40,
	})
	assert(#SK.History:LootAwards(raid) == 1)
	err = SK.List:EndRaid()
	assert(not err, err or "")
	assert(SK.Session:RaidId() == nil)
	assert(#SK.History:LootAwards(false) == 0)
	assert(#SK.Session:PendingItems() == 0, "old pending stayed")
	now = now + 1
	err = SK.Session:Queue("|cff1eff00|Hitem:20|h[New Sword]|h|r")
	assert(not err, err or "")
	local nextRaid = SK.Session:RaidId()
	assert(nextRaid ~= raid, nextRaid or "")
	local pending = SK.Session:PendingItems()
	assert(#pending == 1 and pending[1].itemID == 20, tostring(#pending))
	assert(#SK.History:LootAwards(nextRaid) == 0)
	local kept = false
	local all = SK.History:LootAwards()
	for i = 1, #all do
		if all[i].winner == "OldWinner" then
			kept = true
		end
	end
	assert(kept, "history dropped the old award")
	session.waiting = {}
	session.live = nil
	session.raidId = nil
end)

test("gargul roll chat stays quiet while skf is the engine", function()
	solo()
	local sent = {}
	local posted = 0
	Gargul = {
		RollOff = {
			postStartMessage = function()
				posted = posted + 1
			end,
		},
		sendChatMessage = function(_, message)
			table.insert(sent, message)
		end,
	}
	SK.Gargul.engine = "skf"
	SK.Gargul:Install()
	Gargul.RollOff:postStartMessage("item:1", 15, "")
	Gargul:sendChatMessage("You have 15 seconds to roll on [Sword]", "RAID_WARNING")
	Gargul:sendChatMessage("5 seconds to roll", "RAID")
	Gargul:sendChatMessage("Stop your rolls!", "RAID_WARNING")
	Gargul:sendChatMessage("Hello raid", "RAID")
	assert(posted == 0, tostring(posted))
	assert(#sent == 1 and sent[1] == "Hello raid", table.concat(sent, " | "))
	SK.Gargul.engine = "gargul"
	Gargul.RollOff:postStartMessage("item:1", 15, "")
	Gargul:sendChatMessage("5 seconds to roll", "RAID")
	assert(posted == 1, tostring(posted))
	assert(sent[#sent] == "5 seconds to roll", sent[#sent])
	Gargul = nil
	SK.Gargul.engine = nil
	SK.Gargul.announced = false
end)

test("a choice can change until the roll ends and a second same roll stays a duplicate", function()
	clearList()
	add("Ann", "Warrior")
	openLive()
	SK.Session:Respond("Ann", "MS", 10, "roll")
	SK.Session:Respond("Ann", "OS", 90, "change")
	local rows = SK.Session:Live().responses
	assert(#rows == 1, tostring(#rows))
	assert(rows[1].choice == "OS" and rows[1].roll == 90, rows[1].choice .. " " .. tostring(rows[1].roll))
	SK.Session:Respond("Ann", "Pass", nil, "change")
	assert(#rows == 1 and rows[1].choice == "Pass", rows[1].choice)
	SK.Session:Respond("Ann", "Bid", nil, "popup", "2")
	assert(rows[1].choice == "Bid", rows[1].choice)
	SK.Session:Respond("Ann", "MS", 40, "roll")
	assert(#rows == 1 and rows[1].choice == "Bid" and rows[1].roll == 40, "the bid roll was not attached")
	SK.Session:Respond("Ann", "MS", 55, "change")
	assert(#rows == 1 and rows[1].choice == "MS" and rows[1].roll == 55, rows[1].choice .. " " .. tostring(rows[1].roll))
	now = now + 4
	SK.Session:Respond("Ann", "MS", 12, "roll")
	assert(#SK.Session:Live().responses == 2, "a second ms was not a duplicate")
	assert(SK.Session:Live().responses[2].choice == "Duplicate")
	SK.Session:Live().state = "closed"
	SK.Session:Respond("Ann", "OS", 3, "change")
	assert(SK.Session:Live().responses[1].choice == "MS", "a closed roll accepted a change")
	SK.Saved:Session().live = nil
end)

test("a roll still starts when chat is blocked in combat", function()
	local sent = {}
	local previousSend = SendChatMessage
	local previousLock = InCombatLockdown
	local wasGroup = group.inGroup
	local wasRaid = group.inRaid
	group.inGroup = true
	group.inRaid = true
	applyGroup()
	InCombatLockdown = function()
		return true
	end
	SendChatMessage = function()
		error("blocked")
	end
	local session = SK.Saved:Session()
	session.live = nil
	local err = SK.Session:Queue("|cffa335ee|Hitem:19019|h[Thunderfury]|h|r")
	assert(not err, err or "")
	local item = SK.Session:Selected()
	if item and not item.listId then
		local lists = SK.Teams:Lists()
		if lists[1] then
			item.listId = lists[1].id
			item.listName = lists[1].name
		end
	end
	err = SK.Session:Start()
	assert(not err, err or "")
	assert(SK.Session:Live(), "the roll did not start")
	assert(#sent == 0, "chat went out during combat")
	InCombatLockdown = function()
		return false
	end
	SendChatMessage = function(text)
		table.insert(sent, text)
	end
	SK.Events:Fire("PLAYER_REGEN_ENABLED")
	assert(#sent >= 1, "the announcement was dropped")
	assert(string.find(sent[1], "Thunderfury", 1, true), sent[1])
	session.live = nil
	SendChatMessage = previousSend
	InCombatLockdown = previousLock
	group.inGroup = wasGroup
	group.inRaid = wasRaid
	applyGroup()
end)

test("a late roll stays on the list and does not win", function()
	local started = now
	SK.Saved:Session().locked = false
	add("On Time", "Warrior")
	add("Too Late", "Mage")
	add("After Close", "Priest")
	openLive()
	SK.Session:Respond("On Time", "MS", 40, "roll")
	now = now + 120
	SK.Session:Respond("Too Late", "MS", 100, "roll")
	local winner, decision = SK.Session:Chosen()
	assert(winner and winner.name == "On Time", winner and winner.name or "no winner")
	local lateRow
	for i = 1, #decision.ordered do
		if decision.ordered[i].name == "Too Late" then
			lateRow = decision.ordered[i]
		end
	end
	assert(lateRow and lateRow.late, "the late roll was dropped")
	local live = SK.Session:Live()
	live.state = "closed"
	SK.Session:Respond("After Close", "MS", 99, "roll")
	winner, decision = SK.Session:Chosen()
	assert(winner and winner.name == "On Time", winner and winner.name or "no winner")
	local closedLate = false
	for i = 1, #decision.ordered do
		if decision.ordered[i].name == "After Close" then
			closedLate = decision.ordered[i].late and true or false
		end
	end
	assert(closedLate, "a roll after the close was dropped")
	live.state = nil
	SK.Saved:Session().live = nil
	now = started
end)

test("skf roll keeps the corpse slot and loot all gives the rest to you", function()
	solo()
	local session = SK.Saved:Session()
	session.waiting = {}
	session.live = nil
	local sword = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	local staff = "|cffa335ee|Hitem:99|h[Epic Staff]|h|r"
	local given = {}
	local previousNum = GetNumLootItems
	local previousLink = GetLootSlotLink
	local previousType = GetLootSlotType
	local previousGive = GiveMasterLoot
	local previousMaster = IsMasterLooter
	local previousCandidate = GetMasterLootCandidate
	GetLootSlotType = nil
	IsMasterLooter = function()
		return true
	end
	GetNumLootItems = function()
		return 2
	end
	GetLootSlotLink = function(slot)
		if slot == 1 then
			return sword
		end
		return staff
	end
	GetMasterLootCandidate = function(_, index)
		if index == 1 then
			return "Ageous"
		end
		return nil
	end
	GiveMasterLoot = function(slot, candidate)
		table.insert(given, tostring(slot) .. ":" .. tostring(candidate))
	end
	SK.Events:Fire("LOOT_OPENED")
	local opened = {}
	SK.UI = SK.UI or {}
	local previousOpen = SK.UI.Open
	SK.UI.Open = function(_, name)
		table.insert(opened, name)
	end
	local err = SK.Session:RollCorpseSlot(2)
	assert(not err, err or "")
	assert(session.live and session.live.state == "open", "the roll did not start")
	assert(session.live.corpseSlot == 2, tostring(session.live.corpseSlot))
	assert(#session.waiting == 0, "the started item stayed in waiting")
	assert(opened[1] == "rolls", tostring(opened[1]))
	assert(#given == 0, "skf roll looted the item")
	err = SK.Session:RollCorpseSlot(2)
	assert(not err, err or "")
	assert(#session.waiting == 0, "the same corpse slot was queued twice")
	assert(session.live.state == "open", "a second roll replaced the first")
	err = SK.Session:LootAll()
	assert(not err, err or "")
	assert(#given == 1, tostring(#given))
	assert(given[1] == "1:1", given[1] or "")
	assert(#session.waiting == 1, "loot all did not add the item")
	assert(string.find(session.waiting[1].link, "item:12345", 1, true), session.waiting[1].link or "")
	local countLoot = GetNumLootItems
	GetNumLootItems = function()
		return 0
	end
	local pending = SK.Session:PendingItems()
	local kept = false
	for i = 1, #pending do
		if pending[i].itemID == 12345 then
			kept = true
		end
	end
	assert(kept, "loot all dropped the item from the loot window")
	GetNumLootItems = countLoot
	given = {}
	local handed = SK.Trade:GiveMasterLoot(session.live, "Ageous")
	assert(handed, "the corpse slot was not given")
	assert(given[1] == "2:1", given[1] or "")
	SK.Events:Fire("LOOT_CLOSED")
	session.waiting = {}
	session.live = nil
	SK.UI.Open = previousOpen
	GetNumLootItems = previousNum
	GetLootSlotLink = previousLink
	GetLootSlotType = previousType
	GiveMasterLoot = previousGive
	IsMasterLooter = previousMaster
	GetMasterLootCandidate = previousCandidate
	solo()
end)

test("loot all keeps threshold items on waiting after the corpse is empty", function()
	solo()
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "master"
	applyGroup()
	local session = SK.Saved:Session()
	session.waiting = {}
	session.live = nil
	session.raidId = nil
	SK.Settings:Get().autoAdd = false
	local previousThreshold = GetLootThreshold
	local previousNum = GetNumLootItems
	local previousLink = GetLootSlotLink
	local previousType = GetLootSlotType
	local previousGive = GiveMasterLoot
	local previousMaster = IsMasterLooter
	local previousCandidate = GetMasterLootCandidate
	GetLootThreshold = function()
		return 2
	end
	IsMasterLooter = function()
		return true
	end
	GetLootSlotType = nil
	local open = true
	local grey = "|cff9d9d9d|Hitem:1|h[Grey Scrap]|h|r"
	local green = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	local epic = "|cffa335ee|Hitem:99|h[Epic Staff]|h|r"
	GetNumLootItems = function()
		if open then
			return 3
		end
		return 0
	end
	GetLootSlotLink = function(slot)
		if not open then
			return nil
		end
		if slot == 1 then
			return grey
		end
		if slot == 2 then
			return green
		end
		return epic
	end
	GetMasterLootCandidate = function(_, index)
		if index == 1 then
			return "Ageous"
		end
		return nil
	end
	GiveMasterLoot = function()
	end
	SK.Events:Fire("LOOT_OPENED")
	local shown = SK.Session:PendingItems()
	local ids = {}
	for i = 1, #shown do
		ids[shown[i].itemID] = true
	end
	assert(ids[12345] and ids[99] and not ids[1], "the open corpse ignored the loot threshold")
	local err = SK.Session:LootAll()
	assert(not err, err or "")
	assert(#session.waiting == 2, tostring(#session.waiting))
	open = false
	SK.Events:Fire("LOOT_SLOT_CLEARED", 1)
	SK.Events:Fire("LOOT_SLOT_CLEARED", 2)
	SK.Events:Fire("LOOT_SLOT_CLEARED", 3)
	SK.Events:Fire("CHAT_MSG_LOOT", "You receive loot: " .. green .. ".")
	SK.Events:Fire("CHAT_MSG_LOOT", "You receive loot: " .. epic .. ".")
	shown = SK.Session:PendingItems()
	ids = {}
	for i = 1, #shown do
		ids[shown[i].itemID] = true
	end
	assert(#shown == 2 and ids[12345] and ids[99] and not ids[1], "loot all dropped the pending items")
	assert(#session.waiting == 2, "the bag loot line added them again")
	SK.Events:Fire("LOOT_CLOSED")
	session.waiting = {}
	session.live = nil
	session.raidId = nil
	SK.Settings:Get().autoAdd = true
	GetLootThreshold = previousThreshold
	GetNumLootItems = previousNum
	GetLootSlotLink = previousLink
	GetLootSlotType = previousType
	GiveMasterLoot = previousGive
	IsMasterLooter = previousMaster
	GetMasterLootCandidate = previousCandidate
	applyGroup()
	solo()
end)

test("an item slot picks that list and a manual pick stays", function()
	resetWorld()
	local mainId = SK.Teams:ListId()
	assert(not SK.Teams:AddList("Weapons"))
	assert(not SK.Teams:DraftAddSlot("Weapon"))
	assert(not SK.Teams:Save())
	local previous = SK.Item.Slot
	SK.Item.Slot = function()
		return "Weapon"
	end
	local item = { itemID = 19019, name = "Thunderfury" }
	SK.Teams:Assign(item)
	assert(item.listName == "Weapons", item.listName or "no list")
	item.listPick = true
	item.listId = mainId
	local mainName = nil
	local lists = SK.Teams:Lists()
	for i = 1, #lists do
		if lists[i].id == mainId then
			mainName = lists[i].name
		end
	end
	item.listName = mainName
	SK.Teams:Assign(item)
	assert(item.listId == mainId, "the manual list was replaced")
	assert(item.listName == mainName, item.listName or "no list")
	SK.Item.Slot = function()
		return "Head"
	end
	local helm = { itemID = 1, name = "Crown" }
	SK.Teams:Assign(helm)
	assert(helm.listId == mainId, helm.listName or "no list")
	SK.Item.Slot = previous
end)

test("position changes follow every list or the selected list", function()
	resetWorld()
	assert(not SK.List:AddCore("Ann", "Warrior", "Present"))
	assert(not SK.List:AddCore("Bob", "Mage", "Present"))
	assert(not SK.List:AddCore("Cal", "Priest", "Present"))
	local mainId = SK.Teams:ListId()
	assert(not SK.Teams:AddList("Weapons", mainId))
	local weaponsId
	local team = SK.Teams:Team()
	for id, list in pairs(team.lists) do
		if list.name == "Weapons" then
			weaponsId = id
		end
	end
	assert(weaponsId, "the weapons list was not created")
	local shown = SK.Saved:List()
	for i = 1, #shown do
		if shown[i].name == "Ann" then
			shown[i].position = 3
		elseif shown[i].name == "Bob" then
			shown[i].position = 2
		elseif shown[i].name == "Cal" then
			shown[i].position = 1
		end
	end
	SK.Teams:Flush()
	assert(not SK.Teams:SelectList(mainId))
	local function pos(listId, name)
		local stored = SK.Teams:Team().lists[listId]
		return stored.pos[string.lower(name)]
	end
	assert(pos(mainId, "Ann") == 1, "main Ann")
	assert(pos(weaponsId, "Ann") == 3, "weapons Ann")
	local err = SK.Teams:Nudge("Ann", 1, nil)
	assert(not err, err or "")
	assert(pos(mainId, "Ann") == 2, "Ann did not move on the main list")
	assert(pos(mainId, "Bob") == 1, "Bob did not swap on the main list")
	assert(pos(weaponsId, "Ann") == 3, "Ann moved past the bottom of weapons")
	err = SK.Teams:Nudge("Cal", 1, weaponsId)
	assert(not err, err or "")
	assert(pos(weaponsId, "Cal") == 2, "Cal did not move on weapons")
	assert(pos(weaponsId, "Bob") == 1, "Bob did not swap on weapons")
	assert(pos(mainId, "Cal") == 3, "the main list moved with a single-list nudge")
	local mainAnn = pos(mainId, "Ann")
	err = SK.Teams:Nudge("Ann", 1, weaponsId)
	assert(not err, err or "")
	assert(pos(weaponsId, "Ann") == 3, "Ann left the bottom of weapons")
	assert(pos(mainId, "Ann") == mainAnn, "a single-list nudge changed the other list")
	err = SK.Teams:SendBottom("Bob", nil)
	assert(not err, err or "")
	assert(pos(mainId, "Bob") == 3, "Bob did not go to the bottom of the main list")
	assert(pos(mainId, "Ann") == 1, "main positions did not close up")
	assert(pos(weaponsId, "Bob") == 3, "Bob did not go to the bottom of weapons")
	assert(pos(weaponsId, "Cal") == 1, "weapons positions did not close up")
	SK.Session:LockRaid()
	err = SK.Teams:Nudge("Ann", 1, nil)
	assert(err and string.find(err, "locked", 1, true), tostring(err))
	SK.Session:UnlockRaid()
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	group.lootMethod = nil
	applyGroup()
	err = SK.Teams:Nudge("Ann", -1, nil)
	assert(err == "Officer only", tostring(err))
	err = SK.Teams:SendBottom("Ann", weaponsId)
	assert(err == "Officer only", tostring(err))
	solo()
end)

test("an older addon version warns on load and a newer one warns you", function()
	assert(SK.Sync.CompareVersion("0.4.10", "0.4.9") == 1, "numeric version order")
	assert(SK.Sync.CompareVersion("0.4", "0.4.0") == 0, "missing parts count as zero")
	assert(SK.Sync.CompareVersion("nope", "0.4.1") == nil)
	local lines = {}
	local previous = print
	print = function(text)
		table.insert(lines, tostring(text))
	end
	SK.Sync:ResetVersionCheck()
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "U,0.4.0", "RAID", "Ann")
	assert(#lines == 1, tostring(#lines))
	assert(string.find(lines[1], "Ann is running Suicide Kings Forever 0.4.0", 1, true), lines[1])
	assert(string.find(lines[1], "This copy is " .. SK.VERSION, 1, true), lines[1])
	lines = {}
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "U,0.4.0", "RAID", "Ann")
	assert(#lines == 0, "the same old version warned twice")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "U," .. SK.VERSION, "RAID", "Bob")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "U," .. SK.VERSION, "RAID", "Ageous")
	assert(#lines == 0, "the same version or our own message warned")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "U,0.10.0", "RAID", "Taught Rootbloom-Realm")
	assert(#lines == 1, tostring(#lines))
	assert(string.find(lines[1], "your Suicide Kings Forever is " .. SK.VERSION, 1, true), lines[1])
	assert(string.find(lines[1], "Taught Rootbloom is running 0.10.0", 1, true), lines[1])
	lines = {}
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "U," .. SK.VERSION, "RAID", "Cal")
	assert(#lines == 0, "an older newer version warned again")
	print = previous
	local sent = {}
	local previousChat = C_ChatInfo
	C_ChatInfo = {
		SendAddonMessage = function(prefix, text)
			table.insert(sent, prefix .. " " .. text)
		end,
	}
	group.inGroup = true
	group.inRaid = true
	applyGroup()
	SK.Sync.pending = false
	SK.Sync:Request()
	local found = false
	for i = 1, #sent do
		if sent[i] == SK.PREFIX .. " U," .. SK.VERSION then
			found = true
		end
	end
	assert(found, "load did not announce " .. tostring(sent[1]))
	C_ChatInfo = previousChat
	solo()
end)

test("a named bid shows in the roll even when the speaker is only a first name", function()
	clearList()
	add("Taught Rootbloom", "Druid")
	add("Taught Ironfist", "Warrior")
	add("Ageous Stabstrong", "Warrior")
	openLive()
	SK.Events:Fire("CHAT_MSG_RAID", "Taught Rootbloom Bids position 2", "Taught")
	local live = SK.Session:Live()
	assert(#live.responses == 1, tostring(#live.responses))
	assert(live.responses[1].name == "Taught Rootbloom", tostring(live.responses[1].name))
	assert(live.responses[1].choice == "Bid")
	local _, decision = SK.Session:Chosen()
	local shown = false
	for i = 1, #decision.ordered do
		if decision.ordered[i].name == "Taught Rootbloom" and decision.ordered[i].choice == "Bid" then
			shown = true
		end
	end
	assert(shown, "the bid was left off the roll")
	live.state = "closed"
	local previous = SK.Roster.Members
	SK.Roster.Members = function()
		return {
			{ name = "Taught Rootbloom", class = "Druid" },
			{ name = "Taught Ironfist", class = "Warrior" },
			{ name = "Ageous Stabstrong", class = "Warrior" },
		}
	end
	local missing = SK.Session:AbsentRolls()
	SK.Roster.Members = previous
	local absent = {}
	for i = 1, #missing do
		absent[missing[i].name] = missing[i].noRoll
	end
	assert(absent["Taught Ironfist"], "a raider who did not roll was skipped")
	assert(absent["Ageous Stabstrong"], "the other raider who did not roll was skipped")
	assert(not absent["Taught Rootbloom"], "the bidder was listed as no roll")
	live.state = nil
	SK.Saved:Session().live = nil
end)

test("the first raid announcement is a raid warning and later lines stay in raid", function()
	clearList()
	add("Ann", "Warrior")
	local sent = {}
	local previousSend = SendChatMessage
	local wasGroup = group.inGroup
	local wasRaid = group.inRaid
	group.inGroup = true
	group.inRaid = true
	applyGroup()
	SendChatMessage = function(text, channel)
		table.insert(sent, (channel or "") .. ":" .. text)
	end
	local session = SK.Saved:Session()
	session.live = nil
	local err = SK.Session:Queue("|cffa335ee|Hitem:19019|h[Thunderfury]|h|r")
	assert(not err, err or "")
	local item = SK.Session:Selected()
	if item and not item.listId then
		local lists = SK.Teams:Lists()
		if lists[1] then
			item.listId = lists[1].id
			item.listName = lists[1].name
			item.listPick = true
		end
	end
	err = SK.Session:Start()
	assert(not err, err or "")
	assert(string.sub(sent[1] or "", 1, 12) == "RAID_WARNING", tostring(sent[1]))
	local live = SK.Session:Live()
	live.endsAt = time() + 3
	live.said = {}
	SK.Session:Tick()
	assert(string.sub(sent[#sent] or "", 1, 5) == "RAID:", tostring(sent[#sent]))
	SendChatMessage = previousSend
	group.inGroup = wasGroup
	group.inRaid = wasRaid
	applyGroup()
	session.live = nil
end)

test("auto roster builds the main list from the group", function()
	clearList()
	assert(SK.Teams:Lists()[1].name == "Main List", SK.Teams:Lists()[1].name)
	local previous = SK.Roster.Members
	local wasGroup = group.inGroup
	group.inGroup = true
	group.inRaid = false
	applyGroup()
	SK.Roster.Members = function()
		return {
			bob = { name = "Bob", class = "Mage" },
			ann = { name = "Ann", class = "Warrior" },
		}
	end
	local err = SK.List:TakeGroup()
	assert(not err, err or "")
	local core = SK.List:Core()
	assert(#core == 2, tostring(#core))
	assert(core[1].name == "Ann" and core[2].name == "Bob", core[1].name .. " " .. core[2].name)
	assert(core[1].position == nil, "auto roster assigned a position")
	SK.Roster.Members = previous
	group.inGroup = wasGroup
	applyGroup()
	clearList()
end)

test("auto roster text is the raid names and classes, one per line", function()
	local previousNum = GetNumGroupMembers
	local previousInfo = GetRaidRosterInfo
	local wasGroup = group.inGroup
	local wasRaid = group.inRaid
	group.inGroup = true
	group.inRaid = true
	applyGroup()
	GetNumGroupMembers = function()
		return 2
	end
	GetRaidRosterInfo = function(index)
		if index == 1 then
			return "Zed", nil, nil, nil, "Mage", "MAGE"
		end
		return "Ann", nil, nil, nil, "Warrior", "WARRIOR"
	end
	assert(SK.Roster:PasteText() == "Ann Warrior\nZed Mage", SK.Roster:PasteText())
	solo()
	assert(SK.Roster:PasteText() == "", SK.Roster:PasteText())
	local rows, errors = SK.Rules.Placement.ParseCSV("Ageous Stabstrong Rogue\nTaught Rootbloom Druid")
	assert(#errors == 0, table.concat(errors, " "))
	assert(#rows == 2, tostring(#rows))
	assert(rows[1].name == "Ageous Stabstrong" and rows[1].class == "Rogue", rows[1].name .. " " .. rows[1].class)
	assert(rows[2].name == "Taught Rootbloom" and rows[2].class == "Druid", rows[2].name .. " " .. rows[2].class)
	clearList()
	local normalized, err = SK.Rules.Placement.Normalize(rows)
	assert(normalized, err or "normalize failed")
	err = SK.List:ReplaceCore(normalized)
	assert(not err, err or "")
	local core = SK.List:Core()
	assert(#core == 2, tostring(#core))
	assert(core[1].name == "Ageous Stabstrong" and core[1].class == "Rogue", core[1].name)
	assert(core[2].name == "Taught Rootbloom" and core[2].class == "Druid", core[2].name)
	local people = SK.Teams:People()
	local sawAgeous = false
	local sawTaught = false
	for i = 1, #people do
		if people[i].name == "Ageous Stabstrong" and not people[i].pug then
			sawAgeous = true
		end
		if people[i].name == "Taught Rootbloom" and not people[i].pug then
			sawTaught = true
		end
	end
	assert(sawAgeous and sawTaught, "the pasted names were not imported")
	GetNumGroupMembers = previousNum
	GetRaidRosterInfo = previousInfo
	group.inGroup = wasGroup
	group.inRaid = wasRaid
	applyGroup()
end)

test("continue replaces the team with the roster box and drops the previous people", function()
	clearList()
	add("Ann", "Warrior", "Present")
	local ann = SK.List:Find("Ann")
	ann.hold = false
	ann.rolls = "Bid, MS, OS"
	SK.Teams:Flush()
	local err = SK.List:AddPug("Ageous Stabstrong", "Rogue")
	assert(not err, err or "")
	err = SK.List:AddPug("Taught Rootbloom", "Druid")
	assert(not err, err or "")
	local rows = {
		{ name = "Ageous Stabstrong", class = "Rogue", position = nil, pug = false },
		{ name = "Taught Rootbloom", class = "Druid", position = nil, pug = false },
	}
	err = SK.List:ReplaceRoster(rows)
	assert(not err, err or "")
	local list = SK.Saved:List()
	assert(#list == 2, tostring(#list))
	assert(SK.List:Find("Ann") == nil)
	local ageous = SK.List:Find("Ageous Stabstrong")
	local taught = SK.List:Find("Taught Rootbloom")
	assert(ageous and ageous.pug ~= true, "Ageous stayed a pug")
	assert(taught and taught.pug ~= true, "Taught stayed a pug")
	local copies = 0
	for i = 1, #list do
		if list[i].name == "Ageous Stabstrong" or list[i].name == "Taught Rootbloom" then
			copies = copies + 1
		end
	end
	assert(copies == 2, tostring(copies))
end)

test("a cancelled popup roll does not record the late dice line", function()
	clearList()
	add("Ageous", "Warrior")
	openLive()
	SK.Chat:RollFor("MS")
	SK.Chat:CancelPendingRoll()
	SK.Session:Respond("Ageous", "Pass", nil, "popup")
	SK.Events:Fire("CHAT_MSG_SYSTEM", "You rolls 47 (1-100).")
	local live = SK.Session:Live()
	assert(#live.responses == 1, tostring(#live.responses))
	assert(live.responses[1].choice == "Pass", live.responses[1].choice)
	assert(live.responses[1].roll == nil)
end)

test("a raider keeps only teams and lists they are on", function()
	clearList()
	local err = SK.Teams:AddTeam("Other Team")
	assert(not err, err or "")
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	group.lootMethod = nil
	applyGroup()
	assert(SK.Session:IsOfficer() == false)
	local keptLocal = SK.Teams:TeamId()
	local function row(name, class, position)
		return "#P," .. SK.Sync.EncodeRow({
			name = name,
			class = class,
			position = position,
			status = "Present",
			pug = false,
			rolls = "Bid, MS, OS",
			hold = false,
		})
	end
	SK.Teams:ApplyPieces({
		"#T,alpha,Alpha,0",
		"#L,main,Main List,1",
		row("Ageous", "Warrior", 1),
		row("Ann", "Mage", 2),
		"#L,weapons,Weapons,0",
		row("Thrall", "Shaman", 1),
		"#T,beta,Beta,0",
		"#L,beta-main,Main List,1",
		row("Jaina", "Mage", 1),
	}, false, true)
	local saw = {}
	local catalog = SK.Teams:Catalog()
	for i = 1, #catalog do
		saw[catalog[i].id] = true
	end
	assert(saw.alpha, "the team the raider is on was dropped")
	assert(not saw.beta, "a team in the snapshot that the raider is not on stayed")
	assert(saw[keptLocal], "a team the snapshot did not mention was deleted")
	SK.Teams:SelectTeam("alpha")
	local lists = SK.Teams:Lists()
	assert(#lists == 1, tostring(#lists) .. " " .. (lists[1] and lists[1].name or ""))
	assert(lists[1].id == "main", lists[1].name)
	assert(SK.Teams:Team().people.thrall == nil, "weapons raider stayed on the team")
	assert(SK.Teams:Team().people.ageous ~= nil)
	assert(SK.Teams:Team().people.ann ~= nil)
	solo()
end)


test("an addon response is recorded for the sender only", function()
	clearList()
	add("Thrall", "Shaman")
	add("Bob", "Mage")
	openLive()
	SK.Session:Respond("Thrall", "MS", 10, "roll")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "R,Bid,100,Thrall,1", "RAID", "Bob")
	local live = SK.Session:Live()
	local thrall
	local bob
	for i = 1, #live.responses do
		if live.responses[i].name == "Thrall" then
			thrall = live.responses[i]
		elseif live.responses[i].name == "Bob" then
			bob = live.responses[i]
		end
	end
	assert(thrall and thrall.choice == "MS" and thrall.roll == 10, "Thrall's roll was replaced")
	assert(bob and bob.choice == "Bid" and bob.roll == 100, "the sender's bid was not recorded")
	live.responses = {}
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "R,OS,55,,0", "RAID", "Bob-Realm")
	assert(#live.responses == 1, tostring(#live.responses))
	assert(live.responses[1].name == "Bob", tostring(live.responses[1].name))
	assert(live.responses[1].choice == "OS" and live.responses[1].roll == 55)
end)

test("chat cannot give someone else or an unseeded raider a bid position", function()
	clearList()
	add("Ann", "Warrior")
	add("Thrall", "Shaman")
	SK.List:Find("Ann").position = nil
	SK.List:Find("Thrall").position = 2
	SK.Teams:Flush()
	openLive()
	local function responses()
		return SK.Session:Live().responses
	end
	local channels = { "CHAT_MSG_RAID", "CHAT_MSG_PARTY", "CHAT_MSG_WHISPER" }
	for i = 1, #channels do
		SK.Session:Live().responses = {}
		SK.Events:Fire(channels[i], "Thrall Bids position 1", "Ann")
		assert(#responses() == 1, channels[i] .. " " .. tostring(#responses()))
		assert(responses()[1].name == "Ann", channels[i] .. " " .. tostring(responses()[1].name))
		assert(responses()[1].position == nil, channels[i] .. " position " .. tostring(responses()[1].position))
		assert(responses()[1].unseeded == true)
	end
	SK.Session:Live().responses = {}
	SK.Events:Fire("CHAT_MSG_RAID", "Ghost Bids position 1", "Ghost")
	assert(#responses() == 0, "an unknown name took a position")
	SK.Events:Fire("CHAT_MSG_WHISPER", "Ghost Bids position 1", "Ghost")
	assert(#responses() == 0, "a whisper gave an unknown name a position")
	SK.Events:Fire("CHAT_MSG_RAID", "Ann Bids position 9", "Ann")
	assert(#responses() == 1, tostring(#responses()))
	assert(responses()[1].name == "Ann")
	assert(responses()[1].choice == "Bid")
	assert(responses()[1].position == nil, tostring(responses()[1].position))
	SK.Session:Live().responses = {}
	SK.Events:Fire("CHAT_MSG_PARTY", "Thrall Bids position 1", "Thrall")
	assert(responses()[1].name == "Thrall", tostring(responses()[1].name))
	assert(responses()[1].position == 2, tostring(responses()[1].position))
end)

test("a raider snapshot does not delete teams the payload omits", function()
	clearList()
	add("Ageous", "Warrior")
	local home = SK.Teams:TeamId()
	local err = SK.Teams:AddTeam("Spare")
	assert(not err, err or "")
	local spare = SK.Teams:TeamId()
	assert(spare ~= home)
	local function row(name, class)
		return "#P," .. SK.Sync.EncodeRow({
			name = name,
			class = class,
			position = 1,
			status = "Present",
			pug = false,
			rolls = "Bid, MS, OS",
			hold = false,
		})
	end
	SK.Teams:ApplyPieces({
		"#T," .. home .. ",Home,0",
		"#L,mainlist,Main List,1",
		row("Ageous", "Warrior"),
		"#T,outsider,Outsider,0",
		"#L,out,Main List,1",
		row("Jaina", "Mage"),
	}, false, true)
	local saw = {}
	local catalog = SK.Teams:Catalog()
	for i = 1, #catalog do
		saw[catalog[i].id] = true
	end
	assert(saw[home], "the raider's team was dropped")
	assert(saw[spare], "a team the payload did not mention was deleted")
	assert(not saw.outsider, "a team the raider is not on was added")
	SK.Teams:SelectTeam(spare)
	SK.Teams:ApplyPieces({
		"#T," .. spare .. ",Spare,0",
		"#L,sparelist,Main List,1",
		row("Jaina", "Mage"),
	}, false, true)
	saw = {}
	catalog = SK.Teams:Catalog()
	for i = 1, #catalog do
		saw[catalog[i].id] = true
	end
	assert(not saw[spare], "a mentioned team the raider is not on stayed")
	assert(saw[home], "an unmentioned team was deleted with the other")
	assert(SK.Teams:TeamId() ~= spare, "the view stayed on a removed team")
end)

test("list and history messages apply only from the master looter", function()
	clearList()
	add("Ageous", "Warrior")
	add("Ann", "Mage")
	local home = SK.Teams:TeamId()
	local err = SK.Teams:AddTeam("Spare")
	assert(not err, err or "")
	local spare = SK.Teams:TeamId()
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	group.lootMethod = "master"
	group.lootParty = nil
	group.lootRaid = 2
	applyGroup()
	local previousInfo = GetRaidRosterInfo
	GetRaidRosterInfo = function(index)
		if index == 2 then
			return "Thrall"
		end
		return "Ann"
	end
	assert(SK.Session:IsOfficer() == false)
	assert(SK.Session:SenderIsOfficer("Thrall") == true)
	assert(SK.Session:SenderIsOfficer("Bob") == false)
	local before = SK.Settings:Get().timer
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "G,below,44,5", "RAID", "Bob")
	assert(SK.Settings:Get().timer == before, "a raider changed the timer")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "G,below,44,5", "RAID", "Thrall")
	assert(SK.Settings:Get().timer == 44, tostring(SK.Settings:Get().timer))
	SK.Saved:Session().live = nil
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "V,open,99,,,Sword", "RAID", "Bob")
	assert(SK.Session:Live() == nil, "a raider opened a roll")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "V,open,99,,,Sword", "RAID", "Thrall")
	assert(SK.Session:Live() and SK.Session:Live().state == "open", "the master looter roll was ignored")
	SK.Saved:Session().blocked = {}
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "J,1,Ann", "RAID", "Bob")
	assert(not (SK.Saved:Session().blocked and SK.Saved:Session().blocked.ann), "a raider blocked a join")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "J,1,Ann", "RAID", "Thrall")
	assert(SK.Saved:Session().blocked and SK.Saved:Session().blocked.ann, "the master looter block was ignored")
	local count = #SK.History:Events()
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "H|forged-roll|loot|MS|Ann|x|1|||0", "RAID", "Bob")
	assert(#SK.History:Events() == count, "a raider wrote history")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "H|ml-roll|loot|MS|Ann|x|1|||0", "RAID", "Thrall")
	assert(#SK.History:Events() == count + 1, "the master looter history was ignored")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "D,ml-roll", "RAID", "Bob")
	local marked = false
	for i = 1, #SK.History:Events() do
		local event = SK.History:Events()[i]
		if event.id == "ml-roll" and event.delivered then
			marked = true
		end
	end
	assert(not marked, "a raider marked loot delivered")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "D,ml-roll", "RAID", "Thrall")
	marked = false
	for i = 1, #SK.History:Events() do
		local event = SK.History:Events()[i]
		if event.id == "ml-roll" and event.delivered then
			marked = true
		end
	end
	assert(marked, "the master looter delivery was ignored")
	local row = "#P," .. SK.Sync.EncodeRow({
		name = "Ageous",
		class = "Warrior",
		position = 1,
		status = "Present",
		pug = false,
		rolls = "Bid, MS, OS",
		hold = false,
	})
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "B,9,1,1,0,#T,evilteam,Evil,0;#L,evillist,Main,1;" .. row, "RAID", "Bob")
	local saw = {}
	local catalog = SK.Teams:Catalog()
	for i = 1, #catalog do
		saw[catalog[i].id] = true
	end
	assert(not saw.evilteam, "a raider replaced the teams")
	assert(saw[spare] and saw[home], "a raider deleted a local team")
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "B,8,1,1,0,#T," .. home .. ",Home,0;#L,mainlist,Main,1;" .. row, "RAID", "Thrall")
	saw = {}
	catalog = SK.Teams:Catalog()
	for i = 1, #catalog do
		saw[catalog[i].id] = true
	end
	assert(saw[home], "the master looter team was not applied")
	assert(saw[spare], "a team missing from the master looter payload was deleted")
	GetRaidRosterInfo = previousInfo
	SK.Saved:Session().live = nil
	SK.Settings:Get().timer = before
	solo()
end)

test("a holder stops last place and the people under that holder stay contiguous", function()
	local placed = {
		{ name = "Cal", position = 1 },
		{ name = "Ann", position = 2 },
		{ name = "Bob", position = 3, hold = true },
		{ name = "Dee", position = 4 },
	}
	local moved = SK.Rules.Placement.BidDrop(placed, "Cal", { "Cal" }, "last")
	local byName = {}
	for i = 1, #moved do
		byName[moved[i].name] = moved[i].position
	end
	assert(byName.Ann == 1, tostring(byName.Ann))
	assert(byName.Cal == 2, tostring(byName.Cal))
	assert(byName.Bob == 3, tostring(byName.Bob))
	assert(byName.Dee == 4, tostring(byName.Dee))
	clearList()
	add("Ann", "Warrior")
	add("Bob", "Mage")
	add("Cal", "Priest")
	SK.List:Find("Ann").position = 1
	SK.List:Find("Bob").position = 3
	SK.List:Find("Cal").position = 4
	SK.List:Find("Bob").hold = true
	SK.List:SortInPlace()
	assert(SK.List:Find("Ann").position == 1, tostring(SK.List:Find("Ann").position))
	assert(SK.List:Find("Bob").position == 2, tostring(SK.List:Find("Bob").position))
	assert(SK.List:Find("Cal").position == 3, tostring(SK.List:Find("Cal").position))
	local rows = SK.Rules.Placement.ParseCSV("1\tAnn\tWarrior\n2\tBob\tMage\n3\tCal\tPriest\n")
	local normalized = SK.Rules.Placement.Normalize(rows)
	assert(normalized, "closed list was rejected")
end)

test("a chat bid rolls when a pug is in the raid", function()
	clearList()
	add("Ann", "Warrior")
	add("Ageous", "Warrior")
	local err = SK.List:AddPug("Fill", "Mage")
	assert(not err, err or "")
	SK.List:Find("Ann").position = 1
	SK.List:Find("Ageous").position = 2
	SK.Teams:Flush()
	local restore = raidRoster({
		{ name = "Ann" },
		{ name = "Ageous" },
		{ name = "Fill" },
	})
	assert(SK.Session:PugInRaid() == true)
	openLive()
	local rolled
	local previousRoll = RandomRoll
	RandomRoll = function(low, high)
		rolled = { low = low, high = high }
	end
	local previousName = UnitName
	UnitName = function(unit)
		if unit == "npc" then
			return "Ann"
		end
		return "Ann"
	end
	group.leader = false
	applyGroup()
	assert(SK.Session:IsOfficer() ~= true)
	SK.Events:Fire("CHAT_MSG_RAID", "bid", "Ann")
	assert(rolled and rolled.low == 1 and rolled.high == 100, "speaker did not roll")
	assert(#SK.Session:Live().responses == 0, "roll-less bid was recorded")
	UnitName = function()
		return "Ageous"
	end
	group.leader = true
	applyGroup()
	SK.Chat:CancelPendingRoll()
	rolled = nil
	SK.Events:Fire("CHAT_MSG_RAID", "bid", "Ageous")
	assert(rolled and rolled.high == 100, "officer bid did not roll")
	assert(#SK.Session:Live().responses == 0, "officer recorded a bid before the roll")
	SK.Events:Fire("CHAT_MSG_SYSTEM", "Ageous rolls 88 (1-100).")
	local live = SK.Session:Live()
	assert(#live.responses == 1, tostring(#live.responses))
	assert(live.responses[1].choice == "Bid", tostring(live.responses[1].choice))
	assert(live.responses[1].roll == 88, tostring(live.responses[1].roll))
	assert(live.responses[1].position == 2, tostring(live.responses[1].position))
	SK.Session:Respond("Fill", "MS", 40, "roll")
	local decision = SK.Session:Decision()
	assert(decision and decision.winner and decision.winner.name == "Ageous", decision and decision.winner and decision.winner.name)
	RandomRoll = previousRoll
	UnitName = previousName
	SK.Chat:CancelPendingRoll()
	restore()
end)

test("a cancelled trade is not delivered when the item returns to another slot", function()
	clearList()
	local session = SK.Saved:Session()
	session.needsTrade = {
		{
			id = "trade-1",
			winner = "Ann",
			name = "Sword",
			link = "item:12345",
			itemID = 12345,
		},
	}
	local slots = {
		[0] = {
			[1] = { link = "item:12345", count = 1 },
		},
	}
	local tradeSlots = {}
	local cursor = nil
	local previousName = UnitName
	local previousNum = GetContainerNumSlots
	local previousLink = GetContainerItemLink
	local previousInfo = GetContainerItemInfo
	local previousCursor = CursorHasItem
	local previousPickup = PickupContainerItem
	local previousTrade = GetTradePlayerItemLink
	local previousClick = ClickTradeButton
	UnitName = function(unit)
		if unit == "npc" then
			return "Ann"
		end
		return "Ageous"
	end
	GetContainerNumSlots = function(bag)
		if bag == 0 then
			return 4
		end
		return 0
	end
	GetContainerItemLink = function(bag, slot)
		local row = slots[bag] and slots[bag][slot]
		return row and row.link
	end
	GetContainerItemInfo = function(bag, slot)
		local row = slots[bag] and slots[bag][slot]
		if not row then
			return nil
		end
		return row.link, row.count, false
	end
	CursorHasItem = function()
		return cursor ~= nil
	end
	PickupContainerItem = function(bag, slot)
		local row = slots[bag] and slots[bag][slot]
		if row and not cursor then
			cursor = row
			slots[bag][slot] = nil
			return
		end
		if cursor and not row then
			slots[bag] = slots[bag] or {}
			slots[bag][slot] = cursor
			cursor = nil
		end
	end
	GetTradePlayerItemLink = function(index)
		return tradeSlots[index]
	end
	ClickTradeButton = function(index)
		if cursor then
			tradeSlots[index] = cursor.link
			cursor = nil
		end
	end
	SK.Events:Fire("TRADE_SHOW")
	assert(slots[0][1] == nil, "item stayed in the original slot")
	assert(#session.needsTrade == 1)
	slots[0][3] = { link = "item:12345", count = 1 }
	tradeSlots[1] = nil
	SK.Events:Fire("TRADE_REQUEST_CANCEL")
	SK.Events:Fire("TRADE_CLOSED")
	assert(#session.needsTrade == 1, "cancelled trade was delivered")
	SK.Events:Fire("TRADE_SHOW")
	SK.Events:Fire("TRADE_ACCEPT_UPDATE", 1, 1)
	slots[0][3] = nil
	tradeSlots[1] = nil
	SK.Events:Fire("TRADE_CLOSED")
	assert(#session.needsTrade == 0, "completed trade stayed in needs trade")
	UnitName = previousName
	GetContainerNumSlots = previousNum
	GetContainerItemLink = previousLink
	GetContainerItemInfo = previousInfo
	CursorHasItem = previousCursor
	PickupContainerItem = previousPickup
	GetTradePlayerItemLink = previousTrade
	ClickTradeButton = previousClick
	SK.Saved:Character()
end)

test("history opacity minimap and layout stay on this character", function()
	local previousName = UnitName
	local previousRealm = GetRealmName
	GetRealmName = function()
		return "Realm"
	end
	UnitName = function()
		return "Ann", "Smith"
	end
	SK.Saved:Character()
	SK.History:Clear()
	SK.Settings:Get().opacity = 0.25
	SK.Settings:SetMinimapShown(false)
	SK.Saved:Character().minimapAngle = 40
	SK.Saved:Character().layout.main = { point = "LEFT", x = 12, y = 4 }
	SKDB.layout = SK.Saved:Character().layout
	assert(SK.History:Append({ type = "loot", action = "MS", name = "Ann" }) == true)
	UnitName = function()
		return "Bob", "Jones"
	end
	SK.Saved:Character()
	assert(#SK.History:Events() == 0, "bob saw ann history")
	assert(math.abs(SK.Settings:Get().opacity - 0.95) < 0.001, tostring(SK.Settings:Get().opacity))
	assert(SK.Settings:Get().minimapShown ~= false)
	assert(SK.Saved:Character().minimapAngle == nil)
	assert(SK.Saved:Character().layout.main == nil)
	assert(SK.History:Append({ type = "loot", action = "OS", name = "Bob" }) == true)
	SK.History:Clear()
	assert(#SK.History:Events() == 0)
	UnitName = function()
		return "Ann", "Smith"
	end
	SK.Saved:Character()
	assert(#SK.History:Events() == 1, tostring(#SK.History:Events()))
	assert(SK.History:Events()[1].name == "Ann")
	assert(math.abs(SK.Settings:Get().opacity - 0.25) < 0.001, tostring(SK.Settings:Get().opacity))
	assert(SK.Settings:Get().minimapShown == false)
	assert(SK.Saved:Character().minimapAngle == 40)
	assert(SKDB.layout.main and SKDB.layout.main.x == 12, tostring(SKDB.layout.main and SKDB.layout.main.x))
	UnitName = previousName
	GetRealmName = previousRealm
	SK.Saved:Character()
end)

test("locking a long raid paces addon messages", function()
	resetWorld()
	for i = 1, 24 do
		add("Raider" .. i, "Warrior")
	end
	group.inGroup = true
	group.inRaid = true
	group.leader = true
	group.lootMethod = "group"
	applyGroup()
	local previousInfo = GetRaidRosterInfo
	local previousNum = GetNumGroupMembers
	GetRaidRosterInfo = nil
	GetNumGroupMembers = nil
	local sent = {}
	local previous = C_ChatInfo
	C_ChatInfo = {
		SendAddonMessage = function()
		end,
	}
	local drain = 0
	while SK.Sync:Pump(0.3) > 0 and drain < 400 do
		drain = drain + 1
	end
	C_ChatInfo = {
		SendAddonMessage = function(_, text)
			table.insert(sent, text)
		end,
	}
	local err = SK.Session:LockRaid()
	assert(not err, err or "")
	local immediate = #sent
	assert(immediate > 0, "lock sent nothing")
	assert(immediate <= 4, "burst " .. tostring(immediate))
	local guard = 0
	while true do
		local before = #sent
		local left = SK.Sync:Pump(0.3)
		local took = #sent - before
		assert(took <= 1, "pump sent " .. tostring(took))
		guard = guard + 1
		assert(guard < 400, "pump did not finish")
		if left == 0 then
			break
		end
	end
	local history = 0
	local snapshot = 0
	for i = 1, #sent do
		if string.sub(sent[i], 1, 2) == "H|" then
			history = history + 1
		elseif string.sub(sent[i], 1, 2) == "B," then
			snapshot = snapshot + 1
		end
	end
	assert(history == 24, tostring(history))
	assert(snapshot >= 1, "missing team snapshot")
	assert(#sent > immediate, "nothing was paced")
	C_ChatInfo = previous
	GetRaidRosterInfo = previousInfo
	GetNumGroupMembers = previousNum
	SK.Session:Unlock()
	solo()
end)

test("debug lines stay in memory and out of saved variables", function()
	local opens = 0
	local previousOpen = io.open
	io.open = function(...)
		opens = opens + 1
		return previousOpen(...)
	end
	SKDB.debugLog = { "kept from a previous session" }
	SK.Debug.lines = {}
	SK.Debug:AttachSaved()
	assert(SKDB.debugLog == nil, "saved debug log was kept")
	assert(#SK.Debug.lines == 0, "saved debug lines were loaded back")
	SK.Debug.on = false
	SK.Debug:Line("Test", "ping", "one")
	SK.Debug:Line("Test", "ping", "two")
	assert(SKDB.debugLog == nil, "a debug line was saved")
	assert(#SK.Debug.lines == 2, tostring(#SK.Debug.lines))
	assert(string.find(SK.Debug.lines[2], "two", 1, true), SK.Debug.lines[2])
	for i = 1, 450 do
		SK.Debug:Line("Test", "cap", tostring(i))
	end
	assert(#SK.Debug.lines == 400, tostring(#SK.Debug.lines))
	assert(SKDB.debugLog == nil, "the capped log was saved")
	assert(opens == 0, "debug opened a log file")
	assert(not string.find(SK.Debug:Status(), "Projects", 1, true), SK.Debug:Status())
	io.open = previousOpen
end)

test("a failed master loot give can still auto-queue that slot", function()
	solo()
	group.lootMethod = "master"
	applyGroup()
	local session = SK.Saved:Session()
	session.waiting = {}
	session.live = nil
	local previousAuto = SK.Settings:Get().autoAdd
	SK.Settings:Get().autoAdd = true
	local green = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	local slots = {}
	local previousNum = GetNumLootItems
	local previousLink = GetLootSlotLink
	local previousType = GetLootSlotType
	local previousGive = GiveMasterLoot
	GetLootSlotType = nil
	GetNumLootItems = function()
		return #slots
	end
	GetLootSlotLink = function(slot)
		return slots[slot]
	end
	local function useSlots(list)
		slots = {}
		for i = 1, #list do
			slots[i] = list[i]
		end
	end
	local function openCorpse()
		SK.Events:Fire("LOOT_CLOSED")
		SK.Events:Fire("LOOT_OPENED")
	end
	local ok, err = pcall(function()
		session.waiting = {}
		useSlots({ green })
		GiveMasterLoot = function()
			error("give failed")
		end
		openCorpse()
		local gave, giveErr = pcall(GiveMasterLoot, 1, 1)
		assert(not gave, "the failed give was swallowed")
		assert(giveErr, "missing give error")
		SK.Events:Fire("LOOT_SLOT_CLEARED", 1)
		assert(#session.waiting == 1, "an errored give blocked the later queue")

		session.waiting = {}
		useSlots({ green })
		GiveMasterLoot = function()
		end
		openCorpse()
		GiveMasterLoot(1, 1)
		SK.Events:Fire("LOOT_SLOT_CLEARED", 1)
		assert(#session.waiting == 1, "a give that left the item blocked the later queue")

		session.waiting = {}
		useSlots({ green })
		GiveMasterLoot = function(slot)
			table.remove(slots, slot)
		end
		openCorpse()
		GiveMasterLoot(1, 1)
		SK.Events:Fire("LOOT_SLOT_CLEARED", 1)
		assert(#session.waiting == 0, "a successful give was auto-queued")

		session.waiting = {}
		useSlots({ green, green })
		GiveMasterLoot = function(slot)
			table.remove(slots, slot)
		end
		openCorpse()
		GiveMasterLoot(1, 1)
		SK.Events:Fire("LOOT_SLOT_CLEARED", 1)
		assert(#session.waiting == 0, "giving one of two identical items was auto-queued")
	end)
	session.waiting = {}
	session.live = nil
	SK.Settings:Get().autoAdd = previousAuto
	GetNumLootItems = previousNum
	GetLootSlotLink = previousLink
	GetLootSlotType = previousType
	GiveMasterLoot = previousGive
	SK.Events:Fire("LOOT_CLOSED")
	solo()
	if not ok then
		error(err, 0)
	end
end)

test("ending the raid clears waiting, needs trade, and the live item", function()
	clearList()
	add("Ann", "Warrior")
	local err = SK.List:AddPug("Fill", "Mage")
	assert(not err, err or "")
	err = SK.Session:LockRaid()
	assert(not err, err or "")
	local session = SK.Saved:Session()
	session.plus = { ann = 2 }
	session.waiting = {
		{ id = "w1", link = "item:1", name = "Sword" },
	}
	session.needsTrade = {
		{ id = "t1", link = "item:2", name = "Staff", winner = "Ann" },
	}
	session.live = { state = "open", name = "Ring", link = "item:3" }
	session.selected = "w1"
	assert(SK.Session:TeamIsLocked() == true)
	err = SK.List:EndRaid()
	assert(not err, err or "")
	assert(not SK.List:Find("Fill"), "pug stayed")
	assert(SK.List:Find("Ann"), "core was dropped")
	assert(SK.Session:TeamIsLocked() ~= true)
	assert(session.plus == nil, "plus counts stayed")
	assert(#SK.Session:Waiting() == 0, "waiting stayed")
	assert(#SK.Session:NeedsTrade() == 0, "needs trade stayed")
	assert(SK.Session:Live() == nil, "live item stayed")
	assert(session.selected == nil, "the waiting selection stayed")
end)

local function choiceNames(list)
	local copy = {}
	for i = 1, #list do
		copy[i] = list[i]
	end
	table.sort(copy)
	return table.concat(copy, ",")
end

test("choices are bid ms os pass for both seeding branches", function()
	local seeded = { status = "Present", position = 1 }
	local open = { status = "Present" }
	local expected = "Bid,MS,OS,Pass"
	assert(choiceNames(SK.Rules.Priority.Choices(seeded, true)) == expected, choiceNames(SK.Rules.Priority.Choices(seeded, true)))
	assert(choiceNames(SK.Rules.Priority.Choices(seeded, false)) == expected, choiceNames(SK.Rules.Priority.Choices(seeded, false)))
	assert(choiceNames(SK.Rules.Priority.Choices(open, true)) == expected, choiceNames(SK.Rules.Priority.Choices(open, true)))
	assert(choiceNames(SK.Rules.Priority.Choices(open, false)) == expected, choiceNames(SK.Rules.Priority.Choices(open, false)))
	local blocked = { "Bench", "Absent", "No-call/no-show" }
	for i = 1, #blocked do
		local row = { status = blocked[i], position = 1 }
		assert(#SK.Rules.Priority.Choices(row, true) == 0, blocked[i])
		assert(#SK.Rules.Priority.Choices(row, false) == 0, blocked[i])
	end
end)

test("decide prefers the better bid and leaves passes and loose bids out", function()
	local decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Bid", position = 4 },
		{ name = "Bob", choice = "Bid", position = 2 },
		{ name = "Cal", choice = "Bid" },
		{ name = "Dee", choice = "Pass" },
	}, false, nil)
	assert(decision.winner and decision.winner.name == "Bob", decision.winner and decision.winner.name or "no winner")
	decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "Pass" },
		{ name = "Bob", choice = "OS", roll = 8 },
	}, false, nil)
	assert(decision.winner and decision.winner.name == "Bob", decision.winner and decision.winner.name or "no winner")
	decision = SK.Rules.Priority.Decide({
		{ name = "Ann", choice = "MS", roll = 40, position = 1 },
		{ name = "Bob", choice = "MS", roll = 40, position = 3 },
	}, false, nil)
	assert(decision.winner == nil, decision.winner and decision.winner.name or "")
	assert(decision.tie and decision.tie.tier == "MS", decision.tie and decision.tie.tier or "no tie")
	assert(#decision.tie.names == 2, tostring(decision.tie and #decision.tie.names))
end)

test("bid drop down swaps with the next name and stops on a hold", function()
	local function placed()
		return {
			{ name = "Ann", position = 1 },
			{ name = "Bob", position = 2 },
			{ name = "Cal", position = 3, hold = true },
		}
	end
	local function byName(moved)
		local map = {}
		for i = 1, #moved do
			map[moved[i].name] = moved[i].position
		end
		return map
	end
	local moved = SK.Rules.Placement.BidDrop(placed(), "Ann", {}, "down")
	local spot = byName(moved)
	assert(spot.Ann == 2 and spot.Bob == 1 and spot.Cal == 3, "ann " .. tostring(spot.Ann))
	moved = SK.Rules.Placement.BidDrop(placed(), "Bob", {}, "down")
	spot = byName(moved)
	assert(spot.Ann == 1 and spot.Bob == 2 and spot.Cal == 3, "bob " .. tostring(spot.Bob))
	local last = {
		{ name = "Ann", position = 1 },
		{ name = "Bob", position = 2 },
	}
	moved = SK.Rules.Placement.BidDrop(last, "Bob", {}, "down")
	spot = byName(moved)
	assert(spot.Ann == 1 and spot.Bob == 2, "last " .. tostring(spot.Bob))
	local missing = { { name = "Ann", position = 1 } }
	moved = SK.Rules.Placement.BidDrop(missing, "Nobody", {}, "last")
	assert(moved == missing, "an unknown winner was rewritten")
end)

test("drop no-calls moves a no-call down and leaves the last name", function()
	solo()
	local nocallMode, nocallSteps = SK.Settings:StatusRule("No-call/no-show")
	local absentMode, absentSteps = SK.Settings:StatusRule("Absent")
	local benchMode, benchSteps = SK.Settings:StatusRule("Bench")
	SK.Settings:SetStatusRule("No-call/no-show", "demote", 2)
	SK.Settings:SetStatusRule("Absent", "hold", 1)
	SK.Settings:SetStatusRule("Bench", "raise", 1)
	local rows = {
		{ name = "Ann", position = 1, status = "Present", pug = false },
		{ name = "Bob", position = 2, status = "No-call/no-show", pug = false },
		{ name = "Cal", position = 3, status = "Present", pug = false },
		{ name = "Dee", position = 4, status = "Absent", pug = false },
		{ name = "Eve", position = 5, status = "Bench", pug = false },
		{ name = "Fill", position = 6, status = "Pug/fill", pug = true },
	}
	local notes = SK.Rules.Reconcile.DropNoCalls(rows)
	local spot = {}
	for i = 1, #rows do
		spot[rows[i].name] = rows[i].position
	end
	assert(spot.Ann == 1, tostring(spot.Ann))
	assert(spot.Cal == 2, tostring(spot.Cal))
	assert(spot.Dee == 3, tostring(spot.Dee))
	assert(spot.Bob == 4, tostring(spot.Bob))
	assert(spot.Eve == 5, tostring(spot.Eve))
	assert(spot.Fill == 6, tostring(spot.Fill))
	assert(notes.bob == "Down 2", tostring(notes.bob))
	assert(notes.dee == nil and notes.eve == nil and notes.fill == nil, "someone else was noted")
	local last = {
		{ name = "Ann", position = 1, status = "Present" },
		{ name = "Bob", position = 2, status = "No-call/no-show" },
	}
	notes = SK.Rules.Reconcile.DropNoCalls(last)
	assert(last[1].position == 1 and last[2].position == 2, "the last no-call moved")
	assert(notes.bob == "Stays last", tostring(notes.bob))
	SK.Settings:SetStatusRule("No-call/no-show", nocallMode, nocallSteps)
	SK.Settings:SetStatusRule("Absent", absentMode, absentSteps)
	SK.Settings:SetStatusRule("Bench", benchMode, benchSteps)
end)

test("windows can read settings before saved variables load", function()
	local previous = SKDB
	SKDB = nil
	local settings = SK.Saved:Settings()
	assert(settings.timer == 15, tostring(settings.timer))
	assert(settings.modernUI == true)
	assert(SK.Settings:Get().opacity == 0.95, tostring(SK.Settings:Get().opacity))
	assert(SK.Settings:Get().minimapShown == true)
	local row = SK.Saved:Character()
	assert(type(row.history) == "table" and type(row.history.events) == "table")
	assert(type(row.layout) == "table")
	assert(row.opacity == 0.95)
	assert(row.minimapShown == true)
	assert(SK.Saved:History() == row.history)
	assert(type(SK.Saved:List()) == "table")
	assert(type(SK.Saved:Session().waiting) == "table")
	assert(SKDB == nil, "saved variables were created before they loaded")
	SKDB = previous
	SK.Saved:Character()
end)

test("a secret instance kind does not keep the away ticker in the raid", function()
	solo()
	local session = SK.Saved:Session()
	session.raidSawGroup = nil
	session.locked = false
	local previous = GetInstanceInfo
	GetInstanceInfo = function()
		return "Karazhan", "raid"
	end
	issecretvalue = function(value)
		return value == "raid"
	end
	SK.Session:CheckAway()
	assert(session.raidSawGroup ~= true, "a secret instance kind counted as a raid")
	issecretvalue = nil
	GetInstanceInfo = previous
	solo()
end)

test("a secret character name does not fail the away check", function()
	solo()
	local session = SK.Saved:Session()
	session.raidSawGroup = true
	session.raidOfficer = "Ageous"
	session.locked = true
	session.awaySince = nil
	local previous = UnitName
	UnitName = function()
		return "Ageous"
	end
	issecretvalue = function(value)
		return value == "Ageous"
	end
	SK.Session:CheckAway()
	assert(session.awaySince == nil, "a secret name was compared")
	UnitName = previous
	issecretvalue = nil
	session.raidSawGroup = nil
	session.raidOfficer = nil
	session.locked = false
	solo()
end)

test("a secret master looter flag does not make you the officer", function()
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	group.lootMethod = nil
	applyGroup()
	local secret = {}
	local previous = IsMasterLooter
	IsMasterLooter = function()
		return secret
	end
	issecretvalue = function(value)
		return value == secret
	end
	assert(SK.Session:IsOfficer() == false, "a secret master looter flag counted")
	IsMasterLooter = previous
	issecretvalue = nil
	solo()
end)

test("a secret loot method does not make you the master looter", function()
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	applyGroup()
	local previousMaster = IsMasterLooter
	local previousMethod = GetLootMethod
	local previousParty = C_PartyInfo
	IsMasterLooter = nil
	C_PartyInfo = nil
	GetLootMethod = function()
		return "master", 0, nil
	end
	issecretvalue = function(value)
		return value == "master"
	end
	assert(SK.Session:IsOfficer() == false, "a secret loot method counted")
	IsMasterLooter = previousMaster
	GetLootMethod = previousMethod
	C_PartyInfo = previousParty
	issecretvalue = nil
	solo()
end)

test("a secret loot link is skipped and the next slot is kept", function()
	solo()
	local secret = {}
	local green = "|cff1eff00|Hitem:12345|h[Green Sword]|h|r"
	local previousNum = GetNumLootItems
	local previousLink = GetLootSlotLink
	local previousType = GetLootSlotType
	GetNumLootItems = function()
		return 2
	end
	GetLootSlotLink = function(slot)
		if slot == 1 then
			return secret
		end
		return green
	end
	GetLootSlotType = nil
	LOOT_SLOT_ITEM = nil
	issecretvalue = function(value)
		return value == secret
	end
	local items = SK.Session:PendingItems()
	local found = false
	for i = 1, #items do
		if items[i].itemID == 12345 then
			found = true
		end
	end
	assert(found, "the plain loot slot was dropped")
	issecretvalue = nil
	GetNumLootItems = previousNum
	GetLootSlotLink = previousLink
	GetLootSlotType = previousType
	solo()
end)

test("a secret item and equip slot do not throw", function()
	local secret = {}
	issecretvalue = function(value)
		return value == secret or value == "INVTYPE_HEAD"
	end
	local info = SK.Item.Describe(secret)
	assert(info.name == nil and info.itemID == nil, "a secret item was read")
	local previous = C_Item
	C_Item = {
		GetItemInfo = function()
			return "Helm", "link", 4, nil, nil, nil, nil, nil, "INVTYPE_HEAD"
		end,
	}
	assert(SK.Item.Slot(99) == nil, tostring(SK.Item.Slot(99)))
	C_Item = previous
	issecretvalue = nil
end)

test("a secret class token is not a class name", function()
	issecretvalue = function(value)
		return value == "Warrior" or value == "WARRIOR"
	end
	assert(SK.ClassName("Warrior") == nil, tostring(SK.ClassName("Warrior")))
	group.inGroup = true
	group.inRaid = true
	applyGroup()
	local previousNum = GetNumGroupMembers
	local previousInfo = GetRaidRosterInfo
	GetNumGroupMembers = function()
		return 1
	end
	GetRaidRosterInfo = function()
		return "Ann", nil, nil, nil, "Warrior", "WARRIOR"
	end
	local members = SK.Roster:Members()
	assert(members.ann and members.ann.class == "", tostring(members.ann and members.ann.class))
	issecretvalue = nil
	GetNumGroupMembers = previousNum
	GetRaidRosterInfo = previousInfo
	solo()
end)

test("a secret sender does not drop the rest of an addon message", function()
	group.inGroup = true
	group.inRaid = true
	group.leader = false
	group.lootMethod = "group"
	applyGroup()
	assert(SK.Session:IsOfficer() == false, "the raider was treated as the officer")
	local secret = {}
	issecretvalue = function(value)
		return value == secret
	end
	local session = SK.Saved:Session()
	session.pendingRemote = nil
	session.waiting = {}
	SK.Events:Fire("CHAT_MSG_ADDON", SK.PREFIX, "P,10=Sword", "RAID", secret)
	local items = SK.Session:PendingItems()
	local found = false
	for i = 1, #items do
		if items[i].itemID == 10 then
			found = true
		end
	end
	assert(found, "the addon message was dropped")
	issecretvalue = nil
	session.pendingRemote = nil
	solo()
end)

test("GiveMasterLoot stays in place when hooksecurefunc is missing", function()
	local previousHook = hooksecurefunc
	hooksecurefunc = nil
	local marker = function()
	end
	local previousGive = GiveMasterLoot
	GiveMasterLoot = marker
	SK.Events:Fire("LOOT_OPENED")
	assert(GiveMasterLoot == marker, "GiveMasterLoot was replaced")
	GiveMasterLoot = previousGive
	hooksecurefunc = previousHook
end)

test("a secret loot quality is not compared", function()
	local gray = "|cff9d9d9d|Hitem:99|h[Gray]|h|r"
	local previous = GetLootSlotInfo
	GetLootSlotInfo = function()
		return nil, nil, nil, 4, nil
	end
	issecretvalue = function(value)
		return value == 4
	end
	assert(SK.Session:MeetsLootThreshold(gray, 1) == false, "a secret quality passed the threshold")
	GetLootSlotInfo = previous
	issecretvalue = nil
end)

test("modern ui stays off only after the checkbox saves off", function()
	local previous = SKDB
	SKDB = { settings = { timer = 15 } }
	SK.Saved:Init()
	assert(SKDB.settings.modernUI == true, "a missing checkbox saved classic")
	SKDB.settings.modernUI = false
	SK.Saved:Init()
	assert(SKDB.settings.modernUI == false, "an unchecked box was turned back on")
	SK.Settings:Reset()
	assert(SK.Settings:Get().modernUI == true, "reset left classic on")
	SKDB = previous
end)

if failed > 0 then
	report(tostring(failed) .. " failed")
	os.exit(1)
end
report("all passed")
