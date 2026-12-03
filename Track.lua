-- Follow the tracked quest: when the player tracks a quest (a click on the
-- world map or the quest tracker: the game's super-tracked quest), the arrow
-- leads to its open objectives, through Polestar's own quest pins (Engine.
-- PinQuest: the quest shows under "Along the way", Engine.AimAlong leads the
-- arrow there). Once it is ready to hand in, the arrow leads to the nearest
-- NPC or object that takes it (the Codex's quest ender, set as Polestar's
-- point of another addon: Nav.SetTarget). It comes before auto-follow
-- (AutoHere.lua) while it leads. Untracked, the pin and the point go and the
-- arrow goes back: to the While you're here line it left, or the guide.

local _, PP = ...

local tracking = nil -- the quest followed now
local leading = false -- the arrow leads to it (an open objective or its hand-in)
local point = nil -- the hand-in point this addon set (Nav.SetTarget's target)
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
	return nil
end

local function onQuest(q)
	local K = Polestar.Compat
	return K and K.IsOnQuest and K.IsOnQuest(q)
end

-- The followed quest while it leads the arrow: auto-follow (AutoHere.lua)
-- stands aside then, and takes over when it has nothing left to lead to
-- (ready to hand in) or is untracked.
function PP.Tracking() return leading and tracking or nil end

-- Drop the hand-in point, unless something else replaced it since (a /way of
-- the player's, another addon's point).
local function dropPoint()
	local N = Polestar.Nav
	if point and N and N.GetTarget and N.GetTarget() == point and N.ReleaseTarget then N.ReleaseTarget() end
	point = nil
end

-- Lead the arrow to the nearest NPC or object that takes the followed quest
-- (ready to hand in). False when its place is not known yet: the Codex does
-- not load in a fight (Data.Pack), so it is tried again after it.
local function handin(E)
	local wp = E.GetWaypoint()
	-- The guide leads to this very hand-in already.
	if wp and wp.quest == tracking and wp.kind == "turnin" then
		dropPoint()
		return true
	end
	local N, C, Lk = Polestar.Nav, Polestar.Codex, Polestar.Lookup
	if not (N and N.SetTarget and N.GetTarget and C and C.Quest and Lk and Lk.QuestEnd) then return false end
	if point and N.GetTarget() == point then return true end
	local rec = C.Quest(tracking)
	local e = rec and Lk.QuestEnd(rec["end"], Polestar.PlayerPoint(), nil, true)
	local s = e and e.spawn
	if not (s and s.map and s.x and s.y) then return false end
	local K = Polestar.Compat
	local title = (K.GetQuestTitle and K.GetQuestTitle(tracking)) or rec.title or ("#" .. tracking)
	local label = e.name and ("Hand in %s to %s"):format(title, e.name) or ("Hand in %s"):format(title)
	PP.Debug("track %s: hand-in point at %s %.1f,%.1f (%s)", tostring(tracking), tostring(s.map), s.x, s.y, tostring(e.name))
	point = N.SetTarget(s.map, s.x, s.y, label, s.f == "e" and "e" or nil, nil, s.z) or nil
	-- Its quest, so Polestar's waypoint bridge (nav.blizzardWaypoint, with
	-- Waypoint UI) tracks that quest, as it does for a guide's hand-in, in
	-- place of a map pin that would read as the quest untracked.
	if point then point.quest = tracking end
	return point ~= nil
end

local function arrowLabel()
	local N = Polestar.Nav
	local t = N and N.GetTarget and N.GetTarget()
	return t and tostring(t.label) or "none"
end

local function ready(q)
	local K = Polestar.Compat
	return K and K.IsQuestReadyForTurnIn and K.IsQuestReadyForTurnIn(q)
end

local function find(E)
	if ready(tracking) then return handin(E) end
	dropPoint()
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
	if leading ~= was then PP.Debug("track %s: leading %s -> %s, arrow: %s", tostring(tracking), tostring(was), tostring(leading), arrowLabel()) end
	if leading and not was and PP.AutoHereYield then PP.AutoHereYield() end
	if was and not leading and PP.AutoHereCheck then PP.AutoHereCheck() end
end

local function release()
	local q = tracking
	if not q then return end
	PP.Debug("track %s: released", tostring(q))
	tracking, leading = nil, false
	dropPoint()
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
	if not (E and onQuest(q)) then
		PP.Debug("track %s: not followed (not in the log)", tostring(q))
		return
	end
	PP.Debug("track %s: followed", tostring(q))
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
		local ST = C_SuperTrack
		PP.Debug("SUPER_TRACKING_CHANGED: quest %s (was following %s), anything tracked: %s, user waypoint: %s",
			tostring(trackedQuest()), tostring(tracking),
			tostring(ST and ST.IsSuperTrackingAnything and ST.IsSuperTrackingAnything()),
			tostring(ST and ST.IsSuperTrackingUserWaypoint and ST.IsSuperTrackingUserWaypoint()))
		sync()
	else
		-- QUEST_LOG_UPDATE: an objective done hands the arrow back to the guide;
		-- PLAYER_REGEN_ENABLED: the Codex may load now, for a hand-in's place.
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
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	-- A new step or guide drops the hand-in point (Nav's stepMoved): set it again.
	Polestar.On("STEP_CHANGED", function()
		PP.Debug("STEP_CHANGED (following %s), arrow: %s", tostring(tracking), arrowLabel())
		later()
	end)
	Polestar.On("GUIDE_CHANGED", function()
		PP.Debug("GUIDE_CHANGED (following %s)", tostring(tracking))
		later()
	end)
	PP.Options("Tracked quest", {
		kind = "toggle", label = "Follow the quest you track",
		help = "Track a quest (click it on the world map or in the quest tracker) and the arrow leads to its open objectives (it shows under Along the way), then to its hand-in once it is ready. Untrack it and the arrow goes back to the guide.",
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
