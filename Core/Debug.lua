SK = SK or {}
SK.Debug = SK.Debug or {}

SK.Debug.on = false
SK.Debug.lines = {}

local MAX_LINES = 400

local function trim(list)
	while #list > MAX_LINES do
		table.remove(list, 1)
	end
end

function SK.Debug:AttachSaved()
	if type(SKDB) == "table" then
		SKDB.debugLog = nil
	end
end

function SK.Debug:Line(module, event, detail)
	local stamp = date and date("%Y-%m-%d %H:%M:%S") or ""
	local text = string.format("%s %s %s %s", stamp, tostring(module), tostring(event), tostring(detail or ""))
	table.insert(self.lines, text)
	trim(self.lines)
	if type(SKDB) == "table" then
		SKDB.debugLog = nil
	end
	if self.on then
		SK.Print(text)
	end
end

function SK.Debug:Dump()
	if #self.lines == 0 then
		SK.Print("debug log is empty")
		return
	end
	local startAt = math.max(1, #self.lines - 40)
	for i = startAt, #self.lines do
		SK.Print(self.lines[i])
	end
end

function SK.Debug:Status()
	return #self.lines .. " lines kept in memory"
end
