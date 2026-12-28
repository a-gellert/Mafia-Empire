-- Бойцы. rate — секунд между выстрелами, hit — точность вблизи, wage — жалованье в минуту.
local M = {}
M.order = { "thug", "gunman", "shotgun", "tommy" }
M.boss    = { hp = 170, speed = 6.2, range = 13,  damage = 12, rate = 0.45, hit = 0.9,  weapon = "pistol" }
M.thug    = { hp = 130, speed = 6.4, range = 1.9, damage = 20, rate = 0.75, hit = 1.0,  weapon = "bat",     price = 60,  wage = 3 }
M.gunman  = { hp = 80,  speed = 6.0, range = 13,  damage = 10, rate = 0.6,  hit = 0.8,  weapon = "pistol",  price = 110, wage = 5 }
M.shotgun = { hp = 105, speed = 5.8, range = 8.5, damage = 30, rate = 1.15, hit = 0.85, weapon = "shotgun", price = 240, wage = 9,  stage = 2 }
M.tommy   = { hp = 95,  speed = 5.7, range = 14,  damage = 8,  rate = 0.16, hit = 0.62, weapon = "tommy",   price = 480, wage = 16, stage = 3 }
M.cop     = { hp = 90,  speed = 6.1, range = 13,  damage = 9,  rate = 0.55, hit = 0.8,  weapon = "pistol" }

-- Звания: сколько опыта нужно и насколько крепче боец. Личные характеристики — следующий этап (docs/GDD.md).
M.ranks = { { id = "rookie", xp = 0, k = 1 }, { id = "soldier", xp = 40, k = 1.12 }, { id = "lieutenant", xp = 140, k = 1.25 }, { id = "captain", xp = 360, k = 1.4 }, { id = "right_hand", xp = 800, k = 1.6 } }
return M
