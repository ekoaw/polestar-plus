-- Follow the tracked quest: when the player tracks a quest (a click on the
-- world map or the quest tracker: the game's super-tracked quest), the arrow
-- leads to its open objectives, through Polestar's own quest pins (Engine.
-- PinQuest: the quest shows under "Along the way", Engine.AimAlong leads the
-- arrow there). It comes before auto-follow (AutoHere.lua) while it leads.
-- Untracked, the pin goes and the arrow goes back: to the While you're here
-- line it left, or the guide. A quest ready to hand in has no open objective:
-- the arrow goes back the same way (While you're here offers the hand-in near
-- its NPC).

local _, PP = ...

local tracking = nil -- the quest followed now
local leading = false -- the arrow leads to it (an open objective found)
local REAIM_DELAY = 0.2 -- seconds: a burst of quest-log events makes one re-aim

-- Pins this addon made, saved so a /reload or a crash never leaves one behind.
local function ours() return PolestarPlusDB.trackPins end

local function engine()
	local E = Polestar.Engine
	if E and E.PinQuest and E.IsPinned and E.GetAlong and E.AimAlong and E.GetWaypoint then return E end
end

local function trackedQuest()
	local ST = C_SuperTrack
	local q = ST and ST.GetSuperTrackedQuestID and ST.GetSuperTrackedQuestID()
	if q and q > 0 then return q end
end

local function onQuest(q)
	local K = Polestar.Compat
	return K and K.IsOnQuest and K.IsOnQuest(q)
end

-- The followed quest while it leads the arrow: auto-follow (AutoHere.lua)
-- stands aside then, and takes over when it has nothing left to lead to
-- (ready to hand in) or is untracked.
function PP.Tracking() return leading and tracking or nil end

local function find(E)
	local wp = E.GetWaypoint()
	if wp and wp.quest == tracking then return true end
	for _, entry in ipairs(E.GetAlong()) do
		if entry.pin == tracking then
			for _, v in ipairs(entry.goals) do
				if E.AimAlong(v.step, v.index) then return true end
			end
		end
	end
	return false
end

-- Lead the arrow to the first open objective of the followed quest, unless
-- it already leads to that quest.
local function aim()
	local E = engine()
	if not (E and tracking) then return end
	local was = leading
	leading = find(E)
	if leading and not was and PP.AutoHereYield then PP.AutoHereYield() end
	if was and not leading and PP.AutoHereCheck then PP.AutoHereCheck() end
end

local function release()
	local q = tracking
	if not q then return end
	tracking, leading = nil, false
	local E = engine()
	-- Only a pin this addon made: one the player made themselves stays.
	if E and ours()[q] then
		ours()[q] = nil
		E.PinQuest(q, false)
	end
	if PP.AutoHereCheck then PP.AutoHereCheck() end
end

local function follow(q)
	local E = engine()
	if not (E and onQuest(q)) then return end
	tracking = q
	if not E.IsPinned(q) then
		ours()[q] = true
		E.PinQuest(q, true)
	end
	aim()
end

local function sync()
	if not PP.Get("trackFollow") then return release() end
	local q = trackedQuest()
	if q == tracking then return aim() end
	-- With Polestar's own waypoint bridge on (nav.blizzardWaypoint), Polestar
	-- tracks the quest its arrow leads to: that is no choice of the player's.
	if q and Polestar.Get and Polestar.Get("nav.blizzardWaypoint") then
		local E = engine()
		local wp = E and E.GetWaypoint()
		if wp and wp.quest == q then return end
	end
	release()
	if q then follow(q) end
end

-- Pins left from a session that ended while following (a /reload, a crash).
local function cleanup()
	local E = engine()
	if not E then return end
	for q in pairs(ours()) do
		if q ~= trackedQuest() or not PP.Get("trackFollow") then
			ours()[q] = nil
			E.PinQuest(q, false)
		end
	end
end

local pending = false
local function later()
	if pending then return end
	pending = true
	C_Timer.After(REAIM_DELAY, function()
		pending = false
		if not tracking then return end
		if not onQuest(tracking) then return release() end
		aim()
	end)
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_ENTERING_WORLD" then
		-- After Polestar has placed the guide: its Engine leads nowhere before.
		C_Timer.After(2, function()
			cleanup()
			sync()
		end)
	elseif event == "SUPER_TRACKING_CHANGED" then
		sync()
	else -- QUEST_LOG_UPDATE: an objective done hands the arrow back to the guide
		later()
	end
end)

PP.OnLoad(function()
	if type(PolestarPlusDB.trackPins) ~= "table" then PolestarPlusDB.trackPins = {} end
	if not engine() then
		PP.Print("Polestar's quest pins not found: following the tracked quest is off.")
		return
	end
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("SUPER_TRACKING_CHANGED")
	events:RegisterEvent("QUEST_LOG_UPDATE")
	local L = Polestar.L
	PP.Options({ page = L["Guide"], tab = L["While you play"], section = "Polestar Plus" }, {
		kind = "toggle", label = "Follow the quest you track",
		help = "Track a quest (click it on the world map or in the quest tracker) and the arrow leads to its open objectives; it shows under Along the way. Untrack it and the arrow goes back to the guide. A quest ready to hand in goes back to the guide too.",
		search = "track, tracked quest, super track, world map, click, follow, arrow, pin, polestar plus",
		get = function() return PP.Get("trackFollow") end,
		set = function(v)
			PP.Set("trackFollow", v and true or false)
			sync()
		end,
	})
end)

PP.Command("track", function(arg)
	local on
	if arg == "on" then on = true elseif arg == "off" then on = false else on = not PP.Get("trackFollow") end
	PP.Set("trackFollow", on)
	PP.Print("follow the tracked quest:", on and "on" or "off")
	sync()
end, "follow the quest you track on the map [on | off]")
