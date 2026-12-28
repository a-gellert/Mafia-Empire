-- Размер экрана в единицах интерфейса: лёжа высота 1080 и ширина от 1440, стоя ширина 1080 и высота от 1500.
local M = { w = 1920, h = 1080, s = 1, win_w = 0, win_h = 0, tall = false }

function M.fit(win_w, win_h)
	if win_w <= 0 or win_h <= 0 then return 1920, 1080, 1, false end
	local tall = win_h > win_w
	local s = tall and math.min(win_w / 1080, win_h / 1500) or math.min(win_h / 1080, win_w / 1440)
	return win_w / s, win_h / s, s, tall
end
function M.update(win_w, win_h)
	if win_w == M.win_w and win_h == M.win_h then return false end
	M.win_w, M.win_h = win_w, win_h
	M.w, M.h, M.s, M.tall = M.fit(win_w, win_h)
	return true
end
--- Ввод (движок растягивает его до размера из game.project) -> единицы.
function M.point(ax, ay) return ax / 1920 * M.w, ay / 1080 * M.h end
return M
