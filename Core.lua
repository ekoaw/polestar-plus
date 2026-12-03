-- Polestar Plus: saved settings and the /pp command. Features register
-- their own subcommands with PP.Command.

local ADDON, PP = ...
PolestarPlus = PP

local DEFAULTS = {
	autoHere = true,
	trackFollow = true,
}

local commands = {} -- name -> { fn, help }
local loaders = {} -- fn(): each feature's setup, once the saved settings are read

-- fn runs once polestar-plus's saved settings are loaded (Polestar loads first: Dependencies).
function PP.OnLoad(fn)
	loaders[#loaders + 1] = fn
end

function PP.Get(key)
	return PolestarPlusDB[key]
end

function PP.Set(key, value)
	PolestarPlusDB[key] = value
end

function PP.Print(...)
	print("|cff66ccffPolestar Plus|r:", ...)
end

-- /pp debug: what the features see and do, in chat, for this session.
local debugOn = false
function PP.Debug(fmt, ...)
	if debugOn then print(("|cff999999PP %.1f|r " .. fmt):format(GetTime(), ...)) end
end

function PP.Command(name, fn, help)
	commands[name] = { fn = fn, help = help }
end

-- A row on Polestar's settings window: Polestar Plus's own page, last in the
-- Guiding group (order 62: Setup starts at 63), a section per feature.
function PP.Options(section, control)
	if not (Polestar and Polestar.RegisterOptions) then return end
	local ok, err = Polestar.RegisterOptions({
		page = "Polestar Plus", key = "polestarplus", icon = "bolt", order = 62, group = "guiding",
		subtitle = "Personal tweaks and extra features on top of Polestar.",
		section = section,
		controls = { control },
	})
	if not ok then PP.Print(err) end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
	if name ~= ADDON then return end
	self:UnregisterEvent("ADDON_LOADED")
	PolestarPlusDB = type(PolestarPlusDB) == "table" and PolestarPlusDB or {}
	for k, v in pairs(DEFAULTS) do
		if PolestarPlusDB[k] == nil then PolestarPlusDB[k] = v end
	end
	for _, fn in ipairs(loaders) do fn() end
end)

PP.Command("debug", function()
	debugOn = not debugOn
	PP.Print("debug output:", debugOn and "on (this session)" or "off")
end, "print what Polestar Plus sees and does, for this session")

SLASH_POLESTARPLUS1 = "/pp"
SLASH_POLESTARPLUS2 = "/polestarplus"
SlashCmdList.POLESTARPLUS = function(msg)
	local name, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	local cmd = commands[name:lower()]
	if cmd then return cmd.fn(rest) end
	PP.Print("commands:")
	local names = {}
	for n in pairs(commands) do names[#names + 1] = n end
	table.sort(names)
	for _, n in ipairs(names) do print(("  /pp %s - %s"):format(n, commands[n].help)) end
end
