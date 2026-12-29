-- Проверки правил без движка: luajit-64.exe tools/tests/run.lua   (из корня проекта)
package.path = "./?.lua;" .. package.path
local World = require("src.core.world")
local city = require("src.core.city")
local eco = require("src.core.economy")
local B = require("src.data.business_db")
local R = require("src.data.rules")
local G = require("src.data.gangs_db")
local actions = require("src.core.actions")
local cars = require("src.core.cars")
local brain = require("src.core.brain")
local jobs = require("src.core.jobs")
local police = require("src.core.police")
local day = require("src.core.day")
local events = require("src.core.events")
local paper = require("src.core.paper")
local odds = require("src.core.odds")
local STAGES = require("src.data.stages_db")

local only = arg[1]
local passed, failed = 0, 0
local function test(name, fn)
	if only and not name:find(only, 1, true) then return end
	local ok, err = xpcall(fn, debug.traceback)
	if ok then passed = passed + 1 print("ok    " .. name) else failed = failed + 1 print("FAIL  " .. name .. "\n" .. err) end
end
local function eq(a, b, msg) if a ~= b then error((msg or "") .. " получили " .. tostring(a) .. ", ждали " .. tostring(b), 2) end end
local function near(a, b, e, msg) if math.abs(a - b) > (e or 1e-6) then error((msg or "") .. " получили " .. a .. ", ждали " .. b, 2) end end
local function run(w, sec, input) for _ = 1, sec * 30 do w:step(type(input) == "function" and input(w) or input) end end
local function walk_to(w, x, z, limit)
	for _ = 1, (limit or 60) * 30 do
		local b = w.boss
		local dx, dz = x - b.x, z - b.z
		if dx * dx + dz * dz < 1.5 then w:step({}) return true end
		w:step({ x = dx, z = dz })
	end
	return false
end
local function find(kind, district) for i, l in ipairs(city.biz) do if l.kind == kind and (not district or l.district == district) then return i end end end
local function put(w, i) local l = city.biz[i] w.boss.x, w.boss.z = l.door_x, l.door_z w.trail = { { l.door_x, l.door_z } } end
--- Ставит часы мира без событий: сутки и час.
local function clock(w, d, c) w.t = day.time(d, c) day.set(w) end
local function calm(w) for id, g in pairs(w.gangs) do if id ~= "player" then g.think = 1e9 end end end

