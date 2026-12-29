-- Что босс может сделать прямо здесь: список кнопок с ценой и причиной отказа. Интерфейс только рисует его.
local R = require("src.data.rules")
local city = require("src.core.city")
local eco = require("src.core.economy")
local cars = require("src.core.cars")
local jobs = require("src.core.jobs")
local G = require("src.data.gangs_db")
local M = {}

--- Заведение, у двери которого стоит босс.
function M.place(W)
	local b = W.boss
	if b.car or b.hp <= 0 then return end
	for i, lot in ipairs(city.biz) do
		if (b.x - lot.door_x) ^ 2 + (b.z - lot.door_z) ^ 2 < R.ZONE * R.ZONE then return i end
	end
end
function M.at_hq(W)
	local h, b = city.hq[G.player.home], W.boss
	return not b.car and b.hp > 0 and (b.x - h.door_x) ^ 2 + (b.z - h.door_z) ^ 2 < 49
end

function M.list(W)
	local out = {}
	local function add(id, ok, why, price, arg, extra) out[#out + 1] = { id = id, ok = ok, why = why, price = price, arg = arg, extra = extra } end
	local b = W.boss
	if b.hp <= 0 then return out end
	if b.car then add("exit", math.abs(b.car.v) <= 7, "fast") return out end
	local i = M.place(W)
	if i then
		local s = W.biz[i]
		if jobs.offered(W, i) and not W.job then add("job", true, nil, nil, i) end
		if s.owner == "player" then
			if s.broken then local ok, why, price = eco.can_fix(W, "player", i) add("fix", ok, why, price, i) end
			local ok, why, price, need = eco.can_upgrade(W, "player", i)
			if why ~= "max" and why ~= "broken" then add("upgrade", ok, why, price, i, need) end
			local n, cap = #W:guards(i), W:guard_cap(i)
			if n < cap then add("post", #W:members("player", "squad") + #W:members("player", "free") > 0, "nobody", nil, i, n .. "/" .. cap) end
			if n > 0 then add("unpost", true, nil, nil, i, n .. "/" .. cap) end
		else
			if not s.owner then local ok, why, price, need = eco.can_buy(W, "player", i) add("buy", ok, why, price, i, need) end
			if not s.cap then local ok, why, need = W:can_seize("player", i) add(s.owner and "attack" or "press", ok, why, nil, i, need) end
		end
	elseif M.at_hq(W) then
		local ok, why, price, need = eco.can_hq(W, "player")
		if why ~= "max" then add("hq", ok, why, price, need) end
		add("crew", true)
	end
	if cars.near(W) then add("enter", true) end
	return out
end

function M.run(W, id, arg)
	if id == "enter" then return W:enter_car()
	elseif id == "exit" then return W:out_of_car()
	elseif id == "job" then return jobs.take(W, arg)
	elseif id == "buy" then return eco.buy(W, "player", arg)
	elseif id == "press" or id == "attack" then return W:seize("player", arg)
	elseif id == "fix" then return eco.fix(W, "player", arg)
	elseif id == "upgrade" then return eco.upgrade(W, "player", arg)
	elseif id == "post" then return W:post(arg)
	elseif id == "unpost" then return W:unpost(arg)
	elseif id == "hq" then return eco.upgrade_hq(W, "player") end
	return false
end

return M
