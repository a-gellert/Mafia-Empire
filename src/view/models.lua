-- Объекты с одной моделью. take берёт из запаса, give возвращает: создавать и удалять в кадре дорого.
local M = { count = 0 }
local v3, v4, quat = vmath.vector3, vmath.vector4, vmath.quat
local TINT, ANIM, P1, P2 = hash("tint"), hash("anim"), hash("paint1"), hash("paint2")
local FAR = v3(0, -300, 0)
local pool = {}

function M.new(name, pos, rot, scale)
	local id = factory.create("/objects#" .. name, pos or v3(), rot or quat(), nil, scale or v3(1))
	M.count = M.count + 1
	return { id = id, url = msg.url(nil, id, "m"), name = name }
end
function M.take(name)
	local p = pool[name]
	if p and #p > 0 then
		local o = p[#p]
		p[#p] = nil
		msg.post(o.url, "enable")
		return o
	end
	return M.new(name, FAR)
end
function M.give(o)
	msg.post(o.url, "disable")
	go.set_position(FAR, o.id)
	local p = pool[o.name] or {}
	pool[o.name] = p
	p[#p + 1] = o
end
function M.tint(o, v) go.set(o.url, TINT, v) end
function M.anim(o, v) go.set(o.url, ANIM, v) end
function M.paint(o, a, b) go.set(o.url, P1, a) if b then go.set(o.url, P2, b) end end

function M.hex(s, a) return v4(tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255, a or 1) end
return M
