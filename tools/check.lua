-- Быстрая проверка без движка: синтаксис всех скриптов, одинаковые ключи языков, тексты для всех id из таблиц.
--   ../_tools/luajit/luajit-64.exe tools/check.lua
package.path = "./?.lua;" .. package.path
local bad = 0
local function fail(s) bad = bad + 1 print("  " .. s) end
local p = io.popen('dir /s /b src\\*.lua app\\*.script app\\*.gui_script app\\*.render_script tools\\*.lua 2>nul')
local n = 0
for f in p:lines() do n = n + 1 local ok, err = loadfile(f) if not ok then fail(err) end end
p:close()
-- модули по кругу Bob не собирает
local state = {}
local function visit(m, path)
	if state[m] == 2 then return end
	if state[m] == 1 then fail("круг: " .. path .. " -> " .. m) return end
	state[m] = 1
	local h = io.open((m:gsub("%.", "/")) .. ".lua", "rb")
	if h then
		local s = h:read("*a")
		h:close()
		for x in s:gmatch('require%("(src%.[%w_.]+)"%)') do visit(x, path .. " -> " .. m) end
	end
	state[m] = 2
end
for _, m in ipairs({ "src.game.game", "src.game.test_commands", "src.ui.screens", "src.core.world" }) do visit(m, "") end
local ru, en = require("src.data.lang.ru"), require("src.data.lang.en")
for k, v in pairs(ru) do
	if not en[k] then fail("нет в en: " .. k)
	else
		local a, b = {}, {}
		for x in v:gmatch("%%[ds]") do a[#a + 1] = x end
		for x in en[k]:gmatch("%%[ds]") do b[#b + 1] = x end
		if table.concat(a) ~= table.concat(b) then fail("разные подстановки: " .. k) end
	end
end
for k in pairs(en) do if not ru[k] then fail("нет в ru: " .. k) end end
local function need(k) if not ru[k] then fail("нет текста " .. k) end end
for id in pairs(require("src.data.business_db")) do if id ~= "order" then need("b_" .. id) end end
local G, F, C, S, D = require("src.data.gangs_db"), require("src.data.fighters_db"), require("src.data.cars_db"), require("src.data.stages_db"), require("src.data.city_db")
for _, id in ipairs(G.order) do need("g_" .. id) end
for _, id in ipairs(F.order) do need("r_" .. id) need("pr_" .. id) end
for _, r in ipairs(F.ranks) do need("k_" .. r.id) end
for _, id in ipairs(C.order) do need("c_" .. id) end
for _, s in ipairs(S) do need("s_" .. s.id) end
for _, id in ipairs(D.order) do need("d_" .. id) end
for _, k in ipairs(require("src.core.paper").keys()) do need(k) end
for _, k in ipairs({ "income", "jobs", "wages", "costs", "deal", "spent", "left" }) do need("l_" .. k) end
for _, c in pairs(require("src.core.events").cards) do for _, o in ipairs(c.options) do for k in pairs(o.fx) do need("fx_" .. k) end end end
for _, k in ipairs({ "money", "crew", "stage", "broken", "mile", "nobody", "full", "districts", "garage", "fast", "squad", "busy", "own" }) do need("w_" .. k) end
print(("файлов %d, ключей %d, ошибок %d"):format(n, (function() local c = 0 for _ in pairs(ru) do c = c + 1 end return c end)(), bad))
os.exit(bad == 0 and 0 or 1)
