-- Прогон кампании ботом по суткам: звания, доход, расходы, касса, захваты и потери.
--   ../_tools/luajit/luajit-64.exe tools/sim.lua [суток] [партий] [первая партия] [lazy]
-- Бот ездит «телепортом» со скоростью машины, остальное делает по правилам игры. lazy — медленный и ленивый игрок.
-- Партии независимы: быстрее запускать несколько процессов с разной первой партией.
package.path = "./?.lua;" .. package.path
local World = require("src.core.world")
local city = require("src.core.city")
local eco = require("src.core.economy")
local jobs = require("src.core.jobs")
local events = require("src.core.events")
local odds = require("src.core.odds")
local B = require("src.data.business_db")
local days, games, from, lazy = tonumber(arg[1]) or 12, tonumber(arg[2]) or 2, tonumber(arg[3]) or 1, arg[4] == "lazy"

local function play(seed)
	local w = World.new(seed)
	local p = w.gangs.player
	local log = { stage = { [1] = 0 }, stage_day = {}, taken = 0, bought = 0, lost = 0, down = 0, raids = 0, repelled = 0, closed = 0, fixed = 0, gross = 0, rich = 0, men = 0 }
	local busy, goal = 0, nil
	local rows = {}
	local function go(i, act)
		local l = city.biz[i]
		busy = (math.abs(l.door_x - w.boss.x) + math.abs(l.door_z - w.boss.z)) / (lazy and 7 or 11) + 2
		goal = { l.door_x, l.door_z, act }
	end
	local function strength() local n = 0 for _, m in ipairs(w:members("player", "squad")) do if m.unit and m.unit.hp > m.unit.max * 0.7 then n = n + 1 end end return n end
	local function dawn()
		local b = {}
		for _, r in ipairs(w.paper.book) do b[r[1]] = r[2] end
		local gross, fixed = (b.income or 0) + (b.jobs or 0), -(b.wages or 0) - (b.costs or 0)
		if w.day > 1 then log.gross, log.fixed = log.gross + gross, log.fixed + fixed log.rich = math.max(log.rich, p.money / math.max(1, gross)) end
		rows[#rows + 1] = ("  %2d  %d  %2d/%2d/%2d/%2d  %6d  %5d  %6d  %6d  %4.1f  %3d  %2.0f"):format(w.day - 1, p.stage, eco.count(w, "player"), eco.count(w, "moretti"), eco.count(w, "irish"), eco.count(w, "north"),
			b.income or 0, b.jobs or 0, -fixed, p.money, p.money / math.max(1, gross), #p.members, p.heat)
		local c = w.paper.card
		if c then
			local pick = { chief = p.heat > 40 and 1 or p.heat > 20 and 2 or 3, leaver = 1, gift = w.eye and 1 or 2, mayor = p.heat > 25 and 1 or 2, cousin = 1, feast = 2, tax = 1, roof = 1, photo = 2 }
			if not events.choose(w, pick[c.id]) then for k, o in ipairs(events.options(w, c)) do if o.free then events.choose(w, k) end end end
		end
	end
	local guard_at
	for step = 1, 1e9 do
		w:step({})
		for _, e in ipairs(w:drain()) do
			if e.type == "stage" then log.stage[e.stage] = w.t / 60 log.stage_day[e.stage] = w.day
			elseif e.type == "dawn" then dawn() guard_at = nil
			elseif e.type == "dusk" then
				goal = nil
				for _, n in ipairs(w.night) do if w.biz[n.biz].owner == "player" and odds.word(odds.hold(w, n.biz, n.men)) ~= "good" and not (lazy and w.rng:chance(0.5)) then guard_at = { n.biz, n.at + 75 } end end
				if guard_at then go(guard_at[1], function() end) end
			elseif e.type == "owner" and e.was == "player" and e.gang then log.lost = log.lost + 1
			elseif e.type == "owner" and e.gang == "player" and e.how == "seize" then log.taken = log.taken + 1
			elseif e.type == "owner" and e.gang == "player" then log.bought = log.bought + 1
			elseif e.type == "boss_down" then log.down = log.down + 1 goal = nil
			elseif e.type == "raid" then log.raids = log.raids + 1
			elseif e.type == "repelled" then log.repelled = log.repelled + 1 guard_at = nil
			elseif e.type == "man_down" then log.men = log.men + 1
			elseif e.type == "closed" then log.closed = log.closed + 1 end
		end
		if w.day > days then break end
		if step % 30 == 0 and w.boss.hp > 0 then
			busy = busy - 1
			if goal and busy <= 0 then
				w.boss.x, w.boss.z = goal[1], goal[2]
				w.trail = { { goal[1], goal[2] } }
				for _, m in ipairs(w:members("player", "squad")) do if m.unit and m.unit.hp > 0 then m.unit.x, m.unit.z = city.collide(goal[1] + w.rng:range(-2, 2), goal[2] + w.rng:range(0, 2), 0.45) end end
				local f = goal[3]
				goal = nil
				f()
				busy = lazy and 6 or 2
			elseif guard_at and w.t < guard_at[2] then busy = 1
			elseif not goal and busy <= 0 then
				guard_at = nil
				local save = w.phase == "night" and require("src.core.day").bill(w) or 0 -- на рассвете платить
				local function rich(v) return p.money - save >= v end
				local roles = p.stage >= 3 and { "tommy", "gunman" } or p.stage >= 2 and { "shotgun", "gunman" } or { "gunman" }
				local daily = (p.income or 0) * 8
				if (p.wages or 0) < daily * 0.2 + 40 then
					for _, r in ipairs(roles) do if eco.can_hire(w, "player", r) and rich(select(3, eco.can_hire(w, "player", r)) * 1.5) then local _, m = eco.hire(w, "player", r) w:join(m) break end end
				end
				local acted = false
				local free = w:members("player", "free")
				if #free > 0 then
					local best, bv = nil, 0
					for i, b in ipairs(w.biz) do
						if b.owner == "player" and i ~= w.home and #w:guards(i) < w:guard_cap(i) then local v = B[city.biz[i].kind].income / (1 + #w:guards(i) * 2) if v > bv then best, bv = i, v end end
					end
					if best then w:post(best, free[1]) end
					if #w:members("player", "squad") < eco.squad_cap(w) then for _, m in ipairs(w:members("player", "free")) do w:join(m) end end
				end
				local hq_ok, _, hq_price = eco.can_hq(w, "player")
				for i, b in ipairs(w.biz) do if b.broken and b.owner == "player" and rich(eco.repair(i)) then eco.fix(w, "player", i) end end
				if hq_ok and rich(hq_price * 1.1) then eco.upgrade_hq(w, "player") end
				local need = eco.next_stage(w)
				local want = 0
				for _, n in ipairs(need or {}) do if n[1] == "hq" and n[2] < n[3] then want = hq_price end end
				local best, bv
				for i, b in ipairs(w.biz) do
					local ok, _, price = eco.can_buy(w, "player", i)
					if ok and rich(price) and (want == 0 or price < want * 0.4) then local v = B[city.biz[i].kind].income / price ^ 0.5 if not bv or v > bv then best, bv = i, v end end
				end
				if best then go(best, function() eco.buy(w, "player", best) end) acted = true end
				if not acted and strength() >= math.min(3, eco.squad_cap(w)) and (w.phase == "night" or p.heat < 8) and p.heat < 30 and w.rng:chance(lazy and 0.03 or 0.12) then
					local t = require("src.core.brain").tips(w, 3)[1]
					if t and t.chance > 0.7 then go(t.biz, function() w:seize("player", t.biz) w:volley_now() busy = 13 end) acted = true end
				end
				if not acted and not w.job and w.offers and w.offers[1] and p.stage < 4 then
					local i = w.offers[1]
					go(i, function() if jobs.take(w, i) then local to = w.job.to go(to, function() end) end end)
					acted = true
				end
				if not acted then
					local u, uv
					for i, b in ipairs(w.biz) do
						local ok, _, price = eco.can_upgrade(w, "player", i)
						if ok and rich(price * 1.1) and (want == 0 or price < want * 0.5) then local v = B[city.biz[i].kind].income / price if not uv or v > uv then u, uv = i, v end end
					end
					if u then eco.upgrade(w, "player", u) end
				end
			end
		end
	end
	return w, log, rows
end

for g = from, from + games - 1 do
	local t0 = os.clock()
	local w, log, rows = play(g * 17)
	print(("партия %d%s (%.1f с)"):format(g, lazy and ", ленивый" or "", os.clock() - t0))
	print("  сут зв  я/М/И/С       доход  посыл  обязат   касса  к/д  люди шум")
	for _, l in ipairs(rows) do print(l) end
	local s = {}
	for k = 2, 6 do s[#s + 1] = log.stage[k] and ("%d: сутки %d, %.0f мин"):format(k, log.stage_day[k], log.stage[k]) or k .. ": -" end
	print("  звания: " .. table.concat(s, "; ") .. (w.won and "  ГОРОД ВЗЯТ" or ""))
	print(("ИТОГ %d: куплено %d, взято %d, потеряно %d (%.0f%%), налётов %d, отбито %d, босс падал %d, людей уложили %d, закрывали %d, обязательные %.0f%%, касса до %.1f суток, поручений %d"):format(g, log.bought, log.taken, log.lost,
		100 * log.lost / math.max(1, log.taken + log.bought), log.raids, log.repelled, log.down, log.men, log.closed, 100 * log.fixed / math.max(1, log.gross), log.rich, w.stat.jobs or 0))
end
