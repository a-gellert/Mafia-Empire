-- Два окна суток: план на ночь в сумерках и газета на рассвете. Мир под ними стоит.
local K = require("src.ui.kit")
local V = require("src.ui.view")
local app = require("src.app")
local hud = require("src.ui.hud")
local i18n = require("src.platform.i18n")
local city = require("src.core.city")
local brain = require("src.core.brain")
local events = require("src.core.events")
local odds = require("src.core.odds")
local NAMES = require("src.data.names_db")
local STAGES = require("src.data.stages_db")
local t, C, hex, money = i18n.t, K.C, K.hex, hud.money
local M = {}
local floor, min, max, abs = math.floor, math.min, math.max, math.abs

-- ================================================================ ПЛАН НА НОЧЬ
local WORD = { good = C.green, even = C.gold, bad = C.red }

-- строка плана: заведение, пояснение, прогноз словом и до двух кнопок
local function row(W, x, y, w, h, i, line, word, text, buttons)
	local lot = city.biz[i]
	K.box(x, y, w, h, W.goal == i and "card_on" or "card")
	local L, Rr = x - w / 2, x + w / 2
	local ty = V.tall and y + h / 2 - 56 or y
	K.box(L + 62, ty, 86, 86, "pin", hud.GANG[W.biz[i].owner or "neutral"])
	K.icon(L + 62, ty, 52, "i_" .. lot.kind)
	local bw = V.tall and (w - 40 - 12 * (#buttons - 1)) / #buttons or 200
	local free = V.tall and w - 130 or w - 130 - #buttons * (bw + 10) - 16
	K.text(L + 118, ty + 20, t("b_" .. lot.kind) .. ", " .. t("d_" .. lot.district), 31, C.text, { pivot = "w", w = free })
	local wt = K.text_w(text, 27)
	K.text(L + 118, ty - 22, text, 27, WORD[word], { pivot = "w" })
	K.text(L + 118 + wt + 18, ty - 22, line, 25, C.dim, { pivot = "w", w = free - wt - 18 })
	for k, b in ipairs(buttons) do
		local bx = V.tall and L + 20 + bw / 2 + (k - 1) * (bw + 12) or Rr - 14 - bw / 2 - (#buttons - k) * (bw + 10)
		K.button({ id = b.id, x = bx, y = V.tall and y - h / 2 + 52 or y, w = bw, h = 80, kind = b.kind, off = b.off, icon = b.icon, isize = 36, text = b.text, size = 26, on = b.on })
	end
end

function M.plan(window)
	local W = app.W
	local raids = {}
	for _, n in ipairs(W.night or {}) do if W.biz[n.biz].owner == "player" then raids[#raids + 1] = n end end
	local tips = brain.tips(W, #raids > 1 and 2 or 3)
	local rh = V.tall and 196 or 108
	local need = 146 + 56 + #raids * (rh + 12) + 54 + max(1, #tips) * (rh + 12) + 118
	local x, top, w, h = window(t("plan"), "i_moon", V.tall and 1000 or 1280, need)
	local y = top - 22
	K.text(x, y, t(#raids > 0 and "plan_wait" or "plan_quiet"), 32, #raids > 0 and C.red or C.green, { w = w - 20 })
	y = y - 34
	local spare = #W:members("player", "free") + #W:members("player", "squad") > 0
	for k, n in ipairs(raids) do
		local i = n.biz
		local word = odds.word(odds.hold(W, i, n.men, W.goal == i))
		local here = #W:guards(i)
		row(W, x, y - rh / 2, w, rh, i, t("g_" .. n.gang) .. ", " .. t("people", #n.men) .. ".  " .. t("guards") .. ": " .. here, word, t("o_" .. word), {
			{ id = "plan_post" .. k, icon = "i_plus", kind = "dark", text = t("plan_post"), off = not spare or here >= W:guard_cap(i), on = function() app.send("post", i) end },
			{ id = "plan_ride" .. k, icon = W.goal == i and "i_check" or "i_fist", kind = W.goal == i and "green" or "main", text = t(W.goal == i and "plan_set" or "plan_ride"), on = function() app.send("goal", i) end },
		})
		y = y - rh - 12
	end
	K.text(x - w / 2 + 4, y - 26, t("plan_tips"), 30, C.gold, { pivot = "w", w = w })
	y = y - 54
	if #tips == 0 then K.text(x, y - 40, t("plan_none"), 28, C.dim, { w = w - 20 }) end
	for k, q in ipairs(tips) do
		local i = q.biz
		local word, owner = odds.word(q.chance), W.biz[i].owner
		row(W, x, y - rh / 2, w, rh, i, t("g_" .. (owner or "neutral")) .. ".  " .. t("guards") .. ": " .. (owner and #W:guards(i) or 0), word, t("o_" .. word .. "_take"), {
			{ id = "plan_aim" .. k, icon = W.goal == i and "i_check" or "i_flag", kind = W.goal == i and "green" or "dark", text = t(W.goal == i and "plan_set" or "plan_aim"), on = function() app.send("goal", i) end },
		})
		y = y - rh - 12
	end
	K.button({ id = "plan_go", x = x, y = top - h + 46, w = 360, h = 92, kind = "main", text = t("plan_go"), size = 38, on = function() app.send("popup") end })
end

-- ===================================================================== ГАЗЕТА
local INK, BROWN, PLUS, MINUS = hex("2c1a26"), hex("7a5636"), hex("44701f"), hex("a3291d")

local show = {
	biz = function(v) return t("b_" .. city.biz[v].kind) end, gang = function(v) return t("g_" .. v) end, stage = function(v) return t("s_" .. STAGES[v].id) end,
	district = function(v) return t("d_" .. v) end, num = tostring,
	man = function(v, n) local k = i18n.lang == "ru" and 2 or 1 return NAMES.first[v][k] .. " " .. NAMES.nick[n][k] end,
}
--- Заметка словами: ключ и подстановки из src/core/paper.lua.
local function say(line)
	local a = {}
	for i = 2, #line do a[#a + 1] = show[line[i][1]](line[i][2], line[i][3]) end
	return t(line[1], unpack(a))
end

local FX = { "loyal", "all", "area", "man", "truce", "cool", "cut", "lose", "heat" }
local function signed(v, tail) return (v > 0 and "+" or "-") .. abs(v) .. (tail or "") end
--- Последствия решения словами: то, что записано в events.cards, и ничего больше.
local function effects(o)
	local out = { o.price > 0 and money(o.price) or nil }
	for _, id in ipairs(FX) do
		local v = o.fx[id]
		if v then
			if id == "cut" then out[#out + 1] = t("fx_cut", signed(floor(v[1] * 100 + 0.5), "%"), v[2])
			elseif id == "cool" then out[#out + 1] = t("fx_cool", (tostring(v):gsub("%.", i18n.lang == "ru" and "," or ".")))
			elseif type(v) == "number" then out[#out + 1] = t("fx_" .. id, signed(v))
			else out[#out + 1] = t("fx_" .. id) end
		end
	end
	if next(o.fx) == nil and o.price == 0 then out[1] = t("fx_none") end
	return table.concat(out, ", ")
end

-- абзац: возвращает, сколько занял по высоте
local function para(x, y, s, size, color, w, h)
	local _, k = K.text(x, y, s, size, color, { pivot = "nw", flat = true, wrap = true, w = w, h = h })
	return K.text_h(s, k * 48, w)
end
local function rule(x, y, w, h) K.box(x, y, w, h or 3, "white", BROWN) end

-- снимок к главной новости: заведение, о котором она, или знак по её виду
local PHOTO = { stage = "i_star", boss = "i_heart", unpaid = "i_money", hq = "i_home", jail = "i_badge", jobs = "i_letter" }
local function photo(W, head, x, y)
	local img, id = PHOTO[head[1]:match("^p_(%a+)_")] or "i_news", nil
	for i = 2, #head do if head[i][1] == "biz" then img, id = "i_" .. city.biz[head[i][2]].kind, W.biz[head[i][2]].owner or "neutral" end end
	local c = id and hud.GANG[id] or BROWN
	K.box(x, y, 172, 148, "soft", INK)
	K.box(x, y, 160, 136, "white", vmath.vector4(c.x * 0.55 + 0.3, c.y * 0.55 + 0.24, c.z * 0.55 + 0.18, 1))
	K.icon(x, y, 100, img, C.text)
end

local function news(W, p, L, y, w)
	photo(W, p.head, L + w - 86, y - 78)
	y = y - max(156, para(L, y, say(p.head), V.tall and 44 or 46, INK, w - 200, 220)) - 22
	rule(L + w / 2, y, w, 2)
	y = y - 18
	for _, n in ipairs(p.notes) do y = y - para(L, y, say(n), 31, INK, w, 120) - 20 end
	rule(L + w / 2, y, w, 2)
	y = y - 16
	K.text(L, y - 16, t("paper_rumor"), 27, MINUS, { pivot = "w", flat = true })
	y = y - 40
	return y - para(L, y, say(p.rumor), 31, INK, w, 120) - 20
end

local function ledger(W, p, L, y, w)
	K.text(L, y - 16, t("paper_book"), 27, MINUS, { pivot = "w", flat = true })
	y = y - 56
	local function line(name, v, color)
		K.text(L, y, name, 28, INK, { pivot = "w", flat = true, w = w * 0.62 })
		K.text(L + w, y, (v < 0 and "-" or "") .. money(abs(v)), 28, color, { pivot = "e", flat = true, w = w * 0.36 })
		y = y - 38
	end
	for _, r in ipairs(p.book) do if i18n.has("l_" .. r[1]) then line(t("l_" .. r[1]), r[2], r[2] < 0 and MINUS or PLUS) end end
	rule(L + w / 2, y + 16, w, 2)
	y = y - 6
	line(t("l_left"), floor(W.gangs.player.money), INK)
	return y
end

local function card(W, p, x, y, w)
	local c = p.card
	if not c or c.done then return end
	local s = t("e_" .. c.id, c.biz and show.biz(c.biz) or c.gang and show.gang(c.gang) or c.district and show.district(c.district) or nil)
	local list = events.options(W, c)
	local bh = 88
	local th = min(120, K.text_h(s, max(30, K.min_text), w - 56))
	local h = 62 + th + 22 + #list * (bh + 8) + 14
	K.box(x, y - h / 2, w, h, "card")
	K.text(x - w / 2 + 28, y - 34, t("paper_card"), 27, C.gold, { pivot = "w" })
	K.text(x - w / 2 + 28, y - 58, s, 30, C.text, { pivot = "nw", wrap = true, w = w - 56, h = 120 })
	y = y - 62 - th - 22
	for k, o in ipairs(list) do
		K.button({ id = "decide" .. k, x = x, y = y - bh / 2, w = w - 36, h = bh, kind = o.free and "dark" or "main", text = t("e_" .. c.id .. "_" .. o.id), size = 31, left = true, sub = effects(o), quiet = true,
			tcolor = not o.ok and hex("c8bcc4") or nil, subcolor = not o.ok and C.red or nil, on = function() if o.ok then app.send("decide", k) else app.send("why", { "money" }) end end })
		y = y - bh - 8
	end
	return y - 6
end

-- рисует лист высотой h и возвращает, сколько места заняло содержимое
local function sheet(W, p, h)
	K.open("popup").modal = true
	K.box(V.w / 2, V.h / 2, V.w + 40, V.h + 40, "white", C.shade)
	local w = min(V.tall and 1010 or 1420, V.w - 40)
	local x, y = V.w / 2, V.h / 2
	K.box(x, y, w, h, "paper")
	local top = y + h / 2
	K.text(x, top - 66, t("paper"), 78, INK, { flat = true, w = w - 280 })
	rule(x, top - 116, w - 90, 5)
	K.text(x, top - 138, t("paper_sub", p.day), 25, BROWN, { flat = true, w = w - 120 })
	rule(x, top - 160, w - 90)
	K.button({ id = "close", x = x + w / 2 - 68, y = top - 62, w = 84, h = 78, icon = "i_close", kind = "dark", isize = 44, on = function() app.send("popup") end })
	local L, y0 = x - w / 2 + 48, top - 186
	local open, low
	if V.tall then
		local y1 = news(W, p, L, y0, w - 96)
		rule(x, y1, w - 96, 2)
		local y2 = ledger(W, p, L, y1 - 14, w - 96)
		open = card(W, p, x, y2, w - 72)
		low = open or y2
	else
		local lw = (w - 150) * 0.5
		local y1 = news(W, p, L, y0, lw)
		K.box(L + lw + 27, y0 - (h - 236) / 2, 2, h - 236, "white", BROWN)
		local rx = L + lw + 54
		local y2 = ledger(W, p, rx, y0, lw)
		open = card(W, p, rx + lw / 2, y2 + 6, lw + 16)
		low = min(y1, open or y2)
	end
	if not open then K.button({ id = "paper_go", x = V.tall and x or L + (w - 150) * 0.75 + 54, y = top - h + 84, w = 360, h = 96, kind = "main", text = t("next_day"), size = 38, on = function() app.send("popup") end }) end
	return top - low + (open and 34 or V.tall and 150 or 40)
end

function M.paper()
	local W = app.W
	if not W.paper then K.open("popup") return end
	local most = min(V.tall and 1640 or 1010, V.h - 40)
	local need = sheet(W, W.paper, most)
	if need < most - 10 then sheet(W, W.paper, max(need, V.tall and 900 or 700)) end
end
return M
