SK = SK or {}

function SK.Secret(value)
	return type(issecretvalue) == "function" and issecretvalue(value) and true or false
end

SK.TITLE = "Suicide Kings Forever"
SK.VERSION = "0.9.1"
SK.PREFIX = "SKF1"

SK.CLASSES = {
	"Warrior",
	"Paladin",
	"Hunter",
	"Rogue",
	"Priest",
	"Mage",
	"Warlock",
	"Druid",
	"Shaman",
}

SK.CLASS_FILE = {
	Warrior = "WARRIOR",
	Paladin = "PALADIN",
	Hunter = "HUNTER",
	Rogue = "ROGUE",
	Priest = "PRIEST",
	Mage = "MAGE",
	Warlock = "WARLOCK",
	Druid = "DRUID",
	Shaman = "SHAMAN",
}

function SK.Trim(text)
	if SK.Secret(text) or not text then
		return ""
	end
	return (tostring(text):gsub("^%s+", ""):gsub("%s+$", ""))
end

function SK.ClassName(text)
	if SK.Secret(text) then
		return nil
	end
	local key = string.lower(SK.Trim(text))
	if key == "" then
		return nil
	end
	for i = 1, #SK.CLASSES do
		if string.lower(SK.CLASSES[i]) == key then
			return SK.CLASSES[i]
		end
	end
	return nil
end

function SK.SurnameSeparator()
	local consts = Constants and Constants.CharacterNameSeparatorConsts
	local sep = consts and consts.CHARACTERNAME_SURNAME_SEPARATOR
	if type(sep) ~= "string" or sep == "" then
		return " "
	end
	return sep
end

function SK.HasSurname(name)
	if SK.Secret(name) or type(name) ~= "string" then
		return false
	end
	return string.find(name, SK.SurnameSeparator(), 1, true) and true or false
end

function SK.FirstName(name)
	if SK.Secret(name) or type(name) ~= "string" or name == "" then
		return ""
	end
	local sep = SK.SurnameSeparator()
	local at = string.find(name, sep, 1, true)
	if at and at > 1 then
		return string.sub(name, 1, at - 1)
	end
	return string.match(name, "^(%S+)") or name
end

function SK.PersonName(name, second)
	if type(issecretvalue) == "function" and (issecretvalue(name) or issecretvalue(second)) then
		return ""
	end
	if type(name) ~= "string" then
		return ""
	end
	local realm = ""
	if GetRealmName then
		local ok, got = pcall(GetRealmName)
		if ok and type(got) == "string" then
			realm = got
		end
	end
	local sep = SK.SurnameSeparator()
	local full = name
	if not string.find(full, sep, 1, true) then
		local first, rest = string.match(full, "^([^%-]+)%-(.+)$")
		if first and rest then
			local surname, tail = string.match(rest, "^([^%-]+)%-(.+)$")
			if rest == realm then
				full = first
			elseif surname and tail == realm then
				full = first .. sep .. surname
			else
				full = first .. sep .. rest
			end
		end
	else
		local before = string.match(full, "^([^%-]+)")
		if before and string.find(before, sep, 1, true) then
			full = before
		elseif realm ~= "" and string.sub(full, -(#realm + 1)) == "-" .. realm then
			full = string.sub(full, 1, #full - #realm - 1)
		end
	end
	if type(second) == "string" and second ~= "" and second ~= realm and not string.find(full, sep, 1, true) then
		full = full .. sep .. second
	end
	return SK.Trim(full)
end

function SK.ShortName(name)
	if type(issecretvalue) == "function" and issecretvalue(name) then
		return ""
	end
	return SK.PersonName(name)
end

function SK.Print(text)
	print("|cffd4af37SKF|r " .. tostring(text))
end
