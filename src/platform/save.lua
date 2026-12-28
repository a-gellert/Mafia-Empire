-- Сохранение: файл устройства и облако площадки. Ничего не пишет в облако, пока оно не прочитано: иначе старое сотрётся.
local portal = require("src.platform.portal")
local M = { KEY = "mafia_empire_1", cloud = "unknown", settings = nil }

local function path() return sys.get_save_file("mafia_empire", "save") end
local function read()
	local ok, t = pcall(sys.load, path())
	return ok and type(t) == "table" and next(t) and t or nil
end

function M.defaults() return { sound = true, music = true, shake = true, lang = nil } end
local function options(t)
	local d = M.defaults()
	if type(t) ~= "table" then return d end
	for _, k in ipairs({ "sound", "music", "shake" }) do if type(t[k]) == "boolean" then d[k] = t[k] end end
	if type(t.lang) == "string" then d.lang = t.lang end
	return d
end

--- done(мир или nil, время сохранения). Берётся то, что новее: устройство или облако.
function M.load(done)
	local here = read()
	M.settings = options(here and here.settings)
	portal.load_cloud(M.KEY, function(data, status)
		M.cloud = status
		local best = here
		if status == "ok" and type(data) == "table" and (not here or (tonumber(data.at) or 0) > (tonumber(here.at) or 0)) then best = data M.settings = options(data.settings) end
		done(best and best.world, best and tonumber(best.at))
	end)
end

function M.store(world, now)
	local t = { at = now, settings = M.settings, world = world }
	pcall(sys.save, path(), t)
	if M.cloud == "ok" or M.cloud == "empty" then
		portal.save_cloud(M.KEY, t, function(ok) if ok then M.cloud = "ok" end end)
	end
end
return M
