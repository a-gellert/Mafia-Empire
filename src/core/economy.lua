-- Деньги, влияние, звание игрока. Каждая проверка can_* отвечает: можно ли, почему нет, цена.
-- Доход считается строками (rows), поэтому интерфейс показывает, из чего он сложился.
local R = require("src.data.rules")
local B = require("src.data.business_db")
local F = require("src.data.fighters_db")
local CARS = require("src.data.cars_db")
local STAGES = require("src.data.stages_db")
local HQ = require("src.data.hq_db")
local city = require("src.core.city")
local cdb = require("src.data.city_db")
local floor, min, max = math.floor, math.min, math.max
local M = {}

-- ================================================================== ВЛИЯНИЕ
--- Доля банды в районе 0..1 и её заведения там.
function M.share(W, gang, district)
	local mine, all, n = 0, 0, 0
	for i, lot in ipairs(city.biz) do
		if lot.district == district then
			local w = B[lot.kind].weight
			all = all + w
			if W.biz[i].owner == gang then mine, n = mine + w, n + 1 end
		end
	end
	return mine / all, n
end
function M.controls(W, gang, district) return M.share(W, gang, district) >= R.CONTROL end
function M.districts(W, gang)
	local n = 0
	for _, id in ipairs(cdb.order) do if M.controls(W, gang, id) then n = n + 1 end end
	return n
end
function M.count(W, gang)
	local n = 0
	for _, b in ipairs(W.biz) do if b.owner == gang then n = n + 1 end end
	return n
end

-- пересчитывается раз в секунду мира и сразу после захвата или покупки (W.dirty)
local function district_perks(W, gang)
	local out = {}
	for _, id in ipairs(cdb.order) do out[id] = { loyalty = 0, income = 0, control = M.controls(W, gang, id) and R.CONTROL_BONUS or 0 } end
	local trade = 0
	for i, lot in ipairs(city.biz) do
		local s, d = W.biz[i], B[lot.kind]
		if s.owner == gang and not s.closed then
			local p = out[lot.district]
			if d.perk == "loyalty" then p.loyalty = p.loyalty + d.value
			elseif d.perk == "district" then p.income = p.income + d.value
			elseif d.perk == "trade" then trade = trade + d.value end
		end
	end
	return out, trade
end

