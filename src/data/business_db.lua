-- Заведения. income — доллары в минуту на первом уровне, weight — вес во влиянии на район.
-- perk — что даёт владельцу, кроме денег: src/core/economy.lua. stage — с какого звания с тобой о нём говорят.
local M = {}
M.order = { "kiosk", "barber", "bar", "garage", "restaurant", "warehouse", "casino", "hotel", "port" }
M.kiosk      = { income = 10,   price = 60,    weight = 1,   width = 6 }
M.barber     = { income = 25,   price = 200,   weight = 1.5, width = 12, perk = "loyalty", value = 10 }  -- верность всех заведений района
M.bar        = { income = 50,   price = 500,   weight = 2,   width = 12, perk = "crew", value = 2 }      -- мест в банде
M.garage     = { income = 100,  price = 1200, stage = 2,  weight = 2.5, width = 18, perk = "cars" }                 -- продаёт машины
M.restaurant = { income = 150,  price = 2100, stage = 3,  weight = 5,   width = 12, perk = "influence" }            -- вес во влиянии уже больше обычного
M.warehouse  = { income = 250,  price = 4000, stage = 4,  weight = 4,   width = 18, perk = "district", value = 0.1 } -- доход остальных заведений района
M.casino     = { income = 500,  price = 9000, stage = 5,  weight = 6,   width = 18 }
M.hotel      = { income = 800,  price = 16000, stage = 5, weight = 12,  width = 18, perk = "influence" }
M.port       = { income = 1500, price = 30000, stage = 4, weight = 12,  width = 36, perk = "trade", value = 0.1 }   -- доход всей семьи; до звания «Дон» как склад
return M
