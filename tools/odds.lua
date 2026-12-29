-- Подбирает силу видов бойцов и степень в src/core/odds.lua по настоящим боям охраны с налётчиками.
--   ../_tools/luajit/luajit-64.exe tools/odds.lua [боёв] [зерно] [вид.поле=число ...]   например tommy.damage=9
package.path = "./?.lua;" .. package.path
local World = require("src.core.world")
local city = require("src.core.city")
local F = require("src.data.fighters_db")
local HQ = require("src.data.hq_db")
local odds = require("src.core.odds")
local brain = require("src.core.brain")
local day = require("src.core.day")
local R = require("src.data.rules")
local N = tonumber(arg[1]) or 400
local ROLES = { "thug", "gunman", "shotgun", "tommy" }
local SEED = tonumber(arg[2]) or 5
local rng = require("src.core.rng").new(SEED)
for k = 3, #arg do local r, field, v = arg[k]:match("^(%a+)%.(%a+)=([%d.]+)$") F[r][field] = tonumber(v) end

local function fight(seed)
	local w = World.new(seed)
	for id, g in pairs(w.gangs) do g.members = {} if id ~= "player" then g.think = 1e9 end end
	w.units, w.cars, w.raids = { w.boss }, {}, {}
	local i = rng:pick({ 5, 9, 12, 15, 18, 22, 26 })
	if i == w.home then i = i + 1 end
	-- босс далеко: бьются только охрана и налётчики
	local far = city.biz[(i + 14) % #city.biz + 1]
	w.boss.x, w.boss.z = far.door_x, far.door_z
	w.biz[i].owner, w.biz[i].level = "player", 4
	local hq = rng:int(1, 3)
	w.gangs.player.hq = hq
	w.t = day.time(3, R.DUSK + 5) day.set(w) w.night = {}
	local ours, theirs = {}, {}
	for _ = 1, rng:int(1, 4) do local m = w:new_member("player", rng:pick(ROLES)) m.rank = rng:int(1, 3) w:post(i, m) ours[#ours + 1] = m end
	for _ = 1, rng:int(1, 4) do local m = w:new_member("irish", rng:pick(ROLES)) theirs[#theirs + 1] = m end
	local a, b = {}, {}
	for _, m in ipairs(ours) do a[#a + 1] = { m.role, F.ranks[m.rank].k * (1 + HQ[hq].guard) } end
	for _, m in ipairs(theirs) do b[#b + 1] = { m.role, 1 } end
	for _ = 1, 90 do w:step({}) end
	brain.raid(w, w.gangs.irish, i, #theirs, theirs)
	for _ = 1, 150 * 30 do w:step({}) w:drain() if #w.raids == 0 or w.biz[i].owner ~= "player" then break end end
	return { a = a, b = b, held = w.biz[i].owner == "player" }
end

local list, held = {}, 0
for k = 1, N do list[k] = fight(SEED * 1000 + k) if list[k].held then held = held + 1 end end
print(("боёв %d, охрана устояла в %d"):format(N, held))

local function loss(p, pow)
	local s = 0
	for _, f in ipairs(list) do
		local x, y = 0, 0
		for _, q in ipairs(f.a) do x = x + p[q[1]] * q[2] end
		for _, q in ipairs(f.b) do y = y + p[q[1]] * q[2] end
		x, y = x ^ pow, y ^ pow
		local c = math.max(0.03, math.min(0.97, x / (x + y)))
		s = s - math.log(f.held and c or 1 - c)
	end
	return s / #list
end
local p, pow = {}, odds.POW
for _, r in ipairs(ROLES) do p[r] = F[r].power end
print(("сейчас: ошибка %.4f"):format(loss(p, pow)))
local best = loss(p, pow)
for _, step in ipairs({ 0.3, 0.15, 0.07, 0.03 }) do
	for _ = 1, 12 do
		for _, r in ipairs(ROLES) do
			for _, k in ipairs({ 1 + step, 1 / (1 + step) }) do local old = p[r] p[r] = old * k local l = loss(p, pow) if l < best then best = l else p[r] = old end end
		end
		for _, k in ipairs({ 1 + step, 1 / (1 + step) }) do local old = pow pow = old * k local l = loss(p, pow) if l < best then best = l else pow = old end end
	end
end
local k = 10 / p.thug
print(("лучше: ошибка %.4f, степень %.2f, сила: громила 10, стрелок %.1f, дробовик %.1f, автоматчик %.1f"):format(best, pow, p.gunman * k, p.shotgun * k, p.tommy * k))
-- насколько слова совпадают с делом
local word = { good = { 0, 0 }, even = { 0, 0 }, bad = { 0, 0 } }
for _, f in ipairs(list) do
	local x, y = 0, 0
	for _, q in ipairs(f.a) do x = x + F[q[1]].power * q[2] end
	for _, q in ipairs(f.b) do y = y + F[q[1]].power * q[2] end
	local c = word[odds.word(odds.chance(x, y))]
	c[1], c[2] = c[1] + 1, c[2] + (f.held and 1 or 0)
end
for _, id in ipairs({ "good", "even", "bad" }) do local c = word[id] print(("  прогноз %-5s боёв %3d, устояли %d%%"):format(id, c[1], c[1] > 0 and c[2] / c[1] * 100 or 0)) end
