-- Город на экране: дома по участкам, мелочи улицы, цвет владельца, штаб по уровню.
local models = require("src.view.models")
local city = require("src.core.city")
local rng = require("src.core.rng")
local B = require("src.data.business_db")
local G = require("src.data.gangs_db")
local M = { houses = {}, hq = {}, marks = {} }
local v3, v4, hex = vmath.vector3, vmath.vector4, models.hex
local HALF = vmath.quat_rotation_y(math.pi)
local Q0 = vmath.quat()
local WHITE = v4(1, 1, 1, 0) -- w — белая вспышка

local WALLS = {
	rust = { "b5654a", "a8806a", "c29468", "9a6a5e", "b88a5a", "8f8078" },
	docks = { "7d948e", "a86a52", "b09a7c", "6f8590", "9c7a62", "c0a583" },
	mill = { "a85c44", "b87f52", "94706a", "c49a5a", "8a7a74", "a86e5c" },
	center = { "e6d2ac", "d8b48a", "c9cfb8", "b9c6cc", "e0bfa4", "d9c9b8" },
}
M.gang_color = setmetatable({}, { __index = function(t, id) local c = { hex(G[id].color), hex(G[id].dark) } rawset(t, id, c) return c end })

local function place(name, x, z, back, y, scale)
	return models.new(name, v3(x, y or 0.1, z), back and HALF or Q0, scale)
end

