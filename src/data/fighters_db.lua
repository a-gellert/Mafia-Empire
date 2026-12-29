-- Бойцы. rate — секунд между выстрелами, hit — точность вблизи, wage — жалованье за сутки.
-- power — сила вида для прогноза боя (src/core/odds.lua), подобрана по настоящим боям: tools/odds.lua.
local M = {}
M.order = { "thug", "gunman", "shotgun", "tommy" }
M.boss    = { hp = 190, speed = 6.2, range = 13,  damage = 13, rate = 0.45, hit = 0.9,  weapon = "pistol", power = 20 }
M.thug    = { hp = 130, speed = 6.4, range = 1.9, damage = 12, rate = 0.75, hit = 1.0,  weapon = "bat",     price = 60,  wage = 30, power = 10 }
M.gunman  = { hp = 85,  speed = 6.0, range = 13,  damage = 12, rate = 0.6,  hit = 0.8,  weapon = "pistol",  price = 110, wage = 50, power = 10.4 }
M.shotgun = { hp = 125, speed = 5.8, range = 8.5, damage = 36, rate = 1.15, hit = 0.85, weapon = "shotgun", price = 240, wage = 90, power = 15,  stage = 2 }
M.tommy   = { hp = 135,  speed = 5.7, range = 14,  damage = 11,  rate = 0.16, hit = 0.62, weapon = "tommy",   price = 480, wage = 150, power = 19, stage = 3 }
M.cop     = { hp = 90,  speed = 6.1, range = 13,  damage = 9,  rate = 0.55, hit = 0.8,  weapon = "pistol" }

-- Звания: сколько опыта нужно, насколько крепче боец и во сколько раз больше ему платят. Личные характеристики — следующий этап (docs/GDD.md).
M.ranks = { { id = "rookie", xp = 0, k = 1, wage = 1 }, { id = "soldier", xp = 40, k = 1.12, wage = 1.2 }, { id = "lieutenant", xp = 140, k = 1.25, wage = 1.5 }, { id = "captain", xp = 360, k = 1.4, wage = 1.75 }, { id = "right_hand", xp = 800, k = 1.6, wage = 2 } }
return M
