-- Город без движка: участки, стены, улицы, пути машин. x — на восток, z — на юг (к камере), метры.
local db = require("src.data.city_db")
local B = require("src.data.business_db")
local floor, abs, sqrt, min, max = math.floor, math.abs, math.sqrt, math.min, math.max

local M = { COLS = 6, ROWS = 6, BW = 42, BD = 34, ROAD = 10, WALK = 3, UNIT = 6, DEPTH = 12, LANE = 2.5 }
local PX, PZ = M.BW + M.ROAD, M.BD + M.ROAD
M.PX, M.PZ = PX, PZ
local WIDTH = { h1 = 12, h2 = 12, h3 = 12, h4 = 12, park = 12, yard = 6, hq = 18 }

--- Середина улицы: i = 0..6 с запада на восток, j = 0..6 с севера на юг.
function M.street_x(i) return (i - M.COLS / 2) * PX end
function M.street_z(j) return (j - M.ROWS / 2) * PZ end
function M.block_center(c, r) return (c - (M.COLS + 1) / 2) * PX, (r - (M.ROWS + 1) / 2) * PZ end
M.LIMIT_X = M.street_x(M.COLS) + M.ROAD / 2 + 2.4
M.LIMIT_Z = M.street_z(M.ROWS) + M.ROAD / 2 + 2.4

function M.district_at_block(c, r)
	for _, id in ipairs(db.order) do
		local d = db.districts[id]
		if c >= d.cols[1] and c <= d.cols[2] and r >= d.rows[1] and r <= d.rows[2] then return id end
	end
end
function M.block_at(x, z)
	local c = max(1, min(M.COLS, floor((x + M.COLS / 2 * PX) / PX) + 1))
	local r = max(1, min(M.ROWS, floor((z + M.ROWS / 2 * PZ) / PZ) + 1))
	return c, r
end
function M.district_at(x, z) return M.district_at_block(M.block_at(x, z)) end

