-- Карта города: 6 x 6 кварталов, север сверху. У квартала два ряда домов: n смотрит на северную улицу,
-- s — на южную (фасадом к камере), поэтому заведения стоят только в ряду s.
-- Ширины в сумме 36 м: h1..h4 — дома по 12, park 12, yard 6, остальное — business_db.lua, hq 18.
local M = {}

M.districts = {
	mill   = { cols = { 1, 3 }, rows = { 1, 3 } },
	center = { cols = { 4, 6 }, rows = { 1, 3 } },
	rust   = { cols = { 1, 3 }, rows = { 4, 6 } },
	docks  = { cols = { 4, 6 }, rows = { 4, 6 } },
}
M.order = { "rust", "docks", "mill", "center" }

-- [ряд][колонка] = { северная сторона, южная сторона }
M.blocks = {
	{ { "h1 h2 h1", "warehouse yard h2" }, { "h2 park h1", "hq kiosk h1" },     { "h1 h2 h1", "h2 bar h1" },
	  { "h3 h4 h3", "h4 restaurant h3" },  { "h4 park h3", "casino yard h4" },  { "h3 h4 h3", "h4 h3 barber" } },
	{ { "h2 h1 h2", "h1 h2 barber" },      { "h1 h1 park", "garage yard h2" },  { "h2 h1 h1", "h1 h2 h2" },
	  { "h4 h3 h4", "h3 kiosk hq" },       { "park park park", "hotel yard h3" }, { "h4 h3 h4", "restaurant h4 h3" } },
	{ { "h1 h1 h2", "garage yard h1" },    { "park h2 h1", "h2 h1 h2" },        { "h1 h2 h1", "h1 warehouse yard" },
	  { "h3 h3 h4", "h3 restaurant h4" },  { "h4 h3 park", "h4 h3 h4" },        { "h3 h4 h3", "casino yard h3" } },
	{ { "h1 h2 h1", "h2 h1 kiosk yard" },  { "h2 h1 park", "barber h1 h2" },    { "h1 h1 h2", "h1 restaurant h2" },
	  { "h2 h1 h2", "h1 bar h2" },         { "h1 park h1", "hq kiosk h2" },     { "h2 h1 h2", "h1 h2 bar" } },
	{ { "h1 h1 h2", "h1 bar h1" },         { "h1 park h2", "yard hq h2" },      { "h2 h1 h1", "kiosk yard h1 h2" },
	  { "h1 h2 h1", "h2 h1 barber" },      { "h2 h1 h1", "warehouse yard h1" }, { "h1 h2 h2", "h2 h1 h2" } },
	{ { "h2 h1 h1", "barber h2 h1" },      { "h1 h2 park", "h1 kiosk yard h2" }, { "h1 h1 h2", "garage yard h1" },
	  { "h2 h1 h2", "h1 bar h2" },         { "h1 h2 h1", "h2 h1 h1" },          { "yard h1 h2 yard", "port" } },
}

-- С чего начинают: заведение игрока и соперников выбираются рядом с их штабами (src/core/world.lua).
M.start_biz = "kiosk"
return M
