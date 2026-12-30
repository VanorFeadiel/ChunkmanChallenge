-- Spawn Chunk Challenges 2: the chunks on the world map, drawn while the map is open. No map symbols are stored.
require "SpawnChunk2_Core"
require "ISUI/Maps/ISWorldMap"
local S = SChunk

local FILL = { [S.OPEN] = { 1.0, 0.8, 0.1, 0.25 }, [S.DONE] = { 0.25, 0.55, 1.0, 0.22 }, [S.AVAIL] = { 0.2, 0.9, 0.35, 0.22 } }

function S.drawMap(ui)
    local api, W, H = ui.mapAPI, ui.width, ui.height
    -- world to screen is linear: worked out once a frame from three points
    local ox, oy = api:worldToUIX(0, 0), api:worldToUIY(0, 0)
    local xx, yx = (api:worldToUIX(10000, 0) - ox) / 10000, (api:worldToUIY(10000, 0) - oy) / 10000
    local xy, yy = (api:worldToUIX(0, 10000) - ox) / 10000, (api:worldToUIY(0, 10000) - oy) / 10000
    local function area(x1, y1, x2, y2, r, g, b, a)
        local ax, ay = ox + xx * x1 + xy * y1, oy + yx * x1 + yy * y1
        local bx, by = ox + xx * x2 + xy * y1, oy + yx * x2 + yy * y1
        local cx, cy = ox + xx * x2 + xy * y2, oy + yx * x2 + yy * y2
        local dx, dy = ox + xx * x1 + xy * y2, oy + yx * x1 + yy * y2
        if math.max(ax, bx, cx, dx) < 0 or math.min(ax, bx, cx, dx) > W or math.max(ay, by, cy, dy) < 0 or math.min(ay, by, cy, dy) > H then return end
        ui:drawPolygon(nil, ax, ay, bx, by, cx, cy, dx, dy, r, g, b, a)
    end
    local g = S.grid
    for k, s in pairs(g.state) do
        local cx, cy = S.unkey(k)
        local x, y, c = g.x0 + cx * g.size, g.y0 + cy * g.size, FILL[s]
        area(x, y, x + g.size, y + g.size, c[1], c[2], c[3], c[4])
    end
    local wide = math.max(1, 2 / math.sqrt(xx * xx + yx * yx))             -- the border: at least 2 pixels when zoomed out
    if g.free then return end
    for _, s in ipairs(S.strips()) do
        local c, x1, y1, x2, y2 = S.COLOURS[s[5]], s[1], s[2], s[3], s[4]
        if x2 - x1 == 1 then x1, x2 = x1 + 0.5 - wide / 2, x1 + 0.5 + wide / 2 else y1, y2 = y1 + 0.5 - wide / 2, y1 + 0.5 + wide / 2 end
        area(x1, y1, x2, y2, c[1], c[2], c[3], 0.9)
    end
end

local before = ISWorldMap.prerender
function ISWorldMap:prerender()
    before(self)
    if not self.mapAPI or not S.grid or S.owner ~= getSpecificPlayer(0) or not S.on() or not S.opt("ShowMap", true) then return end
    local ok, err = pcall(S.drawMap, self)
    if not ok and not S.mapError then S.mapError = true; print("SpawnChunk2: map error: " .. tostring(err)) end
end
