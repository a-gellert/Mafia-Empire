-- Звук. Молчит, пока против хоть одна причина: игрок, площадка, реклама, свёрнутая вкладка.
local M = {}
local reasons, last, users = {}, {}, { sound = true, music = true }
local MUSIC = 0.30
local ear_x, ear_z = 0, 0
-- { громкость, разброс высоты, самая короткая пауза }
local SFX = {
	pistol = { 0.55, 0.08, 0.04 }, tommy = { 0.42, 0.06, 0.05 }, shotgun = { 0.75, 0.06, 0.06 }, bat = { 0.55, 0.12, 0.06 }, hit = { 0.35, 0.12, 0.05 }, down = { 0.6, 0.06 }, step = { 0.10, 0.15, 0.12 },
	click = { 0.7, 0.03 }, deny = { 0.6, 0.02 }, coin = { 0.55, 0.03 }, buy = { 0.75, 0.02 }, capture = { 0.8, 0 }, lost = { 0.7, 0 }, stage = { 0.9, 0 }, crash = { 0.8, 0.08, 0.2 }, door = { 0.6, 0.05 },
	horn = { 0.5, 0.05, 2 }, volley = { 0.8, 0.02 }, alarm = { 0.6, 0, 1 }, job = { 0.6, 0.02 },
}
local function silent() return next(reasons) ~= nil end
local function apply() pcall(sound.set_group_gain, hash("master"), silent() and 0 or 1) end
local function set(why, on) reasons[why] = on or nil apply() end
function M.set_host_paused(v) set("host", v) end
function M.set_host_muted(v) set("muted", v) end
function M.set_ad_paused(v) set("ad", v) end
function M.set_hidden(v) set("hidden", v) end
function M.configure(s) users.sound, users.music = s.sound ~= false, s.music ~= false end
function M.ear(x, z) ear_x, ear_z = x, z end

local urls = {}
local function url(name) local u = urls[name] if not u then u = msg.url("main", "/audio", name) urls[name] = u end return u end

--- x, z — где это случилось: далёкое тише, совсем далёкое не слышно.
function M.play(name, x, z, gain)
	local d = SFX[name]
	if not d or not users.sound or silent() then return end
	local k = gain or 1
	if x then
		local r = math.sqrt((x - ear_x) ^ 2 + (z - ear_z) ^ 2)
		k = k * math.max(0, 1 - r / 55)
		if k < 0.05 then return end
	end
	local now = socket.gettime()
	if last[name] and now - last[name] < (d[3] or 0.05) then return end
	last[name] = now
	pcall(sound.play, url(name), { gain = d[1] * k, speed = 1 + (math.random() * 2 - 1) * d[2] })
end

-- звуки, которые длятся: каждый кадр игра говорит громкость и высоту
local loops = {}
function M.loop(name, gain, speed)
	local q = loops[name] or { g = 0 }
	loops[name] = q
	q.want, q.speed = gain, speed or 1
end
function M.quiet() for _, q in pairs(loops) do q.want = 0 end end

local track, vol = nil, 0
function M.music(name) M.want = name end
function M.update(dt)
	for name, q in pairs(loops) do
		local want = users.sound and q.want or 0
		q.g = q.g + (want - q.g) * (1 - math.exp(-10 * dt))
		local on = q.g > 0.01 or want > 0
		if on ~= (q.on or false) then q.on = on pcall(on and sound.play or sound.stop, url(name), on and { gain = 0.001 } or nil) end
		if on then pcall(sound.set_gain, url(name), math.max(q.g, 0.001)) pcall(go.set, url(name), "speed", q.speed) end
	end
	local want = users.music and M.want or nil
	if track ~= want then
		vol = vol - dt * 1.4
		if vol <= 0 or not track then
			if track then pcall(sound.stop, url("music_" .. track)) end
			track, vol = want, 0
			if track then pcall(sound.play, url("music_" .. track), { gain = 0.001 }) end
		end
	elseif vol < 1 then vol = math.min(1, vol + dt * 0.8) end
	if track then pcall(sound.set_gain, url("music_" .. track), math.max(0.001, MUSIC * vol * vol)) end
end
return M
