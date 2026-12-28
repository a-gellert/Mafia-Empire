-- Группировки. Включены три соперника первого прототипа, Восточный синдикат ждёт (enabled = false).
-- likes — что покупают и отбивают в первую очередь, temper — как часто нападают (1 — обычно).
local M = {}
M.order = { "player", "moretti", "irish", "north", "east" }
M.player  = { color = "8e4fd0", dark = "4a2578", home = "rust",   likes = {} }
M.moretti = { color = "d23a34", dark = "7a1a1c", home = "center", likes = { "restaurant", "casino", "hotel" }, temper = 0.9, money = 2600, men = 6, start = 5, enabled = true }
M.irish   = { color = "3fa650", dark = "1c5a2c", home = "docks",  likes = { "bar", "port", "warehouse" },      temper = 1.2, money = 1500, men = 5, start = 4, enabled = true }
M.north   = { color = "3d7fd6", dark = "1b417e", home = "mill",   likes = { "garage", "warehouse", "bar" },    temper = 1.0, money = 1500, men = 5, start = 4, enabled = true }
M.east    = { color = "e0b23a", dark = "7d5a12", home = nil,      likes = { "warehouse", "port", "kiosk" },    temper = 0.8, money = 1500, men = 5, start = 4, enabled = false }
M.neutral = { color = "b8a888", dark = "6a5f4c" }
M.police  = { color = "2b3a66", dark = "141d38" }
return M
