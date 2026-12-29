-- «Утренний сплетник»: собирает новости суток и складывает из них номер. Тексты — в языках, здесь только ключи и подстановки.
-- Номер: { day, head, notes = { два }, rumor, book = { { строка, деньги } }, card }. Заметка: { ключ, подстановка... },
-- подстановка: { "biz", 3 }, { "gang", "irish" }, { "man", имя, прозвище }, { "stage", 2 }, { "district", "rust" }, { "num", 5 }.
local city = require("src.core.city")
local B = require("src.data.business_db")
local events = require("src.core.events")
local eco = require("src.core.economy")
local floor = math.floor
local M = { FILLERS = 8, VARIANTS = 2 }
-- важность новости: с самой важной начинается номер
M.weight = { stage = 100, lost = 90, seized = 80, repelled = 70, boss = 65, unpaid = 62, closed = 60, hq = 55, pressed = 45, bought = 40, jail = 35, rivals = 30, jobs = 15 }

local function put(W, id, args, value)
	W.news = W.news or {}
	if #W.news < 60 then W.news[#W.news + 1] = { id = id, args = args or {}, value = value or 0 } end
end
local function worth(i) return B[city.biz[i].kind].income / 100 end

local hear = {}
function hear.stage(W, e) put(W, "stage", { { "stage", e.stage } }) end
function hear.owner(W, e)
	local biz, w = { "biz", e.biz }, worth(e.biz)
	if e.gang == "player" then
		if e.how == "buy" then put(W, "bought", { biz }, w)
		elseif e.was then put(W, "seized", { biz, { "gang", e.was } }, w)
		else put(W, "pressed", { biz }, w) end
	elseif e.was == "player" then
		W.lost = (W.lost or 0) + 1
		if e.gang then put(W, "lost", { biz, { "gang", e.gang } }, w) end
	elseif e.was and e.gang then put(W, "rivals", { { "gang", e.gang }, biz, { "gang", e.was } }, w) end
end
function hear.repelled(W, e) put(W, "repelled", { { "biz", e.biz }, { "gang", e.gang } }, worth(e.biz)) end
function hear.boss_down(W) put(W, "boss") end
function hear.unpaid(W) put(W, "unpaid") end
function hear.closed(W, e) put(W, "closed", { { "biz", e.biz } }, worth(e.biz)) end
function hear.hq(W, e) if e.gang == "player" then put(W, "hq") end end
function hear.man_down(W, e) if e.how == "jail" then put(W, "jail", { { "man", e.member.first, e.member.nick } }) end end
--- Мир сообщает обо всём, газета берёт интересное.
function M.hear(W, kind, e) local f = hear[kind] if f then f(W, e) end end

