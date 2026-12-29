-- Окна поверх игры: карта влияния, банда, гараж, настройки. План на ночь и газета — src/ui/daily.lua. Мир под ними стоит.
local K = require("src.ui.kit")
local V = require("src.ui.view")
local app = require("src.app")
local hud = require("src.ui.hud")
local i18n = require("src.platform.i18n")
local save = require("src.platform.save")
local game = require("src.game.game")
local eco = require("src.core.economy")
local city = require("src.core.city")
local G = require("src.data.gangs_db")
local B = require("src.data.business_db")
local F = require("src.data.fighters_db")
local CARS = require("src.data.cars_db")
local STAGES = require("src.data.stages_db")
local R = require("src.data.rules")
local cdb = require("src.data.city_db")
local daily = require("src.ui.daily")
local t, C, hex, money = i18n.t, K.C, K.hex, hud.money
local M = {}
local floor, min, max = math.floor, math.min, math.max

--- Окно с заголовком. Возвращает середину, верх содержимого, ширину и высоту.
local function window(title, icon, w, h)
	local g = K.open("popup")
	g.modal = true
	K.box(V.w / 2, V.h / 2, V.w + 40, V.h + 40, "white", C.shade)
	w, h = min(w, V.w - 40), min(h, V.h - 40)
	local x, y = V.w / 2, V.h / 2
	K.box(x, y, w, h, "panel")
	K.box(x, y + h / 2 - 8, 230, 100, "fan", hex("f0b83a", 0.16), { pivot = "n", rot = 0 })
	K.icon(x - w / 2 + 74, y + h / 2 - 62, 60, icon, C.gold)
	K.text(x - w / 2 + 116, y + h / 2 - 61, title, 50, C.gold, { pivot = "w", w = w - 280 })
	K.button({ id = "close", x = x + w / 2 - 66, y = y + h / 2 - 62, w = 84, h = 80, icon = "i_close", kind = "red", isize = 48, on = function() app.send("popup") end })
	return x, y + h / 2 - 116, w - 56, h - 146
end

function M.plan() daily.plan(window) end
M.paper = daily.paper

-- ======================================================================== КАРТА
local function blend(a, b, k) return vmath.vector4(a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k, a.z + (b.z - a.z) * k, 1) end

local function city_plan(W, x, y, w, h, pick)
	local ww, wh = city.LIMIT_X * 2 + 14, city.LIMIT_Z * 2 + 14
	local s = min(w / ww, h / wh)
	local function P(px, pz) return x + px * s, y - pz * s end
	K.box(x, y, ww * s + 10, wh * s + 10, "soft", C.ink)
	K.box(x, y, ww * s, wh * s, "white", hex("8f7f74"))
	local paper = hex("d9c7a2")
	for c = 1, city.COLS do
		for r = 1, city.ROWS do
			local bx, bz = city.block_center(c, r)
			local d = city.district_at(bx, bz)
			local best, share = nil, 0
			for id in pairs(W.gangs) do local k = eco.share(W, id, d) if k > share then best, share = id, k end end
			local px, py = P(bx, bz)
			K.box(px, py, city.BW * s, city.BD * s, "white", best and blend(paper, hud.GANG[best], 0.18 + 0.62 * share) or paper)
		end
	end
	for _, d in ipairs(cdb.order) do
		local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
		for c = 1, city.COLS do for r = 1, city.ROWS do local bx, bz = city.block_center(c, r) if city.district_at(bx, bz) == d then x0, x1, z0, z1 = min(x0, bx), max(x1, bx), min(z0, bz), max(z1, bz) end end end
		local px, py = P((x0 + x1) / 2, z0 - city.BD / 2 - 5)
		K.text(px, py, t("d_" .. d), 28, C.text, { w = 330 })
	end
	local size = max(48, min(66, 12.5 * s))
	for id in pairs(W.gangs) do
		local q = city.hq[G[id].home]
		local px, py = P(q.x, q.z)
		K.box(px, py, size * 1.1, size * 1.1, "soft", hud.GANG[id])
		K.icon(px, py, size * 0.86, "i_home", C.text)
	end
	for i, lot in ipairs(city.biz) do
		local b = W.biz[i]
		local px, py = P(lot.x, lot.z)
		if i == pick then K.box(px, py, size * 1.5, size * 1.5, "round", C.gold) end
		K.box(px, py, size, size, "pin", hud.GANG[b.owner or "neutral"])
		K.icon(px, py, size * 0.62, "i_" .. lot.kind, b.closed and C.red or b.owner and C.text or C.dim)
		K.button({ id = "biz" .. i, x = px, y = py, w = size, h = size, kind = "none", on = function() app.send("pick", i) end })
		if b.owner == "player" then local n = #W:guards(i) if n > 0 then K.text(px + size * 0.42, py - size * 0.36, n, 24, C.gold) end end
	end
	for _, q in ipairs(W.night or {}) do if W.biz[q.biz].owner == "player" then local px, py = P(city.biz[q.biz].x, city.biz[q.biz].z) K.icon(px + size * 0.45, py + size * 0.4, 42, "i_alert", C.gold) end end
	for _, q in ipairs(W.raids) do if q.biz and W.biz[q.biz].owner == "player" then local px, py = P(city.biz[q.biz].x, city.biz[q.biz].z) K.icon(px + size * 0.45, py + size * 0.4, 42, "i_alert", C.red) end end
	if W.goal then local l = city.biz[W.goal] local px, py = P(l.x, l.z) K.icon(px, py + size * 0.75, 48, "i_flag", C.gold) end
	if W.job then local l = city.biz[W.job.to] local px, py = P(l.x, l.z) K.icon(px, py + size * 0.75, 48, "i_letter", C.gold) end
	local px, py = P(W.boss.x, W.boss.z)
	local n = K.box(px, py, 44, 50, "pointer", C.white, { top = true, rot = math.deg(W.boss.car and W.boss.car.yaw or W.boss.face) - 180 })
	K.pop(n, 1.8, 0.4)
