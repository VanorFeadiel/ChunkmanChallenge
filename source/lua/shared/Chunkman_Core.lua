-- The Chunkman Challenge: the chunk grid. The only thing saved is one small table per character: where the grid
-- starts, how big a chunk is, and the state of each chunk. Border, wall and map are all worked out from it.
Chunkman = Chunkman or {}
local S = Chunkman

S.OPEN, S.DONE, S.AVAIL = 1, 2, 3            -- being played, finished, may be entered next. Anything else is locked.
S.PURGE, S.TIME, S.HERO = 1, 2, 3            -- the challenges, numbered as in the sandbox options
S.rev = 0                                    -- goes up with every change, so that drawings know when to be worked out again
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local INSET = 0.05                           -- how far inside the border a point put back lands
local floor, abs, min, max, sqrt = math.floor, math.abs, math.min, math.max, math.sqrt

function S.opt(name, default)
    local o = SandboxVars and SandboxVars.Chunkman
    if not o or o[name] == nil then return default end
    return o[name]
end
-- Only in a world started from the Challenge menu. Choosing one of its entries sets the hidden setting "Started", which is saved with the
-- world. Worlds started with versions 0.3 to 0.5 have "Enabled" instead and are recognized by the game mode they were saved under:
-- worlds of other modes made with version 0.3 have "Enabled" too, and there the challenge must stay off.
S.GAME_MODE = "Challenges"
function S.on()
    if isClient() or isServer() then return false end
    return S.opt("Started", false) or S.opt("Enabled", false) and tostring(getCore():getGameMode()) == S.GAME_MODE
end

function S.key(cx, cy) return (cx + 2048) * 4096 + cy + 2048 end
function S.unkey(k) return floor(k / 4096) - 2048, k % 4096 - 2048 end

-- ---------------------------------------------------------------- the character's grid
-- A new character has no grid yet and gets one around the place where he or she starts.
-- The challenge is chosen once, at the start. `kind` is only given by the test menu.
function S.newGrid(player, kind)
    local r = S.opt("BoundarySize", 50)
    local x, y = player:getX(), player:getY()
    local g = { size = r * 2 + 1, x0 = floor(x) - r, y0 = floor(y) - r, state = {}, current = S.key(0, 0), good = { x, y, player:getZ() } }
    g.state[g.current] = S.OPEN
    S.prepare(player, g, kind)
    player:getModData().Chunkman = g
    S.owner, S.grid, S.rev = player, g, S.rev + 1
    return g
end
-- what the challenges need: also for a grid saved by version 0.1, which had none
function S.prepare(player, g, kind)
    g.version, g.type = 2, kind or S.opt("ChallengeType", S.PURGE)
    g.info = {}                                                            -- per open chunk: kills, target, hours, since
    g.credits, g.best = 0, {}                                              -- Zero to Hero: levels banked, best level seen per skill
    S.eachSkill(player, function(name, level) g.best[name] = level end)
end
-- the real skills, without the headings they are grouped under
function S.eachSkill(player, f)
    local list = PerkFactory.PerkList
    for i = 0, list:size() - 1 do
        local p = list:get(i)
        if p and p:getParent() ~= Perks.None then f(p:getId(), player:getPerkLevel(p)) end
    end
end
function S.load(player)
    if S.owner == player and S.grid then return S.grid end
    local g = player:getModData().Chunkman
    if not g then return S.newGrid(player) end
    if not g.info then S.prepare(player, g) end
    S.owner, S.grid, S.rev = player, g, S.rev + 1
    return g
end

function S.keyAt(x, y) local g = S.grid; return S.key(floor((x - g.x0) / g.size), floor((y - g.y0) / g.size)) end
function S.allowed(x, y) return S.grid.state[S.keyAt(x, y)] ~= nil end

-- the closest point you may stand on, and how far it is (0: already allowed)
function S.nearest(x, y)
    if S.allowed(x, y) then return x, y, 0 end
    local g, bx, by, best = S.grid, x, y, 1e18
    for k in pairs(g.state) do
        local cx, cy = S.unkey(k)
        local ax, ay = g.x0 + cx * g.size, g.y0 + cy * g.size
        local px, py = max(ax + INSET, min(ax + g.size - INSET, x)), max(ay + INSET, min(ay + g.size - INSET, y))
        local d = (px - x) * (px - x) + (py - y) * (py - y)
        if d < best then bx, by, best = px, py, d end
    end
    return bx, by, sqrt(best)
