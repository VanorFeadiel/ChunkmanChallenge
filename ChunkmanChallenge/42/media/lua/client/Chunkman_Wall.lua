-- The Chunkman Challenge: the invisible wall. Nothing is placed in the world, so zombies, animals and other
-- characters never meet it: only the player's own next step is held back, before the game carries it out.
require "Chunkman_Core"
local S = Chunkman

local FAR, PATIENCE = 3, 60                  -- further out than this, or out for this many updates: back to the last good place
local MARGIN = 2                             -- a vehicle's centre stays this far from the wall, so that you get out on your side
local MESSAGE_MS = 4000
local out, lastMessage, lastKey, lastRev = 0, 0, nil, nil

function S.bump(player)
    if player:hasPath() then ISTimedActionQueue.clear(player) end          -- "walk to" would push against the wall forever
    local now = getTimestampMs()
    if now - lastMessage < MESSAGE_MS then return end
    lastMessage = now
    HaloTextHelper.addBadText(player, getText("IGUI_Chunkman_Locked"))
end

-- ---------------------------------------------------------------- on foot
-- The game has already added this update's step to "next", and takes it over only after this event.
function S.holdPlayer(player)
    local g, x, y = S.grid, player:getX(), player:getY()
    if S.allowed(x, y) then
        out = 0
        if not player:isbFalling() and player:getCurrentSquare() then g.good[1], g.good[2], g.good[3] = x, y, player:getZ() end
        local nx, ny = player:getNextX(), player:getNextY()
        if S.allowed(nx, ny) then return end
        if S.allowed(x, ny) then player:setNextX(x)                        -- slide along the wall
        elseif S.allowed(nx, y) then player:setNextY(y)
        else player:setNextX(x); player:setNextY(y) end
        S.bump(player)
        return
    end
    -- Outside anyway: shoved by a zombie, over a fence, out of a window, moved by another mod.
    out = out + 1
    local px, py, d = S.nearest(x, y)
    if d <= FAR and out <= PATIENCE then player:setNextX(px); player:setNextY(py); return end
    out = 0
    local b = g.good
    if not S.allowed(b[1], b[2]) then return end
    player:setX(b[1]); player:setY(b[2]); player:setZ(b[3])
    player:setLastX(b[1]); player:setLastY(b[2]); player:setLastZ(b[3])
    S.bump(player)
end

-- ---------------------------------------------------------------- in a vehicle
-- Vehicles are moved by the physics engine: brake before the wall, and at the wall put the vehicle back where it was.
local ride, point
function S.holdVehicle(player, v)
    point = point or Vector3f.new()
    if not ride or ride.v ~= v then ride = { v = v, place = Transform.new(), best = nil } end
    v:getWorldPos(0, 0, 0, point)
    local x, y = point:x(), point:y()
    local o = S.outside(x, y, MARGIN)
    -- a vehicle parked across the border may move along it or inwards, never further out
    if ride.best and o > ride.best + 0.01 then
        v:setWorldTransform(ride.place)
        v:setForceBrake()
        S.bump(player)
        return
    end
    if not ride.best or o < ride.best then ride.best = o end
    v:getWorldTransform(ride.place)
    if o == 0 then local b = S.grid.good; b[1], b[2], b[3] = x, y, player:getZ() end
    v:getLinearVelocity(point)                                             -- the physics engine's z is the map's y
    local vx, vy = point:x(), point:z()
    local speed = math.sqrt(vx * vx + vy * vy)
    if speed < 1 then return end
    local reach = 0.3 + speed / 16                                         -- seconds ahead: reaction, then braking distance
    if S.outside(x + vx * reach, y + vy * reach, MARGIN) > ride.best + 0.01 then v:setForceBrake() end
end

function S.onPlayerUpdate(player)
    -- companions from other mods are "players" to the game too, sometimes with number 0: compare with the real one
    if not player or player ~= getSpecificPlayer(0) or player:isDead() or not S.on() then return end
    S.load(player)
    local v = player:getVehicle()
    if not v then ride = nil end
    if not player:isNoClip() and not S.grid.free then
        if v then S.holdVehicle(player, v) else S.holdPlayer(player) end
    end
    local k = S.keyAt(player:getX(), player:getY())
    if k == lastKey and S.rev == lastRev then return end
    if S.enter(k) then HaloTextHelper.addGoodText(player, getText("IGUI_Chunkman_Entered")) end
    lastKey, lastRev = k, S.rev
end
Events.OnPlayerUpdate.Add(S.onPlayerUpdate)
