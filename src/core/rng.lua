-- Свой генератор случайных чисел: одинаков в LuaJIT и в браузере, состояние сохраняется.
local M = {}
M.__index = M
function M.new(seed) return setmetatable({ s = math.floor(seed or 1) % 2147483646 + 1 }, M) end
function M:next() self.s = self.s * 48271 % 2147483647 return (self.s - 1) / 2147483646 end
function M:int(a, b) return a + math.floor(self:next() * (b - a + 1) * 0.9999999) end
function M:range(a, b) return a + (b - a) * self:next() end
function M:chance(p) return self:next() < p end
function M:pick(t) return t[self:int(1, #t)] end
return M
