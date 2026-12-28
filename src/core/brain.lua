-- Соперники: нанимают, покупают, улучшают и ездят в налёты. Правила для них те же, что для игрока.
local R = require("src.data.rules")
local B = require("src.data.business_db")
local G = require("src.data.gangs_db")
local city = require("src.core.city")
local eco = require("src.core.economy")
local cars = require("src.core.cars")
local units = require("src.core.units")
local floor, min, max = math.floor, math.min, math.max
local M = { PLAYER_GRACE = 300, PLAYER_GAP = 110, WAVE = 1 }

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
	if W.t > 420 then roles[#roles + 1] = "shotgun" end
	if W.t > 900 then roles[#roles + 1] = "tommy" end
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
			local s = (likes[lot.kind] or 1) / far * (lot.district == "rust" and W.t < 600 and 0.15 or 1) * W.rng:range(0.8, 1.2)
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

local function choose(W, g)
	local hq = city.hq[G[g.id].home]
	local p = W.gangs.player
	local soft = p.stage < 2 or W.t < M.PLAYER_GRACE or W.t < (W.next_player_raid or 0)
	local best, bs = nil, 0
	for i, b in ipairs(W.biz) do
		if b.owner and b.owner ~= g.id and not b.cap and not (b.owner == "player" and soft) then
			local lot = city.biz[i]
			local far = 1 + (math.abs(lot.x - hq.x) + math.abs(lot.z - hq.z)) / 120
			local s = value(i) ^ 0.5 / far / (1 + 0.9 * #W:guards(i)) * W.rng:range(0.6, 1.4)
			if s > bs then best, bs = i, s end
		end
	end
	return best
end

--- Налёт: люди садятся в машину у штаба и едут.
function M.raid(W, g, i, n)
	local free = W:members(g.id, "free")
	n = min(n, #free)
	if n < 1 then return end
	local hq = city.hq[G[g.id].home]
	local c = cars.new(W, W.rng:pick({ "sedan", "sedan", "limo" }), "raid", g.id, 0, 0)
	cars.drive(c, hq, city.biz[i])
	local r = { kind = "raid", gang = g.id, biz = i, car = c, home = hq, members = {}, phase = "drive", t = 0 }
	for k = 1, n do local m = free[k] m.state = "raid" r.members[k] = m end
	c.crew = n
	W.raids[#W.raids + 1] = r
	g.raid = r
	if W.biz[i].owner == "player" then
		W.next_player_raid = W.t + M.PLAYER_GAP
		W:emit("raid", { biz = i, gang = g.id, car = c })
	end
	return r
end

local function think(W, g)
	M.spread(W, g)
	hire(W, g)
	invest(W, g)
	if not g.raid and W.t > (g.next_raid or 60) and #W:members(g.id, "free") >= 2 then
		local i = choose(W, g)
		if i then
			M.raid(W, g, i, min(4, 2 + floor(W.t / 500)))
			g.next_raid = W.t + W.rng:range(90, 170) / G[g.id].temper
		end
	end
end

function M.second(W)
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

function M.raids(W, dt)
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
				elseif r.t > 75 then leave(W, r) end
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
