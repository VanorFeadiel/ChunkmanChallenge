-- The Chunkman Challenge: Purge (kill zombies), Time (spend hours) and Zero to Hero (gain skill levels).
-- Nothing runs every frame: a kill, a skill level and the passing of a game minute are events.
require "Chunkman_Core"
local S = Chunkman

-- the player, when there is a challenge to play
function S.live()
    local p = getSpecificPlayer(0)
    if p and p == S.owner and S.grid and not S.grid.free and not p:isDead() and S.on() then return p end
end
function S.sound(player) player:playSound("GainExperienceLevel") end

function S.finish(k)
    if not S.complete(k) then return false end
    local p = S.owner
    HaloTextHelper.addGoodText(p, getText("IGUI_Chunkman_Completed"))
    S.sound(p)
    if S.opt("Reward", true) then p:getInventory():AddItem("Base.WaterBottle") end
    return true
end

-- ---------------------------------------------------------------- Purge
-- How many: a ninth of the zombies loaded around you, scaled to the chunk size. Set a game minute after the chunk
-- opens, when its surroundings are loaded; kills made before that count.
function S.setTarget(i)
    local base = math.floor(getCell():getZombieList():size() / 9)
    i.target = math.max(5, math.floor(base * S.grid.size * S.grid.size / (101 * 101) * S.opt("KillMultiplier", 1)))
end
local function checkKills(k)
    local i = S.info(k)
    if i.target and i.kills >= i.target then S.finish(k) end
end
local counted = {}                           -- a burning zombie can be reported dead twice
function S.onZombieDead(zombie)
    local p = S.live()
    if not p or S.grid.type ~= S.PURGE or counted[zombie] then return end
    counted[zombie] = true
    local function open(x) local k = S.keyAt(x:getX(), x:getY()); return S.grid.state[k] == S.OPEN and k or nil end
    -- 1: you are in the chunk, 2: the zombie is, 3: one of you is, 4: anywhere
    local rule = S.opt("KillRule", 1)
    local k = rule ~= 2 and open(p) or rule ~= 1 and open(zombie) or rule == 4 and S.active()
    if not k then return end
    local i = S.info(k)
    i.kills = i.kills + 1
    if i.target and i.kills % 5 == 0 and i.kills < i.target and not S.hudWanted() then
        HaloTextHelper.addGoodText(p, getText("IGUI_Chunkman_Kills", tostring(i.kills), tostring(i.target)))
    end
    checkKills(k)
end

-- ---------------------------------------------------------------- Time
function S.addTime(p, hours)
    local k = S.active()
    if not k then return end
    local here = S.keyAt(p:getX(), p:getY())
    if here ~= k and not (S.opt("TimeAnyChunk", false) and S.grid.state[here]) then return end
    local i = S.info(k)
    i.hours = i.hours + hours
    if i.hours >= S.opt("TimeHours", 12) then S.finish(k) end
end

-- ---------------------------------------------------------------- Zero to Hero
-- Every level gained, up to 9, is one credit. One credit completes a chunk, at the earliest one hour after entering it.
-- With all skills at 10 the wall disappears.
S.SETTLE = 1
function S.settled(k) local since = S.info(k).since; return not since or S.age() - since >= S.SETTLE end
function S.checkSkills()
    local p, g = S.live(), S.grid
    if not p or g.type ~= S.HERO then return end
    local gained, all = 0, true
    S.eachSkill(p, function(name, level)
        local best = g.best[name] or 0
        if level > best then                 -- a level lost and gained again is not a new one
            gained = gained + math.max(0, math.min(level, 9) - best)
            g.best[name] = level
        end
        if level < 10 then all = false end
    end)
    g.credits = g.credits + gained
    if all then
        g.free = true; S.rev = S.rev + 1
        HaloTextHelper.addGoodText(p, getText("IGUI_Chunkman_Free")); S.sound(p)
        return
    end
    local k = S.active()
    if g.credits > 0 and k and S.settled(k) then g.credits = g.credits - 1; S.finish(k)
    elseif gained > 0 then HaloTextHelper.addGoodText(p, getText("IGUI_Chunkman_Banked", tostring(g.credits))) end
