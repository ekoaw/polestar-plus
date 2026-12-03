-- Auto-follow "While you're here": when Polestar shows a new quest line
-- (a quest objective or a hand-in), lead the arrow to it as if the player
-- had clicked it. Polestar gives the arrow back to the guide once the line
-- goes (done, out of reach, or dismissed).

local _, PP = ...

-- Line kinds to follow (Polestar Engine Own.hereViewOf: view.here). "work"
-- is a quest objective (kill, collect, use, click), guide or off-route;
-- "turnin" a hand-in. Pick-ups, flight masters, vendors and gathering are not.
local FOLLOW = { work = true, turnin = true }

-- Seconds before the same objective may take the arrow again. A line that
-- leaves and comes back (out of reach for a while, then in reach again) gets
-- a new serial from Polestar; without this the arrow would swing back to it
-- each time, or after the player turned away from it on purpose.
local AGAIN = 300

local followed = nil -- view.appeared (Polestar's per-appearance serial) of the line we aimed
local followedKey = nil -- that line's objective key (keyOf)
local aimedAt = {} -- objective key -> GetTime() it last took the arrow
local passed = {} -- appeared -> true: lines showing when the player skipped the followed one
local pending = false

-- The objective a line stands for, as Polestar's Own.hereKey has it: one key
-- whichever step's copy or appearance shows it.
local function keyOf(v)
	if v.here == "turnin" then return "t" .. tostring(v.quest) end
	return tostring(v.quest) .. ":" .. tostring(v.oi or v.item or v.npc or v.index)
end

local function check()
	pending = false
	if not PP.Get("autoHere") then return end
	-- The tracked quest leads the arrow while it is followed (Track.lua).
	if PP.Tracking and PP.Tracking() then return end
	local E = Polestar.Engine
	if not (E and E.GetWhileHereList and E.AimWhileHere) then return end
	local list = E.GetWhileHereList()
	-- Never switch while the line we lead to still shows: other lines
	-- appearing, moving up or changing count leave the arrow where it is.
	for _, v in ipairs(list) do
		if v.appeared == followed then return end
	end
	followed, followedKey = nil, nil
	local now = GetTime()
	for i, v in ipairs(list) do
		if FOLLOW[v.here] and v.appeared and not passed[v.appeared] then
			local key = keyOf(v)
			local last = aimedAt[key]
			if not last or now - last >= AGAIN then
				aimedAt[key] = now
				if E.AimWhileHere(i) then
					followed, followedKey = v.appeared, key
					return
				end
			end
		end
	end
end

-- Skipping the line we lead to ("Not now") means back to the guide: the
-- lines showing then are not followed. Lines that appear later are.
-- Polestar's UI looks DismissWhileHere up on the Engine at each click, so the
-- wrapper sees every skip.
local function wrapDismiss(E)
	local dismiss = E.DismissWhileHere
	if type(dismiss) ~= "function" then return end
	E.DismissWhileHere = function(i, ...)
		local list = E.GetWhileHereList and E.GetWhileHereList() or {}
		local v = list[i or 1]
		if followed and v and v.appeared == followed then
			for _, o in ipairs(list) do
				if o.appeared then passed[o.appeared] = true end
			end
			followed, followedKey = nil, nil
		end
		return dismiss(i, ...)
	end
end

-- Aim after Polestar's own handlers are done: AimWhileHere re-evaluates the
-- guide, which must not happen inside the message that announced the line.
local function schedule()
	if pending then return end
	pending = true
	C_Timer.After(0, check)
end

-- Track.lua hands the arrow back: follow what shows now.
PP.AutoHereCheck = schedule

-- Track.lua takes the arrow: the line we led to is no longer followed, and
-- may lead again once the arrow comes back (its cooldown is lifted).
function PP.AutoHereYield()
	if followedKey then aimedAt[followedKey] = nil end
	followed, followedKey = nil, nil
end

PP.OnLoad(function()
	if not (Polestar and Polestar.On) then
		PP.Print("Polestar not found: auto-follow is off.")
		return
	end
	Polestar.On("WHILE_HERE_CHANGED", schedule)
	if Polestar.Engine then wrapDismiss(Polestar.Engine) end
	-- Beside Polestar's own While you're here settings: Guide > While you play >
	-- Dynamic Questing (Polestar_Options/UI/Options.lua, BUILTIN), greyed out
	-- with them while Dynamic Questing is off.
	local L = Polestar.L
	PP.Options({ page = L["Guide"], tab = L["While you play"], section = L["Dynamic Questing"] }, {
		kind = "toggle", label = "Auto-follow suggestions (Polestar Plus)",
		help = "When a quest line shows under While you're here (an objective or a hand-in), the arrow leads to it without a click. Pick-ups, flight masters, vendors and gathering are left alone.",
		search = "while you're here, auto, follow, arrow, nearby, polestar plus",
		disabled = function() return not Polestar.Get("behavior.whileHere") end,
		get = function() return PP.Get("autoHere") end,
		set = function(v)
			PP.Set("autoHere", v and true or false)
			if v then schedule() end
		end,
	})
end)

PP.Command("auto", function(arg)
	local on
	if arg == "on" then on = true elseif arg == "off" then on = false else on = not PP.Get("autoHere") end
	PP.Set("autoHere", on)
	PP.Print("auto-follow While you're here:", on and "on" or "off")
	if on then schedule() end
end, "auto-follow While you're here quest lines [on | off]")
