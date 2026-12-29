-- Сутки: который час, сумерки, рассвет и расчёт. Час считается от W.t, поэтому сохранять его не нужно.
local R = require("src.data.rules")
local eco = require("src.core.economy")
local brain = require("src.core.brain")
local paper = require("src.core.paper")
local floor, min = math.floor, math.min
local M = {}
local FIRST_DUSK = R.DUSK - R.FIRST_CLOCK
local FIRST_K = (R.DAY - R.DUSK) / (R.FIRST - FIRST_DUSK) -- первая ночь идёт быстрее

--- Номер суток и час 0..R.DAY для времени мира.
function M.at(t)
	if t < FIRST_DUSK then return 1, R.FIRST_CLOCK + t end
	if t < R.FIRST then return 1, R.DUSK + (t - FIRST_DUSK) * FIRST_K end
	local q = t - R.FIRST
	return 2 + floor(q / R.DAY), q % R.DAY
end
function M.phase(clock) return clock < R.DUSK and "day" or clock < R.DAWN and "night" or "dawn" end
--- Сколько секунд мира осталось до сумерек, а ночью — до газеты.
function M.left(W)
	local night = W.clock >= R.DUSK
	return ((night and R.DAY or R.DUSK) - W.clock) / (night and W.day == 1 and FIRST_K or 1)
end
--- Время мира, в которое наступит час clock суток day: для проверок.
function M.time(day, clock)
	if day > 1 then return R.FIRST + (day - 2) * R.DAY + clock end
	return clock < R.DUSK and clock - R.FIRST_CLOCK or FIRST_DUSK + (clock - R.DUSK) / FIRST_K
end
function M.set(W) W.day, W.clock = M.at(W.t) W.phase = M.phase(W.clock) end

-- платит сколько есть; true — хватило
local function pay(g, v, why)
	local real = min(math.max(0, g.money), v)
	if real > 0 then eco.earn(g, -real, why) end
	return real + 0.5 >= v
end

--- Заведения, которые ждут ремонта, с самых доходных.
function M.wrecks(W, gang)
	local out = {}
	for i, b in ipairs(W.biz) do if b.broken and b.owner == gang then out[#out + 1] = i end end
	table.sort(out, function(a, b) local x, y = eco.repair(a), eco.repair(b) if x ~= y then return x > y end return a < b end)
	return out
end

--- Расчёт за сутки: жалованье, ремонт, лечение.
local function settle(W, g)
	local _, wages = eco.budget(W, g.id)
	local ok = pay(g, wages, "wages")
	ok = pay(g, g.due.doctor or 0, "doctor") and ok
	g.due, g.cool = {}, nil
	-- ремонт по одному, с самых доходных; на что не хватило, стоит ещё сутки
	for _, i in ipairs(M.wrecks(W, g.id)) do
		local v = eco.repair(i)
		if g.money >= v then pay(g, v, "repair") W.biz[i].broken = nil end
	end
	return ok
end

local function dusk(W)
	W.count = eco.count(W, "player")
	brain.plan(W)
	W:emit("dusk")
end

local function dawn(W)
	for id, g in pairs(W.gangs) do
		if not settle(W, g) and id == "player" then
			for _, b in ipairs(W.biz) do if b.owner == "player" then b.loyalty = math.max(0, b.loyalty - R.LOYAL_UNPAID) end end
			W:emit("unpaid")
		end
	end
	-- тяжёлая ночь: следующая тихая
	W.mercy = (W.lost or 0) > (W.count or 1) * R.MERCY and W.day or nil
	W.lost, W.night, W.goal, W.truce = 0, nil, nil, nil
	for _, b in ipairs(W.biz) do if b.cut and b.cut[2] < W.day then b.cut = nil end end
	W.dirty = true
	local book = W.gangs.player.book
	W.last = floor((book.income or 0) + (book.jobs or 0))
	W.eye = brain.omen(W)
	W.paper = paper.build(W, book)
	W.gangs.player.book = {}
	W.stat.days = (W.stat.days or 0) + 1
	W:emit("dawn")
end

function M.step(W)
	local day, clock = M.at(W.t)
	local was, phase = W.phase, M.phase(clock)
	local new = day ~= W.day
	W.day, W.clock, W.phase = day, clock, phase
	if new then dawn(W) elseif phase == "night" and was == "day" then dusk(W) end
end

--- Сколько спишут на рассвете.
function M.bill(W)
	local g = W.gangs.player
	local v = g.due.doctor or 0
	for _, m in ipairs(g.members) do v = v + eco.wage(m) end
	for _, i in ipairs(M.wrecks(W, "player")) do v = v + eco.repair(i) end
	return floor(v)
end

-- ================================================================== СОХРАНЕНИЕ
local events = require("src.core.events")
local cdb = require("src.data.city_db")

--- Дневные поля из сохранения. Битое пропускается: в худшем случае не будет газеты или слуха.
function M.read(W, s, num)
	W.last, W.lost, W.count = num(s.last, 0, 1e12, 0), num(s.lost, 0, 99, 0), num(s.count, 0, 99, nil)
	W.mercy, W.jobs_seen = num(s.mercy, 0, 1e6, nil), num(s.jobs_seen, 0, 1e9, 0)
	W.truce = type(s.truce) == "string" and W.gangs[s.truce] and s.truce or nil
	local e = s.eye
	if type(e) == "table" and W.gangs[e.gang or ""] and cdb.districts[e.district or ""] then W.eye = { gang = e.gang, district = e.district } end
	W.dealt = {}
	for id in pairs(events.cards) do W.dealt[id] = type(s.dealt) == "table" and num(s.dealt[id], 0, 1e6, nil) or nil end
	W.news = {}
	for _, n in ipairs(type(s.news) == "table" and s.news or {}) do
		if type(n) == "table" and paper.weight[n.id or ""] and paper.good(n.args) then W.news[#W.news + 1] = { id = n.id, args = n.args, value = num(n.value, 0, 1e6, 0) } end
	end
	W.paper = paper.read(W, s.paper)
end
return M