-- ============================================================ УЧАСТКИ И СТЕНЫ
local function build()
	local city = { lots = {}, biz = {}, hq = {}, boxes = {} }
	for r = 1, M.ROWS do
		for c = 1, M.COLS do
			local bx, bz = M.block_center(c, r)
			local boxes = {}
			city.boxes[(r - 1) * M.COLS + c] = boxes
			for side = 1, 2 do
				local front = side == 1 and -1 or 1
				local x = bx - M.BW / 2 + M.WALK
				for kind in db.blocks[r][c][side]:gmatch("%S+") do
					local b = B[kind]
					local w = b and b.width or WIDTH[kind]
					assert(w, "неизвестный участок " .. kind)
					local lot = { id = #city.lots + 1, kind = kind, w = w, d = M.DEPTH, x = x + w / 2, front = front,
						z = bz + front * (M.BD / 2 - M.WALK - M.DEPTH / 2), block = { c, r }, district = M.district_at_block(c, r) }
					lot.door_x, lot.door_z = lot.x, lot.z + front * (M.DEPTH / 2 + 1.4)
					city.lots[lot.id] = lot
					if b then
						lot.biz = #city.biz + 1
						city.biz[lot.biz] = lot
					elseif kind == "hq" then city.hq[lot.district] = lot end
					if kind == "kiosk" then boxes[#boxes + 1] = { x + 1, lot.z + 1.6, x + w - 1, lot.z + 5 }
					elseif kind ~= "park" and kind ~= "yard" then
						-- дома вплотную — одна стена, без щелей
						local z0, z1 = lot.z - M.DEPTH / 2 + (front < 0 and 0.2 or 0), lot.z + M.DEPTH / 2 - (front > 0 and 0.2 or 0)
						local last = boxes[#boxes]
						if last and last[3] == x and last[2] == z0 then last[3] = x + w else boxes[#boxes + 1] = { x, z0, x + w, z1 } end
					end
					x = x + w
				end
				assert(abs(x - (bx + M.BW / 2 - M.WALK)) < 0.01, ("квартал %d-%d: ширина ряда не 36"):format(c, r))
			end
		end
	end
	return city
end
local city = build()
M.lots, M.biz, M.hq, M.boxes = city.lots, city.biz, city.hq, city.boxes

--- Выталкивает круг из стен и не пускает за край города. Возвращает x, z, упёрся ли.
function M.collide(x, z, r)
	local hit = false
	local c, q = M.block_at(x, z)
	local boxes = M.boxes[(q - 1) * M.COLS + c]
	for i = 1, #boxes do
		local b = boxes[i]
		local nx, nz = max(b[1], min(b[3], x)), max(b[2], min(b[4], z))
		local dx, dz = x - nx, z - nz
		local d2 = dx * dx + dz * dz
		if d2 < r * r then
			hit = true
			if d2 > 1e-9 then
				local d = sqrt(d2)
				x, z = nx + dx / d * r, nz + dz / d * r
			else -- центр внутри: к ближайшей стороне
				local l, t, rr, bb = x - b[1], z - b[2], b[3] - x, b[4] - z
				local m = min(l, t, rr, bb)
				if m == l then x = b[1] - r elseif m == rr then x = b[3] + r elseif m == t then z = b[2] - r else z = b[4] + r end
			end
		end
	end
	local lx, lz = M.LIMIT_X - r, M.LIMIT_Z - r
	if x > lx then x, hit = lx, true elseif x < -lx then x, hit = -lx, true end
	if z > lz then z, hit = lz, true elseif z < -lz then z, hit = -lz, true end
	return x, z, hit
end

function M.solid(x, z)
	local c, q = M.block_at(x, z)
	local boxes = M.boxes[(q - 1) * M.COLS + c]
	for i = 1, #boxes do
		local b = boxes[i]
		if x > b[1] and x < b[3] and z > b[2] and z < b[4] then return true end
	end
	return false
end

--- Видно ли точку (стены мешают).
function M.sees(x0, z0, x1, z1)
	local dx, dz = x1 - x0, z1 - z0
	local n = floor(sqrt(dx * dx + dz * dz) / 1.2) + 1
	for i = 1, n - 1 do
		local k = i / n
		if M.solid(x0 + dx * k, z0 + dz * k) then return false end
	end
	return true
end

-- ================================================================ ПУТИ МАШИН
-- Направления: 1 восток, 2 юг, 3 запад, 4 север. Движение правостороннее.
local DIR = { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } }
M.DIR = DIR
local function right(d) local v = DIR[d] return -v[2], v[1] end
M.right = right
local function inside(i, j) return i >= 0 and i <= M.COLS and j >= 0 and j <= M.ROWS end

--- Кратчайший путь по перекрёсткам без разворотов: список { i, j }. dir — куда машина смотрит, last — с какой стороны въехать.
function M.nodes(i0, j0, dir, i1, j1, last)
	local start = (j0 * 7 + i0) * 4 + dir
	local from, queue, head = { [start] = 0 }, { start }, 1
	while head <= #queue do
		local s = queue[head]
		head = head + 1
		local d = (s - 1) % 4 + 1
		local n = (s - d) / 4
		local i, j = n % 7, floor(n / 7)
		if i == i1 and j == j1 and (not last or abs(last - d) ~= 2) then
			local out = {}
			while s ~= 0 do
				local dd = (s - 1) % 4 + 1
				local q = (s - dd) / 4
				table.insert(out, 1, { q % 7, floor(q / 7) })
				s = from[s]
			end
			return out
		end
		for k = 1, 4 do
			if abs(k - d) ~= 2 then
				local a, b = i + DIR[k][1], j + DIR[k][2]
				local t = (b * 7 + a) * 4 + k
				if inside(a, b) and not from[t] then from[t] = s queue[#queue + 1] = t end
			end
		end
	end
end

local function dir_of(a, b)
	if b[1] > a[1] then return 1 elseif b[1] < a[1] then return 3 elseif b[2] > a[2] then return 2 end
	return 4
end

--- Ломаная по своей полосе из перекрёстков: углы скруглены. first, last — точки начала и конца на полосе.
function M.polyline(nodes, first, dir0, last, dir1)
	local pts = { { first[1], first[2] } }
	local d0 = dir0
	for n = 1, #nodes do
		local nd = nodes[n]
		local d1 = nodes[n + 1] and dir_of(nd, nodes[n + 1]) or dir1
		if d1 and d1 ~= d0 then
			local ax, az = right(d0)
			local bx, bz = right(d1)
			local cx, cz = M.street_x(nd[1]) + (ax + bx) * M.LANE, M.street_z(nd[2]) + (az + bz) * M.LANE
			local r = 3.4
			local v0, v1 = DIR[d0], DIR[d1]
			local p0x, p0z, p1x, p1z = cx - v0[1] * r, cz - v0[2] * r, cx + v1[1] * r, cz + v1[2] * r
			for q = 0, 4 do
				local t = q / 4
				local a, b, c = (1 - t) * (1 - t), 2 * t * (1 - t), t * t
				pts[#pts + 1] = { p0x * a + cx * b + p1x * c, p0z * a + cz * b + p1z * c, true }
			end
			d0 = d1
		elseif not d1 then
			local ax, az = right(d0)
			pts[#pts + 1] = { M.street_x(nd[1]) + ax * M.LANE, M.street_z(nd[2]) + az * M.LANE }
		end
	end
	if last then pts[#pts + 1] = { last[1], last[2] } end
	return M.measure(pts)
end

function M.measure(pts)
	pts[1].s = 0
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		b.s = a.s + sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
	end
	pts.len = pts[#pts].s
	return pts
end

--- Точка на ломаной: x, z, направление (вектор), в повороте ли. hint — номер отрезка с прошлого раза.
function M.along(pts, s, hint)
	local i = hint or 1
	while i < #pts - 1 and pts[i + 1].s <= s do i = i + 1 end
	local a, b = pts[i], pts[i + 1]
	local l = max(1e-6, b.s - a.s)
	local k = max(0, min(1, (s - a.s) / l))
	return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, (b[1] - a[1]) / l, (b[2] - a[2]) / l, i, a[3] and b[3]
end

--- Остановка у двери заведения или штаба: полоса у тротуара, машина смотрит на запад.
function M.stop_at(lot) return { lot.door_x - 1, M.street_z(lot.block[2]) - M.LANE } end

--- Путь от остановки у одного участка до остановки у другого. from может быть и точкой на полосе { x, z, dir }.
function M.route(from, to)
	local start, dir, i0, j0
	if from.kind then
		start, dir = M.stop_at(from), 3
		i0, j0 = from.block[1] - 1, from.block[2]
	else
		start, dir = { from[1], from[2] }, from[3]
		local v = DIR[dir]
		local fi, fj = start[1] / PX + M.COLS / 2, start[2] / PZ + M.ROWS / 2
		i0 = v[1] > 0 and math.ceil(fi) or v[1] < 0 and floor(fi) or floor(fi + 0.5)
		j0 = v[2] > 0 and math.ceil(fj) or v[2] < 0 and floor(fj) or floor(fj + 0.5)
		i0, j0 = max(0, min(M.COLS, i0)), max(0, min(M.ROWS, j0))
	end
	local goal = M.stop_at(to)
	-- тот же отрезок улицы, цель впереди: просто проехать вперёд
	if dir == 3 and abs(start[2] - goal[2]) < 1 and i0 == to.block[1] - 1 and start[1] > goal[1] + 1 then return M.measure({ start, goal }) end
	local nodes = M.nodes(i0, j0, dir, to.block[1], to.block[2], 3)
	return M.polyline(nodes, start, dir, goal, 3)
end

return M
