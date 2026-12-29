-- Решения на рассвете: одна карточка в газете. Что обещано на кнопке, то и делается: и текст, и действие берутся из fx.
-- Вариант: cost — доля вчерашнего прихода, fx — последствия, free = true — запасной, он всегда доступен.
--   heat — внимание полиции, loyal — верность одного хозяина, all — всех, area — всех в районе, cut = { доля дохода, суток },
--   lose — заведение станет ничьим, man — новый человек, cool — во сколько раз быстрее стихает шум, truce — семья не нападёт этой ночью
local R = require("src.data.rules")
local city = require("src.core.city")
local eco = require("src.core.economy")
local G = require("src.data.gangs_db")
local floor, max, min = math.floor, math.max, math.min
local M = { MIN_DAY = 500 } -- при меньшем вчерашнем приходе цены считаются от этой суммы

local function mine(W, test)
	local out = {}
	for i, b in ipairs(W.biz) do if b.owner == "player" and i ~= W.home and (not test or test(b, i)) then out[#out + 1] = i end end
	return #out > 0 and W.rng:pick(out) or nil
end

M.order = { "chief", "leaver", "gift", "mayor", "cousin", "feast", "tax", "roof", "photo" }
-- when — что подставить в карточку, nil — карточка сейчас не к месту. every — не чаще раза в столько суток
M.cards = {
	chief = { every = 2, first = true, when = function(W) return W.gangs.player.heat >= 15 and {} or nil end, options = {
		{ id = "big", cost = 0.12, fx = { cool = 2.5 } }, { id = "small", cost = 0.05, fx = { cool = 1.5 } }, { id = "no", free = true, fx = {} } } },
	leaver = { every = 3, first = true, when = function(W) local i = mine(W, function(b) return b.loyalty < 35 end) return i and { biz = i } end, options = {
		{ id = "soft", fx = { loyal = 30, cut = { -0.2, 3 } } }, { id = "hard", fx = { loyal = 20, heat = 10 } }, { id = "go", free = true, fx = { lose = true } } } },
	gift = { every = 4, when = function(W)
		local list = {}
		for _, id in ipairs(G.order) do if id ~= "player" and W.gangs[id] then list[#list + 1] = id end end
		return W.day > 2 and eco.count(W, "player") > 2 and { gang = W.eye and W.eye.gang or W.rng:pick(list) } or nil
	end, options = { { id = "take", cost = 0.1, fx = { truce = true } }, { id = "no", free = true, fx = {} } } },
	mayor = { every = 5, when = function(W) return W.gangs.player.heat >= 8 and {} or nil end, options = {
		{ id = "pay", cost = 0.1, fx = { heat = -15 } }, { id = "no", free = true, fx = {} } } },
	cousin = { every = 4, when = function(W) return #W.gangs.player.members < eco.crew_cap(W, "player") and {} or nil end, options = {
		{ id = "yes", fx = { man = "gunman" } }, { id = "no", free = true, fx = {} } } },
	feast = { every = 5, when = function(W) local i = mine(W) return i and { district = city.biz[i].district } end, options = {
		{ id = "pay", cost = 0.08, fx = { area = 12 } }, { id = "no", free = true, fx = {} } } },
	tax = { every = 6, when = function(W) return eco.count(W, "player") >= 3 and {} or nil end, options = {
		{ id = "pay", cost = 0.08, fx = {} }, { id = "argue", free = true, fx = { heat = 12 } } } },
	roof = { every = 4, when = function(W) local i = mine(W) return i and { biz = i } end, options = {
		{ id = "fix", cost = 0.06, fx = { loyal = 10 } }, { id = "no", free = true, fx = { cut = { -0.2, 2 } } } } },
	photo = { every = 6, when = function(W) return W.gangs.player.stage > 1 and {} or nil end, options = {
		{ id = "pose", fx = { all = 5, heat = 8 } }, { id = "no", free = true, fx = {} } } },
}

--- Карточка на сегодня: сначала срочные, потом любая, которой давно не было.
function M.deal(W)
	W.dealt = W.dealt or {}
	local fit, urgent = {}, {}
	for _, id in ipairs(M.order) do
		local c = M.cards[id]
		if W.day - (W.dealt[id] or -99) >= c.every then
			local ctx = c.when(W)
			if ctx then ctx.id = id local list = c.first and urgent or fit list[#list + 1] = ctx end
		end
	end
	local list = #urgent > 0 and urgent or fit
	if #list == 0 then return nil end
	local card = W.rng:pick(list)
	W.dealt[card.id] = W.day
	return card
end

function M.price(W, o) return o.cost and floor(max(M.MIN_DAY, W.last or 0) * o.cost / 5 + 0.5) * 5 or 0 end
--- Кнопки карточки: { id, price, ok, fx, free }.
function M.options(W, card)
	local out = {}
	for i, o in ipairs(M.cards[card.id].options) do
		local p = M.price(W, o)
		out[i] = { id = o.id, price = p, ok = W.gangs.player.money >= p, fx = o.fx, free = o.free }
	end
	return out
end

local function nudge(b, v) b.loyalty = max(0, min(100, b.loyalty + v)) end
local apply = {
	heat = function(W, _, v) local g = W.gangs.player g.heat = max(0, min(100, g.heat + v)) end,
	loyal = function(W, c, v) nudge(W.biz[c.biz], v) end,
	all = function(W, _, v) for _, b in ipairs(W.biz) do if b.owner == "player" then nudge(b, v) end end end,
	area = function(W, c, v) for i, b in ipairs(W.biz) do if b.owner == "player" and city.biz[i].district == c.district then nudge(b, v) end end end,
	cut = function(W, c, v) W.biz[c.biz].cut = { v[1], W.day + v[2] - 1 } end,
	lose = function(W, c) W:let_go(c.biz) end,
	man = function(W, _, role) W:new_member("player", role) end,
	cool = function(W, _, v) W.gangs.player.cool = v end,
	truce = function(W, c) W.truce = c.gang end,
}
--- Выбор игрока. Без ответа карточка просто устаревает: запасной вариант применяется, только если его нажали.
function M.choose(W, k)
	local card = W.paper and W.paper.card
	if not card or card.done then return false end
	local o = M.cards[card.id].options[k]
	if not o then return false end
	if card.biz and W.biz[card.biz].owner ~= "player" then card.done = k return true end
	local p = M.price(W, o)
	if p > 0 and not eco.spend(W.gangs.player, p, "deal") then return false, "money" end
	for key, v in pairs(o.fx) do apply[key](W, card, v) end
	card.done, W.dirty = k, true
	W:emit("decision", { card = card.id, option = o.id })
	return true
end
M.R = R
return M
