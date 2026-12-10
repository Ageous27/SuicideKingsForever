SK = SK or {}
SK.Gargul = SK.Gargul or {}

local hooked = false
local wasMaster = false
local failureHooked = false
local hookedApi = nil
local retries = 0

local function lootIsMaster()
	if C_PartyInfo and C_PartyInfo.GetLootMethod and Enum and Enum.LootMethod then
		local ok, method = pcall(C_PartyInfo.GetLootMethod)
		if ok and method == Enum.LootMethod.Masterlooter then
			return true
		end
	end
	if GetLootMethod then
		return GetLootMethod() == "master"
	end
	return false
end

function SK.Gargul:Api()
	local GL = _G.Gargul
	if type(GL) ~= "table" or type(GL.RollOff) ~= "table" then
		return nil
	end
	return GL
end

function SK.Gargul:Loaded()
	if self:Api() then
		return true
	end
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Gargul") then
		return true
	end
	if IsAddOnLoaded and IsAddOnLoaded("Gargul") then
		return true
	end
	return false
end

function SK.Gargul:UseGargul()
	return self.engine == "gargul"
end

function SK.Gargul:HideForeignRoller()
	return self.engine == "skf"
end

function SK.Gargul:BlockGargulClicks()
	return self.engine == "skf" or self.asking and true or false
end

function SK.Gargul:BlockRollOff()
	local session = SK.Saved and SK.Saved:Session()
	return session and session.blockGargul and true or false
end

function SK.Gargul:BlockMasterLooter()
	return self.engine == "skf" or self:BlockRollOff()
end

function SK.Gargul:CloseMasterLooter()
	local GL = self:Api()
	if not GL or not GL.MasterLooterUI or not GL.MasterLooterUI.close then
		return
	end
	pcall(function()
		GL.MasterLooterUI:close()
	end)
end

function SK.Gargul:SuppressMasterLooter()
	local GL = self:Api()
	local ui = GL and GL.MasterLooterUI
	if type(ui) == "table" and type(ui.closeReopenMasterLooterUIButton) == "function" then
		pcall(function()
			ui:closeReopenMasterLooterUIButton()
		end)
	end
	self:CloseMasterLooter()
	self:HideItemHotkeys()
	if self:HideForeignRoller() then
		self:HideTradeTimers()
	end
end

function SK.Gargul:MasterLooterReady()
	local GL = self:Api()
	local ui = GL and GL.MasterLooterUI
	if type(ui) ~= "table" or not GL.Interface or type(GL.Interface.get) ~= "function" then
		return false
	end
	local ok, button = pcall(GL.Interface.get, GL.Interface, ui, "Button.Start")
	return ok and button and true or false
end

function SK.Gargul:HideTradeTimers()
	local GL = self:Api()
	local overview = GL and GL.Interface and GL.Interface.TradeTime and GL.Interface.TradeTime.Overview
	if type(overview) == "table" and type(overview.close) == "function" then
		pcall(function()
			overview:close()
		end)
	end
	local frame = _G["Gargul.Interface.TradeTime.Overview.Window"]
	if frame and frame.Hide then
		frame:Hide()
	end
end

function SK.Gargul:HideItemHotkeys()
	local GL = self:Api()
	local legend = GL and GL.Interface and GL.Interface.ShortcutKeysLegend
	if type(legend) ~= "table" or type(legend.close) ~= "function" then
		return
	end
	pcall(function()
		legend:close()
	end)
end

function SK.Gargul:SetBlockRollOff(enabled)
	local session = SK.Saved and SK.Saved:Session()
	if not session then
		return
	end
	session.blockGargul = (enabled == true or enabled == 1) and true or nil
	if session.blockGargul then
		self:CloseMasterLooter()
	end
end

local wrappedDraw = nil
local wrappedReopen = nil
local wrappedWidgets = nil
local wrappedLegend = nil
local wrappedStartMessage = nil
local wrappedSendChat = nil
local wrappedTradeOpen = nil
local wrappedTradeRefresh = nil

