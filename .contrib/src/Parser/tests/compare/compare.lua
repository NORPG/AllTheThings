-- Compare generated data with WoW's Lua version. Run from the repository root
-- with two flavor directories and the relative paths of the changed Lua files.
-- This observes data and constructor calls, without simulating gameplay.
assert(_VERSION == "Lua 5.1", "Parser output checks require Lua 5.1")
local left, right = assert(arg[1]), assert(arg[2])
local locales = { "deDE", "frFR", "itIT", "ptBR", "ruRU", "koKR", "esES", "esMX", "zhCN", "zhTW" }

-- Lua 5.1 dumps contain line numbers. If a definition moved in the same
-- generated file, require identical source lines and check its captures below.
-- Keep this fallback off the common path so large files are rarely read twice.
local function definition(folder, info)
	local stream = assert(io.open(folder .. "/" .. info.source:sub(2), "r"))
	local body = {}
	for i = 1, info.lastlinedefined do
		local line = assert(stream:read("*l"))
		if i >= info.linedefined then body[#body + 1] = line end
	end
	stream:close()
	return table.concat(body, "\n")
end

local function sameFunction(a, b)
	if string.dump(a) == string.dump(b) then return true end
	local x, y = debug.getinfo(a, "S"), debug.getinfo(b, "S")
	return x.source == y.source and x.linedefined ~= y.linedefined
		and definition(left, x) == definition(right, y)
end

-- Compare both directions to reject lost or newly shared tables. Numeric keys
-- keep list order. Dictionary insertion order and Simplify's local names do not
-- matter. Use rawget so locale fallbacks cannot hide a missing translation.
local function compare(a, b, path, forward, reverse)
	if rawequal(a, b) then return end
	local kind = type(a)
	if kind ~= type(b) or (kind ~= "table" and kind ~= "function") then
		error(("%s differs (%s %s vs %s %s)"):format(path, kind, tostring(a):sub(1, 120), type(b), tostring(b):sub(1, 120)), 0)
	end
	if forward[a] or reverse[b] then
		assert(forward[a] == b and reverse[b] == a, path .. " changed a shared reference")
		return
	end
	forward[a], reverse[b] = b, a
	if kind == "function" then
		-- Deferred handlers do not run at load time. Compare their code and
		-- captured values conservatively, using identical chunk names below.
		assert(sameFunction(a, b), path .. " changed a function")
		local i = 1
		while true do
			local name, av = debug.getupvalue(a, i)
			local other, bv = debug.getupvalue(b, i)
			assert(name == other, path .. " changed a captured variable")
			if not name then break end
			compare(av, bv, path .. "." .. name, forward, reverse)
			i = i + 1
		end
	else
		for key, value in pairs(a) do
			compare(value, rawget(b, key), path .. "[" .. tostring(key) .. "]", forward, reverse)
		end
		for key in pairs(b) do
			assert(rawget(a, key) ~= nil, path .. " gained key " .. tostring(key))
		end
		compare(getmetatable(a), getmetatable(b), path .. ".metatable", forward, reverse)
	end
end

-- Record constructor identity and every positional argument, even if a
-- constructor would normally discard a field. Inline OnInit code can still
-- read the final data argument, including the compact child-only form.
local fields = { __index = function(call, key)
	local data = rawget(call, call.count)
	if type(data) == "table" then
		if key == "g" and data[1] then return data end
		return data[key]
	end
end }
local function constructor(name)
	return function(...)
		return setmetatable({ name = name, count = select("#", ...), ... }, fields)
	end
end

-- Client strings and lookups follow tests/localization-files.lua. Return stable
-- API labels so a different spell, item or achievement ID stays observable.
local function api(name)
	return function(...)
		local text = name .. "(" .. table.concat({ ... }, ",") .. ")"
		return text, text, text, text
	end
end
local function namespace(name)
	return setmetatable({}, { __index = function(_, key) return api(name .. "." .. key) end })
end
local function environment(locale, sod)
	return setmetatable({
		pairs = pairs, ipairs = ipairs, next = next, select = select, type = type, tostring = tostring, tonumber = tonumber,
		setmetatable = setmetatable, getmetatable = getmetatable, rawset = rawset, rawget = rawget, unpack = unpack,
		string = string, table = table, math = math, print = function() end,
		GetLocale = function() return locale end,
		C_Seasons = sod and { GetActiveSeason = function() return 2 end } or nil,
		Enum = { FlightPathFaction = { Horde = 1 } },
	}, { __index = function(_, key)
		if key:match("^[A-Z][A-Z0-9_]*$") then return key end
		if key:match("^C_%u") and key ~= "C_Seasons" then return namespace(key) end
		if key:match("^Get%u") or key == "UnitName" then return api(key) end
	end })
end

-- Preserve event schedules and data cache registrations. The empty inventory
-- and non-matching race select one reproducible client for inline initializers.
local function newApp()
	local app = {
		FilterConstants = {}, HeaderConstants = {}, Settings = {}, schedules = {}, caches = {},
		DefaultColors = setmetatable({}, { __index = function() return "ffffffff" end }),
		print = function() end, Version = "[Git]",
		asset = function(name) return "Interface/AddOns/AllTheThings/assets/" .. name end,
		WOWAPI = namespace("WOWAPI"), indexOf = function() return false end,
		-- Regional promotion initializers mark objects unavailable outside their portal.
		AssignFieldValue = function(object, key, value) object[key] = value end,
	}
	app.WOWAPI.GetItemCount = function() return 0 end
	app.Modules = { Events = {
		CreateSchedule = function(...) return { ... } end,
		SetEventInformation = function(id, data) app.schedules[id] = data end,
	} }
	app.AddEventHandler = function(event, build)
		local categories = {}
		build(categories)
		assert(next(categories), "Empty category")
		app.caches[#app.caches + 1] = { event, categories }
	end
	return setmetatable(app, { __index = function(_, key)
		if key:match("^Create") or key == "ResolveQuestData" then return constructor(key) end
	end })
end

-- Load each side with fresh globals. Use the TOC locale order including the
-- esES/esMX and zhCN/zhTW overlays, and activate the correct seasonal guard.
local function loadData(folder, client, category)
	local env = environment(client, folder:match("/VanillaSOD$"))
	local app = newApp()
	local function run(file, path)
		local stream = assert(io.open(path or (folder .. "/" .. file), "rb"))
		local source = stream:read("*a")
		stream:close()
		local chunk = assert(loadstring(source, "@" .. file))
		setfenv(chunk, env)
		chunk("AllTheThings", app)
	end
	run("Default Locale.lua", "locales/Default Locale.lua")
	run("ReferenceDB.lua")
	run("LocalizationDB.lua")
	run("NameDB.lua")
	if category then
		run(category)
		assert(#app.caches == 1, "Expected one category registration in " .. category)
		return app.caches
	end
	for _, locale in ipairs(locales) do run("Locales/" .. locale .. ".lua") end
	return app
end

-- Check each changed category independently to bound memory on Retail.
-- A changed shared or locale file requires checking every client language.
local function check(client, category)
	local a = loadData(left, client, category)
	local b = loadData(right, client, category)
	compare(a, b, category or client, {}, {})
end
local shared = false
local known = { ["ReferenceDB.lua"] = true, ["LocalizationDB.lua"] = true, ["NameDB.lua"] = true }
for _, locale in ipairs(locales) do known["Locales/" .. locale .. ".lua"] = true end
for i = 3, #arg do
	if arg[i]:match("^Categories/") then
		check("enUS", arg[i])
	else
		assert(known[arg[i]], "No comparison for " .. arg[i])
		shared = true
	end
end
if shared then
	check("enUS")
	for _, client in ipairs(locales) do check(client) end
end
