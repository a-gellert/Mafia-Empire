-- Машины. Игрок ведёт свою сам (направление — куда смотрит джойстик), остальные едут по полосам, как по рельсам.
local CARS = require("src.data.cars_db")
local B = require("src.data.business_db")
local city = require("src.core.city")
local sqrt, max, min, abs, atan2, sin, cos, pi = math.sqrt, math.max, math.min, math.abs, math.atan2, math.sin, math.cos, math.pi
local M = {}
M.TRAFFIC = 20 -- машин вокруг игрока
M.FAR = 120 -- уехавшие дальше исчезают, вместо них приезжают новые

local function wrap(a) return (a + pi) % (2 * pi) - pi end
M.wrap = wrap

function M.new(W, kind, role, gang, x, z, yaw)
	local d = CARS[kind]
	local c = { id = W:id(), kind = kind, role = role, gang = gang, d = d, x = x, z = z, ox = x, oz = z, yaw = yaw or 0, oyaw = yaw or 0, v = 0, steer = 0, hp = d.hp, riders = {}, s = 0, wait = 0 }
	W.cars[#W.cars + 1] = c
	return c
end
function M.remove(W, c)
	c.gone = true
	for i, v in ipairs(W.cars) do if v == c then table.remove(W.cars, i) break end end
end

--- Едет к участку. from — участок или nil: с того места, где стоит.
function M.drive(c, from, to)
	local start = from
	if not start then
		local best, bd = 1, 9
		for k, v in ipairs(city.DIR) do
			local d = abs(wrap(atan2(v[1], v[2]) - c.yaw))
			if d < bd then best, bd = k, d end
		end
		start = { c.x, c.z, best }
	end
	c.path = city.route(start, to)
	c.s, c.hint, c.arrived, c.lot = 0, 1, nil, to
	if from then
		local x, z, dx, dz = city.along(c.path, 0)
		c.x, c.z, c.yaw = x, z, atan2(dx, dz)
		c.ox, c.oz, c.oyaw = x, z, c.yaw
	end
end

-- ============================================================= МАШИНА ИГРОКА
function M.park(W, x, z)
	local g = W.gangs.player
	local c = W.player_car
	if c and (c.kind ~= g.car or c.gone) then
		if not c.gone then M.remove(W, c) end
		c = nil
	end
	c = c or M.new(W, g.car, "own", "player", x, z, -pi / 2)
	c.x, c.z, c.ox, c.oz, c.v, c.yaw, c.oyaw = x, z, x, z, 0, -pi / 2, -pi / 2
	W.player_car = c
	return c
end

--- Подогнать машину: встаёт у тротуара ближайшей улицы.
function M.call(W, kind)
	local b, g = W.boss, W.gangs.player
	if b.car then return false, "driving" end
	if kind then if not g.cars[kind] then return false, "none" end g.car = kind end
	local j = math.floor(b.z / city.PZ + city.ROWS / 2 + 0.5)
	local x, z = city.collide(b.x + (b.x > 0 and -4 or 4), city.street_z(max(0, min(city.ROWS, j))) - city.LANE - 1, 1.5)
	M.park(W, x, z)
	W:emit("car_here")
	return true
end

function M.near(W)
	local b, c = W.boss, W.player_car
	return c and not b.car and b.hp > 0 and (b.x - c.x) ^ 2 + (b.z - c.z) ^ 2 < 16
end
function M.enter(W)
	if not M.near(W) then return false end
	local c = W.player_car
	W.boss.car, W.boss.target, c.driver = c, nil, "player"
	W:emit("enter")
	return true
end

local function drop(W, u, c, n)
	u.car = nil
	local side = n % 2 == 0 and 1 or -1
	local back = -math.floor(n / 2) * 1.3
	local px, pz = cos(c.yaw) * side, -sin(c.yaw) * side
	u.x, u.z = city.collide(c.x + px * (c.d.r + 1) + sin(c.yaw) * back, c.z + pz * (c.d.r + 1) + cos(c.yaw) * back, 0.45)
	u.ox, u.oz = u.x, u.z
end
function M.exit(W)
	local b = W.boss
	local c = b.car
	if not c then return false end
	if abs(c.v) > 7 and b.hp > 0 then return false, "fast" end
	c.driver, c.v = nil, 0
	drop(W, b, c, 0)
	for i, u in ipairs(c.riders) do if u.car == c then drop(W, u, c, i) end end
	c.riders = {}
	W.trail = { { b.x, b.z } }
	W:emit("exit")
	return true
end

local function drive_self(W, c, input, dt)
	local x, z = input.x or 0, input.z or 0
	local l = min(1, sqrt(x * x + z * z))
	local d = c.d
	local want = 0
	c.steer = 0
	if l > 0.12 then
		local diff = wrap(atan2(x, z) - c.yaw)
		if abs(diff) > 2.2 and c.v < 4 and (c.rev or 0) < 0.8 then
			-- назад: сначала сдаёт, потом разворачивается
			c.rev = (c.rev or 0) + dt
			want = -6 * l
			local q = wrap(diff + pi)
			c.yaw = c.yaw + max(-1, min(1, q * 3)) * d.turn * 0.6 * dt * min(1, abs(c.v) / 4)
		else
			local turn = max(-1, min(1, diff * 2.4))
			c.steer = turn
			c.yaw = c.yaw + turn * d.turn * dt * min(1, 0.3 + abs(c.v) / 7)
			want = d.speed * l * (1 - 0.5 * min(1, abs(diff) / 1.6))
			if abs(diff) < 1.2 then c.rev = 0 end
		end
	else c.rev = 0 end
	local acc = want == 0 and 9 or (want < c.v and 20 or d.accel)
	c.v = c.v < want and min(want, c.v + acc * dt) or max(want, c.v - acc * dt)
	c.yaw = wrap(c.yaw)
	local fx, fz = sin(c.yaw), cos(c.yaw)
	c.x, c.z = c.x + fx * c.v * dt, c.z + fz * c.v * dt

	local function bump(nx, nz, depth, arm)
		c.x, c.z = c.x + nx * depth, c.z + nz * depth
		local into = (fx * nx + fz * nz) * c.v
		if into < 0 then
			local loss = -into
			c.v = c.v * (1 - min(0.9, abs(fx * nx + fz * nz)) * 0.8)
			if loss > 7 and (c.bang or 0) < W.t then c.bang = W.t + 0.4 W:emit("crash", { car = c, k = min(1, loss / 20) }) end
		end
		-- нос отводит от стены
		c.yaw = c.yaw + (nx * cos(c.yaw) - nz * sin(c.yaw)) * arm * 0.05 * min(6, abs(c.v)) * dt * 6
	end
	for side = 1, -1, -2 do
		local px, pz = c.x + fx * d.l * side, c.z + fz * d.l * side
		local qx, qz, hit = city.collide(px, pz, d.r)
		if hit then
			local nx, nz = qx - px, qz - pz
			local n = sqrt(nx * nx + nz * nz)
			if n > 1e-6 then bump(nx / n, nz / n, n, side) end
		end
	end
	for _, o in ipairs(W.cars) do
		if o ~= c and abs(o.x - c.x) < 7 and abs(o.z - c.z) < 7 then
			local gx, gz = sin(o.yaw), cos(o.yaw)
			for a = 1, -1, -2 do
				for b = 1, -1, -2 do
					local nx, nz = c.x + fx * d.l * a - o.x - gx * o.d.l * b, c.z + fz * d.l * a - o.z - gz * o.d.l * b
					local n = sqrt(nx * nx + nz * nz)
					local r = d.r + o.d.r
					if n < r and n > 1e-6 then bump(nx / n, nz / n, r - n, a) o.wait = max(o.wait, 0.6) o.v = o.v * 0.6 end
				end
			end
		end
	end
	for _, u in ipairs(W.units) do
		if not u.car and u.hp > 0 and abs(u.x - c.x) < 5 and abs(u.z - c.z) < 5 then
			for a = 1, -1, -2 do
				local nx, nz = u.x - c.x - fx * d.l * a, u.z - c.z - fz * d.l * a
				local n = sqrt(nx * nx + nz * nz)
				if n < d.r + 0.45 and n > 1e-6 then
					u.x, u.z = city.collide(u.x + nx / n * (d.r + 0.45 - n), u.z + nz / n * (d.r + 0.45 - n), 0.45)
					if abs(c.v) > 7 and W:hostile(u.gang, "player") and (u.bumped or 0) < W.t then
						u.bumped = W.t + 1
						W:hurt(u, abs(c.v) * 4, W.boss)
						c.v = c.v * 0.7
					end
				end
			end
		end
	end
end

-- ================================================================ ОСТАЛЬНЫЕ
local function blocked(W, c)
	local fx, fz = sin(c.yaw), cos(c.yaw)
	local far = 5 + c.v * 0.45
	for _, o in ipairs(W.cars) do
		if o ~= c and (o.driver or o ~= W.player_car) and abs(o.x - c.x) < 14 and abs(o.z - c.z) < 14 then
			local dx, dz = o.x - c.x, o.z - c.z
			local f, s = dx * fx + dz * fz, abs(dx * fz - dz * fx)
			if f > 0.5 and f < far + o.d.l and s < 1.9 then
				-- двое ждут друг друга: проезжает тот, у кого номер меньше
				local back = -(dx * sin(o.yaw) + dz * cos(o.yaw))
				if not (back > 0.5 and c.id < o.id) then return true end
			end
		end
	end
	for _, u in ipairs(W.units) do
		if not u.car and u.hp > 0 and abs(u.x - c.x) < 9 and abs(u.z - c.z) < 9 then
			local dx, dz = u.x - c.x, u.z - c.z
			local f, s = dx * fx + dz * fz, abs(dx * fz - dz * fx)
			if f > 0.5 and f < far and s < 1.5 then return true end
		end
	end
end

-- машина игрока у тротуара: поток объезжает её слева
local function parked_ahead(W, c)
	local p = W.player_car
	if not p or p.gone or p.driver then return false end
	local fx, fz = sin(c.yaw), cos(c.yaw)
	local dx, dz = p.x - c.x, p.z - c.z
	local along = dx * fx + dz * fz
	return along > -5 and along < 13 and abs(dx * fz - dz * fx) < 4.6
end

local function drive_lane(W, c, dt)
	if not c.path then c.v = 0 return end
	local k = c.role == "raid" and 0.95 or c.role == "police" and (c.siren and 1 or 0.5) or 0.55
	local want = c.d.speed * k
	local _, _, _, _, _, turning = city.along(c.path, min(c.path.len, c.s + 2 + c.v * 0.5), c.hint)
	if turning then want = min(want, 6.5) end
	want = min(want, 1 + (c.path.len - c.s) * 1.3)
	if c.ghost and c.ghost > 0 then c.ghost = c.ghost - dt
	elseif blocked(W, c) then
		want = 0
		c.jam = (c.jam or 0) + dt
		if c.jam > 4 then c.jam, c.ghost = 0, 3 end
	else c.jam = 0 end
	if c.wait > 0 then c.wait = c.wait - dt want = 0 end
	c.v = c.v < want and min(want, c.v + c.d.accel * 0.8 * dt) or max(want, c.v - 22 * dt)
	c.s = c.s + c.v * dt
	local x, z, dx, dz, hint = city.along(c.path, min(c.s, c.path.len), c.hint)
	local yaw = atan2(dx, dz)
	c.steer = max(-1, min(1, wrap(yaw - c.yaw) * 4))
	local off = parked_ahead(W, c) and 2.7 or 0
	c.off = (c.off or 0) + max(-3 * dt, min(3 * dt, off - (c.off or 0)))
	c.x, c.z, c.hint = x + dz * c.off, z - dx * c.off, hint
	c.yaw = wrap(c.yaw + wrap(yaw - c.yaw) * min(1, dt * 9))
	if c.s >= c.path.len - 0.3 then c.arrived, c.path, c.v = true, nil, 0 end
end

function M.update(W, input, dt)
	for i = #W.cars, 1, -1 do
		local c = W.cars[i]
		c.ox, c.oz, c.oyaw = c.x, c.z, c.yaw
		if c.driver == "player" then drive_self(W, c, input, dt)
		elseif c.role == "own" then c.v, c.steer = 0, 0
		else drive_lane(W, c, dt) end
	end
	local b = W.boss
	if b.car then b.x, b.z, b.vx, b.vz, b.face = b.car.x, b.car.z, 0, 0, b.car.yaw end
end

-- Обычные прохожие машины и машины семей: чем больше у банды заведений, тем чаще её цвет на улицах.
local fronts
-- участок на расстоянии lo..hi от босса; side — по другую сторону от него, чем этот участок
local function lot_near(W, lo, hi, side)
	local b = W.boss
	for _ = 1, 24 do
		local l = W.rng:pick(city.lots)
		local dx, dz = l.door_x - b.x, l.door_z - b.z
		local d = dx * dx + dz * dz
		if d >= lo * lo and d <= hi * hi and (not side or dx * (side.door_x - b.x) + dz * (side.door_z - b.z) < 0) then return l end
	end
end

--- Машины семей и горожан вокруг игрока. Чем больше у семьи заведений, тем чаще встречаются её машины.
function M.traffic(W, fill)
	local n, b = 0, W.boss
	for i = #W.cars, 1, -1 do
		local c = W.cars[i]
		if c.role == "traffic" then
			local d = (c.x - b.x) ^ 2 + (c.z - b.z) ^ 2
			if d > M.FAR * M.FAR or c.arrived and d > 60 * 60 then M.remove(W, c) -- доехала за кадром: место для новой, уже с нынешними хозяевами города
			else
				n = n + 1
				if c.arrived then M.drive(c, nil, lot_near(W, 0, 110) or W.rng:pick(city.lots)) end
			end
		end
	end
	for _ = 1, fill and 60 or 2 do
		if n >= M.TRAFFIC then return end
		local from = lot_near(W, fill and 14 or 62, 105)
		local to = from and (lot_near(W, 20, 105, from) or lot_near(W, 0, 110))
		if from and to and from ~= to then
			local free, p = true, city.stop_at(from)
			for _, c in ipairs(W.cars) do if (c.x - p[1]) ^ 2 + (c.z - p[2]) ^ 2 < 100 then free = false end end
			if free then
				local own = {}
				for _, q in ipairs(W.biz) do own[#own + 1] = q.owner or false end
				local gang = W.rng:chance(0.7) and W.rng:pick(own) or nil
				local c = M.new(W, gang and W.rng:pick({ "sedan", "limo", "van" }) or W.rng:pick({ "jalopy", "sedan", "sedan", "van", "roadster" }), "traffic", gang, 0, 0)
				M.drive(c, from, to)
				n = n + 1
			end
		end
	end
end
M.B = B

return M
