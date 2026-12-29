-- Прогноз боя без боя: сила сторон и шанс. Им же подписан план на ночь.
-- Перевес решает почти всё, поэтому степень большая: подобрана по настоящим боям, tools/odds.lua.
local F = require("src.data.fighters_db")
local HQ = require("src.data.hq_db")
local M = { GOOD = 0.65, BAD = 0.4, POW = 6 }

--- Сила людей. home — охрана у своих дверей: ей помогает штаб. Раненые слабее.
function M.power(W, list, home)
	local s = 0
	for _, m in ipairs(list) do
		local k = F.ranks[m.rank].k
		if home then k = k * (1 + HQ[W.gangs[m.gang].hq].guard) end
		if m.unit then k = k * (0.4 + 0.6 * m.unit.hp / m.unit.max) end
		s = s + F[m.role].power * k
	end
	return s
end

--- Шанс стороны с силой a против b, от 0.1 до 0.9.
function M.chance(a, b)
	if b <= 0 then return 0.9 end
	local x, y = a ^ M.POW, b ^ M.POW
	return math.max(0.1, math.min(0.9, x / (x + y)))
end
--- "good", "even" или "bad": в игре видно слова, а не проценты.
function M.word(p) return p >= M.GOOD and "good" or p >= M.BAD and "even" or "bad" end

--- Сила босса с отрядом.
function M.mine(W) return M.power(W, W:members("player", "squad")) + F.boss.power * (W.boss.hp / W.boss.max) end
--- Устоит ли охрана заведения i против людей men. ride — босс с отрядом тоже там.
function M.hold(W, i, men, ride) return M.chance(M.power(W, W:guards(i), true) + (ride and M.mine(W) or 0), M.power(W, men)) end
--- Возьмёт ли заведение i босс с отрядом.
function M.take(W, i) return M.chance(M.mine(W), M.power(W, W:guards(i), true)) end
return M
