-- Партия: гонит мир шагами, раздаёт его события экрану и звуку, сохраняет.
local World = require("src.core.world")
local R = require("src.data.rules")
local STAGES = require("src.data.stages_db")
local F = require("src.data.fighters_db")
local NAMES = require("src.data.names_db")
local city = require("src.core.city")
local eco = require("src.core.economy")
local actions = require("src.core.actions")
local app = require("src.app")
local audio = require("src.platform.audio")
local i18n = require("src.platform.i18n")
local save = require("src.platform.save")
local portal = require("src.platform.portal")
local vcity = require("src.view.city")
local people = require("src.view.people")
local crowd = require("src.view.crowd")
local vcars = require("src.view.cars")
local fx = require("src.view.fx")
local cam = require("src.view.camera")
local sky = require("src.view.sky")
local t, num = i18n.t, i18n.num
local M = { acc = 0, time = 0, saved = 0 }

function M.name(m) local k = i18n.lang == "ru" and 2 or 1 return NAMES.first[m.first][k] .. " " .. NAMES.nick[m.nick][k] end
function M.biz_name(i) return t("b_" .. city.biz[i].kind) end

local function float(x, z, text, kind) app.floats[#app.floats + 1] = { x = x, z = z, text = text, kind = kind, t = 0 } end

-- ================================================================== СОБЫТИЯ
local on = {}
local GUNS = { pistol = "pistol", tommy = "tommy", shotgun = "shotgun", bat = "bat" }
function on.shot(e, W)
	local u, q = e.unit, e.target
	people.recoil(u)
	audio.play(GUNS[e.weapon], u.x, u.z)
	if e.weapon == "bat" then if e.hit then fx.punch(q.x, q.z) end
	else fx.shot(u.x, u.z, q.x, q.z, e.hit) crowd.scare(u.x, u.z) end
	M.fight = W.t
end
function on.hit(e, W)
	people.hit(e.unit)
	if e.unit == W.boss then cam.shake(0.22) audio.play("hit") end
end
function on.down(e, W)
	audio.play("down", e.unit.x, e.unit.z)
	fx.dust(e.unit.x, e.unit.z, 4)
	if e.unit == W.boss then cam.shake(0.8) end
end
function on.owner(e)
	local lot = city.biz[e.biz]
	local name = M.biz_name(e.biz)
	if e.gang == "player" then
		app.note(t(e.how == "buy" and "n_bought" or "n_seized", name), "i_flag", "good")
		audio.play("capture")
		fx.coins(lot.door_x, lot.door_z, 14)
		cam.shake(0.25)
	elseif e.was == "player" then
		if e.gang then app.note(t("n_lost", name, t("g_" .. e.gang)), "i_alert", "bad") end
		audio.play("lost")
	end
	M.dirty = true
end
function on.raid(e) app.note(t("n_raid", t("g_" .. e.gang), M.biz_name(e.biz)), "i_alert", "bad") audio.play("alarm") end
function on.repelled(e) app.note(t("n_repelled", M.biz_name(e.biz)), "i_shield", "good") audio.play("job") end
function on.cops() app.note(t("n_cops"), "i_badge", "bad") audio.play("alarm") end
function on.closed(e) app.note(t("n_closed", M.biz_name(e.biz)), "i_badge", "bad") end
function on.reopen(e, W) if W.biz[e.biz].owner == "player" then app.note(t("n_reopen", M.biz_name(e.biz)), "i_flag") end end
function on.stage(e) app.note(t("n_stage", t("s_" .. STAGES[e.stage].id)), "i_star", "good") audio.play("stage") M.dirty = true app.redraw() end
function on.rank(e) app.note(t("n_rank", M.name(e.member), t("k_" .. F.ranks[e.member.rank].id)), "i_up", "good") end
function on.man_down(e) app.note(t("n_" .. e.how, M.name(e.member)), "i_crew", "bad") end
function on.man_back(e) app.note(t("n_back", M.name(e.member)), "i_crew") end
function on.job(e) app.note(t("n_job", M.biz_name(e.to)), "i_letter") audio.play("job") end
function on.job_done(e)
	local lot = city.biz[e.biz]
	app.note(t("n_job_done", e.reward), "i_letter", "good")
	float(lot.door_x, lot.door_z, "+$" .. e.reward, "good")
	fx.coins(lot.door_x, lot.door_z, 10)
	audio.play("buy")
	M.dirty = true
end
function on.job_late() app.note(t("n_job_late"), "i_letter", "bad") audio.play("deny") end
function on.wake(e) app.note(t("n_wake", e.fee), "i_heart", "bad") cam.jump(M.W.boss.x, M.W.boss.z) end
function on.hq(e, W)
	if e.gang == "player" then
		app.note(t("n_hq", e.level), "i_home", "good")
		audio.play("stage")
		local h = city.hq.rust
		fx.coins(h.door_x, h.door_z, 16)
		M.dirty = true
	end
end
function on.upgrade(e) if e.gang == "player" then audio.play("buy") fx.coins(city.biz[e.biz].door_x, city.biz[e.biz].door_z, 8) M.dirty = true end end
function on.car_bought() audio.play("buy") M.dirty = true end
function on.car_here() app.note(t("n_car"), "i_car") audio.play("horn") end
function on.enter() audio.play("door") end
function on.exit() audio.play("door") end
function on.crash(e) cam.shake(0.2 + 0.4 * e.k) audio.play("crash", nil, nil, 0.4 + 0.6 * e.k) end
function on.volley() audio.play("volley") fx.ring("volley", M.W.boss.x, M.W.boss.z, 4, vmath.vector4(1, 0.8, 0.3, 1), 1) M.volley_ring = 0.5 end
function on.dusk() M.window, M.wait, M.dirty = "plan", 0, true end
function on.dawn() M.window, M.wait, M.dirty = "paper", 0, true end
function on.unpaid() app.note(t("n_unpaid", R.LOYAL_UNPAID), "i_alert", "bad") end
function on.fixed(e)
	if e.gang ~= "player" then return end
	local lot = city.biz[e.biz]
	app.note(t("n_fixed", M.biz_name(e.biz)), "i_garage", "good")
	fx.coins(lot.door_x, lot.door_z, 8)
	M.dirty = true
end
function on.decision() M.dirty = true end
function on.won() app.note(t("n_won"), "i_star", "good") audio.play("stage") end

-- ================================================================== НАЧАЛО
function M.start(data, at)
	local W = data and World.load(data)
	M.fresh = W == nil
	W = W or World.new(math.floor(portal.time()) % 1000000 + 1)
	M.W = W
	if not M.fresh and at then
		local away = portal.time() - at
		local v = away > 120 and eco.offline(W, away) or 0
		if v > 0 then eco.earn(W.gangs.player, v, "offline") app.note(t("n_offline", v), "i_money", "good") end
	end
	if not M.built then vcity.build(W) M.built = true end
	vcity.sync(W)
	W:drain()
	cam.jump(W.boss.x, W.boss.z)
	app.W = W
	M.acc, M.place, M.window = 0, nil, nil
	return W
end
--- Номер, который игрок ещё не закрыл: после загрузки показывается снова.
function M.unread() local p = M.W.paper return p ~= nil and not p.read end
function M.restart()
	people.reset()
	M.start(nil)
	M.store()
end
function M.store() if M.W then save.store(M.W:save(), portal.time()) M.saved, M.dirty = 0, nil end end

--- Команда игрока у двери: звук отказа и причина, если нельзя.
function M.act(id, arg)
	local ok, why = actions.run(M.W, id, arg)
	if ok then audio.play(id == "buy" and "buy" or "click")
	else M.refuse(why) end
	app.redraw()
	return ok
end
function M.refuse(why, extra)
	audio.play("deny")
	if why and i18n.has("w_" .. why) then
		if why == "stage" then extra = t("s_" .. STAGES[extra or 2].id) end
		if why == "mile" then extra = STAGES.half end
		app.note(t("w_" .. why, extra or 1), "i_alert", "bad")
	end
end

-- ==================================================================== КАДР
local white = vmath.vector4(1, 0.86, 0.45, 1)
local envelope = vmath.vector4(1, 0.95, 0.75, 1)
local grey = vmath.vector4(0.85, 0.8, 0.72, 1)

local function marks(W, time)
	-- круг у двери, где стоит босс, и везде, где идёт захват
	local here = actions.place(W)
	M.place = here
	for i, s in ipairs(W.biz) do
		local lot = city.biz[i]
		if s.cap then fx.ring("cap" .. i, lot.door_x, lot.door_z, R.ZONE, vcity.gang_color[s.cap.gang][1], math.max(0.001, s.cap.p)) M.rings = M.rings or {} M.rings[i] = true
		elseif M.rings and M.rings[i] and i ~= here then fx.ring("cap" .. i) M.rings[i] = nil
		elseif i == here then fx.ring("cap" .. i, lot.door_x, lot.door_z, R.ZONE, s.owner and vcity.gang_color[s.owner][1] or grey, 1, 0.5) M.rings = M.rings or {} M.rings[i] = true end
	end
	for k = 1, 3 do
		local o = not W.job and W.offers and W.offers[k]
		if o then fx.arrow("offer" .. k, city.biz[o].door_x, city.biz[o].door_z, envelope, time + k) else fx.arrow("offer" .. k) end
	end
	local g = W.goal and city.biz[W.goal]
	if g then fx.arrow("goal", g.door_x, g.door_z, white, time) else fx.arrow("goal") end
	local j = W.job
	if j then fx.arrow("job", city.biz[j.to].door_x, city.biz[j.to].door_z, white, time) fx.ring("job_ring", city.biz[j.to].door_x, city.biz[j.to].door_z, 5, white, 1) else fx.arrow("job") fx.ring("job_ring") end
end

function M.update(dt, aspect, paused)
	local W = M.W
	M.time = M.time + dt
	if not paused then
		M.acc = math.min(M.acc + dt, R.STEP * 4)
		while M.acc >= R.STEP do
			M.acc = M.acc - R.STEP
			W:step(app.input)
			for _, e in ipairs(W:drain()) do local f = on[e.type] if f then f(e, W) end end
		end
		-- план и газета ждут, пока не стихнет стрельба, но не дольше двенадцати секунд
		if M.window then
			M.wait = M.wait + dt
			if M.wait > 12 or (W.boss.hp > 0 and not (M.fight and W.t - M.fight < 3)) then app.send("popup", M.window) M.window = nil end
		end
		local g = W.goal and city.biz[W.goal]
		if g and (W.boss.x - g.door_x) ^ 2 + (W.boss.z - g.door_z) ^ 2 < 81 then W.goal = nil end
		M.saved = M.saved + dt
		if M.saved > 20 or (M.dirty and M.saved > 3) then M.store() end
	end
	local f = paused and 1 or M.acc / R.STEP
	local vdt = paused and 0.0001 or dt
	local b = W.boss
	local x, z = b.ox + (b.x - b.ox) * f, b.oz + (b.z - b.oz) * f
	local vx, vz = b.vx, b.vz
	if b.car then vx, vz = math.sin(b.car.yaw) * b.car.v, math.cos(b.car.yaw) * b.car.v end
	M.x, M.z = x, z
	cam.update(x, z, vx, vz, b.car ~= nil, dt, aspect)
	sky.update(W.clock, dt, M.sky)
	vcity.sync(W, M.place)
	vcity.update(dt)
	people.update(W, f, vdt)
	vcars.update(W, f, vdt, sky.night, M.time)
	crowd.update(x, z, vdt, sky.night)
	fx.update(vdt)
	marks(W, M.time)
	if M.volley_ring then M.volley_ring = M.volley_ring - dt if M.volley_ring <= 0 then M.volley_ring = nil fx.ring("volley") end end
	msg.post("@render:", "focus", { v = vmath.vector4(x, 1.0, z, b.car and 5 or 3.6) })
	-- звук
	audio.ear(x, z)
	local c = b.car
	audio.loop("engine", c and not paused and 0.26 + 0.16 * math.min(1, math.abs(c.v) / c.d.speed) or 0, c and 0.7 + math.abs(c.v) / c.d.speed * 0.9 or 1)
	local siren = 0
	if not paused then for _, q in ipairs(W.cars) do if q.siren then siren = math.max(siren, 1 - math.sqrt((q.x - x) ^ 2 + (q.z - z) ^ 2) / 80) end end end
	audio.loop("siren", siren * 0.22)
	local fight = M.fight and W.t - M.fight < 7 and (W.war_till or 0) > W.t
	audio.music(fight and "fight" or "city")
	for i = #app.floats, 1, -1 do local q = app.floats[i] q.t = q.t + dt if q.t > 1.6 then table.remove(app.floats, i) end end
end
M.num = num
return M