local function formatMatches(fmt, message)
	if type(fmt) ~= "string" or type(message) ~= "string" or fmt == "" then
		return false
	end
	local escaped = string.gsub(fmt, "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
	escaped = string.gsub(escaped, "%%%%s", ".+")
	return string.match(message, "^" .. escaped .. "$") ~= nil
end

function SK.Gargul:RollChat(message)
	if type(message) ~= "string" then
		return false
	end
	local chat = _G.Gargul_L and _G.Gargul_L.CHAT or {}
	local patterns = {
		chat["You have %s seconds to roll on %s"],
		chat["%s seconds to roll"],
		chat["Stop your rolls!"],
		"You have %s seconds to roll on %s",
		"%s seconds to roll",
		"Stop your rolls!",
	}
	for i = 1, #patterns do
		local pattern = patterns[i]
		if message == pattern or formatMatches(pattern, message) then
			return true
		end
	end
	return false
end

function SK.Gargul:WrapRollChat()
	local GL = self:Api()
	if not GL then
		return
	end
	local roll = GL.RollOff
	if type(roll) == "table" and type(roll.postStartMessage) == "function" and wrappedStartMessage ~= roll.postStartMessage then
		local original = roll.postStartMessage
		function roll:postStartMessage(...)
			if SK.Gargul:HideForeignRoller() then
				return true
			end
			return original(self, ...)
		end
		wrappedStartMessage = roll.postStartMessage
	end
	if type(GL.sendChatMessage) == "function" and wrappedSendChat ~= GL.sendChatMessage then
		local original = GL.sendChatMessage
		function GL:sendChatMessage(message, ...)
			if SK.Gargul:HideForeignRoller() and SK.Gargul:RollChat(message) then
				return
			end
			return original(self, message, ...)
		end
		wrappedSendChat = GL.sendChatMessage
	end
end

function SK.Gargul:WrapTradeTimers()
	local GL = self:Api()
	local overview = GL and GL.Interface and GL.Interface.TradeTime and GL.Interface.TradeTime.Overview
	if type(overview) ~= "table" then
		return
	end
	if type(overview.open) == "function" and wrappedTradeOpen ~= overview.open then
		local original = overview.open
		function overview:open(...)
			if SK.Gargul:HideForeignRoller() then
				SK.Gargul:HideTradeTimers()
				return
			end
			return original(self, ...)
		end
		wrappedTradeOpen = overview.open
	end
	if type(overview.refreshNow) == "function" and wrappedTradeRefresh ~= overview.refreshNow then
		local original = overview.refreshNow
		function overview:refreshNow(...)
			if SK.Gargul:HideForeignRoller() then
				SK.Gargul:HideTradeTimers()
				return
			end
			return original(self, ...)
		end
		wrappedTradeRefresh = overview.refreshNow
	end
end

function SK.Gargul:WrapRollOff()
	local GL = self:Api()
	local ui = GL and GL.MasterLooterUI
	if type(ui) ~= "table" then
		return
	end
	if type(ui.draw) == "function" and wrappedDraw ~= ui.draw then
		local original = ui.draw
		function ui:draw(...)
			if SK.Gargul:BlockMasterLooter() then
				SK.Gargul:SuppressMasterLooter()
				return
			end
			return original(self, ...)
		end
		wrappedDraw = ui.draw
	end
	if type(ui.drawReopenMasterLooterUIButton) == "function" and wrappedReopen ~= ui.drawReopenMasterLooterUIButton then
		local original = ui.drawReopenMasterLooterUIButton
		function ui:drawReopenMasterLooterUIButton(...)
			if SK.Gargul:BlockMasterLooter() then
				return
			end
			return original(self, ...)
		end
		wrappedReopen = ui.drawReopenMasterLooterUIButton
	end
	if type(ui.updateWidgets) == "function" and wrappedWidgets ~= ui.updateWidgets then
		local original = ui.updateWidgets
		function ui:updateWidgets(...)
			if not SK.Gargul:MasterLooterReady() then
				return
			end
			return original(self, ...)
		end
		wrappedWidgets = ui.updateWidgets
	end
	local legend = GL and GL.Interface and GL.Interface.ShortcutKeysLegend
	if type(legend) == "table" and type(legend.draw) == "function" and wrappedLegend ~= legend.draw then
		local original = legend.draw
		function legend:draw(...)
			if SK.Gargul:HideForeignRoller() then
				SK.Gargul:HideItemHotkeys()
				return
			end
			return original(self, ...)
		end
		wrappedLegend = legend.draw
	end
end

function SK.Gargul:ChoiceForRange(low, high)
	low = tonumber(low)
	high = tonumber(high)
	if not low or not high then
		return nil
	end
	local ranges = self.ranges
	if type(ranges) ~= "table" then
		return nil
	end
	for i = 1, #ranges do
		local row = ranges[i]
		if row.low == low and row.high == high then
			return row.choice
		end
	end
	return nil
end

local function choiceForBracket(row)
	if type(row) ~= "table" then
		return nil
	end
	local name = string.upper(SK.Trim(row[1]))
	local low = tonumber(row[2])
	local high = tonumber(row[3])
	if not low or not high then
		return nil
	end
	local choice
	if name == "MS" or name == "NEED" then
		choice = "MS"
	elseif name == "OS" or name == "GREED" or row[5] == true then
		choice = "OS"
	end
	if not choice then
		return nil
	end
	return { choice = choice, low = low, high = high }
end

function SK.Gargul:CaptureRanges()
	local GL = self:Api()
	self.ranges = {}
	if not GL or not GL.Settings or not GL.Settings.get then
		return
	end
	local brackets = GL.Settings:get("RollTracking.Brackets")
	if type(brackets) ~= "table" then
		return
	end
	if brackets[1] then
		local i = 1
		while brackets[i] do
			local mapped = choiceForBracket(brackets[i])
			if mapped then
				table.insert(self.ranges, mapped)
			end
			i = i + 1
		end
		return
	end
	for _, row in pairs(brackets) do
		local mapped = choiceForBracket(row)
		if mapped then
			table.insert(self.ranges, mapped)
		end
	end
end

function SK.Gargul:HideRoller()
	local GL = self:Api()
	if GL and GL.RollerUI and GL.RollerUI.hide and GL.RollerUI.Window then
		pcall(function()
			GL.RollerUI:hide()
		end)
	end
	local window = _G.GargulUI_RollerUI_Window
	if window and window.Hide then
		window:Hide()
	end
end

function SK.Gargul:Broadcast()
	if not self.engine or not SK.Sync or not SK.Sync.BroadcastLootEngine then
		return
	end
	if not SK.Session or not SK.Session:IsOfficer() then
		return
	end
	SK.Sync:BroadcastLootEngine(self.engine)
end

function SK.Gargul:Choose(engine)
	if engine ~= "skf" and engine ~= "gargul" then
		return
	end
	self.engine = engine
	self.asking = false
	if SK.UI and SK.UI.HideGargulChoice then
		SK.UI.HideGargulChoice()
	end
	self:Broadcast()
	if engine == "skf" then
		self:HideRoller()
		self:SuppressMasterLooter()
		SK.Print("Loot is running in Suicide Kings Forever.")
	else
		self:Stop()
		SK.Print("Loot is running in Gargul.")
	end
	if SK.Events then
		SK.Events:Fire("SK_SESSION", "engine")
	end
end

function SK.Gargul:ApplyRemote(engine)
	if engine ~= "skf" and engine ~= "gargul" then
		return
	end
	if SK.Session:IsOfficer() then
		return
	end
	self.engine = engine
	if engine == "skf" then
		self:HideRoller()
		self:SuppressMasterLooter()
	elseif _G.SKFRaiderPopup then
		_G.SKFRaiderPopup:Hide()
	end
	if SK.Events then
		SK.Events:Fire("SK_SESSION", "engine")
	end
end

local function syncGroup(GL)
	if type(GL.User) == "table" and type(GL.User.refresh) == "function" then
		pcall(function()
			GL.User:refresh()
		end)
	end
	if type(GL.User) ~= "table" then
		return
	end
	local inRaid = IsInRaid and IsInRaid()
	local inGroup = IsInGroup and IsInGroup()
	if inRaid then
		GL.User.isInGroup = true
		GL.User.isInRaid = true
		GL.User.isInParty = false
	elseif inGroup then
		GL.User.isInGroup = true
		GL.User.isInRaid = false
		GL.User.isInParty = true
	end
end

local function usableLink(GL, link)
	if type(link) ~= "string" or not string.find(link, "item:", 1, true) then
		return nil
	end
	if type(GL.isValidItemLink) ~= "function" then
		return link
	end
	local ok, valid = pcall(function()
		return GL:isValidItemLink(link)
	end)
	if ok and valid then
		return link
	end
	local id = string.match(link, "item:(%d+)")
	if not id or type(GL.GetItemInfo) ~= "function" then
		return link
	end
	local infoOk, info = pcall(function()
		return select(2, GL.GetItemInfo("item:" .. id))
	end)
	if infoOk and type(info) == "string" and string.find(info, "item:", 1, true) then
		return info
	end
	return link
end

function SK.Gargul:WatchStartFailure()
	local GL = self:Api()
	if not GL or type(GL.Events) ~= "table" or type(GL.Events.register) ~= "function" then
		return
	end
	if failureHooked and hookedApi == GL then
		return
	end
	failureHooked = true
	hookedApi = GL
	GL.Events:register("SKFRollOffStartFailed", "GL.ROLLOFF_START_FAILED", function()
		if retries >= 1 or SK.Gargul.engine == "gargul" then
			return
		end
		local live = SK.Session and SK.Session:Live()
		if not live or live.state ~= "open" then
			return
		end
		retries = retries + 1
		SK.Print("Gargul did not hear the roll start. Sending it on the raid channel.")
		SK.Gargul:Announce(live, true)
	end)
end

function SK.Gargul:Announce(live, fromRetry)
	if self.engine == "gargul" or not live then
		return
	end
	if not SK.Session or not SK.Session:IsOfficer() then
		return
	end
	local GL = self:Api()
	if not GL or not GL.RollOff or not GL.RollOff.announceStart then
		return
	end
	if not fromRetry then
		retries = 0
	end
	self:WatchStartFailure()
	syncGroup(GL)
	local link = usableLink(GL, live.link or live.raw)
	if not link then
		SK.Print("Gargul did not open. This item has no item link.")
		return
	end
	local seconds = tonumber(live.duration) or 15
	if seconds < 5 then
		seconds = 5
	end
	self:CaptureRanges()
	local ok, started = pcall(function()
		return GL.RollOff:announceStart(link, seconds, "")
	end)
	if not ok or started == false then
		if not self.announced then
			if not ok then
				SK.Print("Gargul did not open its roll window. " .. tostring(started))
			else
				SK.Print("Gargul did not open its roll window.")
			end
		end
		return
	end
	GL.RollOff.inProgress = true
	self.announced = true
	if self.engine == "skf" then
		self:HideRoller()
	end
end

function SK.Gargul:Stop()
	if not self.announced then
		return
	end
	self.announced = false
	retries = 0
	local GL = self:Api()
	if not GL or not GL.RollOff or not GL.RollOff.announceStop then
		return
	end
	if not GL.RollOff.inProgress then
		return
	end
	if GL.RollOff.startedByMe and not GL.RollOff:startedByMe() then
		return
	end
	pcall(function()
		GL.RollOff:announceStop()
	end)
end

function SK.Gargul:Install()
	self:WrapRollChat()
	self:WrapRollOff()
	self:WrapTradeTimers()
	if self:HideForeignRoller() then
		self:HideTradeTimers()
	end
	if hooked then
		return
	end
	local GL = self:Api()
	if not GL then
		return
	end
	hooked = true
	if type(hooksecurefunc) == "function" and type(GL.RollerUI) == "table" and type(GL.RollerUI.draw) == "function" then
		hooksecurefunc(GL.RollerUI, "draw", function()
			if SK.Gargul:HideForeignRoller() then
				local function hide()
					if SK.Gargul:HideForeignRoller() then
						SK.Gargul:HideRoller()
					end
				end
				if C_Timer and C_Timer.After then
					C_Timer.After(0, hide)
				else
					hide()
				end
				return
			end
			if SK.Session:IsOfficer() or SK.Gargul.engine == "skf" then
				return
			end
			if lootIsMaster() and SK.Gargul.engine ~= "gargul" then
				SK.Gargul.engine = "gargul"
				if _G.SKFRaiderPopup then
					_G.SKFRaiderPopup:Hide()
				end
			end
		end)
	end
	if type(GL.handleItemClick) == "function" then
		local original = GL.handleItemClick
		function GL:handleItemClick(...)
			if SK.Gargul:BlockGargulClicks() then
				return
			end
			return original(self, ...)
		end
	end
end

function SK.Gargul:Watch()
	self:Install()
	local master = SK.Session:IsMasterLooter()
	if not lootIsMaster() then
		if not self.announced and (self.engine or self.asking) then
			self.engine = nil
			self.asking = false
			if SK.UI and SK.UI.HideGargulChoice then
				SK.UI.HideGargulChoice()
			end
		end
		wasMaster = false
		return
	end
	if master and not wasMaster then
		self.engine = nil
		self.announced = false
		if self:Loaded() then
			self.asking = true
			if SK.UI and SK.UI.ShowGargulChoice then
				SK.UI.ShowGargulChoice()
			end
		end
	elseif not master and wasMaster then
		self.engine = nil
		self.asking = false
		self.announced = false
		if SK.UI and SK.UI.HideGargulChoice then
			SK.UI.HideGargulChoice()
		end
	elseif master and self.asking and SK.UI and SK.UI.ShowGargulChoice then
		SK.UI.ShowGargulChoice()
	end
	wasMaster = master and true or false
end

SK.Events:On("SK_SESSION", function(reason)
	if reason == "start" or reason == "rolloff" then
		if SK.Gargul:Loaded() and SK.Gargul.engine ~= "gargul" then
			if reason == "start" and SK.Session:IsMasterLooter() and (SK.Gargul.asking or not SK.Gargul.engine) then
				SK.Gargul:Choose("skf")
			elseif SK.Gargul.engine ~= "skf" then
				SK.Gargul.engine = "skf"
				SK.Gargul.asking = false
				SK.Gargul:Broadcast()
				SK.Gargul:SuppressMasterLooter()
			end
		end
		local live = SK.Session:Live()
		SK.Gargul:Announce(live)
	elseif reason == "close" or reason == "award" or reason == "cancel" or reason == "disenchant" then
		SK.Gargul:Stop()
	end
end)

SK.Events:On("ADDON_LOADED", function(name)
	if name == "Gargul" then
		SK.Gargul:Watch()
	end
end)

SK.Events:On("SK_READY", function()
	SK.Gargul:Watch()
end)

SK.Events:Register("GROUP_ROSTER_UPDATE", function()
	SK.Gargul:Watch()
end)

SK.Events:Register("PLAYER_ENTERING_WORLD", function()
	SK.Gargul:Watch()
end)

if SK.Events.frame and SK.Events.frame.RegisterEvent then
	pcall(SK.Events.frame.RegisterEvent, SK.Events.frame, "PARTY_LOOT_METHOD_CHANGED")
end
SK.Events:On("PARTY_LOOT_METHOD_CHANGED", function()
	SK.Gargul:Watch()
end)
