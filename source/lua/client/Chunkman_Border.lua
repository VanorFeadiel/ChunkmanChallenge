-- The Chunkman Challenge: the border on the ground. The game forgets these areas after each frame, so there is
-- nothing to clean up: only the few strips near the player are handed over, every frame.
require "Chunkman_Core"
local S = Chunkman

-- blue looks darker than the other two, so it is drawn a little stronger
S.COLOURS = { wall = { 1.0, 0.25, 0.15, 0.45 }, gate = { 0.2, 0.9, 0.35, 0.45 }, back = { 0.2, 0.55, 1.0, 0.6 } }
local NEAR = 80

function S.drawBorder()
    local player = getSpecificPlayer(0)
    if not player or player ~= S.owner or player:isDead() or S.grid.free or not S.on() or not S.opt("ShowBorder", true) then return end
    local x, y, z = player:getX(), player:getY(), math.min(0, math.floor(player:getZ()))
    for _, s in ipairs(S.strips()) do
        if s[1] < x + NEAR and s[3] > x - NEAR and s[2] < y + NEAR and s[4] > y - NEAR then
            local c = S.COLOURS[s[5]]
            addAreaHighlightForPlayer(0, s[1], s[2], s[3], s[4], z, c[1], c[2], c[3], c[4])
        end
    end
end
Events.OnPreUIDraw.Add(S.drawBorder)
