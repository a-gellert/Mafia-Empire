-- Команды проверок (tools/web_smoke.js, window.__cmd). Работают только в отладочной и замерной сборке.
local app = require("src.app")
local eco = require("src.core.economy")
local city = require("src.core.city")
local units = require("src.core.units")
local day = require("src.core.day")
local R = require("src.data.rules")
local M = {}

local run = {}
function run.money(W, _, v) W.gangs.player.money = tonumber(v) end
function run.stage(W, _, v) W.gangs.player.stage = tonumber(v) end
function run.hq(W, _, v) W.gangs.player.hq = tonumber(v) end
function run.sky(_, game, v) game.sky = v ~= "auto" and v or nil end
local function put(W, x, z)
	local b = W.boss
	if b.car then b.car.x, b.car.z, b.car.ox, b.car.oz = x, z, x, z end
	b.x, b.z, b.ox, b.oz = x, z, x, z
	W.trail = { { x, z } }
	for k, m in ipairs(W:members("player", "squad")) do if m.unit and not m.unit.car then m.unit.x, m.unit.z = city.collide(x + (k % 2 * 2 - 1) * (1 + k * 0.5), z + 1.2, 0.45) m.unit.ox, m.unit.oz = m.unit.x, m.unit.z end end
	require("src.view.camera").jump(x, z)
end
--- go:<вид заведения>[:<район>] — к двери; go:hq; go:<x>,<z>
function run.go(W, _, v, d)
	local x, z = v:match("^(%-?[%d.]+),(%-?[%d.]+)$")
	if x then return put(W, tonumber(x), tonumber(z)) end
	if v == "hq" then local h = city.hq[d or "rust"] return put(W, h.door_x, h.door_z + 1) end
	for i, l in ipairs(city.biz) do if l.kind == v and (not d or l.district == d) then return put(W, l.door_x, l.door_z) end end
end
function run.own(W, _, v) local n = tonumber(v) for i, s in ipairs(W.biz) do if n > 0 and s.owner ~= "player" then n = n - 1 W:take_over(i, "player", 80, "buy") end end end
function run.district(W, _, v) for i, l in ipairs(city.biz) do if l.district == v then W:take_over(i, "player", 80, "buy") end end end
function run.level(W, _, v) for _, s in ipairs(W.biz) do s.level = tonumber(v) end end
function run.crew(W, _, role, n) for _ = 1, tonumber(n or 1) do W:join(W:new_member("player", role)) end end
function run.heat(W, _, v) W.gangs.player.heat = tonumber(v) end
--- clock:<секунда суток 0..480>; dusk и dawn — за мгновение до плана на ночь и до газеты
function run.clock(W, _, v, d) W.t = day.time(tonumber(d) or W.day, tonumber(v)) day.set(W) end
function run.dusk(W, _, d) run.clock(W, nil, R.DUSK - 0.1, d) end
function run.dawn(W, _, d) run.clock(W, nil, R.DAY - 0.1, d) end
--- eye:<банда>:<район> — ближайшей ночью она поедет туда
function run.eye(W, _, gang, d) W.eye = { gang = gang, district = d or "rust" } end
--- card:<решение> — следующая газета выйдет с ним
function run.card(W, _, id) W.dealt = {} for k in pairs(require("src.core.events").cards) do W.dealt[k] = k ~= id and 1e6 or nil end end
function run.loyal(W, _, v) for i, s in ipairs(W.biz) do if s.owner == "player" and i ~= W.home then s.loyalty = tonumber(v) end end end
--- raid:<банда> — ночной налёт на ближайшее к боссу заведение игрока
function run.raid(W, _, gang)
	if W.phase ~= "night" then run.clock(W, nil, R.DUSK + 5) end
	local best, bd
	for i, s in ipairs(W.biz) do
		local l = city.biz[i]
		local d = (l.x - W.boss.x) ^ 2 + (l.z - W.boss.z) ^ 2
		if s.owner == "player" and i ~= W.home and (not bd or d < bd) then best, bd = i, d end
	end
	for _ = 1, 3 do W:new_member(gang, "gunman") end
	if best then require("src.core.brain").raid(W, W.gangs[gang], best, 3) end
end
function run.job(W) for k = 1, 3 do if W.offers[k] then require("src.core.jobs").take(W, W.offers[k]) return end end end
function run.deliver(W) if W.job then local l = city.biz[W.job.to] put(W, l.door_x, l.door_z) end end
function run.car(W) W.player_car.x, W.player_car.z = W.boss.x + 2.4, W.boss.z + 3 W:enter_car() end
function run.owncar(W, _, k) W.gangs.player.cars[k] = true require("src.core.cars").call(W, k) end
function run.input(_, _, v) local x, z = v:match("([^,]+),([^,]+)") app.force = x and { x = tonumber(x), z = tonumber(z) } or nil end
function run.hurt(W, _, v) units.hurt(W, W.boss, tonumber(v)) end
function run.skip(W, _, v) for _ = 1, tonumber(v) * 30 do W:step({}) W:drain() end end
function run.zoom(_, _, v) require("src.view.camera").zoom = tonumber(v) end
function run.store(_, game) game.store() end
function run.gui(_, _, v) app.no_gui = v == "0" end

function M.run(line, game, cmd)
	local a = {}
	for s in (line .. ":"):gmatch("([^:]*):") do a[#a + 1] = s end
	local f = run[a[1]]
	if f then f(game.W, game, a[2], a[3]) app.redraw() elseif cmd[a[1]] then cmd[a[1]](tonumber(a[2]) or (a[2] ~= "" and a[2]) or nil) else print("нет команды " .. line) end
end
M.eco = eco
return M
