SK = SK or {}
SK.Saved = SK.Saved or {}

local DEFAULTS = {
	list = {},
	settings = {
		bidDrop = "last",
		listBid = "last",
		listMS = "none",
		listOS = "none",
		timer = 15,
		countdown = 5,
		disenchanter = "",
		autoAdd = true,
		autoQuality = 2,
		announceBoss = false,
		opacity = 0.95,
		benchMode = "raise",
		benchSteps = 1,
		absentMode = "hold",
		absentSteps = 1,
		nocallMode = "demote",
		nocallSteps = 1,
		awayMinutes = 10,
		minimapShown = true,
		modernUI = true,
	},
	history = {
		events = {},
		ids = {},
	},
	session = {
		seeding = false,
		waiting = {},
		needsTrade = {},
	},
	layout = {},
}

local function fill(dst, src)
	for key, value in pairs(src) do
		if type(value) == "table" then
			if type(dst[key]) ~= "table" then
				dst[key] = {}
			end
			fill(dst[key], value)
		elseif dst[key] == nil then
			dst[key] = value
		end
	end
end

local boundKey = nil
local beforeLoad = nil

local function beforeSaved()
	if beforeLoad then
		return beforeLoad
	end
	local history = { events = {}, ids = {} }
	local layout = {}
	local settings = {}
	for key, value in pairs(DEFAULTS.settings) do
		settings[key] = value
	end
	beforeLoad = {
		list = {},
		settings = settings,
		history = history,
		session = {
			seeding = false,
			waiting = {},
			needsTrade = {},
		},
		layout = layout,
		character = {
			history = history,
			layout = layout,
			minimapAngle = nil,
			opacity = 0.95,
			minimapShown = true,
		},
	}
	return beforeLoad
end

local function characterKey()
	local readName = UnitNameUnmodified or UnitName
	local name, second
	if readName then
		name, second = readName("player")
	end
	local full = ""
	if SK.PersonName then
		full = SK.PersonName(name, second)
	elseif type(name) == "string" then
		full = name
	end
	if full == "" then
		full = "unknown"
	end
	local realm = ""
	if GetRealmName then
		local ok, got = pcall(GetRealmName)
		if ok and type(got) == "string" then
			realm = got
		end
	end
	if realm ~= "" then
		return full .. "-" .. realm
	end
	return full
end

function SK.Saved:Character()
	if type(SKDB) ~= "table" then
		return beforeSaved().character
	end
	if type(SKDB.characters) ~= "table" then
		SKDB.characters = {}
	end
	local key = characterKey()
	local row = SKDB.characters[key]
	if not row then
		row = {
			history = { events = {}, ids = {} },
			layout = {},
			minimapAngle = nil,
			opacity = nil,
			minimapShown = nil,
		}
		if not SKDB.perCharacter then
			if type(SKDB.history) == "table" then
				row.history = SKDB.history
			end
			if type(SKDB.layout) == "table" then
				row.layout = SKDB.layout
			end
			if type(SKDB.minimapAngle) == "number" then
				row.minimapAngle = SKDB.minimapAngle
			end
			if type(SKDB.settings) == "table" then
				row.opacity = SKDB.settings.opacity
				row.minimapShown = SKDB.settings.minimapShown
			end
			SKDB.history = { events = {}, ids = {} }
			SKDB.perCharacter = true
		end
		SKDB.characters[key] = row
	end
	if type(row.history) ~= "table" then
		row.history = { events = {}, ids = {} }
	end
	if type(row.history.events) ~= "table" then
		row.history.events = {}
	end
	if type(row.history.ids) ~= "table" then
		row.history.ids = {}
	end
	if type(row.layout) ~= "table" then
		row.layout = {}
	end
	if boundKey ~= key then
		boundKey = key
		SKDB.layout = row.layout
		if type(row.minimapAngle) == "number" then
			SKDB.minimapAngle = row.minimapAngle
		end
	end
	return row
end

function SK.Saved:Init()
	if type(SKDB) ~= "table" then
		SKDB = {}
	end
	fill(SKDB, DEFAULTS)
	self:Character()
	if SK.Teams then
		SK.Teams:Ensure()
	end
	if SK.List then
		SK.List:RebuildIndex()
	end
	if SK.Session then
		SK.Session:RefreshSeeding()
	end
	if SK.Debug then
		SK.Debug:AttachSaved()
		SK.Debug:Line("Saved", "loaded", tostring(#SKDB.list) .. " rows")
	end
	if SK.Events then
		SK.Events:Fire("SK_READY")
	end
end

function SK.Saved:List()
	if type(SKDB) ~= "table" then
		return beforeSaved().list
	end
	return SKDB.list
end

function SK.Saved:Settings()
	if type(SKDB) ~= "table" then
		return beforeSaved().settings
	end
	return SKDB.settings
end

function SK.Saved:History()
	return self:Character().history
end

function SK.Saved:Session()
	if type(SKDB) ~= "table" then
		return beforeSaved().session
	end
	return SKDB.session
end