end
-- how far a square of 2 x m tiles sticks out over the border (0: entirely inside)
function S.outside(x, y, m)
    local worst = 0
    for sx = -m, m, 2 * m do
        for sy = -m, m, 2 * m do
            if not S.allowed(x + sx, y + sy) then
                local _, _, d = S.nearest(x + sx, y + sy)
                if d > worst then worst = d end
            end
        end
    end
    return worst
end

-- ---------------------------------------------------------------- rules
function S.age() return getGameTime():getWorldAgeHours() end
-- progress in an open chunk; `since` (world age in hours) is missing for the first one, which has no waiting time
function S.info(k)
    local i = S.grid.info[k]
    if not i then i = { kills = 0, hours = 0 }; S.grid.info[k] = i end
    return i
end
-- the chunk being played: the open one you were in last
function S.active()
    local g = S.grid
    if g.state[g.current] == S.OPEN then return g.current end
    for k, s in pairs(g.state) do if s == S.OPEN then return k end end
end
local function offer(k)                      -- the locked chunks next to k may now be entered
    local st, cx, cy = S.grid.state, S.unkey(k)
    local n = 0
    for _, d in ipairs(SIDES) do
        local o = S.key(cx + d[1], cy + d[2])
        if not st[o] then st[o] = S.AVAIL; n = n + 1 end
    end
    return n
end
function S.complete(k)
    local st = S.grid.state
    if st[k] ~= S.OPEN then return false end
    st[k] = S.DONE
    S.grid.info[k] = nil
    if offer(k) == 0 then                    -- surrounded by chunks already played: go on from any of them, never a dead end
        local any, done = false, {}
        for o, s in pairs(st) do if s == S.AVAIL then any = true elseif s == S.DONE then table.insert(done, o) end end
        if not any then for _, o in ipairs(done) do offer(o) end end
    end
    S.rev = S.rev + 1
    return true
end
-- walking into an available chunk opens it; with "choose a direction" the other ones close again
function S.enter(k)
    local g = S.grid
    if g.state[k] == S.OPEN and g.current ~= k then g.current = k; S.rev = S.rev + 1 end
    if g.state[k] ~= S.AVAIL then return false end
    if S.opt("UnlockPattern", 1) == 1 then
        local close = {}
        for o, s in pairs(g.state) do if s == S.AVAIL then table.insert(close, o) end end
        for _, o in ipairs(close) do g.state[o] = nil end
    end
    g.state[k] = S.OPEN
    g.current = k
    S.info(k).since = S.age()
    S.rev = S.rev + 1
    return true
end
function S.count(state) local n = 0; for _, s in pairs(S.grid.state) do if s == state then n = n + 1 end end return n end

-- ---------------------------------------------------------------- the border
-- One strip per straight run: { x1, y1, x2, y2 (not included), kind }. "wall": closed. "gate": you may walk through to a new chunk.
-- "back": the edge of the chunk being played, towards chunks already unlocked; it lies inside the chunk being played.
-- They lie on your side of the border. A hundred chunks give a few dozen strips, not thousands of markers.
local strips, stripsRev
function S.strips()
    if stripsRev == S.rev then return strips end
    local g, out = S.grid, {}
    local st, z, target = g.state, g.size, S.active()
    for _, d in ipairs(SIDES) do
        local dx, dy, runs = d[1], d[2], {}
        for k, s in pairs(st) do
            if s ~= S.AVAIL then
                local cx, cy = S.unkey(k)
                local o = st[S.key(cx + dx, cy + dy)]
                local kind = o == nil and "wall" or o == S.AVAIL and "gate" or k == target and "back"
                if kind then
                    local line, at = dx ~= 0 and cx or cy, dx ~= 0 and cy or cx
                    local id = kind .. line
                    if not runs[id] then runs[id] = { kind = kind, line = line, at = {} } end
                    table.insert(runs[id].at, at)
                end
            end
        end
        for _, r in pairs(runs) do
            table.sort(r.at)
            local a = 1
            for i = 1, #r.at do
                if r.at[i + 1] ~= r.at[i] + 1 then
                    local from, to = r.at[a] * z, (r.at[i] + 1) * z
                    local p = r.line * z + ((dx + dy > 0) and z - 1 or 0)
                    if dx ~= 0 then table.insert(out, { g.x0 + p, g.y0 + from, g.x0 + p + 1, g.y0 + to, r.kind })
                    else table.insert(out, { g.x0 + from, g.y0 + p, g.x0 + to, g.y0 + p + 1, r.kind }) end
                    a = i + 1
                end
            end
        end
    end
    strips, stripsRev = out, S.rev
    return out
end
