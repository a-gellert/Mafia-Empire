-- Люди на экране: модель, шаг, прицел, падение, полоска здоровья над раненым.
local models = require("src.view.models")
local vcity = require("src.view.city")
local M = { list = {} }
local v3, v4, hex = vmath.vector3, vmath.vector4, models.hex
local rot_x, rot_y = vmath.quat_rotation_x, vmath.quat_rotation_y
local sqrt, min, max, pi, exp = math.sqrt, math.min, math.max, math.pi, math.exp
local function wrap(a) return (a + pi) % (2 * pi) - pi end

local MODEL = { boss = "p_boss", thug = "p_big", gunman = "p_suit", shotgun = "p_vest", tommy = "p_suit", cop = "p_cop" }
local GUN = { pistol = 1, tommy = 2, shotgun = 3, bat = 4 }
local SCALE = 1.16
M.SCALE = SCALE
local SUITS = { 1, 0.86, 1.14, 0.94, 1.06 }
local flat = rot_y(0)

local function shaded(c, k) return v4(min(1, c.x * k), min(1, c.y * k), min(1, c.z * k), 1) end

--- Фигура без привязки к правилам: ею же пользуются прохожие.
function M.figure(name, suit, accent, gun)
	local o = models.take(name)
	models.paint(o, suit, accent)
	local s = models.take("f_disc")
	models.anim(s, v4(1, 0, 0, 0))
	models.tint(s, v4(0.10, 0.06, 0.18, 0.42))
	go.set_scale(v3(0.72, 1, 0.62), s.id)
	return { o = o, s = s, gun = gun or 0, ph = 0, gait = 0, aim = 0, kick = 0, fall = 0, flash = 0 }
end
function M.drop_figure(f)
	models.give(f.o)
	models.give(f.s)
	if f.bar then models.give(f.bar) models.give(f.back) f.bar, f.back = nil, nil end
end
function M.pose(f, x, z, face, speed, dt, y)
	local want = min(1, speed / 5.5)
	f.gait = f.gait + (want - f.gait) * (1 - exp(-12 * dt))
	f.ph = (f.ph + (2.5 + speed * 1.55) * dt * (speed > 0.2 and 1 or 0)) % (2 * pi)
	f.kick = max(0, f.kick - dt * 7)
	models.anim(f.o, v4(f.ph, f.gait, f.aim > 0.01 and f.aim + f.kick or 0, f.gun))
	local q = rot_y(face)
	if f.fall > 0 then q = q * rot_x(-pi / 2 * f.fall) end
	go.set_rotation(q, f.o.id)
	go.set_position(v3(x, (y or 0.1) + f.fall * 0.22, z), f.o.id)
	go.set_position(v3(x, 0.135, z), f.s.id)
end

local function create(u)
	local c = vcity.gang_color[u.gang]
	local k = SUITS[u.style % #SUITS + 1]
	local suit = u.role == "boss" and hex("ead9b8") or u.role == "cop" and hex("39508a") or shaded(c[2], k)
	local f = M.figure(MODEL[u.role], suit, u.role == "boss" and c[1] or u.role == "cop" and hex("f0c04a") or c[1], GUN[u.d.weapon])
	go.set_scale(v3(SCALE * (u.role == "boss" and 1.06 or 0.97 + (u.style % 7) * 0.012)), f.o.id)
	return f
end

local function bar(f, u, x, z)
	local on = u.hp > 0 and u.hp < u.max and u.calm < 5
	if on and not f.bar then
		f.back, f.bar = models.take("f_tracer"), models.take("f_tracer")
		go.set_rotation(rot_y(pi / 2), f.back.id)
		go.set_rotation(rot_y(pi / 2), f.bar.id)
		models.tint(f.back, v4(0.12, 0.09, 0.14, 0.85))
		models.tint(f.bar, u.gang == "player" and v4(0.55, 0.92, 0.40, 1) or v4(0.98, 0.36, 0.28, 1))
		go.set_scale(v3(2.6, 3.2, 1.3), f.back.id)
	elseif not on and f.bar then
		models.give(f.bar) models.give(f.back)
		f.bar, f.back = nil, nil
	end
	if f.bar then
		local k = max(0.02, u.hp / u.max)
		go.set_position(v3(x - 0.65, 2.75, z), f.back.id)
		go.set_position(v3(x - 0.6, 2.78, z + 0.12), f.bar.id)
		go.set_scale(v3(1.6, 2.0, 1.2 * k), f.bar.id)
	end
end

function M.update(W, f, dt)
	local seen = {}
	for _, u in ipairs(W.units) do
		if not u.car then
			local v = M.list[u.id]
			if not v then v = create(u) v.x, v.z, v.face = u.x, u.z, u.face M.list[u.id] = v end
			seen[u.id] = true
			local x, z = u.ox + (u.x - u.ox) * f, u.oz + (u.z - u.oz) * f
			v.face = v.face + wrap(u.face - v.face) * (1 - exp(-14 * dt))
			local aim = u.hp > 0 and u.target and 1 or 0
			v.aim = v.aim + (aim - v.aim) * (1 - exp(-12 * dt))
			v.fall = u.hp <= 0 and min(1, v.fall + dt * 3.6) or max(0, v.fall - dt * 3)
			if v.flash > 0 then
				v.flash = max(0, v.flash - dt * 7)
				models.tint(v.o, v4(1, 1, 1, v.flash * 0.7))
			end
			local y = u.hp <= 0 and (u.t or u.down or 0) > 4 and 0.1 - ((u.t or 4) - 4) * 0.6 or 0.1
			M.pose(v, x, z, v.face, u.hp > 0 and sqrt(u.vx * u.vx + u.vz * u.vz) or 0, dt, y)
			bar(v, u, x, z)
			v.x, v.z = x, z
		end
	end
	for id, v in pairs(M.list) do if not seen[id] then M.drop_figure(v) M.list[id] = nil end end
end

function M.hit(u) local v = M.list[u.id] if v then v.flash = 1 end end
function M.recoil(u) local v = M.list[u.id] if v then v.kick = 0.9 end end
function M.reset() for id, v in pairs(M.list) do M.drop_figure(v) M.list[id] = nil end end
M.flat = flat
return M
