-- Камера сверху под углом: держит босса, в машине отъезжает и заглядывает вперёд.
local M = { x = 0, z = 0, dist = 35, want = 35, trauma = 0, pitch = 0.94, yaw = 0, fov = 0.62, zoom = 1, shake_on = true, t = 0 }
local ID = "/camera"
local sin, cos, exp, min, max, abs = math.sin, math.cos, math.exp, math.min, math.max, math.abs
local limit_x, limit_z = 150, 128

function M.shake(v) if M.shake_on then M.trauma = min(1, M.trauma + v) end end
function M.jump(x, z) M.x, M.z = x, z end

function M.update(x, z, vx, vz, driving, dt, aspect)
	M.t = M.t + dt
	local wide = aspect < 1 and 1.5 or 1
	M.want = (driving and 42 or 35) * wide * M.zoom
	M.dist = M.dist + (M.want - M.dist) * (1 - exp(-2.2 * dt))
	local look = driving and 0.42 or 0.22
	local tx, tz = x + vx * look, z + vz * look - 1
	local k = 1 - exp(-(driving and 5 or 7) * dt)
	M.x, M.z = M.x + (tx - M.x) * k, M.z + (tz - M.z) * k
	local cx, cz = max(-limit_x, min(limit_x, M.x)), max(-limit_z, min(limit_z, M.z))
	M.trauma = max(0, M.trauma - dt * 1.6)
	local s = M.trauma * M.trauma
	local px = cx + sin(M.t * 47) * s * 0.7
	local h, b = sin(M.pitch) * M.dist, cos(M.pitch) * M.dist
	M.ex, M.ey, M.ez = px + sin(M.yaw) * b, h + sin(M.t * 39 + 1) * s * 0.5, cz + cos(M.yaw) * b
	M.aspect = aspect
	go.set_position(vmath.vector3(M.ex, M.ey, M.ez), ID)
	go.set_rotation(vmath.quat_rotation_y(M.yaw) * vmath.quat_rotation_x(-M.pitch), ID)
end

--- Точка мира -> экран: -1..1 по обеим осям и глубина (меньше нуля — за спиной).
function M.project(x, y, z)
	local dx, dy, dz = x - M.ex, y - M.ey, z - M.ez
	local cy, sy = cos(-M.yaw), sin(-M.yaw)
	dx, dz = dx * cy + dz * sy, -dx * sy + dz * cy
	local cp, sp = cos(M.pitch), sin(M.pitch)
	local ry, rz = dy * cp - dz * sp, dy * sp + dz * cp
	local d = -rz
	local f = 1 / math.tan(M.fov / 2)
	return dx * f / M.aspect / max(0.01, d), ry * f / max(0.01, d), d
end
return M
