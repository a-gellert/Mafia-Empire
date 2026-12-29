-- Машины. speed м/с, accel м/с², turn рад/с, seats вместе с водителем. r — радиус двух кругов кузова, l — их разнос.
local M = {}
M.order = { "jalopy", "sedan", "van", "roadster", "limo" }
M.jalopy   = { speed = 13, accel = 8,  turn = 2.6, seats = 3, hp = 200, r = 1.0, l = 1.0 }
M.sedan    = { speed = 17, accel = 11, turn = 2.7, seats = 4, hp = 300, r = 1.1, l = 1.2, price = 600 }
M.van      = { speed = 14, accel = 8,  turn = 2.3, seats = 7, hp = 420, r = 1.2, l = 1.5, price = 2500 }
M.roadster = { speed = 24, accel = 17, turn = 3.1, seats = 2, hp = 240, r = 1.0, l = 1.2, price = 6000 }
M.limo     = { speed = 19, accel = 11, turn = 2.4, seats = 6, hp = 700, r = 1.15, l = 1.8, price = 14000 }
M.police   = { speed = 19, accel = 12, turn = 2.8, seats = 4, hp = 320, r = 1.1, l = 1.2 }
return M
