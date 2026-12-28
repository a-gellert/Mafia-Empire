-- Машины на экране: краска, колёса, крен, свет фар ночью, стрелка над чужим налётом.
local models = require("src.view.models")
local vcity = require("src.view.city")
local M = { list = {} }
local v3, v4, hex = vmath.vector3, vmath.vector4, models.hex
local rot_y = vmath.quat_rotation_y
local sin, cos, pi, exp, min, max = math.sin, math.cos, math.pi, math.exp, math.min, math.max
local function wrap(a) return (a + pi) % (2 * pi) - pi end
local CIVIL = { "7a8c86", "8a5a48", "5a6478", "b09a72", "6f7a52", "94604a", "c0a888", "4e5a62" }
local RADIUS = { jalopy = 0.51, sedan = 0.54, van = 0.58, roadster = 0.55, limo = 0.58, police = 0.54 }
local LONG = { jalopy = 2.5, sedan = 2.9, van = 3.3, roadster = 3.0, limo = 3.7, police = 2.9 }

local function create(c)
	local o = models.take("c_" .. c.kind)
	local a, b
	if c.role == "police" then a, b = hex("2f3f70"), hex("f4ecd8")
	elseif c.gang then a, b = vcity.gang_color[c.gang][1], hex("f0d9a8")
	else a = hex(CIVIL[c.id % #CIVIL + 1]) b = hex("e8dcc4") end
	if c.role == "own" and c.kind == "jalopy" then a = hex("9a7a5c") b = vcity.gang_color.player[1] end
	models.paint(o, a, b)
	models.tint(o, v4(1, 1, 1, 0))
	local s = models.take("f_disc")
	models.anim(s, v4(1, 0, 0, 0))
	models.tint(s, v4(0.10, 0.06, 0.18, 0.5))
	go.set_scale(v3(1.7, 1, LONG[c.kind]), s.id)
	local v = { o = o, s = s, spin = 0, roll = 0, pitch = 0, steer = 0, v = 0, kind = c.kind }
	if c.role == "raid" then
		v.mark = models.take("f_arrow")
		models.tint(v.mark, v4(a.x, a.y, a.z, 1))
	end
	return v
end
local function drop(v)
	models.give(v.o) models.give(v.s)
	if v.mark then models.give(v.mark) end
	if v.beam then models.give(v.beam) end
end

function M.update(W, f, dt, night, t)
	local seen = {}
	for _, c in ipairs(W.cars) do
		local v = M.list[c.id]
		if v and v.kind ~= c.kind then drop(v) v = nil end
		if not v then v = create(c) M.list[c.id] = v end
		seen[c.id] = true
		local x, z = c.ox + (c.x - c.ox) * f, c.oz + (c.z - c.oz) * f
		local yaw = c.oyaw + wrap(c.yaw - c.oyaw) * f
		v.spin = (v.spin + c.v * dt / RADIUS[c.kind]) % (2 * pi)
		local e = 1 - exp(-9 * dt)
		local acc = (c.v - v.v) / max(dt, 0.004)
		v.v = c.v
		v.steer = v.steer + (c.steer * 0.55 - v.steer) * e
		v.roll = v.roll + (c.steer * min(1, math.abs(c.v) / 14) * 0.07 - v.roll) * e
		v.pitch = v.pitch + (max(-0.06, min(0.06, -acc * 0.0035)) - v.pitch) * e
		models.anim(v.o, v4(v.spin, v.steer, v.roll + sin(t * 21 + c.id) * 0.003, v.pitch))
		local q = rot_y(yaw)
		go.set_position(v3(x, 0, z), v.o.id)
		go.set_rotation(q, v.o.id)
		go.set_position(v3(x, 0.05, z), v.s.id)
		go.set_rotation(q, v.s.id)
		if v.mark then
			go.set_position(v3(x, 3.4 + sin(t * 5) * 0.25, z), v.mark.id)
			go.set_rotation(rot_y(t * 2), v.mark.id)
		end
		local lit = night > 0.2 and (c.driver == "player" or c.role ~= "own")
		if lit and not v.beam then
			v.beam = models.take("f_disc")
			models.anim(v.beam, v4(1, 0, 0, 0))
			go.set_scale(v3(2.6, 1, 5), v.beam.id)
		elseif not lit and v.beam then models.give(v.beam) v.beam = nil end
		if v.beam then
			models.tint(v.beam, v4(1, 0.86, 0.55, 0.30 * night))
			go.set_position(v3(x + sin(yaw) * 7, 0.14, z + cos(yaw) * 7), v.beam.id)
			go.set_rotation(q, v.beam.id)
		end
		-- мигалка
		if c.role == "police" and c.siren then local k = sin(t * 14) > 0 and 1.25 or 0.9 models.tint(v.o, v4(k, 0.95, 2.05 - k, 0)) v.blink = true
		elseif v.blink then v.blink = nil models.tint(v.o, v4(1, 1, 1, 0)) end
		v.x, v.z = x, z
	end
	for id, v in pairs(M.list) do if not seen[id] then drop(v) M.list[id] = nil end end
end
return M
