-- Карта для генератора земли: luajit tools/export_city.lua > tools/blender/city.json
package.path = "./?.lua;" .. package.path
local c = require("src.core.city")
local out = {}
for _, l in ipairs(c.lots) do out[#out + 1] = ('{"kind":"%s","x":%g,"z":%g,"w":%g,"front":%d,"district":"%s"}'):format(l.kind, l.x, l.z, l.w, l.front, l.district) end
print(('{"cols":%d,"rows":%d,"bw":%g,"bd":%g,"road":%g,"walk":%g,"lots":[\n%s\n]}'):format(c.COLS, c.ROWS, c.BW, c.BD, c.ROAD, c.WALK, table.concat(out, ",\n")))
