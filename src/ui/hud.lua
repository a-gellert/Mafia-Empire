-- Экран игры: деньги и звание, район, отряд, что можно сделать у двери, значки заведений над домами, джойстик.
local K = require("src.ui.kit")
local V = require("src.ui.view")
local app = require("src.app")
local i18n = require("src.platform.i18n")
local bridge = require("src.platform.test_bridge")
local eco = require("src.core.economy")
local city = require("src.core.city")
local actions = require("src.core.actions")
local police = require("src.core.police")
local cars = require("src.core.cars")
local units = require("src.core.units")
local day = require("src.core.day")
local cam = require("src.view.camera")
local G = require("src.data.gangs_db")
local B = require("src.data.business_db")
local STAGES = require("src.data.stages_db")
local R = require("src.data.rules")
local cdb = require("src.data.city_db")
local t, num, C, hex = i18n.t, i18n.num, K.C, K.hex
local v3 = vmath.vector3
local M = { sticks = {} }
local floor, min, max, abs = math.floor, math.min, math.max, math.abs

local function money(v) return "$" .. num(v) end
M.money = money
local GANG = setmetatable({}, { __index = function(q, id) local c = hex(G[id or "neutral"].color) rawset(q, id, c) return c end })
M.GANG = GANG
--- Цвет банды для букв: тёмный фон требует светлее.
function M.gang_text(id) local c = GANG[id or "neutral"] return vmath.vector4(c.x * 0.6 + 0.4, c.y * 0.6 + 0.4, c.z * 0.6 + 0.4, 1) end

M.ACTION = {
	buy = { "i_money", "main" }, press = { "i_hand", "dark" }, attack = { "i_fist", "red" }, upgrade = { "i_up", "main" }, post = { "i_shield", "dark" }, unpost = { "i_minus", "dark" }, job = { "i_letter", "green" },
	fix = { "i_garage", "main" }, hq = { "i_home", "main" }, crew = { "i_crew", "green" }, enter = { "i_enter", "dark" }, exit = { "i_exit", "dark" },
}

--- Ключ подсказки о пользе заведения: порт до «Дона» работает как склад.
function M.perk(W, kind) return "pb_" .. kind .. (kind == "port" and W.gangs.player.stage < R.PORT_STAGE and "_early" or "") end