end

-- ---------------------------------------------------------------- zombies to kill
-- A chunk must never run dry. Too few inside: noise from its centre, a little further every game minute, while no zombie comes
-- closer. After ten such minutes one is added outside the border; after three of those, out of sight inside it.
local feed = {}
local function place(k, inside, relax, p)
    local g, cx, cy = S.grid, S.unkey(k)
    local r, x0, y0 = math.floor(g.size / 2), g.x0 + cx * g.size, g.y0 + cy * g.size
    for try = 0, 39 do
        local x, y = x0 + ZombRand(g.size), y0 + ZombRand(g.size)
        if not inside then
            local away = r <= 20 and ZombRand(5, 11) or 20
            local side = (feed.added + try) % 4          -- the next side when this one is not loaded or blocked
            if side == 0 then y = y0 - away elseif side == 1 then x = x0 + g.size - 1 + away
            elseif side == 2 then y = y0 + g.size - 1 + away else x = x0 - away end
        end
        local sq = getCell():getGridSquare(x, y, 0)
        local dx, dy = x - p:getX(), y - p:getY()
        if sq and sq:isFree(false) and not sq:isWaterSquare() and dx * dx + dy * dy > 100 and (relax or sq:isOutside() and not sq:isCanSee(0)) then
            addZombiesInOutfit(x, y, 0, 1, nil, nil)
            return true
        end
    end
    return false
end
function S.feedZombies(p)
    local g, need = S.grid, S.opt("MinZombies", 1)
    if need < 1 or g.type ~= S.PURGE and not S.opt("SpawnerAlways", false) then return end
    local k = S.active()
    if not k then return end
    local since = S.info(k).since
    if since and (S.age() - since) * 60 < S.opt("SpawnDelay", 60) then return end
    if feed.k ~= k then feed = { k = k, wait = 0, added = 0 } end
    local cx, cy = S.unkey(k)
    local r = (g.size - 1) / 2
    local mx, my = g.x0 + cx * g.size + r, g.y0 + cy * g.size + r
    local inside, near, list = 0, nil, getCell():getZombieList()
    for i = 0, list:size() - 1 do
        local z = list:get(i)
        if z and not z:isDead() then
            local d = math.max(math.abs(z:getX() - mx), math.abs(z:getY() - my))
            if d <= r + 1 then inside = inside + 1 elseif not near or d < near then near = d end
        end
    end
    if inside >= need then feed.wait, feed.added, feed.near = 0, 0, nil; return end
    local closer = near and feed.near and near < feed.near - 1
    feed.near = near
    if closer then return end
    feed.wait = feed.wait + 1
    if near and feed.wait % 10 ~= 0 then
        local reach = math.floor(r + math.min(125, 5 * feed.wait))
        addSound(p, math.floor(mx), math.floor(my), 0, reach, reach)
        return
    end
    for _ = 1, need - inside do
        if feed.added >= 3 or not place(k, false, false, p) then place(k, true, feed.added > 5, p) end
        feed.added = feed.added + 1
    end
    feed.near = nil
end

-- ---------------------------------------------------------------- events
function S.onMinute()
    counted = {}
    local p, g = S.live(), S.grid
    if not p then return end
    -- the clock runs on wherever you are, so time spent elsewhere is never added afterwards
    local now = S.age()
    local hours = math.max(0, math.min(1, now - (g.last or now)))
    g.last = now
    if g.type == S.PURGE then
        for k, s in pairs(g.state) do if s == S.OPEN and not S.info(k).target then S.setTarget(S.info(k)) end end
        local k = S.active()
        if k then checkKills(k) end
    elseif g.type == S.TIME then S.addTime(p, hours)
    else S.checkSkills() end
    S.feedZombies(p)
end
Events.EveryOneMinute.Add(S.onMinute)
Events.OnZombieDead.Add(S.onZombieDead)
Events.LevelPerk.Add(function(character) if character == S.owner then S.checkSkills() end end)
