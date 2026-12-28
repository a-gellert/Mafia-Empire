-- Прогон партии ботом: сколько минут до каждого звания, как делят город соперники, что с деньгами.
--   luajit-64.exe tools/sim.lua [минут] [сколько партий] [lazy]
-- Бот ездит «телепортом» со скоростью машины, остальное делает по правилам игры.
package.path = "./?.lua;" .. package.path
local World = require("src.core.world")
local city = require("src.core.city")
local eco = require("src.core.economy")
local jobs = require("src.core.jobs")
local B = require("src.data.business_db")
local G = require("src.data.gangs_db")
local minutes, games, lazy = tonumber(arg[1]) or 40, tonumber(arg[2]) or 4, arg[3] == "lazy"

local function play(seed)
	local w = World.new(seed)
	local p = w.gangs.player
	local log = { stage = { [1] = 0 }, lost = 0, won = 0, down = 0, raids = 0, repelled = 0, closed = 0 }
	local busy, goal = 0, nil
	local function go(i, act)
		local l = city.biz[i]
		busy = (math.abs(l.door_x - w.boss.x) + math.abs(l.door_z - w.boss.z)) / (lazy and 7 or 11) + 2
		goal = { l.door_x, l.door_z, act }
	end
	local function strength() local n = 0 for _, m in ipairs(w:members("player", "squad")) do if m.unit and m.unit.hp > m.unit.max * 0.7 then n = n + 1 end end return n end
	local trace = {}
	for step = 1, minutes * 60 * 30 do
		w:step({})
		for _, e in ipairs(w:drain()) do
			if e.type == "stage" then log.stage[e.stage] = w.t / 60
			elseif e.type == "owner" and e.was == "player" then log.lost = log.lost + 1
			elseif e.type == "owner" and e.gang == "player" and e.how == "seize" then log.won = log.won + 1
			elseif e.type == "boss_down" then log.down = log.down + 1 goal = nil
			elseif e.type == "raid" then log.raids = log.raids + 1
			elseif e.type == "repelled" then log.repelled = log.repelled + 1
			elseif e.type == "closed" then log.closed = log.closed + 1 end
		end
		if step % (300 * 30) == 0 then
			trace[#trace + 1] = ("%2d мин $%-6d +%d-%d в мин, люди %d, заведений: я %d, М %d, И %d, С %d"):format(w.t / 60, p.money, p.income or 0, p.wages or 0, #p.members,
				eco.count(w, "player"), eco.count(w, "moretti"), eco.count(w, "irish"), eco.count(w, "north"))
		end
		if step % 30 == 0 and w.boss.hp > 0 then
			busy = busy - 1
			if goal and busy <= 0 then
				w.boss.x, w.boss.z = goal[1], goal[2]
				w.trail = { { goal[1], goal[2] } }
				for _, m in ipairs(w:members("player", "squad")) do if m.unit and m.unit.hp > 0 then m.unit.x, m.unit.z = city.collide(goal[1] + w.rng:range(-2, 2), goal[2] + w.rng:range(0, 2), 0.45) end end
				local f = goal[3]
				goal = nil
				f()
				busy = lazy and 5 or 2
			elseif not goal and busy <= 0 then
				-- нанять, поставить охрану, купить, взять силой, подработать
				local roles = p.stage >= 3 and { "tommy", "gunman" } or p.stage >= 2 and { "shotgun", "gunman" } or { "gunman" }
				if (p.income or 0) > (p.wages or 0) + 8 or #p.members < 2 then for _, r in ipairs(roles) do if eco.can_hire(w, "player", r) then local _, m = eco.hire(w, "player", r) w:join(m) break end end end
				local acted = false
				local free = w:members("player", "free")
				if #free > 0 then
					local best, bv = nil, 0
					for i, b in ipairs(w.biz) do
						if b.owner == "player" and #w:guards(i) < w:guard_cap(i) then local v = B[city.biz[i].kind].income / (1 + #w:guards(i) * 2) if v > bv then best, bv = i, v end end
					end
					if best then w:post(best, free[1]) end
				end
				if eco.can_hq(w, "player") and p.money > 1.3 * select(3, eco.can_hq(w, "player")) then eco.upgrade_hq(w, "player") end
				local best, bv
				for i, b in ipairs(w.biz) do
					if eco.can_buy(w, "player", i) then local v = B[city.biz[i].kind].income if not bv or v > bv then best, bv = i, v end end
				end
				if best then go(best, function() eco.buy(w, "player", best) end) acted = true end
				if not acted and strength() >= math.min(3, eco.squad_cap(w)) and w.rng:chance(lazy and 0.03 or 0.12) and p.heat < 30 then
					local t, tv = nil, 0
					for i, b in ipairs(w.biz) do
						if b.owner and b.owner ~= "player" and #w:guards(i) <= math.max(1, strength() - 2) then
							local l = city.biz[i]
							local v = B[l.kind].income ^ 0.5 / (1 + #w:guards(i)) / (1 + (math.abs(l.x - w.boss.x) + math.abs(l.z - w.boss.z)) / 120)
							if v > tv then t, tv = i, v end
						end
					end
					if t then go(t, function() w:seize("player", t) w:volley_now() busy = 12 end) acted = true end
				end
				if not acted and not w.job and w.offers and w.offers[1] and p.stage < 5 then
					local i = w.offers[1]
					go(i, function() if jobs.take(w, i) then local to = w.job.to go(to, function() end) end end)
					acted = true
				end
				if not acted then
					for i, b in ipairs(w.biz) do if b.owner == "player" and eco.can_upgrade(w, "player", i) and p.money > 2 * select(3, eco.can_upgrade(w, "player", i)) then eco.upgrade(w, "player", i) break end end
				end
			end
		end
	end
	return w, log, trace
end

for g = 1, games do
	local t0 = os.clock()
	local w, log, trace = play(g * 17)
	print(("партия %d (%.1f с)"):format(g, os.clock() - t0))
	for _, l in ipairs(trace) do print("  " .. l) end
	local s = {}
	for k = 2, 6 do s[#s + 1] = log.stage[k] and ("%d: %.1f"):format(k, log.stage[k]) or k .. ": -" end
	print("  звания, мин: " .. table.concat(s, ", ") .. (w.won and "  ГОРОД ВЗЯТ" or ""))
	print(("  взято силой %d, потеряно %d, налётов %d, отбито %d, босс падал %d, закрывали %d, поручений %d"):format(log.won, log.lost, log.raids, log.repelled, log.down, log.closed, w.stat.jobs or 0))
end