-- ================================================================== ПОСТОЯННОЕ
local ui = {}
function M.build()
	ui = { t = 0, slow = 0 }
	K.close("hint")
	local W = app.W
	local p = W.gangs.player
	K.open("hud")
	local top = V.h - 26
	-- деньги и звание
	K.box(26, top, 372, 160, "plate", nil, { pivot = "nw" })
	K.icon(72, top - 45, 58, "i_money", C.gold)
	ui.money = K.text(112, top - 44, money(p.money), 50, C.gold, { pivot = "w", w = 270 })
	ui.income = K.text(50, top - 96, "", 28, C.green, { pivot = "w", w = 330 })
	ui.bill = K.text(50, top - 130, "", 24, C.dim, { pivot = "w", w = 330 })
	top = top - 28
	K.box(26, top - 142, 372, 88, "plate", nil, { pivot = "nw" })
	K.icon(64, top - 170, 38, "i_star", C.gold)
	K.text(92, top - 169, t("s_" .. STAGES[p.stage].id), 30, C.text, { pivot = "w", w = 290 })
	ui.goal = K.text(50, top - 206, "", 24, C.dim, { pivot = "w", w = 330 })
	top = top + 28
	-- часы и район
	local cx = V.tall and V.w / 2 or V.w / 2
	local dy = V.tall and top - 298 or top
	ui.dx, ui.dy = cx, dy
	K.box(cx, dy, 430, 126, "plate", nil, { pivot = "n" })
	ui.sun, ui.moon = K.icon(cx - 172, dy - 28, 40, "i_sun", C.gold), K.icon(cx - 172, dy - 28, 38, "i_moon", C.blue)
	ui.day = K.text(cx - 144, dy - 28, "", 27, C.text, { pivot = "w", w = 150 })
	ui.left = K.text(cx + 192, dy - 28, "", 25, C.dim, { pivot = "e", w = 180 })
	dy = dy - 38
	ui.by = dy - 62
	ui.district = K.text(cx, dy - 30, "", 30, C.text, { w = 390 })
	ui.shares = {}
	K.box(cx, dy - 62, 386, 20, "bar_bg")
	for i, id in ipairs(G.order) do if W.gangs[id] then ui.shares[#ui.shares + 1] = { id = id, n = K.box(cx - 188, dy - 62, 1, 12, "white", GANG[id], { pivot = "w" }) } end end
	ui.need = K.box(cx - 188 + 376 * R.CONTROL, dy - 62, 3, 24, "white", C.text)
	-- кнопки окон
	local tops = { { "map", "i_map", "M" }, { "crew", "i_crew", "C" }, { "cars", "i_car", "G" }, { "settings", "i_gear", "Esc" } }
	for i, b in ipairs(tops) do
		local x = V.w - 26 - 47 - (4 - i) * 104
		K.button({ id = b[1], x = x, y = top - 45, w = 94, h = 92, icon = b[2], kind = "dark", isize = 56, on = function() app.send("popup", b[1]) end })
		if not app.touch then K.text(x, top - 104, b[3], 22, C.dim) end
	end
	ui.stars = {}
	for i = 1, 3 do ui.stars[i] = K.icon(V.w - 26 - 34 - (3 - i) * 62, top - (app.touch and 128 or 152), 58, "i_badge", C.gold) gui.set_enabled(ui.stars[i], false) end
	-- отряд
	ui.squad = nil
	-- правая нижняя: залп и машина
	local r = app.touch and 1 or 0.72
	local bx, by = V.w - 40 - 104 * r, 40 + 104 * r
	ui.vx, ui.vy = bx, by
	K.button({ id = "volley", x = bx, y = by, w = 208 * r, h = 208 * r, img = "pad_red", icon = "i_volley", isize = 104 * r, quiet = true, on = function() app.send("volley") end })
	ui.wait = K.text(bx, by, "", 60 * r, C.gold)
	ui.dim = K.box(bx, by, 190 * r, 190 * r, "round", hex("17111c", 0.55))
	local kx, ky = bx - 196 * r, by - 24 * r
	ui.car = K.button({ id = "car", x = kx, y = ky, w = 160 * r, h = 160 * r, img = "pad_dark", icon = "i_car", isize = 88 * r, on = function() app.send("car") end })
	if not app.touch then
		K.text(bx, by - 104 * r + 6, V.tall and "Space" or "Space", 22, C.text)
		K.text(kx, ky - 80 * r + 4, "F", 22, C.text)
	end
	if app.touch then
		ui.ring = K.box(190, 210, 250, 250, "pad_ring", nil, { a = 0.6 })
		ui.cap = K.box(190, 210, 110, 110, "pad_cap", nil, { a = 0.75 })
	end
	-- здоровье босса
	ui.hx = V.tall and V.w / 2 - 200 or V.w / 2 - 200
	ui.hy = 34
	ui.hpicon = K.icon(ui.hx - 6, ui.hy, 46, "i_heart", C.red, { top = true })
	ui.hp = K.bar(ui.hx + 20, ui.hy, 380, 20, hex("e2604a"), { late = true })
	-- указатель цели за краем
	ui.point = K.box(0, 0, 58, 66, "pointer", C.gold)
	gui.set_enabled(ui.point, false)
	M.world()
	M.notes()
	ui.sig, ui.sq = nil, nil
	M.tick(0)
end

-- ============================================================ ЗНАЧКИ НАД ДОМАМИ
local pins, floats = {}, {}
function M.world()
	local g = K.open("world")
	g.passive = true
	gui.move_below(g.node, K.groups.hud.node)
	pins, floats = {}, {}
	for i, lot in ipairs(city.biz) do
		local n = K.box(0, 0, 66, 66, "pin")
		local ic = K.box(0, 0, 40, 40, "i_" .. lot.kind, C.text)
		gui.set_parent(ic, n, false)
		pins[i] = { n = n, ic = ic, x = lot.x, z = lot.z + lot.d / 2, h = 5.4 }
		gui.set_enabled(n, false)
	end
	for id, g2 in pairs(app.W.gangs) do
		local h = city.hq[G[id].home]
		local n = K.box(0, 0, 78, 78, "pin", GANG[id])
		gui.set_parent(K.box(0, 0, 48, 48, "i_home", C.text), n, false)
		pins["hq_" .. id] = { n = n, x = h.x, z = h.z + 5, h = 6.5, hq = true }
	end
	for i = 1, 8 do local n = K.text(0, 0, "", 40, C.gold) floats[i] = { n = n } gui.set_enabled(n, false) end
	-- доля захвата крупно, рядом с кругом
	ui.cap_n = K.text(0, 0, "", 52, C.text)
	gui.set_enabled(ui.cap_n, false)
end

local function screen(x, y, z)
	local sx, sy, d = cam.project(x, y, z)
	return (sx * 0.5 + 0.5) * V.w, (sy * 0.5 + 0.5) * V.h, d
end

local function world(W)
	for i, p in pairs(pins) do
		local x, y, d = screen(p.x, p.h, p.z)
		local on = d > 0 and x > -40 and x < V.w + 40 and y > -40 and y < V.h + 40 and d < 70
		if on ~= p.on then p.on = on gui.set_enabled(p.n, on) end
		if on then
			gui.set_position(p.n, v3(x, y, 0))
			local s = p.hq or W.biz[i]
			if not p.hq then
				local key = (s.owner or "-") .. (s.closed and "x" or "")
				if key ~= p.key then
					p.key = key
					gui.set_color(p.n, GANG[s.owner or "neutral"])
					gui.set_color(p.ic, s.closed and C.red or s.owner and C.text or C.dim)
				end
			end
		end
	end
	for i, f in ipairs(floats) do
		local q = app.floats[i]
		if q then
			if f.q ~= q then f.q = q gui.set_text(f.n, q.text) gui.set_color(f.n, q.kind == "bad" and C.red or C.gold) end
			local x, y = screen(q.x, 2.5 + q.t * 2, q.z)
			gui.set_position(f.n, v3(x, y, 0))
			gui.set_alpha(f.n, min(1, (1.6 - q.t) * 2))
		end
		if (q ~= nil) ~= (f.on or false) then f.on = q ~= nil gui.set_enabled(f.n, f.on) end
	end
	-- захват рядом
	local shown
	for i, s in ipairs(W.biz) do
		if s.cap then
			local lot = city.biz[i]
			local x, y, d = screen(lot.door_x, 0.5, lot.door_z + 2)
			if d > 0 and x > 0 and x < V.w and y > 0 and y < V.h then
				shown = true
				gui.set_text(ui.cap_n, floor(s.cap.p * 100) .. "%")
				gui.set_color(ui.cap_n, s.cap.stop and C.red or M.gang_text(s.cap.gang))
				gui.set_position(ui.cap_n, v3(x, y, 0))
			end
		end
	end
	gui.set_enabled(ui.cap_n, shown or false)
	-- цель за краем экрана: выбранная в плане на ночь или поручение
	local aim = W.goal or W.job and W.job.to
	local on = false
	if aim then
		local lot = city.biz[aim]
		local x, y, d = screen(lot.door_x, 1, lot.door_z)
		if d < 0 or x < 60 or x > V.w - 60 or y < 60 or y > V.h - 60 then
			on = true
			local dx, dy = lot.door_x - W.boss.x, -(lot.door_z - W.boss.z)
			local l = math.sqrt(dx * dx + dy * dy)
			dx, dy = dx / l, dy / l
			local k = min((V.w / 2 - 110) / max(0.01, abs(dx)), (V.h / 2 - 190) / max(0.01, abs(dy)))
			gui.set_position(ui.point, v3(V.w / 2 + dx * k, V.h / 2 + dy * k, 0))
			gui.set_euler(ui.point, v3(0, 0, math.deg(math.atan2(-dx, dy))))
		end
	end
	gui.set_enabled(ui.point, on)
end

-- ================================================================ ДЕЙСТВИЯ РЯДОМ
local function place_card(W, list)
	K.close("place")
	if #list == 0 then return end
	K.open("place")
	local i = actions.place(W)
	local hq = not i and actions.at_hq(W)
	local w = V.tall and V.w - 60 or min(860, V.w - (app.touch and 900 or 760))
	local x, y0 = V.w / 2, V.tall and (app.touch and 480 or 300) or 76
	if not V.tall and app.touch then x = V.w / 2 - 20 end
	local bh, card = 104, (i or hq) and 128 or 0
	if not (i or hq) then w = 300 end
	local nodes = {}
	if i or hq then
		K.box(x, y0 + bh + 8 + card / 2, w, card, "plate")
		local lx, ty = x - w / 2 + 26, y0 + bh + 8 + card - 36
		if i then
			local s, lot = W.biz[i], city.biz[i]
			K.box(lx + 44, ty - 28, 92, 92, "pin", GANG[s.owner or "neutral"])
			K.icon(lx + 44, ty - 28, 56, "i_" .. lot.kind, C.text, { top = false })
			local tx = lx + 108
			local _, k = K.text(tx, ty, t("b_" .. lot.kind), 36, C.text, { pivot = "w", w = w * 0.42 })
			for q = 1, R.MAX_LEVEL do K.box(tx + 10 + (q - 1) * 26, ty - 38, 24, 24, "pip", q <= s.level and C.gold or hex("5c4a58")) end
			K.text(tx + 16 + R.MAX_LEVEL * 26, ty - 38, t("g_" .. (s.owner or "neutral")), 26, M.gang_text(s.owner), { pivot = "w", w = w * 0.3 })
			local inc = eco.biz_income(W, i)
			K.text(x + w / 2 - 26, ty, "+" .. t("per_min", money(inc)), 36, (s.closed or s.broken) and C.red or C.green, { pivot = "e", w = w * 0.34 })
			local n = s.owner and #W:guards(i) or 0
			K.text(x + w / 2 - 26, ty - 38, s.closed and t("i_closed") or s.broken and t("i_broken") or t("guards") .. ": " .. n, 26, n > 0 and s.owner ~= "player" and C.red or C.dim, { pivot = "e", w = w * 0.3 })
			local d = B[lot.kind]
			if i18n.has("pb_" .. lot.kind) and d.perk then K.text(tx, ty - 72, t(M.perk(W, lot.kind)), 23, C.dim, { pivot = "w", w = w - 150 }) end
		else
			local g = W.gangs.player
			K.box(lx + 44, ty - 28, 92, 92, "pin", GANG.player)
			K.icon(lx + 44, ty - 28, 56, "i_home", C.text)
			K.text(lx + 108, ty, t("b_hq"), 36, C.text, { pivot = "w", w = w * 0.5 })
			K.text(lx + 108, ty - 44, t("level", g.hq) .. "   " .. t("men", #g.members, eco.crew_cap(W, "player")), 27, C.dim, { pivot = "w", w = w - 150 })
		end
	end
	local n = #list
	local bw = min(300, (w - (n - 1) * 10) / n)
	for k, a in ipairs(list) do
		local d = M.ACTION[a.id]
		local sub = a.price and a.price > 0 and money(a.price) or a.id == "post" and a.extra or a.id == "unpost" and a.extra or nil
		K.button({ id = "act_" .. a.id, x = x - (n * bw + (n - 1) * 10) / 2 + bw / 2 + (k - 1) * (bw + 10), y = y0 + bh / 2, w = bw, h = bh, icon = d[1], kind = d[2], text = t("a_" .. a.id), size = 32, sub = sub, isize = 52, quiet = true,
			tcolor = not a.ok and hex("c8bcc4") or nil, subcolor = not a.ok and C.red or nil,
			on = function()
				if a.id == "crew" then app.send("popup", "crew") return end
				if not a.ok then app.send("why", { a.why, a.extra }) return end
				app.send("act", { a.id, a.arg })
			end })
		if not app.touch and k <= 3 then K.text(x - (n * bw + (n - 1) * 10) / 2 + 18 + (k - 1) * (bw + 10), y0 + bh - 14, k == 1 and "E" or tostring(k), 20, C.gold) end
	end
	M.list = list
end

local function place(W)
	local list = app.popup and {} or actions.list(W)
	-- на касании сесть и выйти можно круглой кнопкой, вторая не нужна
	for k = #list, 1, -1 do if list[k].id == "enter" or list[k].id == "exit" then table.remove(list, k) end end
	local s = { tostring(actions.place(W) or "-"), tostring(W.gangs.player.hq) }
	for _, a in ipairs(list) do s[#s + 1] = a.id .. tostring(a.ok) .. tostring(a.price) .. tostring(a.extra) end
	local i = actions.place(W)
	if i then local b = W.biz[i] s[#s + 1] = tostring(b.owner) .. b.level .. floor(b.income or 0) .. tostring(b.closed) .. tostring(b.broken) .. #W:guards(i) end
	s = table.concat(s, "|")
	if s ~= ui.sig then
		local fresh = ui.sig ~= nil and M.list ~= nil and #M.list == 0
		ui.sig, M.list = s, list
		place_card(W, list)
		if fresh and K.groups.place then K.slide(K.groups.place.node, 0, -60, 0.18) end
		K.report()
	end
end

--- Кнопка действия с клавиатуры: n-я по счёту.
function M.act(n)
	local g = K.groups.place
	local b = g and g.buttons[n]
	if b then b.fn() return true end
end

-- ======================================================================= ОТРЯД
local function squad(W)
	local list = W:members("player", "squad")
	local s = {}
	for _, m in ipairs(list) do s[#s + 1] = m.id .. m.role .. m.rank end
	s = table.concat(s, ",") .. eco.squad_cap(W)
	if s ~= ui.sq then
		ui.sq = s
		K.open("squad").passive = true
		ui.men = {}
		local y0 = V.h - 26 - 28 - 142 - 88 - 44
		for i, m in ipairs(list) do
			local y = y0 - (i - 1) * 62
			K.box(56, y, 58, 58, "pin", GANG.player)
			K.icon(56, y, 38, "i_" .. require("src.data.fighters_db")[m.role].weapon, C.text)
			for q = 2, m.rank do K.box(90 + (q - 2) * 18, y + 18, 18, 18, "pip", C.gold) end
			ui.men[i] = { m = m, b = K.bar(84, y - 6, 110, 12, C.green) }
		end
		K.report()
	end
	for _, q in ipairs(ui.men or {}) do local u = q.m.unit q.b.set(u and u.hp / u.max or 0) end
end

-- =================================================================== ПОДСКАЗКА
-- Первые минуты: одна строка о том, что делать сейчас. Дальше молчит.
local function hint(W)
	local p, s = W.gangs.player, W.stat
	local i = actions.place(W)
	if i and W.biz[i].cap and W.biz[i].cap.gang == "player" then return t(W.biz[i].cap.stop and "t_guards" or "t_seize") end
	if W.job then return (s.jobs or 0) < 2 and t("t_deliver") or nil end
	if W.goal then return t("t_goal", t("b_" .. city.biz[W.goal].kind)) end
	if i and W.biz[i].broken and W.biz[i].owner == "player" then return t("t_fix") end
	if p.stage > 1 then return nil end
	if W.phase == "night" then return t("t_night") end
	if W.t < 14 and not s.jobs then return t(app.touch and "t_move_touch" or "t_move_key") end
	if (s.jobs or 0) < 1 then return t("t_job") end
	if eco.count(W, "player") < 3 then return t("t_buy") end
end

-- ==================================================================== СООБЩЕНИЯ
local notes = {}
function M.notes()
	notes = {}
	K.open("notes").passive = true
end
local KIND = { good = "ffe08a", bad = "ff9a80", info = "f6e9cc" }
local function push(dt)
	local g = K.groups.notes
	if not g then return end
	for i = #notes, 1, -1 do
		local q = notes[i]
		q.t = q.t - dt
		if q.t <= 0 then gui.delete_node(q.root) table.remove(notes, i) ui.moved = true end
	end
	if #app.notes > 0 and #notes < 4 then
		local o = table.remove(app.notes, 1)
		K.use("notes")
		local w = min(V.w - 60, 760)
		local tw = min(w - 110, K.text_w(o.text, 32))
		local bg = K.box(0, 0, tw + 104, 58, "plate")
		local ic = K.icon(-tw / 2 - 16, 0, 40, o.icon or "i_star", hex(KIND[o.kind]))
		local tx = K.text(-tw / 2 + 14, 1, o.text, 32, hex(KIND[o.kind]), { pivot = "w", w = w - 110 })
		gui.set_parent(ic, bg, false)
		gui.set_parent(tx, bg, false)
		table.insert(notes, { root = bg, t = o.kind == "bad" and 4.5 or 3.4, fresh = true })
		ui.moved = true
	end
	if ui.moved then
		ui.moved = nil
		for i, q in ipairs(notes) do
			local p = v3(ui.dx, ui.dy - 166 - (i - 1 + (ui.h and 1.15 or 0)) * 64, 0)
			if q.fresh then q.fresh = nil gui.set_position(q.root, p) K.pop(q.root, 0.7, 0.22) else gui.animate(q.root, "position", p, gui.EASING_OUTQUAD, 0.18) end
		end
	end
end

-- ======================================================================== КАДР
function M.tick(dt)
	local W = app.W
	if not W or not ui.money or not K.groups.hud then return end
	local p, b = W.gangs.player, W.boss
	local m = floor(p.money)
	if m ~= ui.m then
		if ui.m and m > ui.m + 15 then K.pop(ui.money, 1.15, 0.2) end
		ui.m = m
		K.retext(ui.money, money(m), 50, 270)
	end
	world(W)
	push(dt)
	ui.hp.set(b.hp / b.max, dt)
	local w = max(0, W.volley_wait or 0)
	local s = w > 0 and tostring(math.ceil(w)) or ""
	if s ~= ui.ws then ui.ws = s gui.set_text(ui.wait, s) gui.set_enabled(ui.dim, w > 0) end
	ui.slow = ui.slow - dt
	if ui.slow > 0 then return end
	ui.slow = 0.12
	place(W)
	squad(W)
	local inc = "+" .. t("per_min", money(p.income or 0))
	if inc ~= ui.inc then ui.inc = inc K.retext(ui.income, inc, 28, 330) end
	local owe = day.bill(W)
	if owe ~= ui.owe then ui.owe = owe K.retext(ui.bill, owe > 0 and t("at_dawn") .. " -" .. money(owe) or "", 24, 330) end
	local short = owe > p.money
	if short ~= ui.short then ui.short = short gui.set_color(ui.bill, short and C.red or C.dim) end
	local dark = W.clock >= R.DUSK
	local left = max(0, math.ceil(day.left(W)))
	local clock = t(dark and "to_paper" or "to_night", ("%d:%02d"):format(floor(left / 60), left % 60))
	if clock ~= ui.clock then ui.clock = clock K.retext(ui.left, clock, 25, 180) end
	if W.day ~= ui.dn or dark ~= ui.dark then
		ui.dn, ui.dark = W.day, dark
		K.retext(ui.day, t("day_n", W.day), 27, 150)
		gui.set_enabled(ui.sun, not dark) gui.set_enabled(ui.moon, dark)
	end
	local need = eco.next_stage(W)
	local g = t("top")
	if need then
		g = ""
		for _, n in ipairs(need) do if n[2] < n[3] and g == "" then g = t("q_" .. n[1], n[2], n[3]) end end
	end
	if g ~= ui.g then ui.g = g K.retext(ui.goal, g, 24, 330) end
	local d = city.district_at(b.x, b.z)
	if d then
		local key = d
		local x = ui.dx - 188
		for _, q in ipairs(ui.shares) do
			q.k = eco.share(W, q.id, d)
			key = key .. floor(q.k * 100) .. ","
		end
		if key ~= ui.dk then
			ui.dk = key
			K.retext(ui.district, t("d_" .. d), 30, 390)
			for _, q in ipairs(ui.shares) do
				local ww = 376 * q.k
				gui.set_enabled(q.n, ww > 1)
				gui.set_size(q.n, v3(max(1, ww), 12, 0))
				gui.set_position(q.n, v3(x, ui.by, 0))
				x = x + ww
			end
		end
	end
	local st = police.stars(W)
	if st ~= ui.st then ui.st = st for i = 1, 3 do gui.set_enabled(ui.stars[i], i <= st) end end
	local h
	if not app.popup then h = hint(W) end
	if h ~= ui.h then
		ui.h = h
		K.close("hint")
		if h then
			K.open("hint").passive = true
			local tw = min(V.w - 160, K.text_w(h, 32))
			local y = ui.dy - 164
			K.box(V.w / 2, y, tw + 64, 62, "paper")
			K.text(V.w / 2, y + 1, h, 32, hex("3a2430"), { w = V.w - 180, flat = true })
			K.slide(K.groups.hint.node, 0, 30, 0.2)
		end
		ui.moved = true
	end
end

-- ==================================================================== ДЖОЙСТИК
function M.stick(phase, key, x, y)
	if phase == "down" then
		if M.finger or x > V.w * 0.55 then return end
		M.finger, M.sx, M.sy = key, x, y
	elseif key ~= M.finger then return end
	if phase == "up" then
		M.finger = nil
		app.input.x, app.input.z = 0, 0
		if ui.ring then gui.set_position(ui.ring, v3(190, 210, 0)) gui.set_position(ui.cap, v3(190, 210, 0)) end
		return
	end
	local dx, dy = x - M.sx, y - M.sy
	local l = math.sqrt(dx * dx + dy * dy)
	local r = 105
	if l > r then M.sx, M.sy = x - dx / l * r, y - dy / l * r dx, dy = dx / l * r, dy / l * r l = r end
	local k = l < 14 and 0 or 1 / r
	app.input.x, app.input.z = dx * k, -dy * k
	if ui.ring then gui.set_position(ui.ring, v3(M.sx, M.sy, 0)) gui.set_position(ui.cap, v3(M.sx + dx, M.sy + dy, 0)) end
end
function M.release() M.finger = nil app.input.x, app.input.z = 0, 0 end
function M.close() for _, n in ipairs({ "hud", "world", "place", "squad", "notes", "hint" }) do K.close(n) end ui = {} end
M.near, M.units, M.bridge, M.cdb = cars.near, units, bridge, cdb
return M
