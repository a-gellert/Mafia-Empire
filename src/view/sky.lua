-- Время суток: раз в четверть секунды отдаёт рендеру свет, смешанный из двух соседних видов.
local db = require("src.data.sky_db")
local M = { night = 0, wait = 0 }
local v4 = vmath.vector4

local function mix(a, b, k)
	if type(a) == "number" then return a + (b - a) * k end
	return v4(a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, 1)
end

--- t — секунды мира; force — вид для снимков ("day", "dusk", "night").
function M.update(t, dt, force)
	M.wait = M.wait - dt
	if M.wait > 0 and M.forced == force then return end
	M.wait, M.forced = 0.25, force
	local p = (t / db.LENGTH) % 1
	local a, b, k = db.day, db.day, 0
	if force then a, b = db[force], db[force]
	else
		for i = 1, #db.keys - 1 do
			local q, r = db.keys[i], db.keys[i + 1]
			if p >= q[1] and p < r[1] then a, b, k = db[q[2]], db[r[2]], (p - q[1]) / (r[1] - q[1]) end
		end
	end
	k = k * k * (3 - 2 * k)
	M.night = mix(a.night, b.night, k)
	local d = vmath.normalize(vmath.vector3(db.sun[1], db.sun[2], db.sun[3]))
	msg.post("@render:", "sky", {
		sun_dir = v4(d.x, d.y, d.z, 0), sun_color = mix(a.sun_color, b.sun_color, k), amb_sky = mix(a.amb_sky, b.amb_sky, k), amb_ground = mix(a.amb_ground, b.amb_ground, k),
		fog_color = mix(a.fog_color, b.fog_color, k), night = v4(M.night, 0, 0, 0), shade_color = v4(0.14, 0.09, 0.24, mix(a.shade, b.shade, k)), water_deep = mix(a.deep, b.deep, k), water_light = mix(a.light, b.light, k),
	})
end
return M
