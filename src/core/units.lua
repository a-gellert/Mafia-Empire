-- Люди на улице: движение, отряд, охрана, стрельба. Человек существует здесь, только пока он виден городу.
local R = require("src.data.rules")
local F = require("src.data.fighters_db")
local HQ = require("src.data.hq_db")
local city = require("src.core.city")
local sqrt, max, min, abs, atan2 = math.sqrt, math.max, math.min, math.abs, math.atan2
local M = {}
local RAD = 0.45
-- отряд рядом со стоящим боссом: по бокам, чтобы его не закрывать
local SIDES = { { -1.8, 0.2 }, { 1.8, 0.2 }, { -3.3, -0.4 }, { 3.3, -0.4 }, { -2.6, 1.5 }, { 2.6, 1.5 } }
local POSTS = { { -2.4, 0.2 }, { 2.4, 0.2 }, { -4.2, 0.5 }, { 4.2, 0.5 } }

function M.spawn(W, gang, role, x, z, member)
	local d = F[role]
	local k = member and F.ranks[member.rank].k or 1
	local g = W.gangs[gang]
	if member and member.state == "guard" and g then k = k * (1 + HQ[g.hq].guard) end
	local u = { id = W:id(), gang = gang, role = role, member = member, d = d, k = k, x = x, z = z, ox = x, oz = z, vx = 0, vz = 0, face = 0, oface = 0, hp = d.hp * k, max = d.hp * k, cd = 0, calm = 9, style = member and member.look or W.rng:int(1, 9999), scan = W.rng:next() * 0.25 }
	W.units[#W.units + 1] = u
	if member then member.unit = u end
	return u
end

local function remove(W, u)
	u.gone = true
	if u.member and u.member.unit == u then u.member.unit = nil end
end
M.remove = remove
function M.retire(W, m)
	if m.unit then m.unit.order = { kind = "leave", t = 6 } m.unit.member = nil m.unit = nil end
end

-- прибегает по тротуару сбоку, если босс рядом и это было бы видно
local function arrive(W, x, z)
	local b = W.boss
	if not b or (b.x - x) ^ 2 + (b.z - z) ^ 2 > 45 * 45 then return x, z end
	local sx = x + (x > 0 and -30 or 30)
	return city.collide(sx, z, RAD)
end

function M.guard(W, m, i, at_once)
	local lot = city.biz[i]
	local n = 0
	for _, q in ipairs(W.gangs[m.gang].members) do if q ~= m and q.state == "guard" and q.biz == i then n = n + 1 end end
	local p = POSTS[n % #POSTS + 1]
	local x, z = lot.door_x + p[1], lot.door_z + p[2]
	local u = m.unit
	if u and u.car then u.car = nil u.x, u.z = arrive(W, x, z) end
	if not u then
		local ax, az = x, z
		if not at_once then ax, az = arrive(W, x, z) end
		u = M.spawn(W, m.gang, m.role, ax, az, m)
	end
	u.order = { kind = "guard", x = x, z = z, biz = i }
end

function M.join(W, m, at_once)
	local b = W.boss
	if not m.unit then
		local a = W.rng:range(0, 6.28)
		local x, z = city.collide(b.x + math.cos(a) * 2, b.z + math.sin(a) * 2, RAD)
		if not at_once and not (W.t < 1) then x, z = city.collide(b.x + (b.x > 0 and -24 or 24), b.z, RAD) end
		M.spawn(W, "player", m.role, x, z, m)
	end
	m.unit.order = { kind = "follow" }
end

-- ================================================================== ДВИЖЕНИЕ
-- идёт прямо, вдоль стены скользит; упёрся — несколько секунд обходит боком
local function go(u, tx, tz, speed, dt, stop)
	local dx, dz = tx - u.x, tz - u.z
	local d = sqrt(dx * dx + dz * dz)
	if d < (stop or 0.4) then u.vx, u.vz = 0, 0 u.stuck = 0 return true end
	dx, dz = dx / d, dz / d
	if u.side_t and u.side_t > 0 then
		u.side_t = u.side_t - dt
		dx, dz = dx * 0.25 - dz * u.side, dz * 0.25 + dx * u.side
	end
	local v = min(speed, d / dt * 0.5)
	local x, z, hit = city.collide(u.x + dx * v * dt, u.z + dz * v * dt, RAD)
	local moved = sqrt((x - u.x) ^ 2 + (z - u.z) ^ 2)
	if hit and moved < v * dt * 0.35 then
		u.stuck = (u.stuck or 0) + dt
		if u.stuck > 0.25 then
			u.side = u.side_t and -(u.side or -1) or (u.id % 2 == 0 and 1 or -1)
			u.side_t, u.stuck = 1.3, 0
		end
	end
	u.vx, u.vz = (x - u.x) / dt, (z - u.z) / dt
	u.x, u.z = x, z
	return false
end
M.go = go

function M.control(W, input, dt)
	local b = W.boss
	b.ox, b.oz, b.oface = b.x, b.z, b.face
	if W.volley and W.volley > 0 then W.volley = W.volley - dt end
	if W.volley_wait and W.volley_wait > 0 then W.volley_wait = W.volley_wait - dt end
	if b.hp <= 0 then
		b.down = (b.down or 0) + dt
		if b.down > 3.5 then
			local hq = city.hq.rust
			local fee = math.floor(W.gangs.player.money * R.KNOCKED_FEE)
			require("src.core.economy").spend(W.gangs.player, fee, "doctor")
			b.hp, b.down, b.x, b.z = b.max, nil, hq.door_x, hq.door_z + 1
			b.ox, b.oz = b.x, b.z
			W.gangs.player.heat = min(W.gangs.player.heat, 15)
			W.trail = { { b.x, b.z } }
			for _, m in ipairs(W:members("player", "squad")) do if m.unit and m.unit.hp > 0 then m.unit.x, m.unit.z, m.unit.car = b.x + 1, b.z + 1, nil m.unit.ox, m.unit.oz = m.unit.x, m.unit.z end end
			if W.player_car then W.player_car.driver = nil W:park_car(hq.door_x - 4, city.stop_at(hq)[2]) end
			W:emit("wake", { fee = fee })
		end
		return
	end
	if b.car then return end
	local x, z = input.x or 0, input.z or 0
	local l = sqrt(x * x + z * z)
	if l > 1 then x, z, l = x / l, z / l, 1 end
	if l > 0.1 then
		local v = b.d.speed * l
		local nx, nz = city.collide(b.x + x * v * dt, b.z + z * v * dt, RAD)
		b.vx, b.vz = (nx - b.x) / dt, (nz - b.z) / dt
		b.x, b.z = nx, nz
		if not b.target then b.face = atan2(x, z) end
		local t = W.trail[#W.trail]
		if (t[1] - b.x) ^ 2 + (t[2] - b.z) ^ 2 > 1 then
			W.trail[#W.trail + 1] = { b.x, b.z }
			if #W.trail > 60 then table.remove(W.trail, 1) end
		end
	else b.vx, b.vz = 0, 0 end
end

function M.volley(W)
	if (W.volley_wait or 0) > 0 or W.boss.hp <= 0 or W.boss.car then return false end
	W.volley, W.volley_wait = R.VOLLEY_TIME, R.VOLLEY_WAIT
	W:emit("volley")
	return true
end

-- ====================================================================== БОЙ
local function find_target(W, u, reach)
	local best, bd = nil, reach * reach
	for _, e in ipairs(W.units) do
		if e.hp > 0 and not e.car and e.gang ~= u.gang and W:hostile(u.gang, e.gang) then
			local d = (e.x - u.x) ^ 2 + (e.z - u.z) ^ 2
			if d < bd and city.sees(u.x, u.z, e.x, e.z) then best, bd = e, d end
		end
	end
	return best
end

function M.hurt(W, t, dmg, by)
	if t.hp <= 0 then return end
	if t.gang == "player" and (W.volley or 0) > 0 then dmg = dmg * R.VOLLEY_ARMOR end
	t.hp, t.calm = t.hp - dmg, 0
	W:emit("hit", { unit = t, damage = dmg, by = by })
	if t.hp <= 0 then
		t.hp, t.t, t.vx, t.vz = 0, 0, 0, 0
		W:emit("down", { unit = t, by = by })
		if by and by.member then W:add_xp(by.member, t.role == "cop" and 6 or 12) end
		if by and by.gang then
			if t.gang == "police" or not (by.order and by.order.kind == "guard") then W:add_heat(by.gang, t.gang == "police" and R.HEAT.cop or R.HEAT.down) end
			if by.gang == "player" then for _, m in ipairs(W:members("player", "squad")) do W:add_xp(m, 3) end W.stat.down = (W.stat.down or 0) + 1 end
		end
		if t.member then W:out_of_action(t.member, by and by.gang) t.member.unit = nil t.member = nil end
		if t == W.boss then W:emit("boss_down") W:out_of_car() end
	end
end

local function shoot(W, u, t, dt)
	local d = u.d
	local dx, dz = t.x - u.x, t.z - u.z
	local l = sqrt(dx * dx + dz * dz)
	u.face = atan2(dx, dz)
	if u.cd > 0 or l > d.range then return end
	u.cd = d.rate * W.rng:range(0.9, 1.15) / (u.gang == "player" and (W.volley or 0) > 0 and R.VOLLEY_RATE or 1)
	u.shot = W.t
	W:quarrel(u.gang, t.gang)
	local p = d.hit * (1 - 0.45 * l / d.range)
	if t == W.boss then p = p * 0.7 end
	local ok = W.rng:chance(p)
	W:emit("shot", { unit = u, target = t, hit = ok, weapon = d.weapon })
	if d.weapon ~= "bat" and not (u.order and u.order.kind == "guard") then W:add_heat(u.gang, R.HEAT.shot) end -- охрана у своей двери не в счёт
	if ok then M.hurt(W, t, d.damage * u.k * W.rng:range(0.85, 1.15), u) end
end

local function follow(W, u, n, dt)
	local b = W.boss
	if b.car then
		-- бежит к машине, пока та рядом и есть место
		local c = b.car
		if (c.x - u.x) ^ 2 + (c.z - u.z) ^ 2 < 900 then
			if go(u, c.x, c.z, u.d.speed * 1.25, dt, 2.2) and #c.riders < c.d.seats - 1 and abs(c.v) < 6 then
				u.car = c
				c.riders[#c.riders + 1] = u
			end
		else u.vx, u.vz = 0, 0 end
		return
	end
	local tr = W.trail
	local goal = tr[max(1, #tr - 1 - n)]
	local d2 = (goal[1] - u.x) ^ 2 + (goal[2] - u.z) ^ 2
	if d2 > 36 then
		-- отстал: к ближайшей точке следа босса, дальше по следу
		local best, bd = #tr, 1e9
		for i = 1, #tr do
			local d = (tr[i][1] - u.x) ^ 2 + (tr[i][2] - u.z) ^ 2
			if d < bd then best, bd = i, d end
		end
		goal = tr[min(#tr, best + 2)]
		if bd > 70 * 70 then -- потерялся: догоняет за кадром
			u.x, u.z = city.collide(tr[1][1], tr[1][2], RAD)
			u.ox, u.oz = u.x, u.z
		end
	end
	if b.vx == 0 and b.vz == 0 and (b.x - u.x) ^ 2 + (b.z - u.z) ^ 2 < 64 then
		local s = SIDES[n] or SIDES[1]
		local x, z = city.collide(b.x + s[1], b.z + s[2], RAD)
		goal, d2 = { x, z }, (x - u.x) ^ 2 + (z - u.z) ^ 2
	end
	if d2 > 0.8 then
		go(u, goal[1], goal[2], u.d.speed * (d2 > 16 and 1.3 or d2 > 4 and 1.05 or 0.6), dt)
		if abs(u.vx) + abs(u.vz) > 0.5 then u.face = atan2(u.vx, u.vz) end
	else u.vx, u.vz = 0, 0 end
end

local function act(W, u, dt, n)
	local o = u.order
	local war = (W.war_till or 0) > W.t
	if war and u.d then
		u.scan = u.scan - dt
		if u.target and (u.target.hp <= 0 or u.target.car or u.target.gone) then u.target = nil end
		if u.scan <= 0 then
			u.scan = 0.25
			u.target = find_target(W, u, max(u.d.range + 2, 15))
		end
	else u.target = nil end
	local t = u.target
	if u == W.boss then
		if t then shoot(W, u, t, dt) end
		return
	end
	if o.kind == "leave" then
		o.t = o.t - dt
		go(u, u.x > 0 and u.x - 20 or u.x + 20, u.z, u.d.speed, dt)
		if abs(u.vx) + abs(u.vz) > 0.5 then u.face = atan2(u.vx, u.vz) end
		if o.t <= 0 then remove(W, u) end
		return
	end
	if t then
		local dx, dz = t.x - u.x, t.z - u.z
		local l = sqrt(dx * dx + dz * dz)
		local far = false
		if o.kind == "guard" then far = (u.x - o.x) ^ 2 + (u.z - o.z) ^ 2 > R.LEASH * R.LEASH
		elseif o.kind == "follow" then far = (u.x - W.boss.x) ^ 2 + (u.z - W.boss.z) ^ 2 > 18 * 18 end
		if not far then
			local want = u.d.range < 3 and u.d.range * 0.8 or u.d.range * 0.75
			if l > want then go(u, t.x, t.z, u.d.speed, dt, want) else u.vx, u.vz = 0, 0 end
			shoot(W, u, t, dt)
			return
		end
		u.target = nil
	end
	if o.kind == "guard" then
		if go(u, o.x, o.z, u.d.speed * 0.8, dt, 0.3) then u.face = u.face * 0.9
		elseif abs(u.vx) + abs(u.vz) > 0.5 then u.face = atan2(u.vx, u.vz) end
	elseif o.kind == "follow" then follow(W, u, n, dt)
	elseif o.x then
		go(u, o.x, o.z, u.d.speed, dt, o.stop or 1)
		if abs(u.vx) + abs(u.vz) > 0.5 then u.face = atan2(u.vx, u.vz) end
	end
end

function M.update(W, dt)
	local list = W.units
	local n = 0
	for i = 1, #list do
		local u = list[i]
		if u ~= W.boss then u.ox, u.oz, u.oface = u.x, u.z, u.face end
		if u.cd > 0 then u.cd = u.cd - dt end
		if u.car then u.x, u.z, u.ox, u.oz, u.target = u.car.x, u.car.z, u.car.ox, u.car.oz, nil
		elseif u.hp <= 0 then
			u.t = (u.t or 0) + dt
			if u ~= W.boss and u.t > 5 then u.gone = true end
		else
			u.calm = u.calm + dt
			if u.calm > R.REGEN_WAIT and u.hp < u.max then u.hp = min(u.max, u.hp + R.REGEN * dt * (u == W.boss and 2 or 1)) end
			if u.order and u.order.kind == "follow" then n = n + 1 end
			if u.order or u == W.boss then act(W, u, dt, n) end
		end
	end
	-- не стоят друг в друге; хватает соседей в метре
	for i = 1, #list do
		local a = list[i]
		if a.hp > 0 and not a.car then
			for j = i + 1, #list do
				local b = list[j]
				local dx = b.x - a.x
				if dx < 1.1 and dx > -1.1 and b.hp > 0 and not b.car then
					local dz = b.z - a.z
					local d2 = dx * dx + dz * dz
					if d2 < 1.21 and d2 > 1e-6 then
						local d = sqrt(d2)
						local k = (1.1 - d) * 0.25 / d
						if a ~= W.boss then a.x, a.z = city.collide(a.x - dx * k, a.z - dz * k, RAD) end
						if b ~= W.boss then b.x, b.z = city.collide(b.x + dx * k, b.z + dz * k, RAD) end
					end
				end
			end
		end
	end
	local k = 1
	for i = 1, #list do
		local u = list[i]
		if u.gone then remove(W, u) else list[k] = u k = k + 1 end
	end
	for i = #list, k, -1 do list[i] = nil end
end

return M
