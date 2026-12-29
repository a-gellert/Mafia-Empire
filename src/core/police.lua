-- Полиция первого этапа: чем громче банда, тем хуже. 35+ — приезжает наряд, 70+ — опечатывают заведения.
-- Взятка комиссару — карточка в газете (src/core/events.lua). Погони и рейды на штаб — следующие этапы (docs/GDD.md).
local R = require("src.data.rules")
local city = require("src.core.city")
local cars = require("src.core.cars")
local units = require("src.core.units")
local eco = require("src.core.economy")
local min, max = math.min, math.max
local M = { CARS = 2 }

function M.heat(W, gang, v)
	local g = W.gangs[gang]
	if not g then return end
	g.heat, g.quiet = min(100, g.heat + v), 0
end
--- Звёзды для экрана: 0..3.
function M.stars(W)
	local h = W.gangs.player.heat
	return h >= R.HEAT_CLOSE and 3 or h >= R.HEAT_HUNT and 2 or h >= 12 and 1 or 0
end

local function nearest_lot(x, z)
	local best, bd = nil, 1e9
	for _, l in ipairs(city.lots) do
		if l.front == 1 then
			local d = (l.door_x - x) ^ 2 + (l.door_z - z) ^ 2
			if d < bd then best, bd = l, d end
		end
	end
	return best
end

function M.send(W, suspect, x, z)
	local lot = nearest_lot(x, z)
	local home
	for _ = 1, 40 do
		home = W.rng:pick(city.lots)
		local d = (home.door_x - W.boss.x) ^ 2 + (home.door_z - W.boss.z) ^ 2
		if home ~= lot and d > 70 * 70 then break end
	end
	local c = cars.new(W, "police", "police", "police", 0, 0)
	c.siren = true
	cars.drive(c, home, lot)
	local r = { kind = "police", gang = "police", suspect = suspect, lot = lot, home = home, car = c, cops = W.gangs[suspect].heat >= R.HEAT_CLOSE and 4 or 2, phase = "drive", t = 0 }
	c.crew = r.cops
	W.raids[#W.raids + 1] = r
	if suspect == "player" then W:emit("cops", { car = c }) end
	return r
end

--- Наряд на месте: идёт за боссом, пока тот пешком и близко.
function M.chase(W, r, _, leave)
	local g, b = W.gangs[r.suspect], W.boss
	W:quarrel("police", r.suspect, 3)
	if r.t > 60 or g.heat < R.HEAT_HUNT * 0.4 then r.car.siren = nil return leave() end
	if r.suspect == "player" then
		local near = not b.car and b.hp > 0 and (b.x - r.car.x) ^ 2 + (b.z - r.car.z) ^ 2 < 50 * 50
		if b.hp <= 0 or (not near and r.t > 12) then r.car.siren = nil return leave() end
		for k, u in ipairs(r.units) do
			if near then u.order.x, u.order.z, u.order.stop = b.x + (k - 1.5) * 2, b.z + 1, 6 end
		end
	end
end

function M.second(W)
	local patrols = 0
	for _, r in ipairs(W.raids) do if r.kind == "police" then patrols = patrols + 1 end end
	for id, g in pairs(W.gangs) do
		g.quiet = g.quiet + 1
		if g.quiet > R.HEAT_WAIT then g.heat = max(0, g.heat - R.HEAT_COOL * (g.cool or 1)) end
		if g.heat >= R.HEAT_HUNT and patrols < M.CARS and W.t > (g.next_cops or 0) then
			local x, z
			if id == "player" then x, z = W.boss.x, W.boss.z
			elseif g.raid and g.raid.phase == "fight" then x, z = city.biz[g.raid.biz].door_x, city.biz[g.raid.biz].door_z end
			if x and W.boss.hp > 0 then
				g.next_cops = W.t + R.COPS_GAP
				patrols = patrols + 1
				M.send(W, id, x, z)
			end
		end
		if g.heat >= R.HEAT_CLOSE and W.t > (g.next_close or 0) then
			g.next_close = W.t + R.CLOSE_GAP
			local list = {}
			for i, b in ipairs(W.biz) do if b.owner == id and not b.closed then list[#list + 1] = i end end
			if #list > 1 then
				local i = W.rng:pick(list)
				W.biz[i].closed = W.t + R.CLOSE_TIME
				W.dirty = true
				if id == "player" then W:emit("closed", { biz = i }) end
			end
		end
	end
end
M.eco = eco

return M
