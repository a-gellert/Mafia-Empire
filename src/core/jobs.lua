-- Поручения местных: забрать посылку у одного хозяина и довезти другому. Деньги для начала и добрая слава.
local R = require("src.data.rules")
local city = require("src.core.city")
local eco = require("src.core.economy")
local floor, sqrt = math.floor, math.sqrt
local M = { OFFERS = 3 }

local function open(W, i) local o = W.biz[i].owner return (not o or o == "player") and not W.biz[i].cap end

function M.second(W)
	W.offers = W.offers or {}
	if W.phase ~= "day" then W.offers = {} return end -- ночью жители спят, взятую посылку довезти можно
	if W.t < (W.next_job or 0) or #W.offers >= M.OFFERS then return end
	W.next_job = W.t + (W.t < 20 and 3 or R.JOB_EVERY)
	-- предлагают неподалёку от босса, чтобы не бегать через весь город
	local list = {}
	for i, lot in ipairs(city.biz) do
		if open(W, i) and not (W.job and (W.job.from == i or W.job.to == i)) then
			local busy = false
			for _, o in ipairs(W.offers) do if o == i then busy = true end end
			if not busy then list[#list + 1] = { i, (lot.door_x - W.boss.x) ^ 2 + (lot.door_z - W.boss.z) ^ 2 } end
		end
	end
	table.sort(list, function(a, b) return a[2] < b[2] end)
	if #list > 0 then W.offers[#W.offers + 1] = list[W.rng:int(1, math.min(5, #list))][1] end
end

function M.offered(W, i)
	for k, o in ipairs(W.offers or {}) do if o == i then return k end end
end

function M.reward(W, a, b)
	local p, q = city.biz[a], city.biz[b]
	local d = sqrt((p.door_x - q.door_x) ^ 2 + (p.door_z - q.door_z) ^ 2)
	local stage = W.gangs.player.stage
	return floor((R.JOB_BASE + d * 0.35 * R.JOB_K) * (1 + R.JOB_STAGE * (stage - 1)) / 5 + 0.5) * 5, d
end

function M.take(W, i)
	local k = M.offered(W, i)
	if not k or W.job then return false end
	table.remove(W.offers, k)
	local list = {}
	for j in ipairs(city.biz) do
		if j ~= i and open(W, j) then
			local _, d = M.reward(W, i, j)
			if d > 60 and d < 190 then list[#list + 1] = j end
		end
	end
	if #list == 0 then for j in ipairs(city.biz) do if j ~= i then list[#list + 1] = j end end end
	local to = W.rng:pick(list)
	local money, d = M.reward(W, i, to)
	W.job = { from = i, to = to, reward = money, till = W.t + 22 + d / 4 }
	W:emit("job", { from = i, to = to })
	return true
end

function M.update(W)
	local j = W.job
	if not j then return end
	local lot, b = city.biz[j.to], W.boss
	if (b.x - lot.door_x) ^ 2 + (b.z - lot.door_z) ^ 2 < (b.car and 49 or 25) and b.hp > 0 then
		W.job = nil
		eco.earn(W.gangs.player, j.reward, "jobs")
		local s = W.biz[j.from]
		s.loyalty = math.min(100, s.loyalty + R.JOB_LOYAL)
		W.stat.jobs = (W.stat.jobs or 0) + 1
		W:emit("job_done", { reward = j.reward, biz = j.to })
	elseif W.t > j.till then
		W.job = nil
		W:emit("job_late")
	end
end

--- Хозяин сменился: поручения больше нет.
function M.forget(W, i)
	local k = M.offered(W, i)
	if k and W.biz[i].owner ~= "player" then table.remove(W.offers, k) end
end

return M