local function house(kind, x, z, back, wall, r)
	local o = place("b_" .. kind, x, z, back)
	models.paint(o, hex("8a7f74"), wall)
	models.anim(o, v4(0, 1, 0, 0))
	if r then models.tint(o, v4(r, r, r, 0)) end
	local s = kind .. ((back and #kind == 2) and "n" or "")
	models.new("s_" .. s, v3(x, 0, z), back and HALF or Q0)
	return o
end

local function dress(o, owner, level)
	local c = M.gang_color[owner or "neutral"]
	models.paint(o, c[1])
	o.owner, o.level = owner, level
	o.state = v4(owner and 1 or 0, level or 1, 0, 0)
	models.anim(o, o.state)
end

function M.build(W)
	local r = rng.new(77)
	for i = 0, 2 do for j = 0, 2 do models.new(("g_%d%d"):format(i, j)) end end
	models.new("g_water")
	local function prop(name, x, z, a, y, s)
		local o = models.new("o_" .. name, v3(x, y or 0.1, z), vmath.quat_rotation_y(a or r:range(0, 6.28)), v3(s or 1))
		return o
	end
	for _, l in ipairs(city.lots) do
		local wall = hex(r:pick(WALLS[l.district]))
		if l.biz then
			M.houses[l.biz] = house(l.kind, l.x, l.z, false, wall)
			local m = models.new("f_disc", v3(l.door_x, 0.12, l.door_z + 0.4), Q0, v3(2.6, 1, 1.9))
			models.anim(m, v4(2, 0, 0, 0))
			M.marks[l.biz] = m
		elseif l.kind == "hq" then M.hq[l.district] = { x = l.x, z = l.z, wall = wall }
		elseif l.kind == "park" then
			prop("tree", l.x - 3.9, l.z - 3.4) prop("tree", l.x + 3.8, l.z + 3.2, nil, nil, 1.1)
			prop(r:chance(0.5) and "poplar" or "tree", l.x + 4.0, l.z - 3.6) prop("bush", l.x - 3.8, l.z + 2.2) prop("bush", l.x - 2.4, l.z + 4.4)
			prop("bench", l.x + 2.9, l.z, -math.pi / 2) prop("bench", l.x - 2.9, l.z, math.pi / 2)
		elseif l.kind == "yard" then
			prop(r:chance(0.5) and "crates" or "barrels", l.x - 0.8, l.z - 2) prop(r:chance(0.5) and "bin" or "barrels", l.x + 1.2, l.z + 2.4)
			prop("fence", l.x, l.z - 5.6 * l.front, 0, 0.1, 0.96)
			if r:chance(0.6) then prop("tree", l.x + 0.4, l.z + 0.4, nil, nil, 0.9) end
		else house(l.kind, l.x, l.z, l.front < 0, wall) end
	end
	-- фонари у перекрёстков: по этой же сетке пятна света в ground.fp
	for i = 0, city.COLS do
		for j = 0, city.ROWS do
			for k = 0, 3 do
				local x, z = city.street_x(i) + (k % 2 == 0 and -7.2 or 7.2), city.street_z(j) + (k < 2 and -6.2 or 6.2)
				if math.abs(x) < city.LIMIT_X + 1 and math.abs(z) < city.LIMIT_Z + 1 then prop("lamp", x, z, 0) end
			end
		end
	end
	for c = 1, city.COLS do
		for q = 1, city.ROWS do
			local x, z = city.block_center(c, q)
			-- северный тротуар без заведений: деревья, скамьи, ящики для писем
			for k = -1, 1 do if r:chance(0.7) then prop(r:chance(0.55) and "tree" or "poplar", x + k * 12 + 6, z - 16.1, nil, nil, r:range(0.7, 0.9)) end end
			prop(r:pick({ "hydrant", "mailbox", "bin", "bench" }), x + r:range(-14, 14), z + 16.2, 0)
			if r:chance(0.5) then prop(r:pick({ "bin", "hydrant", "mailbox" }), x + r:range(-12, 12), z - 16.2, math.pi) end
		end
	end
	-- за границей: кварталы на севере и западе, лодки на воде
	local kinds = { "h1", "h2", "h3", "h4", "h2" }
	for i = -4, 25 do
		local x = -city.LIMIT_X + 6 + i * 12.4
		if x < city.LIMIT_X - 4 then
			house(r:pick(kinds), x, -city.LIMIT_Z - 9, false, hex(r:pick(WALLS.center)), 0.94)
			if i % 2 == 0 then house(r:pick(kinds), x + 4, -city.LIMIT_Z - 25, false, hex(r:pick(WALLS.mill)), 0.9) end
		end
	end
	for i = 0, 20 do
		local o = models.new("b_" .. r:pick(kinds), v3(-city.LIMIT_X - 9, 0.1, -city.LIMIT_Z + 8 + i * 12.6), vmath.quat_rotation_y(math.pi / 2))
		models.paint(o, WHITE, hex(r:pick(WALLS.rust)))
	end
	for i = 0, 3 do prop("boat", city.LIMIT_X + 17 + (i % 2) * 14, -70 + i * 46, r:range(-0.2, 0.2), -1.4) end
	prop("boat", 40, city.LIMIT_Z + 18, math.pi / 2, -1.4) prop("boat", -70, city.LIMIT_Z + 22, -math.pi / 2, -1.4)
	for i, s in ipairs(W.biz) do dress(M.houses[i], s.owner, s.level) end
end

local waves = {}
--- Заведение или штаб подпрыгивает: сменился хозяин или вырос уровень.
function M.pop(o) waves[#waves + 1] = { o = o, t = 0 } end

function M.sync(W, hot)
	for i, s in ipairs(W.biz) do
		local o = M.houses[i]
		if o.owner ~= s.owner or o.level ~= s.level then dress(o, s.owner, s.level) M.pop(o) end
		local closed = s.closed ~= nil
		if o.closed ~= closed then o.closed = closed models.tint(o, closed and v4(0.55, 0.55, 0.62, 0) or WHITE) end
		local c = M.gang_color[s.owner or "neutral"][1]
		local key = (s.owner or "-") .. (hot == i and "!" or "")
		if o.mark ~= key then
			o.mark = key
			models.tint(M.marks[i], v4(c.x, c.y, c.z, hot == i and 0.75 or s.owner and 0.5 or 0.22))
		end
	end
	for id, g in pairs(W.gangs) do
		local h = M.hq[G[id].home]
		if h.level ~= g.hq then
			if h.o then go.delete(h.o.id) go.delete(h.s.id) end
			h.level = g.hq
			h.o = place("b_hq" .. g.hq, h.x, h.z)
			h.s = models.new("s_hq" .. g.hq, v3(h.x, 0, h.z))
			models.paint(h.o, M.gang_color[id][1], h.wall)
			h.o.state = v4(1, 3, 0, 0)
			models.anim(h.o, h.o.state)
			if W.t > 1 then M.pop(h.o) end
		end
	end
	for _, h in pairs(M.hq) do if not h.o then h.level = 0 h.o = place("b_hq2", h.x, h.z) h.s = models.new("s_hq2", v3(h.x, 0, h.z)) models.paint(h.o, hex("8a7f74"), h.wall) end end
end

function M.update(dt)
	for i = #waves, 1, -1 do
		local w = waves[i]
		w.t = w.t + dt
		local s = w.o.state
		local k = w.t < 0.9 and math.sin(w.t * 13) * math.exp(-w.t * 4.5) * 0.22 or 0
		models.anim(w.o, v4(s.x, s.y, k, 0))
		if w.t >= 0.9 then table.remove(waves, i) end
	end
end
M.B = B
return M
