-- Числа, общие для всех правил. Всё, что крутит баланс, лежит здесь и в соседних *_db.lua.
return {
	STEP = 1 / 30,            -- шаг мира, секунд
	START_MONEY = 150,

	-- захват заведения
	ZONE = 6,                 -- радиус круга у двери
	GUARD_ZONE = 13,          -- пока здесь жив защитник, захват не идёт
	CAPTURE_TIME = 7,         -- секунд на одного бойца
	CAPTURE_HELP = 0.3,       -- насколько ускоряет каждый следующий
	NEUTRAL_K = 0.7,          -- ничейное заведение сдаётся быстрее

	-- верность хозяина заведения, 0..100
	LOYAL_BOUGHT = 70, LOYAL_SEIZED = 20, LOYAL_BASE = 45, LOYAL_GUARD = 12, LOYAL_SPEED = 6, -- пунктов в минуту
	LOYAL_LOST = 4,           -- ниже этого хозяин перестаёт платить и уходит

	-- район
	CONTROL = 0.6,            -- доля влияния, с которой район считается своим
	CONTROL_BONUS = 0.2,

	-- бой
	WAR_TIME = 25,            -- столько секунд после последнего выстрела банды ещё враги
	LEASH = 20,               -- охрана дальше не гонится
	HOSPITAL = 60, LOST_CHANCE = 0.3, JAIL = 120,
	VOLLEY_TIME = 5, VOLLEY_WAIT = 25, VOLLEY_RATE = 1.8, VOLLEY_ARMOR = 0.6,
	REGEN = 4, REGEN_WAIT = 6, -- здоровье в секунду и пауза после последнего попадания

	-- полиция, 0..100
	HEAT = { shot = 0.35, down = 4, seize = 9, press = 6 },
	HEAT_COOL = 0.8, HEAT_WAIT = 8, HEAT_HUNT = 35, HEAT_CLOSE = 70, CLOSE_TIME = 90,

	-- поручения
	JOB_EVERY = 25, JOB_K = 1.2, JOB_BASE = 25, JOB_LOYAL = 15,

	KNOCKED_FEE = 0.1,        -- доля денег, которую босс теряет, если его уложили
	MAX_LEVEL = 3, LEVEL_K = 0.6, LEVEL_PRICE = 0.8,
	OFFLINE_MAX = 4 * 3600, OFFLINE_K = 0.35,
}