--- Номер за прошедшие сутки. book — касса игрока за эти сутки.
function M.build(W, book)
	local r = W.rng
	local jobs = W.stat.jobs or 0
	if jobs > (W.jobs_seen or 0) then put(W, "jobs", { { "num", jobs - (W.jobs_seen or 0) } }) end
	W.jobs_seen = jobs
	local list = W.news or {}
	for i, n in ipairs(list) do n.order = i end
	table.sort(list, function(a, b)
		local p, q = M.weight[a.id] + math.min(4, a.value), M.weight[b.id] + math.min(4, b.value)
		if p ~= q then return p > q end
		return a.order < b.order
	end)
	local lines, seen = {}, {}
	for _, n in ipairs(list) do
		if #lines < 3 and not seen[n.id] then
			seen[n.id] = true
			local line = { "p_" .. n.id .. "_" .. r:int(1, M.VARIANTS) }
			for _, a in ipairs(n.args) do line[#line + 1] = a end
			lines[#lines + 1] = line
		end
	end
	local first = r:int(1, M.FILLERS)
	while #lines < 3 do lines[#lines + 1] = { "p_filler_" .. first } first = first % M.FILLERS + 1 end
	W.news = {}
	local rows = {}
	local function row(id, v) v = floor(v + 0.5) if v ~= 0 then rows[#rows + 1] = { id, v } end end
	row("income", (book.income or 0) + (book.offline or 0))
	row("jobs", book.jobs or 0)
	row("wages", book.wages or 0)
	row("costs", (book.repair or 0) + (book.doctor or 0))
	row("deal", book.deal or 0)
	row("spent", (book.business or 0) + (book.crew or 0) + (book.hq or 0) + (book.cars or 0))
	return { day = W.day, head = lines[1], notes = { lines[2], lines[3] }, rumor = M.rumor(W), book = rows, card = events.deal(W) }
end

--- Слух всегда правда: либо готовится налёт, либо у соседей плохо с охраной.
-- Заведения не по званию не называет и вчерашнее не повторяет.
function M.rumor(W)
	if W.eye and W.rng:chance(0.6) then return { "p_eye", { "gang", W.eye.gang }, { "district", W.eye.district } } end
	local best, bs = nil, 0
	local old = W.paper and W.paper.rumor[1] == "p_weak" and W.paper.rumor[2][2]
	for i, b in ipairs(W.biz) do
		if b.owner and b.owner ~= "player" and i ~= old and not eco.closed_stage(W, "player", i) then
			local s = worth(i) / (1 + 2 * #W:guards(i)) * W.rng:range(0.7, 1.3)
			if s > bs and #W:guards(i) < 2 then best, bs = i, s end
		end
	end
	if best then return { "p_weak", { "biz", best }, { "district", city.biz[best].district }, { "num", #W:guards(best) } } end
	return { "p_calm" }
end

-- ================================================================== СОХРАНЕНИЕ
local G, STAGES, NAMES, cdb = require("src.data.gangs_db"), require("src.data.stages_db"), require("src.data.names_db"), require("src.data.city_db")
local fits = {
	biz = function(v) return city.biz[v] ~= nil end, gang = function(v) return type(v) == "string" and type(G[v]) == "table" and G[v].color ~= nil end,
	stage = function(v) return STAGES[v] ~= nil end, district = function(v) return type(v) == "string" and cdb.districts[v] ~= nil end,
	num = function(v) return type(v) == "number" end, man = function(v, w) return NAMES.first[v] ~= nil and NAMES.nick[w] ~= nil end,
}
--- Годятся ли подстановки из сохранения.
function M.good(args)
	if type(args) ~= "table" then return false end
	for _, a in ipairs(args) do
		if type(a) ~= "table" or not fits[a[1] or ""] or a[2] == nil or (a[1] == "man" and a[3] == nil) or not fits[a[1]](a[2], a[3]) then return false end
	end
	return true
end
local known
local function line(v)
	if not known then known = {} for _, k in ipairs(M.keys()) do known[k] = true end end
	if type(v) ~= "table" or not known[v[1] or ""] then return nil end
	local rest = {}
	for i = 2, #v do rest[#rest + 1] = v[i] end
	return M.good(rest) and v or nil
end
--- Номер из сохранения или nil.
function M.read(W, p)
	if type(p) ~= "table" or type(p.notes) ~= "table" or type(p.book) ~= "table" then return nil end
	local out = { day = math.floor(tonumber(p.day) or W.day), head = line(p.head), notes = { line(p.notes[1]), line(p.notes[2]) }, rumor = line(p.rumor), book = {}, read = p.read == true }
	if not out.head or not out.rumor or #out.notes < 2 then return nil end
	for i, r in ipairs(p.book) do if type(r) == "table" and type(r[1]) == "string" and tonumber(r[2]) then out.book[#out.book + 1] = { r[1], tonumber(r[2]) } end if i > 8 then break end end
	local c = p.card
	if type(c) == "table" and events.cards[c.id or ""] then
		local ok = (c.biz == nil or city.biz[c.biz]) and (c.gang == nil or (type(c.gang) == "string" and W.gangs[c.gang])) and (c.district == nil or cdb.districts[c.district])
		if ok then out.card = { id = c.id, biz = c.biz, gang = c.gang, district = c.district, done = c.done and tonumber(c.done) or nil } end
	end
	return out
end

--- Все ключи, которые номер может назвать: для tools/check.lua.
function M.keys()
	local out = { "p_eye", "p_weak", "p_calm" }
	for id in pairs(M.weight) do for v = 1, M.VARIANTS do out[#out + 1] = "p_" .. id .. "_" .. v end end
	for v = 1, M.FILLERS do out[#out + 1] = "p_filler_" .. v end
	for id, c in pairs(events.cards) do
		out[#out + 1] = "e_" .. id
		for _, o in ipairs(c.options) do out[#out + 1] = "e_" .. id .. "_" .. o.id end
	end
	return out
end
return M
