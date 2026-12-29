-- Мир целиком: состояние, шаг, события, сохранение. Движка здесь нет, всё гоняется в LuaJIT (tools/tests).
--   local W = World.new(seed)   W:step(input)   W:drain() -> события для экрана
-- input = { x, z — куда идти или ехать, -1..1 }
local R = require("src.data.rules")
local F = require("src.data.fighters_db")
local G = require("src.data.gangs_db")
local B = require("src.data.business_db")
local CARS = require("src.data.cars_db")
local NAMES = require("src.data.names_db")
local cdb = require("src.data.city_db")
local city = require("src.core.city")
local rng = require("src.core.rng")
local eco = require("src.core.economy")
local units = require("src.core.units")
local cars = require("src.core.cars")
local brain = require("src.core.brain")
local police = require("src.core.police")
local jobs = require("src.core.jobs")
local day = require("src.core.day")
local paper = require("src.core.paper")

local W = {}
W.__index = W
W.VERSION = 1

local function blank(seed)
	return setmetatable({ t = 0, tick = 0, rng = rng.new(seed), gangs = {}, biz = {}, units = {}, cars = {}, raids = {}, war = {}, events = {}, stat = {}, next_id = 1, dirty = true, news = {} }, W)
end

function W:id() local n = self.next_id self.next_id = n + 1 return n end
function W:emit(kind, e) e = e or {} e.type = kind self.events[#self.events + 1] = e paper.hear(self, kind, e) return e end
function W:drain() local e = self.events self.events = {} return e end

local function new_gang(id)
	local d = G[id]
	return { id = id, money = id == "player" and R.START_MONEY or d.money, hq = 1, stage = 1, members = {}, cars = { jalopy = true }, car = "jalopy", heat = 0, quiet = 0, book = {}, due = {}, think = 5 }
end
-- первый киоск игрока, ближайший к штабу: его не отбирают никогда
local HOME do
	local hq, bd = city.hq[G.player.home], 1e9
	for i, lot in ipairs(city.biz) do
		local d = math.abs(lot.x - hq.x) + math.abs(lot.z - hq.z)
		if lot.district == G.player.home and lot.kind == cdb.start_biz and d < bd then HOME, bd = i, d end
	end
end

function W.new(seed)
	local w = blank(seed)
	w.home = HOME
	day.set(w)
	for i = 1, #city.biz do w.biz[i] = { level = 1, loyalty = 50 } end
	for _, id in ipairs(G.order) do if id == "player" or G[id].enabled then w.gangs[id] = new_gang(id) end end
	-- у игрока ближайший к штабу киоск и двое приятелей, у соперников — любимые заведения своего района
	local function near(home, kinds)
		local hq, best, bd = city.hq[home], nil, 1e9
		for i, lot in ipairs(city.biz) do
			if lot.district == home and not w.biz[i].owner and (not kinds or kinds[lot.kind]) then
				local d = math.abs(lot.x - hq.x) + math.abs(lot.z - hq.z)
				if d < bd then best, bd = i, d end
			end
		end
		return best
	end
	w.biz[HOME].owner, w.biz[HOME].loyalty = "player", R.LOYAL_BOUGHT
	for _, id in ipairs(G.order) do
		local g, d = w.gangs[id], G[id]
		if g and id ~= "player" then
			local likes = {}
			for _, k in ipairs(d.likes) do if B[k].income < 400 then likes[k] = true end end
			for n = 1, d.start do
				local i = near(d.home, n <= 2 and likes or nil) or near(d.home)
				if i and B[city.biz[i].kind].income < 1000 then w.biz[i].owner, w.biz[i].loyalty = id, R.LOYAL_BOUGHT end
			end
			for n = 1, d.men do w:new_member(id, n % 3 == 0 and "gunman" or "thug") end
		end
	end
	for _ = 1, 2 do w:new_member("player", "gunman") end
	w:enter_city()
	for _, m in ipairs(w.gangs.player.members) do w:join(m) end
	return w
end

--- Расставляет людей: босс, охрана, полиция и машины. Нужен после создания и после загрузки.
function W:enter_city(px, pz)
	local hq = city.hq[G.player.home]
	self.boss = units.spawn(self, "player", "boss", px or hq.door_x, pz or hq.door_z + 1)
	self.trail = { { self.boss.x, self.boss.z } }
	for id, g in pairs(self.gangs) do
		for _, m in ipairs(g.members) do
			if m.state == "guard" then units.guard(self, m, m.biz, true) end
			if m.state == "raid" then m.state = "free" end
			if m.state == "squad" then units.join(self, m, true) end
		end
		if id ~= "player" then brain.spread(self, g) end
	end
	cars.park(self, px and px + 3 or hq.door_x - 4, pz and pz + 1.5 or city.stop_at(hq)[2])
	cars.traffic(self, true)
	self:emit("reset")
end

-- ==================================================================== ЛЮДИ
function W:new_member(gang, role)
	local r = self.rng
	local m = { id = self:id(), gang = gang, role = role, first = r:int(1, #NAMES.first), nick = r:int(1, #NAMES.nick), look = r:int(1, 9999), xp = 0, rank = 1, state = "free" }
	local list = self.gangs[gang].members
	list[#list + 1] = m
	return m
end
function W:members(gang, state, biz)
	local out = {}
	for _, m in ipairs(self.gangs[gang].members) do if m.state == state and (not biz or m.biz == biz) then out[#out + 1] = m end end
	return out
end
function W:guards(i) local o = self.biz[i].owner return o and self:members(o, "guard", i) or {} end
function W:guard_cap(i) return 1 + self.biz[i].level end

--- В отряд к боссу. Свободные прибегают сами.
function W:join(m)
	if m.state ~= "free" and m.state ~= "guard" then return false, "busy" end
	if #self:members("player", "squad") >= eco.squad_cap(self) then return false, "squad" end
	if m.state == "guard" then m.biz = nil end
	m.state = "squad"
	units.join(self, m)
	return true
end
function W:dismiss(m)
	if m.state ~= "squad" and m.state ~= "guard" then return false end
	m.state, m.biz = "free", nil
	units.retire(self, m)
	return true
end
--- На охрану: свободный или из отряда.
function W:post(i, m)
	local s = self.biz[i]
	m = m or self:members(s.owner, "squad")[1] or self:members(s.owner, "free")[1]
	if not s.owner or not m or m.gang ~= s.owner then return false, "nobody" end
	if #self:guards(i) >= self:guard_cap(i) then return false, "full" end
	m.state, m.biz = "guard", i
	units.guard(self, m, i)
	return true
end
function W:unpost(i)
	local m = self:guards(i)[1]
	if not m then return false, "nobody" end
	if m.gang == "player" and self:join(m) then return true end
	return self:dismiss(m)
end
--- Человек выбыл из боя: больница, камера или насовсем.
function W:out_of_action(m, by)
	m.biz = nil
	local g = self.gangs[m.gang]
	if by ~= "police" then g.due.doctor = (g.due.doctor or 0) + eco.wage(m) * R.DOCTOR end
	if by == "police" then m.state, m.back = "jail", self.t + R.JAIL
	elseif self.rng:chance(R.LOST_CHANCE) then
		local list = self.gangs[m.gang].members
		for i, v in ipairs(list) do if v == m then table.remove(list, i) break end end
		m.state = "gone"
	else m.state, m.back = "hospital", self.t + R.HOSPITAL end
	if m.gang == "player" then self:emit("man_down", { member = m, how = m.state }) end
	self.dirty = true
end
function W:add_xp(m, v)
	m.xp = m.xp + v
	local nxt = F.ranks[m.rank + 1]
	if nxt and m.xp >= nxt.xp then
		m.rank = m.rank + 1
		if m.gang == "player" then self:emit("rank", { member = m }) end
	end
end

-- Отряды, машины и полиция зовут друг друга через мир: сборщик Defold не принимает модули, подключённые по кругу.
function W:hurt(u, damage, by) return units.hurt(self, u, damage, by) end
function W:park_car(x, z) return cars.park(self, x, z) end
function W:add_heat(gang, v) return police.heat(self, gang, v) end
function W:enter_car() return cars.enter(self) end
function W:out_of_car() return cars.exit(self) end
function W:volley_now() return units.volley(self) end

-- ================================================================== ВРАЖДА
local function pair_key(a, b) return a < b and a .. ":" .. b or b .. ":" .. a end
function W:hostile(a, b) return a ~= b and (self.war[pair_key(a, b)] or 0) > self.t end
function W:quarrel(a, b, sec)
	if a == b then return end
	local k = pair_key(a, b)
	self.war[k] = math.max(self.war[k] or 0, self.t + (sec or R.WAR_TIME))
	self.war_till = math.max(self.war_till or 0, self.war[k])
end

-- ================================================================== ЗАХВАТ
function W:can_seize(gang, i)
	local s = self.biz[i]
	if s.owner == gang then return false, "own" end
	if s.cap and s.cap.gang ~= gang then return false, "busy" end
	if self:shielded(i, gang) then return false, "shield" end
	local need = eco.closed_stage(self, gang, i)
	if need then return false, "stage", need end
	return true
end
--- Взятое не отбивают эту ночь и следующую, а первый киоск игрока — никогда. Самому игроку щиты соперников не помеха.
function W:shielded(i, gang)
	local s = self.biz[i]
	return gang ~= "player" and ((i == self.home and s.owner == "player") or (s.safe or 0) >= self.day)
end
function W:seize(gang, i)
	local ok, why, need = self:can_seize(gang, i)
	if not ok then return false, why, need end
	local s = self.biz[i]
	if s.cap then return true end
	s.cap = { gang = gang, p = 0 }
	if s.owner then self:quarrel(gang, s.owner) end
	police.heat(self, gang, (s.owner and 2 or R.HEAT.press) * (self.phase == "day" and R.DAY_HEAT or 1))
	self:emit("seize", { biz = i, gang = gang, owner = s.owner })
	return true
end

function W:take_over(i, gang, loyalty, how)
	local s = self.biz[i]
	local was = s.owner
	if was then for _, m in ipairs(self:members(was, "guard", i)) do self:dismiss(m) end end
	s.owner, s.loyalty, s.cap, s.closed, s.income, s.cut, s.safe, s.broken = gang, loyalty, nil, nil, nil, nil, nil, nil
	if how == "seize" then
		if s.level > 1 then s.level = s.level - 1 end
		s.safe, s.broken = self.day + R.SHIELD, true
	end
	self.dirty = true
	jobs.forget(self, i)
	self:emit("owner", { biz = i, gang = gang, was = was, how = how })
	if gang == "player" then self.stat[how] = (self.stat[how] or 0) + 1 end
end

--- Хозяин ушёл сам: заведение снова ничьё.
function W:let_go(i)
	local s = self.biz[i]
	if not s.owner then return end
	local was = s.owner
	for _, m in ipairs(self:members(was, "guard", i)) do self:dismiss(m) end
	s.owner, s.loyalty, s.cap, s.closed, s.income, s.cut, s.safe, s.broken = nil, 50, nil, nil, nil, nil, nil, nil
	self.dirty = true
	jobs.forget(self, i)
	self:emit("owner", { biz = i, was = was, how = "left" })
end

local function capture(self, dt)
	for i, s in ipairs(self.biz) do
		local cap = s.cap
		if cap then
			local lot = city.biz[i]
			local n, stop = 0, false
			for _, u in ipairs(self.units) do
				if u.hp > 0 and not u.car then
					local dx, dz = u.x - lot.door_x, u.z - lot.door_z
					local d = dx * dx + dz * dz
					if u.gang == cap.gang then if d < R.ZONE * R.ZONE then n = n + 1 end
					elseif d < R.GUARD_ZONE * R.GUARD_ZONE and (u.gang == s.owner or self:hostile(u.gang, cap.gang)) then stop = true end
				end
			end
			cap.stop, cap.n = stop, n
			if n > 0 and s.owner then self:quarrel(cap.gang, s.owner, 8) end
			if n > 0 and not stop then
				cap.p = cap.p + dt * (1 + R.CAPTURE_HELP * (n - 1)) / (R.CAPTURE_TIME * (s.owner and 1 or R.NEUTRAL_K))
				if cap.p >= 1 then
					police.heat(self, cap.gang, R.HEAT.seize * (self.phase == "day" and R.DAY_HEAT or 1))
					self:take_over(i, cap.gang, R.LOYAL_SEIZED, "seize")
				end
			elseif n == 0 then
				cap.p = cap.p - dt / 6
				cap.idle = (cap.idle or 0) + dt
				if cap.p <= 0 and cap.idle > 4 then s.cap = nil elseif cap.p < 0 then cap.p = 0 end
			end
			if n > 0 then cap.idle = 0 end
		end
	end
end

-- ================================================================= РАЗ В СЕКУНДУ
local function loyalty(self)
	local HQ = require("src.data.hq_db")
	for i, s in ipairs(self.biz) do
		if s.owner then
			local lot, bonus = city.biz[i], 0
			for j, o in ipairs(self.biz) do
				if o.owner == s.owner and city.biz[j].district == lot.district and B[city.biz[j].kind].perk == "loyalty" then bonus = bonus + B[city.biz[j].kind].value end
			end
			local goal = math.min(100, R.LOYAL_BASE + R.LOYAL_GUARD * #self:guards(i) + HQ[self.gangs[s.owner].hq].loyal + bonus + (s.kind_word or 0))
			local step = R.LOYAL_SPEED / 60
			s.loyalty = s.loyalty < goal and math.min(goal, s.loyalty + step) or math.max(goal, s.loyalty - step)
			if s.closed and s.closed <= self.t then s.closed = nil self.dirty = true self:emit("reopen", { biz = i }) end
		end
	end
	self.dirty = true
end

local function second(self)
	for _, g in pairs(self.gangs) do
		for _, m in ipairs(g.members) do
			if m.back and m.back <= self.t then
				m.back, m.state = nil, "free"
				if g.id == "player" then self:emit("man_back", { member = m }) self:join(m) end
			end
		end
	end
	loyalty(self)
	eco.check_stage(self)
	police.second(self)
	jobs.second(self)
	brain.second(self)
	cars.traffic(self)
	if not self.won and eco.districts(self, "player") == #cdb.order then self.won = true self:emit("won") end
end

--- Один шаг мира, R.STEP секунд.
function W:step(input)
	local dt = R.STEP
	self.t, self.tick = self.t + dt, self.tick + 1
	day.step(self)
	units.control(self, input or {}, dt)
	cars.update(self, input or {}, dt)
	units.update(self, dt)
	brain.update(self, dt)
	capture(self, dt)
	jobs.update(self, dt)
	if self.tick % 30 == 0 then eco.tick(self, 1) second(self) end
end

-- ================================================================= СОХРАНЕНИЕ
-- Люди на улице не сохраняются: охрана встаёт на посты, отряд — рядом с боссом, налёты этой ночи выезжают заново.
function W:save()
	local s = { v = W.VERSION, t = self.t, rng = self.rng.s, next_id = self.next_id, won = self.won, stat = self.stat, gangs = {}, biz = {},
		last = self.last, lost = self.lost, count = self.count, mercy = self.mercy, truce = self.truce, eye = self.eye, dealt = self.dealt, jobs_seen = self.jobs_seen, news = self.news, paper = self.paper, night = brain.pack(self) }
	s.x, s.z = self.boss.x, self.boss.z
	for id, g in pairs(self.gangs) do
		local q = { money = math.floor(g.money), hq = g.hq, stage = g.stage, car = g.car, cars = {}, heat = math.floor(g.heat), members = {}, due = g.due, cool = g.cool }
		if id == "player" then q.book = g.book end
		for k in pairs(g.cars) do q.cars[#q.cars + 1] = k end
		for i, m in ipairs(g.members) do q.members[i] = { m.id, m.role, m.first, m.nick, m.look, m.xp, m.rank, m.state, m.biz or 0, m.back and math.ceil(m.back - self.t) or 0 } end
		s.gangs[id] = q
	end
	for i, b in ipairs(self.biz) do s.biz[i] = { city.biz[i].kind, b.owner or "", b.level, math.floor(b.loyalty), b.safe or 0, b.cut and b.cut[1] or 0, b.cut and b.cut[2] or 0, b.broken and 1 or 0 } end
	return s
end

local STATES = { free = true, squad = true, guard = true, hospital = true, jail = true }
local function num(v, a, b, def) v = tonumber(v) if not v or v ~= v then return def end return math.max(a, math.min(b, v)) end

--- Мир из сохранения. Чужое и битое чинится по полям; nil — сохранение не прочитать совсем.
function W.load(s)
	if type(s) ~= "table" or type(s.gangs) ~= "table" or type(s.biz) ~= "table" or type(s.gangs.player) ~= "table" then return nil end
	local w = blank(num(s.rng, 1, 2147483646, 1) - 1)
	w.t, w.won, w.stat = num(s.t, 0, 1e9, 0), s.won == true or nil, type(s.stat) == "table" and s.stat or {}
	w.next_id = num(s.next_id, 1, 1e9, 1)
	w.home = HOME
	day.set(w)
	for _, id in ipairs(G.order) do
		if id == "player" or G[id].enabled then
			local g, q = new_gang(id), type(s.gangs[id]) == "table" and s.gangs[id] or {}
			g.money, g.hq, g.stage, g.heat = num(q.money, 0, 1e12, g.money), math.floor(num(q.hq, 1, 4, 1)), math.floor(num(q.stage, 1, 6, 1)), num(q.heat, 0, 100, 0)
			for _, k in ipairs(type(q.cars) == "table" and q.cars or {}) do if CARS[k] and k ~= "police" then g.cars[k] = true end end
			g.car = g.cars[q.car or ""] and q.car or "jalopy"
			g.cool = q.cool and num(q.cool, 1, 5, nil) or nil
			g.due.doctor = type(q.due) == "table" and num(q.due.doctor, 0, 1e9, 0) or 0
			for k, v in pairs(type(q.book) == "table" and q.book or {}) do if type(k) == "string" then g.book[k] = num(v, -1e12, 1e12, 0) end end
			for _, m in ipairs(type(q.members) == "table" and q.members or {}) do
				if type(m) == "table" and F[m[2] or ""] and F[m[2]].price then
					local v = { id = num(m[1], 1, 1e9, 0), gang = id, role = m[2], first = math.floor(num(m[3], 1, #NAMES.first, 1)), nick = math.floor(num(m[4], 1, #NAMES.nick, 1)), look = num(m[5], 1, 9999, 1),
						xp = num(m[6], 0, 1e6, 0), rank = math.floor(num(m[7], 1, #F.ranks, 1)), state = STATES[m[8]] and m[8] or "free" }
					if v.id == 0 then v.id = w:id() end
					w.next_id = math.max(w.next_id, v.id + 1)
					if v.state == "guard" then v.biz = math.floor(num(m[9], 1, #city.biz, 1)) end
					if v.state == "hospital" or v.state == "jail" then v.back = w.t + num(m[10], 0, 600, 10) end
					if v.state == "squad" and id ~= "player" then v.state = "free" end
					g.members[#g.members + 1] = v
				end
			end
			w.gangs[id] = g
		end
	end
	for i, lot in ipairs(city.biz) do
		local b = type(s.biz[i]) == "table" and s.biz[i] or {}
		local same = b[1] == lot.kind
		w.biz[i] = { owner = same and w.gangs[b[2] or ""] and b[2] or nil, level = same and math.floor(num(b[3], 1, R.MAX_LEVEL, 1)) or 1, loyalty = num(b[4], 0, 100, 50) }
		local v, safe, cut = w.biz[i], num(b[5], 0, 1e6, 0), num(b[6], -1, 1, 0)
		if v.owner and safe >= w.day then v.safe = safe end
		v.broken = v.owner and b[8] == 1 or nil
		if v.owner and cut ~= 0 then v.cut = { cut, num(b[7], 0, 1e6, 0) } end
	end
	for id, g in pairs(w.gangs) do for _, m in ipairs(g.members) do if m.biz and w.biz[m.biz].owner ~= id then m.state, m.biz = "free", nil end end end
	day.read(w, s, num)
	local x, z = city.collide(num(s.x, -city.LIMIT_X, city.LIMIT_X, 0), num(s.z, -city.LIMIT_Z, city.LIMIT_Z, 0), 0.6)
	if city.solid(x, z) or not s.x then x, z = nil, nil end
	w:enter_city(x, z)
	brain.unpack(w, s.night)
	for id, g in pairs(w.gangs) do g.income, g.wages = eco.budget(w, id) end -- окно газеты открывается раньше первого шага мира
	return w
end

return W