--- Доход заведения в минуту: сумма и строки { ключ, число }.
function M.biz_income(W, i, perks, trade)
	local s, lot = W.biz[i], city.biz[i]
	local d = B[lot.kind]
	if not s.owner then return d.income, { { "base", d.income } } end
	if not perks then perks, trade = district_perks(W, s.owner) end
	local p = perks[lot.district]
	local base = d.income * (1 + (s.level - 1) * R.LEVEL_K)
	local rows = { { "base", base } }
	local sum = base
	local function add(key, k) if math.abs(k) > 0.001 then local v = base * k sum = sum + v rows[#rows + 1] = { key, v } end end
	add("loyalty", s.loyalty / 200 - 0.5)
	add("control", p.control)
	add("district", d.perk == "district" and 0 or p.income)
	add("trade", trade)
	if s.closed then rows[#rows + 1] = { "closed", -sum } sum = 0 end
	return sum, rows
end

--- Доход и расход банды в минуту.
function M.budget(W, gang)
	local perks, trade = district_perks(W, gang)
	local income, wages = 0, 0
	for i, s in ipairs(W.biz) do
		if s.owner == gang then
			s.income = M.biz_income(W, i, perks, trade)
			income = income + s.income
		end
	end
	for _, m in ipairs(W.gangs[gang].members) do wages = wages + (F[m.role].wage or 0) end
	return income, wages
end

function M.crew_cap(W, gang)
	local g = W.gangs[gang]
	local bars = 0
	for i, s in ipairs(W.biz) do if s.owner == gang and B[city.biz[i].kind].perk == "crew" then bars = bars + B[city.biz[i].kind].value end end
	if gang == "player" then return STAGES[g.stage].men + bars end
	return 5 + bars + M.count(W, gang)
end
function M.squad_cap(W) return STAGES[W.gangs.player.stage].squad end

-- ================================================================== ЗВАНИЕ
--- Чего не хватает до следующего звания: { { "biz", есть, надо }, ... }, nil — выше некуда.
function M.next_stage(W)
	local g = W.gangs.player
	local s = STAGES[g.stage + 1]
	if not s then return nil end
	local need = {}
	if s.biz then need[#need + 1] = { "biz", M.count(W, "player"), s.biz } end
	if s.districts then need[#need + 1] = { "districts", M.districts(W, "player"), s.districts } end
	if s.hq then need[#need + 1] = { "hq", g.hq, s.hq } end
	return need, s
end
function M.check_stage(W)
	local g = W.gangs.player
	local need = M.next_stage(W)
	if not need then return end
	for _, n in ipairs(need) do if n[2] < n[3] then return end end
	g.stage = g.stage + 1 -- звание не отнимают, даже если заведение потеряно
	W:emit("stage", { stage = g.stage })
	return true
end

-- ================================================================ СЧЁТ БАНДЫ
function M.earn(g, v, why)
	g.money = g.money + v
	g.book[why] = (g.book[why] or 0) + v
end
function M.spend(g, v, why)
	if g.money + 1e-6 < v then return false end
	M.earn(g, -v, why)
	return true
end

function M.tick(W, dt)
	for id, g in pairs(W.gangs) do
		if W.dirty or not g.income then g.income, g.wages = M.budget(W, id) end
		M.earn(g, g.income * dt / 60, "income")
		local wage = min(g.money, g.wages * dt / 60)
		M.earn(g, -wage, "wages")
	end
	W.dirty = nil
end

-- ============================================================== ЧТО МОЖНО КУПИТЬ
function M.price(W, i)
	local d = B[city.biz[i].kind]
	return floor(d.price * (1 + (W.biz[i].level - 1) * R.LEVEL_PRICE) / 5 + 0.5) * 5
end
function M.can_buy(W, gang, i)
	local s = W.biz[i]
	local price = M.price(W, i)
	if s.owner == gang then return false, "own", price end
	if s.owner then return false, "taken", price end
	if W.gangs[gang].money < price then return false, "money", price end
	return true, nil, price
end
function M.buy(W, gang, i)
	local ok, why, price = M.can_buy(W, gang, i)
	if not ok then return false, why end
	M.spend(W.gangs[gang], price, "business")
	W:take_over(i, gang, R.LOYAL_BOUGHT, "buy")
	return true
end

function M.can_upgrade(W, gang, i)
	local s = W.biz[i]
	local d = B[city.biz[i].kind]
	if s.owner ~= gang then return false, "alien", 0 end
	if s.level >= R.MAX_LEVEL then return false, "max", 0 end
	local price = floor(d.price * (s.level + 0.2) / 5 + 0.5) * 5
	if W.gangs[gang].money < price then return false, "money", price end
	return true, nil, price
end
function M.upgrade(W, gang, i)
	local ok, why, price = M.can_upgrade(W, gang, i)
	if not ok then return false, why end
	M.spend(W.gangs[gang], price, "business")
	W.biz[i].level = W.biz[i].level + 1
	W.dirty = true
	W:emit("upgrade", { biz = i, gang = gang })
	return true
end

function M.can_hire(W, gang, role)
	local g, d = W.gangs[gang], F[role]
	if d.stage and gang == "player" and g.stage < d.stage then return false, "stage", d.price, d.stage end
	if #g.members >= M.crew_cap(W, gang) then return false, "crew", d.price end
	if g.money < d.price then return false, "money", d.price end
	return true, nil, d.price
end
function M.hire(W, gang, role)
	local ok, why, price = M.can_hire(W, gang, role)
	if not ok then return false, why end
	M.spend(W.gangs[gang], price, "crew")
	W.dirty = true
	return true, W:new_member(gang, role)
end

function M.can_hq(W, gang)
	local g = W.gangs[gang]
	local d = HQ[g.hq + 1]
	if not d then return false, "max", 0 end
	if d.districts and M.districts(W, gang) < d.districts then return false, "districts", d.price, d.districts end
	if g.money < d.price then return false, "money", d.price end
	return true, nil, d.price
end
function M.upgrade_hq(W, gang)
	local ok, why, price = M.can_hq(W, gang)
	if not ok then return false, why end
	local g = W.gangs[gang]
	M.spend(g, price, "hq")
	g.hq = g.hq + 1
	W:emit("hq", { gang = gang, level = g.hq })
	return true
end

function M.can_car(W, kind)
	local g, d = W.gangs.player, CARS[kind]
	if g.cars[kind] then return false, "own", d.price end
	local garage = false
	for i, s in ipairs(W.biz) do if s.owner == "player" and B[city.biz[i].kind].perk == "cars" then garage = true end end
	if not garage then return false, "garage", d.price end
	if g.money < d.price then return false, "money", d.price end
	return true, nil, d.price
end
function M.buy_car(W, kind)
	local ok, why, price = M.can_car(W, kind)
	if not ok then return false, why end
	local g = W.gangs.player
	M.spend(g, price, "cars")
	g.cars[kind] = true
	g.car = kind
	W:emit("car_bought", { kind = kind })
	return true
end

--- Доход, пока игрока не было: часть чистого дохода, не больше нескольких часов.
function M.offline(W, seconds)
	local income, wages = M.budget(W, "player")
	return floor(max(0, income - wages) * min(seconds, R.OFFLINE_MAX) / 60 * R.OFFLINE_K)
end

return M
