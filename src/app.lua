-- Общее для main.script и интерфейса: какой экран открыт и что попросил игрок (очередь команд).
local M = { screen = "boot", popup = nil, input = { x = 0, z = 0 }, queue = {}, notes = {}, floats = {}, rev = 0 }
function M.send(name, arg) M.queue[#M.queue + 1] = { name, arg } end
function M.take() local q = M.queue M.queue = {} return q end
function M.redraw() M.rev = M.rev + 1 end
--- Строка вверху экрана. kind: good, bad, info.
function M.note(text, icon, kind) M.notes[#M.notes + 1] = { text = text, icon = icon, kind = kind or "info" } end
return M
