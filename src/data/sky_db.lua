-- Свет города по времени суток. Смена идёт сама, src/view/sky.lua. sun_dir совпадает с тенями домов (tools/blender/houses.py, SUN).
local M = { LENGTH = 480 } -- секунд в сутках
M.sun = { -0.62, 0.66, 0.42 }
M.keys = { -- { доля суток, вид }
	{ 0.00, "day" }, { 0.46, "day" }, { 0.56, "dusk" }, { 0.64, "night" }, { 0.90, "night" }, { 0.96, "dawn" }, { 1.00, "day" },
}
M.day = { sun_color = { 1.0, 0.90, 0.70 }, amb_sky = { 0.68, 0.72, 0.84 }, amb_ground = { 0.60, 0.50, 0.42 }, fog_color = { 0.88, 0.80, 0.70 }, night = 0, shade = 0.40, deep = { 0.17, 0.40, 0.46 }, light = { 0.46, 0.70, 0.70 } }
M.dusk = { sun_color = { 1.0, 0.64, 0.42 }, amb_sky = { 0.60, 0.54, 0.72 }, amb_ground = { 0.54, 0.42, 0.44 }, fog_color = { 0.86, 0.54, 0.44 }, night = 0.55, shade = 0.34, deep = { 0.26, 0.24, 0.40 }, light = { 0.86, 0.54, 0.46 } }
M.night = { sun_color = { 0.34, 0.42, 0.66 }, amb_sky = { 0.32, 0.36, 0.60 }, amb_ground = { 0.26, 0.24, 0.38 }, fog_color = { 0.13, 0.14, 0.27 }, night = 1, shade = 0.26, deep = { 0.06, 0.10, 0.22 }, light = { 0.26, 0.36, 0.56 } }
M.dawn = { sun_color = { 1.0, 0.74, 0.54 }, amb_sky = { 0.60, 0.60, 0.78 }, amb_ground = { 0.50, 0.42, 0.42 }, fog_color = { 0.86, 0.68, 0.64 }, night = 0.25, shade = 0.32, deep = { 0.20, 0.30, 0.42 }, light = { 0.78, 0.66, 0.62 } }
return M