test("город: 30 заведений, 4 штаба, районы", function()
	eq(#city.biz, 30)
	local kinds, per = {}, {}
	for _, l in ipairs(city.biz) do kinds[l.kind] = (kinds[l.kind] or 0) + 1 per[l.district] = (per[l.district] or 0) + 1 eq(l.front, 1, l.kind) end
	for _, k in ipairs(B.order) do assert(kinds[k], "нет " .. k) end
	for _, d in ipairs({ "rust", "docks", "mill", "center" }) do assert(city.hq[d], d) assert(per[d] >= 7, d) end
end)

test("город: двери не в стенах, стены держат", function()
	for _, l in ipairs(city.lots) do assert(not city.solid(l.door_x, l.door_z), l.kind .. l.id) end
	for _, l in ipairs(city.lots) do
		if l.kind ~= "park" and l.kind ~= "yard" and l.kind ~= "kiosk" then
			local x, z = city.collide(l.x, l.z, 0.5)
			assert(not city.solid(x, z), l.kind)
		end
	end
	local x = city.collide(9999, 0, 1)
	near(x, city.LIMIT_X - 1)
end)

test("пути: от каждого заведения к каждому, по своей полосе", function()
	for a = 1, #city.biz do
		for b = 1, #city.biz do
			if a ~= b then
				local p = city.route(city.biz[a], city.biz[b])
				assert(p.len > 0 and p.len < 900, a .. "-" .. b .. " " .. p.len)
				for s = 0, p.len, 3 do
					local x, z = city.along(p, s)
					assert(not city.solid(x, z), "путь в стене")
				end
				local e = city.stop_at(city.biz[b])
				local x, z = city.along(p, p.len)
				near(x, e[1], 0.01) near(z, e[2], 0.01)
			end
		end
	end
end)

test("старт: у игрока киоск и двое, у соперников свои районы", function()
	local w = World.new(1)
	eq(eco.count(w, "player"), 1) eq(#w.gangs.player.members, 2) eq(#w:members("player", "squad"), 2)
	for _, id in ipairs({ "moretti", "irish", "north" }) do assert(eco.count(w, id) >= 4, id) end
	eq(w.gangs.east, nil)
end)

test("доход: строки складываются в сумму, верность и район влияют", function()
	local w = World.new(1)
	for i, l in ipairs(city.biz) do if l.district == "rust" then w.biz[i].owner = "player" w.biz[i].loyalty = 100 end end
	local i = find("bar", "rust")
	local sum, rows = eco.biz_income(w, i)
	local s = 0
	for _, r in ipairs(rows) do s = s + r[2] end
	near(s, sum) near(sum, 50 * 1.2)
	assert(eco.controls(w, "player", "rust"))
	w.biz[i].loyalty = 0
	near((eco.biz_income(w, i)), 50 * 0.7)
end)

test("покупка: цена, отказ без денег, деньги списаны", function()
	local w = World.new(1)
	local i = find("barber", "rust")
	w.gangs.player.money = 10
	local ok, why = eco.buy(w, "player", i)
	eq(ok, false) eq(why, "money")
	w.gangs.player.money = 1000
	assert(eco.buy(w, "player", i))
	eq(w.biz[i].owner, "player") eq(w.gangs.player.money, 1000 - B.barber.price)
	local taken = nil
	for k, b in ipairs(w.biz) do if b.owner == "irish" then taken = k end end
	local _, why2 = eco.can_buy(w, "player", taken) eq(why2, "taken")
end)

test("наём: предел банды и звание", function()
	local w = World.new(1)
	w.gangs.player.money = 1e6
	local _, why = eco.can_hire(w, "player", "thug") eq(why, "crew")
	w.gangs.player.stage = 2
	assert(eco.hire(w, "player", "thug"))
	local _, w2 = eco.can_hire(w, "player", "tommy") eq(w2, "stage")
end)

test("звание растёт с числом заведений", function()
	local w = World.new(1) calm(w)
	w.gangs.player.money = 5000
	eco.buy(w, "player", find("barber", "rust")) eco.buy(w, "player", find("bar", "rust"))
	run(w, 2)
	eq(w.gangs.player.stage, 2)
end)

test("ходьба: босс доходит, отряд рядом", function()
	local w = World.new(3) calm(w)
	local h = city.hq.rust
	assert(walk_to(w, h.door_x - 40, h.door_z + 1, 20), "не дошёл")
	run(w, 3)
	for _, m in ipairs(w:members("player", "squad")) do
		local d = math.sqrt((m.unit.x - w.boss.x) ^ 2 + (m.unit.z - w.boss.z) ^ 2)
		assert(d < 8, "отстал на " .. d)
	end
end)

test("захват ничейного: стоим в круге, заведение наше", function()
	local w = World.new(1) calm(w)
	local i = find("barber", "rust")
	put(w, i)
	assert(w:seize("player", i))
	run(w, 8)
	eq(w.biz[i].owner, "player") assert(w.gangs.player.heat > 0)
end)

test("захват чужого: сначала охрана, потом дверь", function()
	local w = World.new(1) calm(w)
	local i
	for k, b in ipairs(w.biz) do if b.owner == "irish" and #w:guards(k) == 1 then i = k end end
	put(w, i)
	for _ = 1, 2 do w:new_member("player", "tommy") end
	w.gangs.player.stage = 5
	for _, m in ipairs(w:members("player", "free")) do w:join(m) end
	for _, m in ipairs(w:members("player", "squad")) do m.unit.x, m.unit.z = w.boss.x + 1, w.boss.z + 1 end
	assert(w:seize("player", i))
	assert(w:hostile("player", "irish"))
	w:step({})
	eq(w.biz[i].cap.stop, true)
	run(w, 40)
	eq(w.biz[i].owner, "player") eq(w.biz[i].loyalty < 60, true)
end)

test("охрана: встаёт на пост и снимается", function()
	local w = World.new(1) calm(w)
	local i = 0
	for k, b in ipairs(w.biz) do if b.owner == "player" then i = k end end
	assert(w:post(i)) eq(#w:guards(i), 1)
	run(w, 25)
	local u = w:guards(i)[1].unit
	assert(math.abs(u.x - city.biz[i].door_x) < 4, "не на посту")
	assert(w:unpost(i)) eq(#w:guards(i), 0)
end)

test("машина: сесть с отрядом, проехать, выйти", function()
	local w = World.new(1) calm(w)
	local c = w.player_car
	w.boss.x, w.boss.z = c.x + 2.5, c.z + 1
	assert(w:enter_car())
	run(w, 4)
	eq(#c.riders, 2, "пассажиры")
	run(w, 4, { x = -1, z = 0 })
	assert(c.v > 5, "не едет " .. c.v)
	run(w, 3)
	assert(w:out_of_car()) eq(w.boss.car, nil)
	assert(not city.solid(w.boss.x, w.boss.z))
	for _, m in ipairs(w:members("player", "squad")) do eq(m.unit.car, nil) end
end)

test("машина: не проходит сквозь дома при любом вводе", function()
	local w = World.new(5) calm(w)
	local c = w.player_car
	w.boss.x, w.boss.z = c.x + 2, c.z
	w:enter_car()
	local r = require("src.core.rng").new(9)
	local dir = { x = 1, z = 0 }
	for k = 1, 30 * 180 do
		if k % 25 == 0 then local a = r:range(0, 6.28) dir = { x = math.cos(a), z = math.sin(a) } end
		w:step(dir)
		assert(not city.solid(c.x, c.z), "в стене")
		assert(math.abs(c.x) < city.LIMIT_X and math.abs(c.z) < city.LIMIT_Z)
	end
end)

test("налёт на игрока: едут, дерутся, исход есть, людей не теряем в учёте", function()
	local w = World.new(1) calm(w)
	local i
	i = find("bar", "rust")
	w:take_over(i, "player", 80, "buy")
	clock(w, 3, R.DUSK + 5)
	local g = w.gangs.irish
	for _ = 1, 4 do w:new_member("irish", "gunman") end
	assert(brain.raid(w, g, i, 3))
	local seen = false
	for _ = 1, 200 * 30 do w:step({}) if w.biz[i].cap then seen = true end if #w.raids == 0 then break end end
	assert(seen, "не доехали") eq(g.raid, nil)
	for _, m in ipairs(g.members) do assert(m.state ~= "raid", "застрял в налёте") end
end)

test("машины держатся вокруг игрока, семейные видны", function()
	local W = World.new(8)
	for i = 1, #W.biz do W:take_over(i, "player", 80, "buy") end
	run(W, 90)
	local n, mine = 0, 0
	for _, c in ipairs(W.cars) do
		if c.role == "traffic" then
			n = n + 1
			if c.gang == "player" then mine = mine + 1 end
			assert((c.x - W.boss.x) ^ 2 + (c.z - W.boss.z) ^ 2 < 130 * 130, "машина далеко")
		end
	end
	assert(n >= 15, "машин " .. n)
	assert(mine >= 5, "своих " .. mine)
end)
test("полиция: шум вызывает наряд, наряд уезжает", function()
	local w = World.new(1) calm(w)
	police.heat(w, "player", 50)
	run(w, 3)
	local cop
	for _, r in ipairs(w.raids) do if r.kind == "police" then cop = r end end
	assert(cop, "никто не поехал")
	for _, m in ipairs(w:members("player", "squad")) do w:dismiss(m) end
	w.gangs.player.next_cops = 1e9 -- только этот наряд: дальше город спокоен
	run(w, 320)
	assert(cop.done, "наряд застрял: " .. cop.phase)
	assert(w.gangs.player.heat < 35)
end)

test("босса уложили: просыпается у штаба, деньги частью", function()
	local w = World.new(1) calm(w)
	w.gangs.player.money = 1000
	require("src.core.units").hurt(w, w.boss, 9999)
	run(w, 5)
	assert(w.boss.hp > 0) assert(w.gangs.player.money < 960 and w.gangs.player.money > 850)
end)

test("поручение: взять и доставить", function()
	local w = World.new(1) calm(w)
	run(w, 12)
	assert(#w.offers > 0)
	put(w, w.offers[1])
	local ok
	for _, a in ipairs(actions.list(w)) do if a.id == "job" then ok = actions.run(w, a.id, a.arg) end end
	assert(ok and w.job)
	local money = w.gangs.player.money
	put(w, w.job.to)
	w:step({})
	eq(w.job, nil) assert(w.gangs.player.money > money)
end)

test("сохранение: туда и обратно, битое чинится", function()
	local w = World.new(4)
	run(w, 60, { x = -1 })
	w.gangs.player.money = 777
	local s = w:save()
	local v = World.load(s)
	eq(v.gangs.player.money, 777) eq(#v.gangs.irish.members, #w.gangs.irish.members)
	for i in ipairs(w.biz) do eq(v.biz[i].owner, w.biz[i].owner) end
	run(v, 5)
	eq(World.load("мусор"), nil) eq(World.load({ gangs = {}, biz = {} }), nil)
	s.gangs.player.money, s.biz[1], s.gangs.irish.members[1] = 0 / 0, "x", { 1, "нет такого" }
	s.gangs.north = nil
	s.x = "a"
	local f = assert(World.load(s))
	run(f, 5)
end)

test("одинаковый запуск даёт одинаковый мир", function()
	local function sum(seed)
		local w = World.new(seed)
		run(w, 240, function(q) return { x = math.sin(q.t), z = math.cos(q.t * 0.7) } end)
		local s = 0
		for _, u in ipairs(w.units) do s = s + u.x * 3 + u.z * 7 + u.hp end
		for id, g in pairs(w.gangs) do s = s + g.money end
		return s
	end
	near(sum(11), sum(11), 1e-6)
end)

-- ==================================================================== СУТКИ
test("часы: сутки идут по порядку, первые короче, обратный пересчёт сходится", function()
	local d, c = day.at(0) eq(d, 1) eq(c, R.FIRST_CLOCK)
	eq((day.at(R.FIRST - 0.01)), 1) eq((day.at(R.FIRST)), 2) eq((day.at(R.FIRST + R.DAY)), 3)
	local ld, lc = 1, 0
	for t = 0, 3000, 0.5 do
		local a, b = day.at(t)
		assert(a > ld or b >= lc, "время идёт назад") ld, lc = a, b
		near(day.time(a, b), t, 1e-6)
	end
	eq(day.phase(0), "day") eq(day.phase(R.DUSK), "night") eq(day.phase(R.DAWN), "dawn")
end)

test("сутки: одни сумерки и один рассвет, есть план и номер газеты", function()
	local w = World.new(6)
	local dusk, dawn = 0, 0
	for _ = 1, (R.FIRST + R.DAY + 5) * 30 do
		w:step({})
		for _, e in ipairs(w:drain()) do
			if e.type == "dusk" then dusk = dusk + 1 assert(w.night, "нет плана") end
			if e.type == "dawn" then dawn = dawn + 1 assert(w.paper and #w.paper.notes == 2 and w.paper.rumor, "нет номера") end
		end
	end
	eq(dusk, 2) eq(dawn, 2) eq(w.day, 3)
end)

test("рассвет: жалованье и лечение списаны, ремонт открывает взятое", function()
	local w = World.new(1) calm(w)
	local g = w.gangs.player
	local i, k = find("barber", "rust"), find("restaurant", "rust")
	w:take_over(i, "player", 50, "seize") w:take_over(k, "player", 50, "seize")
	assert(w.biz[i].broken) eq((eco.biz_income(w, i)), 0, "стоит до ремонта")
	g.money, g.due.doctor = 300, 40
	local _, wages = eco.budget(w, "player")
	eq(wages, 100, "двое стрелков по 50")
	eq(day.bill(w), 100 + 40 + eco.repair(i) + eco.repair(k))
	clock(w, 1, R.DAY - 0.1)
	run(w, 1)
	eq(w.day, 2) eq(w.biz[i].broken, nil, "парикмахерскую починили") eq(w.biz[k].broken, true, "на ресторан не хватило")
	assert(g.money < 300 - 100 - 40 - eco.repair(i) + 5 and g.money >= 0, "касса " .. g.money)
	eq(g.due.doctor, nil)
end)

test("ремонт сразу: деньги списаны, заведение работает", function()
	local w = World.new(1) calm(w)
	local i = find("barber", "rust")
	w:take_over(i, "player", 50, "seize")
	w.gangs.player.money = 10
	local _, why = eco.fix(w, "player", i) eq(why, "money")
	w.gangs.player.money = 500
	put(w, i)
	local seen for _, a in ipairs(actions.list(w)) do if a.id == "fix" then seen = actions.run(w, a.id, a.arg) end end
	assert(seen) eq(w.gangs.player.money, 500 - eco.repair(i)) assert(eco.biz_income(w, i) > 0)
end)

test("не хватило на жалованье: касса не уходит в минус, хозяева недовольны", function()
	local w = World.new(1) calm(w)
	w.gangs.player.money = 0
	clock(w, 1, R.DAY - 0.05)
	local before = w.biz[w.home].loyalty
	run(w, 1)
	assert(w.gangs.player.money >= 0 and w.gangs.player.money < 5)
	assert(w.biz[w.home].loyalty < before - 3, "верность не упала")
end)

test("щит: взятое не отбить эту ночь и следующую, игроку чужой щит не помеха", function()
	local w = World.new(1) calm(w)
	local i = find("bar", "rust")
	clock(w, 2, R.DUSK + 1)
	w:take_over(i, "player", 50, "seize")
	for _, d in ipairs({ 2, 3 }) do clock(w, d, R.DUSK + 9) local ok, why = w:seize("irish", i) eq(ok, false) eq(why, "shield") end
	clock(w, 4, R.DUSK + 9) assert(w:seize("irish", i), "щит не спал")
	w.biz[i].cap = nil
	w:take_over(i, "irish", 50, "seize")
	assert(w:shielded(i, "north")) assert(w:can_seize("player", i))
	eq(select(2, w:can_seize("irish", w.home)), "shield", "первый киоск не отбирают")
end)

test("налёты: только ночью, не больше положенного, только до соседнего района", function()
	for seed = 1, 6 do
		local w = World.new(seed)
		w.gangs.player.stage = 3
		for i, l in ipairs(city.biz) do if l.district == "rust" and w.biz[i].owner ~= "player" then w:take_over(i, "player", 80, "buy") end end
		w.gangs.player.think = 1e9
		local tonight = 0
		for _ = 1, (R.FIRST + 3 * R.DAY) * 30 do
			w:step({})
			for _, e in ipairs(w:drain()) do
				if e.type == "raid" then tonight = tonight + 1 eq(w.phase, "night", "налёт днём") assert(brain.reach(w, e.gang, city.biz[e.biz].district)) assert(e.biz ~= w.home)
				elseif e.type == "dawn" then assert(tonight <= R.RAIDS[w.gangs.player.stage], "налётов " .. tonight) tonight = 0 end
			end
			if w.phase == "day" and w.clock > 60 then for _, r in ipairs(w.raids) do assert(r.kind ~= "raid" or r.phase ~= "fight", "дерутся днём") end end
		end
	end
end)

test("слух правдив: названная семья едет в названный район", function()
	local heard, came = 0, 0
	for seed = 1, 12 do
		local w = World.new(seed)
		for i, l in ipairs(city.biz) do if l.district == "rust" and w.biz[i].owner ~= "player" then w:take_over(i, "player", 80, "buy") end end
		clock(w, 2, R.DAY - 0.05)
		run(w, 1)
		local r = w.paper.rumor
		if r[1] == "p_eye" then
			heard = heard + 1
			run(w, R.DUSK + 1)
			for _, n in ipairs(w.night) do if n.gang == r[2][2] and city.biz[n.biz].district == r[3][2] and w.biz[n.biz].owner == "player" then came = came + 1 break end end
		end
	end
	assert(heard > 0, "слуха не было") eq(came, heard)
end)

test("тяжёлая ночь: следующей ночью на игрока не едут", function()
	local w = World.new(2) calm(w)
	for i, l in ipairs(city.biz) do if l.district == "rust" and w.biz[i].owner ~= "player" then w:take_over(i, "player", 80, "buy") end end
	clock(w, 3, R.DUSK - 0.05) run(w, 1)
	local n = 0
	for i, b in ipairs(w.biz) do if b.owner == "player" and i ~= w.home and n < 4 then n = n + 1 w:take_over(i, "irish", 50, "seize") end end
	clock(w, 3, R.DAY - 0.05) run(w, 1)
	eq(w.mercy, 4) eq(brain.raids(w), 0)
	clock(w, 5, 10) assert(brain.raids(w) > 0)
end)

test("решения: каждый вариант делает обещанное, без денег не даёт", function()
	for _, id in ipairs(events.order) do
		for k, o in ipairs(events.cards[id].options) do
			local w = World.new(3) calm(w)
			w.gangs.player.stage, w.last = 3, 1000
			local i = find("bar", "rust")
			w:take_over(i, "player", 50, "buy")
			local p = w.gangs.player
			p.money, p.heat = 5000, 50
			w.paper = { card = { id = id, biz = i, gang = "irish", district = "rust" } }
			local men, price = #p.members, events.price(w, o)
			if price > 0 then p.money = price - 1 local ok, why = events.choose(w, k) eq(ok, false) eq(why, "money") p.money = 5000 end
			assert(events.choose(w, k), id .. " " .. o.id)
			eq(p.money, 5000 - price, id)
			local f = o.fx
			if f.heat then near(p.heat, 50 + f.heat) end
			if f.loyal then near(w.biz[i].loyalty, 50 + f.loyal) end
			if f.all or f.area then near(w.biz[i].loyalty, 50 + (f.all or f.area)) end
			if f.cut then eq(w.biz[i].cut[1], f.cut[1]) local sum = eco.biz_income(w, i) w.biz[i].cut = nil assert(sum < eco.biz_income(w, i)) end
			if f.lose then eq(w.biz[i].owner, nil) end
			if f.man then eq(#p.members, men + 1) end
			if f.cool then eq(p.cool, f.cool) end
			if f.truce then eq(w.truce, "irish") end
			eq(events.choose(w, k), false, "второй раз нельзя")
		end
		local free = 0
		for _, o in ipairs(events.cards[id].options) do if o.free then free = free + 1 eq(o.cost, nil) end end
		eq(free, 1, "запасной вариант " .. id)
	end
end)

test("допуск по званию: склад не купить и не взять раньше времени", function()
	local w = World.new(1) calm(w)
	w.gangs.player.money = 1e6
	local i = find("port")
	local ok, why, _, need = eco.can_buy(w, "player", i) eq(ok, false) eq(why, "stage") eq(need, B.port.stage)
	local ok2, why2, need2 = w:can_seize("player", i) eq(ok2, false) eq(why2, "stage") eq(need2, B.port.stage)
	w.gangs.player.stage = 4 assert(eco.can_buy(w, "player", i)) assert(w:can_seize("player", i))
end)

test("улучшения: уровень открывает звание, пятый — половина Золотой мили", function()
	local w = World.new(1) calm(w)
	local p = w.gangs.player
	p.money = 1e7
	local _, why, _, need = eco.can_upgrade(w, "player", w.home) eq(why, "stage") eq(need, 2)
	p.stage = 5
	for l = 2, 4 do assert(eco.upgrade(w, "player", w.home)) eq(w.biz[w.home].level, l) end
	eq(select(2, eco.can_upgrade(w, "player", w.home)), "mile")
	local n = 0
	for i, l in ipairs(city.biz) do if l.district == "center" and n < STAGES.half then n = n + 1 w:take_over(i, "player", 80, "buy") end end
	assert(eco.upgrade(w, "player", w.home)) eq(select(2, eco.can_upgrade(w, "player", w.home)), "max")
	near((eco.biz_income(w, w.home)) / B.kiosk.income, 3.4, 0.9)
end)

test("порт: до звания «Дон» работает как склад", function()
	local w = World.new(1) calm(w)
	local i = find("port")
	w:take_over(i, "player", 100, "buy")
	near(select(2, eco.biz_income(w, i))[1][2], R.PORT_EARLY)
	w.gangs.player.stage = R.PORT_STAGE
	near(select(2, eco.biz_income(w, i))[1][2], B.port.income)
end)

test("доход за отсутствие: не больше суток, растёт до четырёх часов", function()
	local w = World.new(1) calm(w)
	for i, l in ipairs(city.biz) do if l.district == "rust" then w:take_over(i, "player", 80, "buy") end end
	local income, wages = eco.budget(w, "player")
	local full = eco.offline(w, 1e9)
	near(full, income * R.DAY / 60 - wages, 1) near(eco.offline(w, R.OFFLINE_MAX / 2), full / 2, 1) eq(eco.offline(w, 0), 0)
end)

test("прогноз: слова сходятся с шансом, больше людей — лучше", function()
	local w = World.new(1) calm(w)
	local i = find("bar", "rust")
	w:take_over(i, "player", 80, "buy") w.biz[i].level = 4
	local foes = { w:new_member("irish", "gunman"), w:new_member("irish", "gunman") }
	eq(odds.word(odds.hold(w, i, foes)), "bad")
	local was = odds.hold(w, i, foes)
	for _ = 1, 3 do w:post(i, w:new_member("player", "tommy")) local p = odds.hold(w, i, foes) assert(p >= was) was = p end
	eq(odds.word(was), "good")
end)

test("сохранение суток: щит, ремонт, урезанный доход, слух и газета возвращаются", function()
	local w = World.new(5) calm(w)
	local i = find("bar", "rust")
	w:take_over(i, "player", 50, "seize")
	w.biz[i].cut = { -0.2, 9 }
	clock(w, 2, R.DAY - 0.05) run(w, 1)
	w.biz[i].safe, w.biz[i].broken = 4, true
	w.gangs.player.book, w.gangs.player.cool = { income = 120, jobs = 30 }, 2.5
	w.eye, w.truce = { gang = "irish", district = "rust" }, "north"
	local s = w:save()
	local v = World.load(s)
	eq(v.day, 3) eq(v.biz[i].safe, 4) eq(v.biz[i].broken, true) eq(v.biz[i].cut[2], 9) eq(v.gangs.player.book.income, 120) eq(v.gangs.player.cool, 2.5)
	eq(v.eye.gang, "irish") eq(v.truce, "north") eq(v.paper.day, w.paper.day) eq(v.paper.head[1], w.paper.head[1]) eq(#v.paper.book, #w.paper.book)
	for _, bad in ipairs({ "мусор", { head = 5 }, { head = { "p_нет" }, notes = {}, book = {} }, { head = { "p_lost_1", { "biz", 999 } }, notes = { {}, {} }, book = {} } }) do
		s.paper, s.eye, s.news, s.dealt, s.truce, s.last = bad, bad, bad, bad, bad, bad
		local q = assert(World.load(s)) eq(q.paper, nil) eq(q.eye, nil)
		run(q, 5)
	end
end)

test("перезагрузка ночью: план и выехавший налёт не отменяются", function()
	local w = World.new(4) calm(w)
	for i, l in ipairs(city.biz) do if l.district == "rust" and w.biz[i].owner ~= "player" then w:take_over(i, "player", 80, "buy") end end
	clock(w, 3, R.DUSK - 0.05)
	w.eye = { gang = "irish", district = "rust" }
	run(w, 1)
	assert(#w.night > 0, "нет плана")
	local first = w.night[1]
	local v = World.load(w:save())
	eq(#v.night, #w.night) eq(v.night[1].biz, first.biz) eq(#v.night[1].men, #first.men) assert(v.gangs.player.income > 0)
	local planned = #w.night
	for _ = 1, 90 * 30 do w:step({}) if #w.raids > 0 then break end end
	eq(#w.raids, 1, "налёт не выехал") eq(w.raids[1].phase, "drive")
	local q = World.load(w:save())
	eq(#q.night, planned, "выехавший тоже в плане")
	local seen
	for _ = 1, 20 * 30 do q:step({}) for _, e in ipairs(q:drain()) do seen = seen or e.type == "raid" end end
	assert(seen, "после загрузки налёт пропал")
	local s = w:save() s.night = { 5, {}, { "мусор", 1, 1, 1 }, { "irish", 999, 1, 1 }, { "irish", 2, "x", 1 } }
	eq(#World.load(s).night, 0)
end)

test("слух о слабой охране: доступно по званию и не повторяется", function()
	local w, last, seen = World.new(3), nil, 0
	for d = 1, 12 do
		clock(w, d, R.DAY - 0.05) run(w, 1)
		local r = w.paper.rumor
		if r[1] == "p_weak" then
			seen = seen + 1
			eq(eco.closed_stage(w, "player", r[2][2]), nil) assert(r[2][2] ~= last, "повтор")
			last = r[2][2]
		else last = nil end
	end
	assert(seen > 2)
end)

print(("\nпрошло %d, упало %d"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
