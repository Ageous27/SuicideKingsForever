SK = SK or {}
SK.Preselect = SK.Preselect or {}

local picked = {}

local VALID = {
	Bid = true,
	Roll = true,
	MS = true,
	OS = true,
	Pass = true,
}

function SK.Preselect:Choices()
	return { "Bid", "Roll", "MS", "OS", "Pass" }
end

local function itemID(value)
	if type(value) == "number" then
		return value
	end
	if type(value) ~= "string" then
		return nil
	end
	return tonumber(string.match(value, "item:(%d+)"))
end

function SK.Preselect:ItemID(value)
	if type(value) == "table" then
		return itemID(value.itemID) or itemID(value.link) or itemID(value.raw)
	end
	return itemID(value)
end

local function rowFor(id)
	id = itemID(id)
	if not id then
		return nil, nil
	end
	return picked[id], id
end

function SK.Preselect:Get(id)
	local row = rowFor(id)
	return row and row.choice or nil
end

local function liveOpen()
	if not SK.Session or not SK.Session.Live then
		return nil
	end
	local live = SK.Session:Live()
	if type(live) ~= "table" then
		return nil
	end
	if live.state ~= "open" and live.state ~= "rolloff" then
		return nil
	end
	if time() > (live.endsAt or 0) then
		return nil
	end
	return live
end

local function liveKey(live)
	if type(live) ~= "table" then
		return nil
	end
	if type(live.nonce) == "string" and live.nonce ~= "" then
		return live.nonce
	end
	if live.endsAt and live.endsAt ~= 0 then
		return tostring(SK.Preselect:ItemID(live) or "") .. ":" .. tostring(live.endsAt)
	end
	return nil
end

function SK.Preselect:Set(id, choice)
	local _, stored = rowFor(id)
	if not stored or not VALID[choice] then
		return nil
	end
	local live = liveOpen()
	local nonce = nil
	if live and self:ItemID(live) == stored then
		nonce = liveKey(live)
	end
	picked[stored] = { choice = choice, nonce = nonce }
	return choice
end

function SK.Preselect:ForLive(live)
	if type(live) ~= "table" then
		return nil
	end
	local row, id = rowFor(self:ItemID(live))
	if not row or not id then
		return nil
	end
	local key = liveKey(live)
	if row.nonce and key and row.nonce ~= key then
		return nil
	end
	return row.choice
end
