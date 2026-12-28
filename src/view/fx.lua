-- Короткие эффекты из готовых моделей: выстрел, дым, монеты, круг захвата, стрелка цели.
local models = require("src.view.models")
local M = { list = {} }
local v3, v4 = vmath.vector3, vmath.vector4
local random, atan2, sqrt, pi, sin = math.random, math.atan2, math.sqrt, math.pi, math.sin

local function add(name, life, x, y, z, fn)
	if #M.list > 180 then return end
	local o = models.take(name)
	go.set_position(v3(x, y, z), o.id)
	go.set_scale(v3(0.01), o.id)
	local p = { o = o, t = 0, life = life, x = x, y = y, z = z, fn = fn }
	M.list[#M.list + 1] = p
	return p
end

function M.puff(x, y, z, size, r, g, b, life, vy)
	local dx, dz = (random() - 0.5) * 1.6, (random() - 0.5) * 1.6
	add("f_puff", life or 0.6, x, y, z, function(p, k)
		go.set_position(v3(x + dx * k, y + (vy or 1.4) * k, z + dz * k), p.o.id)
		go.set_scale(v3(size * (0.5 + k)), p.o.id)
		models.tint(p.o, v4(r, g, b, 0.75 * (1 - k)))
	end)
end

--- Выстрел: вспышка у ствола, след пули, дымок. miss — пуля уходит мимо.
function M.shot(x0, z0, x1, z1, hit)
	local dx, dz = x1 - x0, z1 - z0
	local l = sqrt(dx * dx + dz * dz)
	if l < 0.1 then return end
	dx, dz = dx / l, dz / l
	if not hit then local s = (random() - 0.5) * 0.25 dx, dz = dx - dz * s, dz + dx * s l = l * 1.25 end
	local mx, mz = x0 + dx * 1.25, z0 + dz * 1.25
	local q = vmath.quat_rotation_y(atan2(dx, dz))
	add("f_star", 0.07, mx, 1.45, mz, function(p, k)
		go.set_scale(v3(1.2 - k * 0.5), p.o.id)
		go.set_rotation(q, p.o.id)
		models.tint(p.o, v4(1, 0.86, 0.4, 1))
	end)
	add("f_tracer", 0.10, mx, 1.45, mz, function(p, k)
		go.set_rotation(q, p.o.id)
		go.set_position(v3(mx + dx * (l - 1.2) * k * 0.6, 1.45, mz + dz * (l - 1.2) * k * 0.6), p.o.id)
		go.set_scale(v3(0.9, 0.9, math.max(0.3, (l - 1.2) * (1 - k * 0.8) * 0.55)), p.o.id)
		models.tint(p.o, v4(1, 0.92, 0.6, 0.9 * (1 - k)))
	end)
	if random() < 0.5 then M.puff(mx, 1.5, mz, 0.35, 0.85, 0.82, 0.78, 0.5) end
	if hit then
		for _ = 1, 2 do M.puff(x1, 1.2, z1, 0.3, 1, 0.75, 0.35, 0.28, 0.6) end
	else M.puff(x0 + dx * l, 0.2, z0 + dz * l, 0.4, 0.8, 0.74, 0.66, 0.4, 0.8) end
end

function M.punch(x, z) for _ = 1, 3 do M.puff(x, 1.3, z, 0.35, 1, 0.94, 0.7, 0.3, 0.6) end end
function M.dust(x, z, n) for _ = 1, n or 6 do M.puff(x + (random() - 0.5) * 2, 0.4, z + (random() - 0.5) * 2, 0.9, 0.82, 0.76, 0.68, 0.7) end end

function M.coins(x, z, n)
	for i = 1, n or 8 do
		local a, s = random() * 2 * pi, 1 + random() * 1.6
		local spin = random() * 6
		add("f_coin", 0.75 + random() * 0.25, x, 1, z, function(p, k)
			local t = k * 0.9
			go.set_position(v3(x + math.cos(a) * s * t, 1 + 6 * t - 7.4 * t * t, z + math.sin(a) * s * t), p.o.id)
			go.set_rotation(vmath.quat_rotation_y(spin + t * 12), p.o.id)
			go.set_scale(v3(k > 0.8 and (1 - k) * 5 or 1), p.o.id)
			models.tint(p.o, v4(1, 0.78, 0.25, 1))
		end)
	end
end

function M.update(dt)
	for i = #M.list, 1, -1 do
		local p = M.list[i]
		p.t = p.t + dt
		if p.t >= p.life then
			models.give(p.o)
			M.list[i] = M.list[#M.list]
			M.list[#M.list] = nil
		else p.fn(p, p.t / p.life) end
	end
end

-- ------------------------------------------------------------ метки, которые живут долго
local marks = {}
--- Круг захвата: nil — убрать.
function M.ring(key, x, z, r, color, share, alpha)
	local m = marks[key]
	if not x then if m then models.give(m) marks[key] = nil end return end
	if not m then m = models.take("f_ring") marks[key] = m end
	go.set_position(v3(x, 0.14, z), m.id)
	go.set_scale(v3(r, 1, r), m.id)
	models.tint(m, v4(color.x, color.y, color.z, alpha or 0.95))
	models.anim(m, v4(0, share, share < 1 and 1 or 0, 0))
end
function M.arrow(key, x, z, color, t, y)
	local m = marks[key]
	if not x then if m then models.give(m) marks[key] = nil end return end
	if not m then m = models.take("f_arrow") marks[key] = m end
	go.set_position(v3(x, (y or 3.2) + sin(t * 4) * 0.3, z), m.id)
	go.set_rotation(vmath.quat_rotation_y(sin(t * 1.5) * 0.5), m.id)
	models.tint(m, color)
end
return M
