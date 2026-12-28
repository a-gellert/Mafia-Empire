-- Прохожие: только для вида, на правила не влияют. Ходят вокруг кварталов рядом с игроком, от стрельбы убегают.
local models = require("src.view.models")
local people = require("src.view.people")
local city = require("src.core.city")
local M = { list = {}, COUNT = 34 }
local hex = models.hex
local random, floor = math.random, math.floor
local CLOTHES = { "7a6a58", "5f7282", "8a5a4a", "6d7a5a", "9a8468", "54586a", "a87a5a", "7d5a72" }
local DRESS = { "c8605a", "5f94a8", "d8a850", "8aa86a", "b07aa0", "e0c8a0" }
local ACC = { "e8d0a0", "c84a40", "3f6a8a", "f0e6d0", "d89a3a" }
local HX, HZ = city.BW / 2 - 1.5, city.BD / 2 - 1.5 -- по середине тротуара

-- точка на обходе квартала: s в метрах по часовой стрелке
local function around(c, r, s)
	local bx, bz = city.block_center(c, r)
	local w, d = HX * 2, HZ * 2
	s = s % (2 * (w + d))
	if s < w then return bx - HX + s, bz - HZ, 1, 0 end
	s = s - w
	if s < d then return bx + HX, bz - HZ + s, 0, 1 end
	s = s - d
	if s < w then return bx + HX - s, bz + HZ, -1, 0 end
	return bx - HX, bz + HZ - (s - w), 0, -1
end

local function spawn(p, x, z, first)
	for _ = 1, 8 do
		local c, r = city.block_at(x + random(-60, 60), z + random(-50, 50))
		local s = random() * 200
		local px, pz = around(c, r, s)
		local d = (px - x) ^ 2 + (pz - z) ^ 2
		if d < 75 * 75 and (first or d > 34 * 34) then
			p.c, p.r, p.s, p.dir, p.v, p.x, p.z = c, r, s, random() < 0.5 and -1 or 1, 1.3 + random() * 0.7, px, pz
			return true
		end
	end
end

function M.update(x, z, dt, night)
	local want = floor(M.COUNT * (1 - 0.6 * (night or 0)))
	for i = 1, M.COUNT do
		local p = M.list[i]
		if not p and i <= want then
			local q = {}
			if spawn(q, x, z, not M.started) then
				local lady = random() < 0.5
				q.f = people.figure(lady and "p_woman" or "p_man", hex(lady and DRESS[random(#DRESS)] or CLOTHES[random(#CLOTHES)]), hex(ACC[random(#ACC)]), 0)
				go.set_scale(vmath.vector3(people.SCALE * (0.93 + random() * 0.09)), q.f.o.id)
				q.face = 0
				M.list[i] = q
			end
		elseif p then
			local fast = 1
			if p.scared and p.scared > 0 then p.scared = p.scared - dt fast = 3.4 end
			p.s = p.s + p.v * p.dir * fast * dt
			local px, pz, dx, dz = around(p.c, p.r, p.s)
			local want_face = math.atan2(dx * p.dir, dz * p.dir)
			p.face = p.face + ((want_face - p.face + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 8)
			p.x, p.z = px, pz
			people.pose(p.f, px, pz, p.face, p.v * fast, dt)
			if (px - x) ^ 2 + (pz - z) ^ 2 > 80 * 80 then
				if i > want or not spawn(p, x, z) then people.drop_figure(p.f) M.list[i] = false end
			end
		end
		if M.list[i] == false then M.list[i] = nil end
	end
	M.started = true
end

function M.scare(x, z)
	for _, p in pairs(M.list) do
		if (p.x - x) ^ 2 + (p.z - z) ^ 2 < 24 * 24 and not (p.scared and p.scared > 1) then
			p.scared = 5
			-- бежит от выстрела
			local _, _, dx, dz = around(p.c, p.r, p.s)
			p.dir = dx * (p.x - x) + dz * (p.z - z) >= 0 and 1 or -1
		end
	end
end
return M
