-- Соперники: нанимают, покупают, улучшают и ездят в налёты. Правила для них те же, что для игрока.
local R = require("src.data.rules")
local B = require("src.data.business_db")
local G = require("src.data.gangs_db")
local city = require("src.core.city")
local eco = require("src.core.economy")
local cars = require("src.core.cars")
local units = require("src.core.units")
local odds = require("src.core.odds")
local cdb = require("src.data.city_db")
local floor, min, max = math.floor, math.min, math.max
local M = {}

local function value(i) return B[city.biz[i].kind].income end
local function own(W, id)
	local out = {}
	for i, b in ipairs(W.biz) do if b.owner == id then out[#out + 1] = i end end
	table.sort(out, function(a, b) local x, y = value(a), value(b) if x ~= y then return x > y end return a < b end)
	return out
end

--- По человеку на каждое заведение, начиная с дорогих.
function M.spread(W, g)
	local free = W:members(g.id, "free")
	for pass = 1, 2 do
		for _, i in ipairs(own(W, g.id)) do
			if #free <= (pass == 1 and 0 or 3) then return end
			if #W:guards(i) < pass and pass <= W:guard_cap(i) then
				local m = table.remove(free)
				m.state, m.biz = "guard", i
				units.guard(W, m, i, true)
			end
		end
	end
end

local function hire(W, g)
	local free = #W:members(g.id, "free")
	if free > 4 then return end
	local roles = { "thug", "gunman" }
	if W.day > 3 then roles[#roles + 1] = "shotgun" end
	if W.day > 7 then roles[#roles + 1] = "tommy" end
	local role = W.rng:pick(roles)
	local ok, _, price = eco.can_hire(W, g.id, role)
	if ok and g.money > price * 1.5 then eco.hire(W, g.id, role) end
end

local function invest(W, g)
	local likes = {}
	for _, k in ipairs(G[g.id].likes) do likes[k] = 1.6 end
	local hq = city.hq[G[g.id].home]
	local best, bs = nil, 0
	for i, b in ipairs(W.biz) do
		local lot = city.biz[i]
		local price = eco.price(W, i)
		if not b.owner and not b.cap and price * 1.25 < g.money then
			local far = 1 + (math.abs(lot.x - hq.x) + math.abs(lot.z - hq.z)) / 90
			local s = (likes[lot.kind] or 1) / far * (lot.district == G.player.home and W.day < 6 and 0 or 1) * W.rng:range(0.8, 1.2)
			if s > bs then best, bs = i, s end
		end
	end
	if best and bs > 0.2 then return eco.buy(W, g.id, best) end
	local list = own(W, g.id)
	if #list > 0 then
		local i = W.rng:pick(list)
		local ok, _, price = eco.can_upgrade(W, g.id, i)
		if ok and g.money > price * 2 then eco.upgrade(W, g.id, i) end
	end
end

-- ================================================================ ПЛАН НА НОЧЬ
-- Нападают только ночью. В сумерках каждая семья решает, куда поедет и с кем: W.night = { { gang, biz, at, men }, ... }.

local function beside(a, b)
	local p, q = cdb.districts[a], cdb.districts[b]
	return (p.cols[1] == q.cols[1]) ~= (p.rows[1] == q.rows[1])
end
--- Ездят в свой район и в соседние с теми, где уже есть заведение.
function M.reach(W, gang, district)
	for i, b in ipairs(W.biz) do
		local d = city.biz[i].district
		if b.owner == gang and (d == district or beside(d, district)) then return true end
	end
	return false
end

--- Сколько налётов на игрока выдержит эта ночь.
function M.raids(W)
	local p = W.gangs.player
	if W.mercy and W.mercy == W.day then return 0 end
	return R.RAIDS[p.stage] + (p.stage >= R.PORT_STAGE and select(2, eco.share(W, "player", "center")) > 0 and 1 or 0)
end

local function choose(W, g, player, taken, district)
	local hq = city.hq[G[g.id].home]
	local best, bs = nil, 0
	for i, b in ipairs(W.biz) do
		local lot = city.biz[i]
		local mine = b.owner == "player"
		if b.owner and b.owner ~= g.id and not taken[i] and not b.cap and not W:shielded(i, g.id) and (not mine or player) and (not district or (mine and lot.district == district)) and M.reach(W, g.id, lot.district) then
			local far = 1 + (math.abs(lot.x - hq.x) + math.abs(lot.z - hq.z)) / 120
			local s = value(i) ^ 0.5 / far / (1 + 0.9 * #W:guards(i)) * W.rng:range(0.6, 1.4)
			if s > bs then best, bs = i, s end
		end
	end
	return best
end

--- Кто и в каком районе ночью нападёт на игрока. Решается на рассвете, чтобы слух в газете был правдой.
function M.omen(W)
	if M.raids(W) < 1 then return nil end
	local list = {}
	for _, id in ipairs(G.order) do
		if id ~= "player" and W.gangs[id] and W.rng:chance(min(0.95, 0.75 * G[id].temper)) then
			local i = choose(W, W.gangs[id], true, {}, nil)
			if i and W.biz[i].owner == "player" then list[#list + 1] = { gang = id, district = city.biz[i].district } end
		end
	end
	return #list > 0 and W.rng:pick(list) or nil
end

local function party(W, g, n)
	local free = W:members(g.id, "free")
	if #free == 0 then free[1] = W:new_member(g.id, "thug") end
	local out = {}
	for k = 1, min(n, #free) do out[k] = free[k] free[k].state = "ready" end
	return out
end

function M.plan(W)
	W.night = {}
	local left, taken = M.raids(W), {}
	local size = W.day == 1 and 1 or min(4, 2 + floor(W.day / 5))
	local function add(g, i, delay)
		taken[i] = true
		W.night[#W.night + 1] = { gang = g.id, biz = i, at = W.t + delay, men = party(W, g, size) }
	end
	local eye = W.eye
	if eye and left > 0 and W.gangs[eye.gang] and W.truce ~= eye.gang then
		local i = choose(W, W.gangs[eye.gang], true, taken, eye.district)
		if i then add(W.gangs[eye.gang], i, W.day == 1 and 2 or W.rng:range(5, 20)) left = left - 1 end
	end
	for _, id in ipairs(G.order) do
		local g = W.gangs[id]
		if g and id ~= "player" and not (eye and eye.gang == id) and W.rng:chance(min(0.95, 0.6 * G[id].temper)) and #W:members(id, "free") >= 2 then
			local i = choose(W, g, left > 0 and W.day > 1 and W.truce ~= id, taken)
			if i then
				local mine = W.biz[i].owner == "player"
				if mine then left = left - 1 end
				add(g, i, W.day == 1 and 2 or mine and W.rng:range(45, 80) or W.rng:range(5, 80))
			end
		end
	end
	W.eye = nil
end

--- План для сохранения. Выехавший налёт поедет заново: перезагрузкой страницы от него не уйти.
function M.pack(W)
	if W.phase ~= "night" then return nil end
	local out = {}
	for _, r in ipairs(W.raids) do if r.kind == "raid" and not r.done and (r.phase == "drive" or r.phase == "fight") then out[#out + 1] = { r.gang, r.biz, math.floor(W.t) + 5, #r.members } end end
	for _, n in ipairs(W.night or {}) do out[#out + 1] = { n.gang, n.biz, math.floor(n.at), #n.men } end
	return out
end
function M.unpack(W, list)
	if W.phase ~= "night" or type(list) ~= "table" then return end
	W.night = {}
	for k, n in ipairs(list) do
		local g = type(n) == "table" and n[1] ~= "player" and W.gangs[n[1] or ""]
		if g and k <= 6 and city.biz[n[2] or 0] and tonumber(n[3]) then
			W.night[#W.night + 1] = { gang = g.id, biz = n[2], at = max(W.t, min(W.t + R.DAY, tonumber(n[3]))), men = party(W, g, max(1, min(4, floor(tonumber(n[4]) or 1)))) }
		end
	end
end

--- Советы на ночь: заведения, которые отряд взял бы скорее всего. { biz, шанс }
function M.tips(W, n)
	local list = {}
	for i, b in ipairs(W.biz) do
		if b.owner ~= "player" and not b.cap and not eco.closed_stage(W, "player", i) then
			local lot = city.biz[i]
			local far = 1 + (math.abs(lot.x - W.boss.x) + math.abs(lot.z - W.boss.z)) / 120
			local p = odds.take(W, i)
			if p >= odds.BAD then list[#list + 1] = { biz = i, chance = p, s = value(i) ^ 0.7 / far * p } end
		end
	end
	table.sort(list, function(a, b) if a.s ~= b.s then return a.s > b.s end return a.biz < b.biz end)
	for k = #list, n + 1, -1 do list[k] = nil end
	return list
end

--- Налёт: люди садятся в машину у штаба и едут. men — кто едет, без него берут n свободных.
function M.raid(W, g, i, n, men)
	men = men or party(W, g, n)
	if #men < 1 then return end
	local hq = city.hq[G[g.id].home]
	local c = cars.new(W, W.rng:pick({ "sedan", "sedan", "limo" }), "raid", g.id, 0, 0)
	cars.drive(c, hq, city.biz[i])
	local r = { kind = "raid", gang = g.id, biz = i, car = c, home = hq, members = men, phase = "drive", t = 0 }
	for _, m in ipairs(men) do m.state = "raid" end
	c.crew = #men
	W.raids[#W.raids + 1] = r
	g.raid = r
	if W.biz[i].owner == "player" then W:emit("raid", { biz = i, gang = g.id, car = c }) end
	return r
end

-- выезжают в назначенный час; заведение успело сменить хозяина или закрыться щитом — остаются дома
local function depart(W)
	for k = #W.night, 1, -1 do
		local e = W.night[k]
		if W.t >= e.at then
			table.remove(W.night, k)
			local g, b = W.gangs[e.gang], W.biz[e.biz]
			local men = {}
			for _, m in ipairs(e.men) do if m.state == "ready" then men[#men + 1] = m end end
			if W.phase == "night" and b.owner and b.owner ~= e.gang and not b.cap and not W:shielded(e.biz, e.gang) and #men > 0 then M.raid(W, g, e.biz, #men, men)
			else for _, m in ipairs(men) do m.state = "free" end end
		end
	end
end

local function think(W, g)
	M.spread(W, g)
	hire(W, g)
	invest(W, g)
end

function M.second(W)
	if W.night then depart(W) end
	for _, id in ipairs(G.order) do
		local g = W.gangs[id]
		if g and id ~= "player" then
			g.think = g.think - 1
			if g.think <= 0 then g.think = W.rng:int(5, 9) think(W, g) end
		end
	end
end

-- ============================================================== ХОД НАЛЁТА
-- drive: едут; fight: на месте; back: садятся; home: едут домой. Полиция ездит так же (src/core/police.lua).
local function alive(r)
	local n = 0
	for _, u in ipairs(r.units or {}) do if u.hp > 0 and not u.gone then n = n + 1 end end
	return n
end

local function deploy(W, r)
	local lot = r.lot or city.biz[r.biz]
	local c = r.car
	r.units = {}
	local n = r.members and #r.members or r.cops
	for k = 1, n do
		local x, z = city.collide(c.x + (k - (n + 1) / 2) * 1.4, c.z - 2.2, 0.45)
		local m = r.members and r.members[k]
		local u = units.spawn(W, r.gang, m and m.role or "cop", x, z, m)
		u.order = { kind = "raid", x = lot.door_x + (k - (n + 1) / 2) * 1.7, z = lot.door_z + (k % 2) * 1.2, stop = 0.8 }
		r.units[k] = u
	end
	r.phase, r.t = "fight", 0
	if r.kind == "raid" then W:seize(r.gang, r.biz) else W:quarrel("police", r.suspect, 30) end
end

local function leave(W, r)
	r.phase, r.t = "back", 0
	for _, u in ipairs(r.units) do u.order = { kind = "board", x = r.car.x, z = r.car.z - 1.4, stop = 1.6 } end
	if r.kind == "raid" and W.biz[r.biz].cap and W.biz[r.biz].cap.gang == r.gang then W.biz[r.biz].cap = nil end
end

local function finish(W, r)
	for _, m in ipairs(r.members or {}) do if m.state == "raid" then m.state = "free" end end
	cars.remove(W, r.car)
	r.done = true
	local g = W.gangs[r.gang]
	if g and g.raid == r then g.raid = nil end
end

function M.update(W, dt)
	for i = #W.raids, 1, -1 do
		local r = W.raids[i]
		r.t = r.t + dt
		if r.phase == "drive" then
			if r.car.arrived then deploy(W, r) elseif r.t > 150 then finish(W, r) end
		elseif r.phase == "fight" then
			local n = alive(r)
			if n == 0 then r.phase, r.t = "wait", 0
				if r.kind == "raid" and W.biz[r.biz].cap and W.biz[r.biz].cap.gang == r.gang then W.biz[r.biz].cap = nil end
				if r.kind == "raid" and W.biz[r.biz].owner == "player" then W:emit("repelled", { biz = r.biz, gang = r.gang }) end
			elseif r.kind == "raid" then
				if W.biz[r.biz].owner == r.gang then
					-- один или двое остаются, остальные домой
					local left = 0
					for _, m in ipairs(r.members) do
						if m.state == "raid" and m.unit and left < 2 and #W:guards(r.biz) < W:guard_cap(r.biz) then
							left = left + 1
							m.state, m.biz = "guard", r.biz
							for k, u in ipairs(r.units) do if u == m.unit then table.remove(r.units, k) break end end
							units.guard(W, m, r.biz)
						end
					end
					leave(W, r)
				elseif r.t > 75 or W.phase ~= "night" then leave(W, r) end -- с рассветом уезжают
			else require("src.core.police").chase(W, r, dt, function() leave(W, r) end) end
		elseif r.phase == "back" then
			local n = 0
			for _, u in ipairs(r.units) do
				if u.hp > 0 and not u.gone then
					if (u.x - r.car.x) ^ 2 + (u.z - r.car.z) ^ 2 < 9 then units.remove(W, u) else n = n + 1 end
				end
			end
			if n == 0 or r.t > 20 then
				for _, u in ipairs(r.units) do if u.hp > 0 then units.remove(W, u) end end
				r.phase, r.t = "home", 0
				cars.drive(r.car, r.lot or city.biz[r.biz], r.home)
			end
		elseif r.phase == "wait" then
			if r.t > 6 then r.phase, r.t = "home", 0 cars.drive(r.car, r.lot or city.biz[r.biz], r.home) end
		elseif r.car.arrived or r.t > 150 then finish(W, r) end
		if r.done then table.remove(W.raids, i) end
	end
end

return M