end

local function biz_card(W, i, x, top, w, h)
	local s, lot = W.biz[i], city.biz[i]
	local L, Rr = x - w / 2, x + w / 2
	local y = top - 40
	K.box(L + 50, y - 6, 96, 96, "pin", hud.GANG[s.owner or "neutral"])
	K.icon(L + 50, y - 6, 60, "i_" .. lot.kind)
	K.text(L + 112, y + 12, t("b_" .. lot.kind), 38, C.text, { pivot = "w", w = w - 120 })
	K.text(L + 112, y - 28, t("d_" .. lot.district), 25, C.dim, { pivot = "w", w = w - 120 })
	y = y - 90
	local function row(a, b, col) K.text(L, y, a, 27, C.dim, { pivot = "w", w = w * 0.6 }) K.text(Rr, y, b, 27, col or C.text, { pivot = "e", w = w * 0.45 }) y = y - 36 end
	row(t("owner"), t("g_" .. (s.owner or "neutral")), hud.gang_text(s.owner))
	row(t("level", s.level), t("guards") .. ": " .. (s.owner and #W:guards(i) or 0) .. (s.owner == "player" and "/" .. W:guard_cap(i) or ""))
	if s.owner then row(t("loyalty"), floor(s.loyalty) .. "%") end
	if s.owner == "player" and W:shielded(i, "irish") then row(t("safe"), i == W.home and "" or t("nights", s.safe - W.day + 1), C.green) end
	y = y - 6
	K.box(x, y + 16, w, 2, "white", hex("f0b83a", 0.4))
	y = y - 8
	local sum, rows = eco.biz_income(W, i)
	for _, q in ipairs(rows) do
		local v = floor(q[2] + 0.5)
		if v ~= 0 then row(t("i_" .. q[1]), (v > 0 and "+" or "-") .. "$" .. math.abs(v), v > 0 and C.green or C.red) end
	end
	row(t("income"), t("per_min", money(sum)), C.gold)
	if B[lot.kind].perk and i18n.has("pb_" .. lot.kind) then K.text(L, y, t(hud.perk(W, lot.kind)), 24, C.dim, { pivot = "w", w = w }) y = y - 40 end
	if s.owner == "player" then
		local bw = (w - 12) / 2
		y = top - h + 50
		local n = #W:guards(i)
		K.button({ id = "m_post", x = L + bw / 2, y = y, w = bw, h = 88, icon = "i_shield", text = t("a_post"), size = 26, isize = 42, off = n >= W:guard_cap(i), on = function() app.send("post", i) end })
		K.button({ id = "m_unpost", x = Rr - bw / 2, y = y, w = bw, h = 88, icon = "i_minus", text = t("a_unpost"), size = 26, isize = 42, off = n == 0, on = function() app.send("unpost", i) end })
		local ok, why, price = eco.can_upgrade(W, "player", i)
		if s.broken then
			local can, _, cost = eco.can_fix(W, "player", i)
			K.button({ id = "m_fix", x = x, y = y + 98, w = w, h = 92, icon = "i_garage", kind = "main", text = t("a_fix"), sub = money(cost), size = 32, tcolor = not can and hex("c8bcc4"), subcolor = not can and C.red or nil, on = function() app.send("fix", i) end })
		elseif why ~= "max" then
			K.button({ id = "m_upgrade", x = x, y = y + 98, w = w, h = 92, icon = "i_up", kind = "main", text = t("a_upgrade"), sub = money(price), size = 32, tcolor = not ok and hex("c8bcc4"), subcolor = not ok and C.red or nil, on = function() app.send("upgrade", i) end })
		end
	end
end

local function overview(W, x, top, w)
	local L, Rr = x - w / 2, x + w / 2
	local y = top - 26
	K.text(L, y, t("control"), 32, C.gold, { pivot = "w" })
	y = y - 48
	for _, d in ipairs(cdb.order) do
		K.text(L, y, t("d_" .. d), 28, C.text, { pivot = "w", w = w * 0.7 })
		local best, share = nil, 0
		for id in pairs(W.gangs) do local k = eco.share(W, id, d) if k > share then best, share = id, k end end
		K.text(Rr, y, best and floor(eco.share(W, "player", d) * 100 + 0.5) .. "%" or "0%", 28, hud.gang_text("player"), { pivot = "e" })
		K.box(x, y - 28, w, 20, "bar_bg")
		local px = L + 5
		for _, id in ipairs(G.order) do if W.gangs[id] then local k = eco.share(W, id, d) * (w - 10) if k > 1 then K.box(px, y - 28, k, 12, "white", hud.GANG[id], { pivot = "w" }) px = px + k end end end
		K.box(L + 5 + (w - 10) * R.CONTROL, y - 28, 3, 26, "white", C.text)
		y = y - 82
	end
	y = y - 4
	for _, id in ipairs(G.order) do
		local g = W.gangs[id]
		if g then
			K.box(L + 14, y, 28, 28, "pip", hud.GANG[id])
			K.text(L + 38, y, t("g_" .. id), 27, hud.gang_text(id), { pivot = "w", w = w * 0.66 })
			K.text(Rr, y, eco.count(W, id), 27, C.text, { pivot = "e" })
			y = y - 38
		end
	end
end

function M.map()
	local W = app.W
	local x, top, w, h = window(t("map"), "i_map", V.tall and 1040 or 1760, V.tall and 1840 or 1040)
	if V.tall then
		local mh = min(h * 0.56, w * 0.9)
		city_plan(W, x, top - mh / 2, w, mh, app.pick)
		if app.pick then biz_card(W, app.pick, x, top - mh - 16, w - 40, h - mh - 24) else overview(W, x, top - mh - 16, w - 40) end
	else
		local side = 430
		city_plan(W, x - side / 2 - 10, top - h / 2, w - side - 30, h, app.pick)
		local cx = x + w / 2 - side / 2
		if app.pick then biz_card(W, app.pick, cx, top, side - 10, h) else overview(W, cx, top, side - 10) end
	end
end

-- ======================================================================== БАНДА
local function hire_cards(W, x, top, w, cols, ch)
	local gap = 14
	local cw = (w - gap * (cols - 1)) / cols
	for k, role in ipairs(F.order) do
		local d = F[role]
		local cx = x - w / 2 + cw / 2 + ((k - 1) % cols) * (cw + gap)
		local cy = top - ch / 2 - floor((k - 1) / cols) * (ch + gap)
		local ok, why, price, need = eco.can_hire(W, "player", role)
		local locked = why == "stage"
		K.box(cx, cy, cw, ch, "card")
		local L = cx - cw / 2 + 20
		K.icon(L + 40, cy + ch / 2 - 50, 74, "i_" .. d.weapon, locked and C.dim or C.gold)
		K.text(L + 92, cy + ch / 2 - 36, t("r_" .. role), 32, C.text, { pivot = "w", w = cw - 126 })
		K.text(L + 92, cy + ch / 2 - 72, t("wages") .. " " .. t("per_day", "$" .. d.wage), 23, C.dim, { pivot = "w", w = cw - 126 })
		K.text(cx, cy + ch / 2 - 106, t("pr_" .. role), 23, C.dim, { w = cw - 36 })
		if ch > 300 then
			local sy = cy + ch / 2 - 150
			for _, q in ipairs({ { "hp", d.hp / 130 }, { "dmg", d.damage / d.rate / 50 }, { "reach", d.range / 14 } }) do
				K.text(L, sy, t(q[1]), 23, C.dim, { pivot = "w", w = 110 })
				K.box(L + 118, sy, cw - 158, 16, "bar_bg", nil, { pivot = "w" })
				K.box(L + 121, sy, (cw - 164) * min(1, q[2]), 10, "white", locked and C.dim or C.gold, { pivot = "w" })
				sy = sy - 34
			end
		end
		K.button({ id = "hire_" .. role, x = cx, y = cy - ch / 2 + 52, w = cw - 30, h = 78, kind = locked and "off" or "green", icon = locked and "i_lock" or "i_plus", isize = 40, size = locked and 26 or 32, quiet = true,
			text = locked and t("w_stage", t("s_" .. STAGES[need].id)) or t("hire") .. "  " .. money(price), tcolor = not ok and not locked and C.red or nil, on = function() app.send("hire", role) end })
	end
end

local ORDER = { squad = 1, free = 2, guard = 3, hospital = 4, jail = 5 }
local function people(W, x, top, w, h)
	local g = W.gangs.player
	local list = {}
	for _, m in ipairs(g.members) do list[#list + 1] = m end
	table.sort(list, function(a, b) local p, q = ORDER[a.state] or 9, ORDER[b.state] or 9 if p ~= q then return p < q end if a.rank ~= b.rank then return a.rank > b.rank end return a.id < b.id end)
	local rh = 84
	K.scroll("crew", x - w / 2, top, w - 22, h, #list * rh, function()
		for i, m in ipairs(list) do
			local y = -(i - 0.5) * rh
			K.box((w - 22) / 2, y, w - 22, rh - 8, m.state == "squad" and "card_on" or "card")
			K.icon(48, y, 54, "i_" .. F[m.role].weapon, m.state == "hospital" and C.red or m.state == "jail" and C.blue or C.text)
			K.text(88, y + 16, game.name(m), 29, C.text, { pivot = "w", w = w - 330 })
			for q = 2, m.rank do K.box(98 + (q - 2) * 20, y - 18, 20, 20, "pip", C.gold) end
			local st = m.state == "guard" and t("st_guard", t("b_" .. city.biz[m.biz].kind)) or m.back and t("st_" .. m.state, max(0, math.ceil(m.back - W.t))) or t("st_" .. m.state)
			K.text(88 + (m.rank > 1 and (m.rank - 1) * 20 + 8 or 0), y - 18, t("k_" .. F.ranks[m.rank].id) .. ", " .. st, 23, C.dim, { pivot = "w", w = w - 350 })
			if m.state ~= "hospital" and m.state ~= "jail" then
				local out = m.state == "squad"
				K.button({ id = "man" .. i, x = w - 22 - 112, y = y, w = 196, h = 64, kind = out and "dark" or "main", size = 26, text = t(out and "to_hq" or "to_squad"), on = function() app.send("man", m) end })
			end
		end
	end)
end

function M.crew()
	local W = app.W
	local g = W.gangs.player
	local x, top, w, h = window(t("crew"), "i_crew", V.tall and 1040 or 1560, V.tall and 1840 or 1000)
	local head = t("men", #g.members, eco.crew_cap(W, "player")) .. "     " .. t("squad", #W:members("player", "squad"), eco.squad_cap(W)) .. "     " .. t("wages") .. ": " .. t("per_day", money(floor(g.wages or 0)))
	K.text(x, top - 18, head, 29, C.text, { w = w - 20 })
	-- звание и что нужно для следующего
	local need, nxt = eco.next_stage(W)
	local line = t("top")
	if need then
		line = t("next", t("s_" .. nxt.id)) .. ":  "
		for i, n in ipairs(need) do line = line .. (i > 1 and ",  " or "") .. t("q_" .. n[1], n[2], n[3]) end
	end
	K.text(x, top - 58, line, 27, C.gold, { w = w - 20 })
	top, h = top - 92, h - 92
	if V.tall then
		hire_cards(W, x, top, w, 2, 220)
		people(W, x, top - 480, w, h - 480)
	else
		hire_cards(W, x - w / 2 + 330, top, 660, 2, (h - 14) / 2)
		people(W, x + 345, top, w - 690, h)
	end
end

-- ======================================================================== ГАРАЖ
function M.cars()
	local W = app.W
	local g = W.gangs.player
	local x, top, w, h = window(t("cars"), "i_car", V.tall and 1040 or 1700, V.tall and 1500 or 700)
	local n = #CARS.order
	local cols = V.tall and 1 or n
	local gap = 14
	local cw = (w - gap * (cols - 1)) / cols
	local ch = V.tall and (h - gap * (n - 1)) / n or h
	for k, kind in ipairs(CARS.order) do
		local d = CARS[kind]
		local ok, why, price = eco.can_car(W, kind)
		local own = g.cars[kind]
		local cx = V.tall and x or x - w / 2 + cw / 2 + (k - 1) * (cw + gap)
		local cy = V.tall and top - ch / 2 - (k - 1) * (ch + gap) or top - ch / 2
		K.box(cx, cy, cw, ch, g.car == kind and "card_on" or "card")
		local col = own and hud.GANG.player or hex("a8948c")
		local ix, iy, tx, ty, tw = cx, cy + ch / 2 - 90, cx - cw / 2 + 28, cy + ch / 2 - 226, cw - 56
		if V.tall then ix, iy, tx, ty, tw = cx - cw / 2 + 160, cy - 14, cx - cw / 2 + 330, cy + ch / 2 - 88, cw - 700 end
		K.icon(ix, iy, V.tall and 130 or 128, "v_" .. kind, vmath.vector4(col.x * 0.7 + 0.3, col.y * 0.7 + 0.3, col.z * 0.7 + 0.3, 1))
		if V.tall then K.text(tx, cy + ch / 2 - 40, t("c_" .. kind), 38, C.text, { pivot = "w", w = tw + 20 }) else K.text(cx, cy + ch / 2 - 182, t("c_" .. kind), 38, C.text, { w = cw - 40 }) end
		local function stat(name, k2)
			K.text(tx, ty, t(name), 23, C.dim, { pivot = "w", w = tw })
			K.box(tx, ty - 24, tw, 16, "bar_bg", nil, { pivot = "w" })
			K.box(tx + 3, ty - 24, (tw - 6) * k2, 10, "white", C.gold, { pivot = "w" })
			ty = ty - (V.tall and 58 or 62)
		end
		stat("speed", d.speed / 24)
		stat("armor", d.hp / 700)
		K.text(tx, ty + 6, t("seats", d.seats), 26, C.text, { pivot = "w", w = tw })
		local bx, by, bw = cx, cy - ch / 2 + 60, cw - 36
		if V.tall then bx, by, bw = cx + cw / 2 - 170, cy, 300 end
		if own then K.button({ id = "car_" .. kind, x = bx, y = by, w = bw, h = 88, kind = "main", text = t("call_car"), size = 30, on = function() app.send("call", kind) end })
		else K.button({ id = "car_" .. kind, x = bx, y = by, w = bw, h = 88, kind = why == "garage" and "off" or "green", icon = why == "garage" and "i_lock" or nil, isize = 36, text = why == "garage" and t("w_garage") or money(price), size = why == "garage" and 24 or 34, tcolor = why == "money" and C.red or nil, quiet = true, on = function() app.send("buy_car", kind) end }) end
	end
end

-- ==================================================================== НАСТРОЙКИ
function M.settings()
	local x, top, w = window(t("settings"), "i_gear", 760, 850)
	local y = top - 54
	for _, q in ipairs({ { "sound", "i_sound" }, { "music", "i_music" }, { "shake", "i_shake" } }) do
		local on = save.settings[q[1]]
		K.icon(x - w / 2 + 50, y, 56, q[2])
		K.text(x - w / 2 + 100, y, t(q[1]), 36, C.text, { pivot = "w", w = w - 330 })
		K.button({ id = "set_" .. q[1], x = x + w / 2 - 110, y = y, w = 190, h = 84, kind = on and "green" or "off", text = t(on and "on" or "off"), size = 32, on = function() app.send("set", { q[1], not on }) end })
		y = y - 104
	end
	K.icon(x - w / 2 + 50, y, 56, "i_lang")
	K.text(x - w / 2 + 100, y, t("language"), 36, C.text, { pivot = "w", w = w - 430 })
	for i, l in ipairs(i18n.LANGS) do
		K.button({ id = "lang_" .. l, x = x + w / 2 - 110 - (#i18n.LANGS - i) * 150, y = y, w = 140, h = 84, kind = i18n.lang == l and "main" or "dark", text = l:upper(), size = 32, on = function() app.send("set", { "lang", l }) end })
	end
	y = y - 124
	if app.sure then K.text(x, y + 62, t("sure"), 28, C.red, { w = w }) end
	K.button({ id = "restart", x = x, y = y, w = w - 60, h = 92, kind = app.sure and "red" or "dark", icon = "i_retry", text = t("new_game"), size = 34, on = function() if app.sure then app.sure = nil app.send("restart") else app.sure = true app.redraw() end end })
	K.box(x, y - 124, 372, 120, "logo")
end
return M
