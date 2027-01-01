-- Engine test of The Chunkman Challenge: the game's script engine, a real player object and real sandbox options. The end of each
-- update (the game taking over "next"), the vehicle physics and the screen are stand-ins.
local w = getFileWriter("chunkman_test.txt", true, false)
local bad = 0
local function out(s) w:write(tostring(s) .. "\r\n") end
local function check(name, ok, extra) if not ok then bad = bad + 1 end; out((ok and "PASS " or "FAIL ") .. name .. (extra ~= nil and ("  " .. tostring(extra)) or "")) end
local PARTS = { purge = "rules", kills = "rules", time = "rules", hero = "rules", spawner = "rules", panel = "rules", upgrade = "rules", border = "draw", map = "draw", menu = "draw", vehicle = "draw", speed = "draw", ["challenge menu"] = "draw", ["other modes"] = "draw", ["map and options"] = "draw" }
local function section(name, f)
    if name ~= "setup" and (PARTS[name] or "foot") ~= PART then return end
    local t = getTimestampMs(); out("--- " .. name); local ok, e = pcall(f); out(string.format("    (%d ms)", getTimestampMs() - t)); if not ok then bad = bad + 1; out("FAIL " .. name .. " stopped: " .. tostring(e)) end
end
local S, me, npc, cell = Chunkman, nil, nil, nil
local said = {}
HaloTextHelper = { addGoodText = function(_, t) table.insert(said, "+" .. t) end, addBadText = function(_, t) table.insert(said, "-" .. t) end }
local function set(n, v) getSandboxOptions():set("Chunkman." .. n, v); getSandboxOptions():toLua() end
local function newPlayer(x, y)
    local desc, c = SurvivorDesc.new(), ImmutableColor.new(0.3, 0.2, 0.1, 1); local v = desc:getHumanVisual()
    v:setHairColor(c); v:setBeardColor(c); v:setNaturalHairColor(c); v:setNaturalBeardColor(c); v:setSkinTextureName("MaleBody01")
    local p = IsoPlayer.new(nil, desc, 0, 0, 0); p:setX(x); p:setY(y); p:setZ(0); p:setCurrent(IsoGridSquare.new(cell, nil, math.floor(x), math.floor(y), 0))
    return p
end
-- one update as in the game: the step goes into "next", the event runs, then "next" becomes the position
local function step(p, dx, dy, push)
    p:setNextX(p:getX() + dx); p:setNextY(p:getY() + dy)
    S.onPlayerUpdate(p)
    p:setX(p:getNextX() + (push and push[1] or 0)); p:setY(p:getNextY() + (push and push[2] or 0))
end
local clock, zeds = 100, {}
getGameTime = function() return { getWorldAgeHours = function() return clock end } end
local function minutes(n) for _ = 1, n do clock = clock + 1 / 60; S.onMinute() end end
local function zed(x, y) return { getX = function() return x end, getY = function() return y end, isDead = function() return false end } end
local function put(x, y) me:setX(x); me:setY(y) end
local function k(cx, cy) return S.key(cx, cy) end

-- as in a world started from the Challenge menu
function challengeWorld(kind) getWorld():setGameMode("Sandbox"); S.mark(S.entries[kind or 1]) end
-- and one from versions 0.3 to 0.5
function oldWorld(kind) doChallenge(S.entries[kind or 1]); S.entries[kind or 1].OnInitWorld(); getSandboxOptions():set("Chunkman.Enabled", true) end

section("setup", function()
    cell = IsoCell.new(10, 10)
    S.sound = function() end                                                    -- no sound card here
    getCell = function() return { getZombieList = function() return { size = function() return #zeds end, get = function(_, i) return zeds[i + 1] end } end, getGridSquare = function(_, x, y) return SQUARE and SQUARE(x, y) or nil end } end
    me, npc = newPlayer(10000.5, 10000.5), newPlayer(10000.5, 10000.5)
    getSpecificPlayer = function(n) if n == 0 then return me end end
    check("sandbox options reach Lua", SandboxVars.Chunkman and SandboxVars.Chunkman.BoundarySize == 50 and SandboxVars.Chunkman.UnlockPattern == 1)
    check("just having the mod: off", not S.on() and SandboxVars.Chunkman.Enabled == false)
    oldWorld(); check("in a challenge world from version 0.5: on", S.on()); getSandboxOptions():resetToDefault(); getSandboxOptions():toLua()
    challengeWorld(); check("in a world from the Challenge menu: on", S.on())
    check("texts", getText("IGUI_Chunkman_Locked") ~= "IGUI_Chunkman_Locked", getText("IGUI_Chunkman_Locked"))
end)

section("grid", function()
    step(me, 0, 0)
    local g = me:getModData().Chunkman
    check("made around the start", g and g.x0 == 9950 and g.y0 == 9950 and g.size == 101)
    check("first and last tile in, next ones out", S.allowed(9950, 9950) and S.allowed(10050.99, 10050.99) and not S.allowed(9949.99, 10000) and not S.allowed(10051, 10000))
    for _, c in ipairs({ { 0, 0 }, { -200, 300 }, { 900, -900 } }) do local a, b = S.unkey(k(c[1], c[2])); check("key " .. c[1] .. "," .. c[2], a == c[1] and b == c[2]) end
end)

section("wall on foot", function()
    for _, d in ipairs({ { 1, 0, "east" }, { -1, 0, "west" }, { 0, 1, "south" }, { 0, -1, "north" } }) do
        put(10000.5, 10000.5)
        local inside = true
        for _ = 1, 2000 do step(me, d[1] * 0.09, d[2] * 0.09); inside = inside and S.allowed(me:getX(), me:getY()) end
        check("running " .. d[3] .. " never gets out", inside, string.format("stopped at %.2f, %.2f", me:getX(), me:getY()))
    end
    put(10050.9, 10000.5); for _ = 1, 100 do step(me, 0.05, 0.05) end
    check("slides along the wall", me:getX() < 10051 and math.abs(me:getY() - 10005.5) < 0.05, me:getY())
    put(10050.9, 10050.9); for _ = 1, 100 do step(me, 0.05, 0.05) end
    check("held in the corner", S.allowed(me:getX(), me:getY()))
    put(10050.9, 10000.5); step(me, -0.09, 0)
    check("walking away is free", math.abs(me:getX() - 10050.81) < 0.001, me:getX())
    put(10050.9, 10000.5); local worst = 0
    for _ = 1, 500 do step(me, 0.09, 0, { 0.06, 0 }); worst = math.max(worst, me:getX() - 10051) end
    check("shoved by zombies while running out: never more than one shove over", worst < 0.07, worst)
    check("says so, but not every update", #said >= 1 and #said < 5, #said .. " messages, " .. tostring(said[1]))
end)

section("only the player", function()
    npc:setX(10050.9); npc:setY(10000.5); npc:getModData().x = 1
    for _ = 1, 50 do step(npc, 0.09, 0) end
    check("a companion walks through", npc:getX() > 10055, npc:getX())
    check("and gets no grid", npc:getModData().Chunkman == nil and S.owner == me)
end)

section("outside anyway", function()
    put(10040.5, 10000.5); step(me, 0, 0)
    put(10052.5, 10000.5); step(me, 0, 0)
    check("a little out: pulled to the border", me:getX() < 10051 and me:getX() > 10050.9, me:getX())
    put(10040.5, 10000.5); step(me, 0, 0)
    put(10052.5, 10000.5)
    for _ = 1, 61 do S.onPlayerUpdate(me); me:setNextX(me:getX()) end          -- something solid in between: the pull has no effect
    check("stuck behind something: back to the last good place", math.abs(me:getX() - 10040.5) < 0.01, me:getX())
    put(12000, 12000); S.onPlayerUpdate(me)
    check("moved far away: back at once", math.abs(me:getX() - 10040.5) < 0.01 and math.abs(me:getY() - 10000.5) < 0.01)
end)

section("chunks", function()
    put(10000.5, 10000.5); S.newGrid(me); put(10040.5, 10000.5); step(me, 0, 0)
    local st = S.grid.state; local c = S.keyAt(me:getX(), me:getY())
    check("complete", S.complete(c) and st[c] == S.DONE and S.count(S.AVAIL) == 4)
    check("not twice", not S.complete(c))
    for _ = 1, 200 do step(me, 0.09, 0) end
    local e = S.keyAt(me:getX(), me:getY())
    check("walks through the gate and opens that chunk", e ~= c and st[e] == S.OPEN and S.grid.current == e, me:getX())
    check("one direction: the others close", S.count(S.AVAIL) == 0)
    for _ = 1, 400 do step(me, -0.09, 0) end
    check("may go back to the finished chunk", S.keyAt(me:getX(), me:getY()) == c)
    set("UnlockPattern", 2); S.complete(e)
    put(10000.5 + 101 + 48, 10000.5); for _ = 1, 100 do step(me, 0.09, 0) end
    check("all directions: the others stay", S.count(S.AVAIL) == 2, S.count(S.AVAIL))
    set("UnlockPattern", 1)
    put(10000.5, 10000.5)
    -- a ring of finished chunks around the last one
    S.newGrid(me); st = S.grid.state
    for a = -1, 1 do for b = -1, 1 do st[k(a, b)] = S.DONE end end
    st[k(0, 0)] = S.OPEN; S.complete(k(0, 0))
    check("no dead end", S.count(S.AVAIL) == 12, S.count(S.AVAIL))
end)

section("character", function()
    put(10000.5, 10000.5); S.newGrid(me); S.complete(k(0, 0)); local g = me:getModData().Chunkman
    S.owner, S.grid = nil, nil                                                  -- as after loading the save
    step(me, 0, 0)
    check("found again after loading", S.grid == g and S.count(S.DONE) == 1)
    local buf = ByteBuffer and ByteBuffer.allocate and ByteBuffer.allocate(65536)
    out("   (saved table: only numbers, " .. (buf and "buffer available" or "buffer not reachable from Lua") .. ")")
    local plain = true
    local function walk(t) for a, b in pairs(t) do local ta, tb = type(a), type(b); if ta ~= "string" and ta ~= "number" then plain = false end; if tb == "table" then walk(b) elseif tb ~= "number" and tb ~= "boolean" then plain = false end end end
    walk(g); check("holds only what the game can save", plain)
    local old = me; me = newPlayer(8000.5, 7000.5); step(me, 0, 0)
    check("a new character gets a new grid", S.owner == me and S.grid.x0 == 7950 and S.grid.y0 == 6950 and old:getModData().Chunkman == g)
    me = old; step(me, 0, 0); check("and the old one is untouched", S.grid == g)
end)

section("border", function()
    local function tiles(state)
        local seen, n, twice = {}, 0, 0
        for _, s in ipairs(S.strips()) do for x = s[1], s[3] - 1 do for y = s[2], s[4] - 1 do
            local t = x * 100000 + y; seen[t] = seen[t] or {}; if not seen[t][s[5]] then seen[t][s[5]] = true end
        end end end
        return seen
    end
    put(10000.5, 10000.5); S.newGrid(me); local st = S.grid.state
    check("one chunk: 4 strips", #S.strips() == 4, #S.strips())
    -- an uneven shape with a gate, compared tile by tile with the rule itself
    for _, c in ipairs({ { 1, 0 }, { 2, 0 }, { 2, 1 }, { 0, -1 }, { -1, -1 } }) do st[k(c[1], c[2])] = S.DONE end
    st[k(3, 1)] = S.AVAIL; S.rev = S.rev + 1
    local seen, wrong, n, blue = tiles(), 0, 0, 0
    for x = 9950 - 102, 9950 + 4 * 101 + 1 do for y = 9950 - 102, 9950 + 2 * 101 + 1 do
        local here, wall, gate, back = st[S.keyAt(x, y)], false, false, false
        if here and here ~= S.AVAIL then
            for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
                local o = st[S.keyAt(x + d[1], y + d[2])]
                if o == nil then wall = true elseif o == S.AVAIL then gate = true elseif here == S.OPEN and o == S.DONE then back = true end
            end
        end
        local t = seen[x * 100000 + y] or {}
        if (t.wall or false) ~= wall or (t.gate or false) ~= gate or (t.back or false) ~= back then wrong = wrong + 1 end
        if wall or gate or back then n = n + 1 end
        if back then blue = blue + 1 end
    end end
    check("strips cover exactly the border tiles", wrong == 0, n .. " tiles, " .. #S.strips() .. " strips, " .. wrong .. " wrong")
    check("blue only around the chunk being played", blue == 201, blue .. " tiles")          -- two sides of 101 sharing a corner
    local function backs() local t = {}; for _, s in ipairs(S.strips()) do if s[5] == "back" then table.insert(t, s[1] .. "," .. s[2] .. "-" .. s[3] .. "," .. s[4]) end end; table.sort(t); return table.concat(t, " ") end
    S.newGrid(me); check("first chunk: no blue", backs() == "")
    S.complete(k(0, 0)); check("completed, nothing being played: no blue", backs() == "")
    S.enter(k(1, 0)); check("next chunk entered: blue on its near side", backs() == "10051,9950-10052,10051", backs())
    S.complete(k(1, 0)); check("that one completed: blue gone", backs() == "")
    S.enter(k(1, 1)); check("turned a corner: blue on the new chunk only", backs() == "10051,10051-10152,10052", backs())
    S.enter(k(0, 0)); check("walking back into an old chunk: blue stays", backs() == "10051,10051-10152,10052" and S.active() == k(1, 1))
    set("UnlockPattern", 2); S.newGrid(me); S.complete(k(0, 0)); S.enter(k(1, 0)); S.enter(k(-1, 0)); local west = backs(); S.enter(k(1, 0))
    check("several open chunks: blue follows the one you play", west == "9949,9950-9950,10051" and backs() == "10051,9950-10052,10051", west .. " / " .. backs()); set("UnlockPattern", 1)
    local colours, draw = {}, addAreaHighlightForPlayer; put(10060.5, 10000.5)
    addAreaHighlightForPlayer = function(_, _, _, _, _, _, r, g, b, a) for _, v in ipairs({ r, g, b, a }) do if type(v) ~= "number" then colours.bad = true end end; if b > 0.9 and r < 0.3 then colours.blue = true end end
    S.drawBorder(); addAreaHighlightForPlayer = draw; check("and it is drawn in blue", colours.blue and not colours.bad)
    put(10000.5, 10000.5); S.newGrid(me)
    local calls, real = 0, addAreaHighlightForPlayer
    check("the game has the drawing call", real ~= nil)
    addAreaHighlightForPlayer = function() calls = calls + 1 end
    put(10000.5, 10000.5); S.drawBorder(); local near = calls
    set("ShowBorder", false); calls = 0; S.drawBorder(); check("drawn near the player, and can be turned off", near > 0 and near <= #S.strips() and calls == 0, near)
    set("ShowBorder", true); addAreaHighlightForPlayer = real
end)

section("map", function()
    local n, badArgs, blue = 0, 0, 0
    put(10000.5, 10000.5); S.newGrid(me); S.complete(k(0, 0)); S.enter(k(1, 0))       -- 2 chunks, 6 strips of red and 1 of blue
    local ui = { width = 1920, height = 1080, drawPolygon = function(_, _, ...) n = n + 1; local a = { ... }; if a[11] and a[11] > 0.9 and a[12] == 0.9 then blue = blue + 1 end; for _, v in ipairs({ ... }) do if type(v) ~= "number" or v ~= v then badArgs = badArgs + 1 end end end }
    local function at(scale, iso) return { worldToUIX = function(_, x, y) x, y = x - 10000, y - 10000; return 960 + (iso and (x - y) or x) * scale end, worldToUIY = function(_, x, y) x, y = x - 10000, y - 10000; return 540 + (iso and (x + y) / 2 or y) * scale end } end
    for _, iso in ipairs({ false, true }) do
        ui.mapAPI = at(0.5, iso); n, blue = 0, 0; S.drawMap(ui); check("draws chunks and border, one blue line" .. (iso and " (tilted map)" or ""), n == 2 + #S.strips() and blue == 1 and badArgs == 0, n .. " shapes, " .. blue .. " blue")
    end
    ui.mapAPI = { worldToUIX = function(_, x) return x + 1e6 end, worldToUIY = function(_, _, y) return y end }; n = 0; S.drawMap(ui); check("nothing when off screen", n == 0)
    check("the map's own function is wrapped", ISWorldMap.prerender ~= nil and ISUIElement.drawPolygon ~= nil)
end)

section("menu", function()
    put(10000.5, 10000.5); S.newGrid(me); step(me, 0, 0)
    local opts = {}
    local sub = { addOption = function(_, t, target, f) local o = { name = t, f = f }; table.insert(opts, o); return o end }
    local keep = ISContextMenu; ISContextMenu = { getNew = function() return sub end }
    S.menu(0, { addOption = function(_, t) return {} end, addSubMenu = function() end }, {}, false)
    ISContextMenu = keep
    check("normally one entry: the panel", #opts == 1, opts[1] and opts[1].name)
    opts[1].f(); check("hides the panel", S.grid.hudOff and not S.hudWanted()); opts[1].f(); check("shows it again", S.hudWanted())
    set("TestMenu", true); opts = {}; ISContextMenu = { getNew = function() return sub end }
    S.menu(0, { addOption = function(_, t) return {} end, addSubMenu = function() end }, {}, false); ISContextMenu = keep
    check("with the test option five", #opts == 5 and not opts[2].notAvailable, opts[5] and opts[5].name)
    opts[2].f(); check("completes the chunk", S.count(S.DONE) == 1 and S.count(S.AVAIL) == 4)
    opts[5].f(); check("starts over as Zero to Hero", S.count(S.DONE) == 0 and S.count(S.OPEN) == 1 and S.grid.type == S.HERO)
    set("TestMenu", false)
end)

section("challenge menu", function()
    ChallengeList = {}; triggerEvent("OnChallengeQuery")
    local ours, names, others = {}, {}, 0
    for _, c in ipairs(ChallengeList) do if S.entries[c.kind] == c then table.insert(ours, c); table.insert(names, c.name) else others = others + 1; if string.find(c.name, "Challenge_", 1, true) then others = -99 end end end
    check("three entries, beside the game's own", #ours == 3 and others >= 6, table.concat(names, " | ") .. ", " .. others .. " others")
    check("names and short texts", names[1] == "Chunkman: Purge" and names[3] == "Chunkman: Zero to Hero" and #ours[1].description < 165 and string.find(ours[1].description, "The Chunkman Challenge", 1, true) == 1)
    check("the pictures are there", getTexture == nil or (fileExists(ours[1].image) and fileExists(ours[1].preview)))
    local o = getSandboxOptions()
    for kind, c in ipairs(ours) do
        o:resetToDefault(); o:toLua(); doChallenge(c); c.OnInitWorld(); o:resetToDefault(); o:updateFromLua(); o:toLua()             -- as the game does for a new world
        local day, size = SandboxVars.DayLength, SandboxVars.Chunkman.BoundarySize
        put(10000.5, 10000.5); S.owner, S.grid = nil, nil; me:getModData().Chunkman = nil; step(me, 0, 0)
        check(c.name .. " starts that challenge", SandboxVars.Chunkman.ChallengeType == kind and S.grid.type == kind and size == 50 and day == 4, S.grid.type)
    end
    -- any of the three may be picked when a save is loaded: the game then reads the saved settings back
    set("ChallengeType", 2); local saved = o:newCopy(); ours[1].OnInitWorld(); o:copyValuesFrom(saved); o:toLua(); check("a loaded save keeps its own challenge", SandboxVars.Chunkman.ChallengeType == 2)
    o:resetToDefault(); o:toLua()
    doChallenge(ours[2])
    check("the game knows the mode the saves go under", tostring(getCore():getGameMode()) == "Challenges" and getCore():isChallenge() and getCore():getChallengeID() == "ChunkmanTime", tostring(getCore():getGameMode()))
    doChallenge({ id = "x", gameMode = "Some Mod", world = "Muldraugh, KY" }); check("a name of our own would be lost (why ours is the game's)", getCore():getGameMode() == nil, tostring(getCore():getGameMode())); doChallenge(ours[2])
    local r = ChallengeData.getSpawnRegion(); local list = r and r[1].points.unemployed; local bad, towns = 0, {}
    for _, q in ipairs(list) do if type(q.posX) ~= "number" or type(q.posY) ~= "number" or type(q.posZ) ~= "number" then bad = bad + 1 end
        towns[q.posY < 6300 and "Riverside" or q.posY < 7500 and "West Point" or q.posX < 9000 and "Rosewood" or "Muldraugh"] = true end
    check("starts in one of four towns", #r == 1 and #list >= 60 and bad == 0 and towns.Riverside and towns["West Point"] and towns.Rosewood and towns.Muldraugh, #list .. " places")
    local text, pages = nil, 0
    local screen = { viewDimensions = { previewWidth = 1400.7, previewHeight = 480.2 }, richText = { paginate = function() pages = pages + 1 end }, selectedItem = { data = { challenge = ours[1], thumb = ours[1].image } } }
    NewGameScreen.updatePreview(screen); text = screen.richText.text
    check("our picture in the large preview", text == " <IMAGECENTRE:media/textures/Chunkman/preview.png,1400,480> " and pages == 1, text)
    screen.selectedItem.data = { thumb = "a.png", video = "Apocalypse.bik" }; NewGameScreen.updatePreview(screen); check("videos for the others", string.find(screen.richText.text, "VIDEOCENTRE:Apocalypse.bik", 1, true) ~= nil and pages == 2)
    challengeWorld()
end)

section("other modes", function()
    local o = getSandboxOptions(); local index = 0
    for i = 0, o:getNumOptions() - 1 do local x = o:getOptionByIndex(i); local n = x:asConfigOption():getName(); if string.find(n, "Chunkman.", 1, true) == 1 then index = index + 1; if (x:getPageName() == nil) ~= (n == "Chunkman.Enabled" or n == "Chunkman.Started" or n == "Chunkman.ChallengeType") then index = -99 end end end
    check("settings on our page, except the three the menu decides", index == 17, index)
    for _, mode in ipairs({ "Sandbox", "Apocalypse", "In The Woods", "Some Mod" }) do for _, saved in ipairs({ false, true }) do       -- true: made with version 0.3
        o:resetToDefault(); o:set("Chunkman.Enabled", saved); o:toLua(); getWorld():setGameMode(mode)
        put(10000.5, 10000.5); S.owner, S.grid = nil, nil; me:getModData().Chunkman = nil; said = {}
        for _ = 1, 1000 do step(me, 0.09, 0) end
        minutes(3); S.onZombieDead(zed(10001, 10001)); me:LevelPerk(Perks.Woodwork); S.syncHud()
        local drawn, real = 0, addAreaHighlightForPlayer; addAreaHighlightForPlayer = function() drawn = drawn + 1 end; S.drawBorder(); addAreaHighlightForPlayer = real
        local entries = 0; S.menu(0, { addOption = function() entries = entries + 1; return {} end, addSubMenu = function() entries = entries + 1 end }, {}, false)
        check(mode .. (saved and ", old save" or "") .. ": no wall, chunks, border, panel, menu or messages", me:getX() > 10085 and me:getModData().Chunkman == nil and S.grid == nil and drawn == 0 and entries == 0 and not S.hudWanted() and #said == 0, string.format("walked to %.0f", me:getX()))
    end end
    -- an old save in another mode, with chunks already in it: left alone as well
    oldWorld(); put(10000.5, 10000.5); S.newGrid(me); S.complete(k(0, 0)); getWorld():setGameMode("Sandbox"); for _ = 1, 3000 do step(me, 0, 0.09) end
    check("an old Sandbox save with chunks: free to go", me:getY() > 10260 and not S.hudWanted(), me:getY())
    o:resetToDefault(); o:toLua(); doChallenge({ id = "x", gameMode = "Challenges", world = "Muldraugh, KY" }); check("another mod's challenge under the same mode: off", not S.on())
    o:resetToDefault(); o:toLua(); oldWorld(2); o:updateFromLua(); local saved = o:newCopy(); o:resetToDefault(); o:toLua(); S.entries[1].OnInitWorld(); o:copyValuesFrom(saved); o:toLua()
    check("a challenge save from version 0.5 loaded again: on, same challenge", S.on() and SandboxVars.Chunkman.ChallengeType == 2)
    o:resetToDefault(); o:toLua(); challengeWorld()
end)

section("map and options", function()
    local o, shown, main = getSandboxOptions(), nil, MainScreen.instance
    local function screen(name, class) return setmetatable({ name = name, setVisible = function(self, v) if v then shown = name end end }, { __index = class }) end
    local function button(what) return { internal = what } end
    local function box(text) return { getText = function(b) return b.text end, setText = function(b, t) b.text = t end, getInternalText = function(b) return b.text end, text = text } end
    o:resetToDefault(); o:toLua()
    -- the game's own screens, without their drawing: the code behind the buttons is the real one
    local maps = screen("map", MapSpawnSelect); maps.textEntry, maps.seedTextBox = box("2027-01-01_00-00-00"), box("seed")
    maps.fillList = function(self) self.listbox = { selected = 1, items = {} }; for _, r in ipairs(self:getSpawnRegions()) do table.insert(self.listbox.items, { item = { name = r.name, region = r } }) end end
    local sand = setmetatable({ presets = { { name = "Apocalypse" } }, presetList = { selected = 1 } }, { __index = SandboxOptionsScreen })
    local base = ISPanelJoypad.setVisible; ISPanelJoypad.setVisible = function(self, v) if self == sand then if v then shown = "options" end else base(self, v) end end
    sand.listbox = setmetatable({ items = {}, count = 0, selected = 1, itemheight = 20, getScrollHeight = function() return 0 end, setScrollHeight = function() end }, { __index = ISScrollingListBox })
    sand.onMouseDownListbox = function(self, item) self.currentPanel = item.panel end
    for _, page in ipairs(ServerSettingsScreen.getSandboxSettingsTable()) do sand.listbox:addItem(page.name, { page = page, panel = { title = page.name } }) end
    local pages = #sand.listbox.items; sand:onMouseDownListbox(sand.listbox.items[1].item); local firstPage = sand.listbox.items[1].text
    sand.controls = { ["Chunkman.BoundarySize"] = box("30"), ["Chunkman.UnlockPattern"] = { selected = 2 }, ["Zombies"] = { selected = 2 } }
    local function ourPage() for i, v in ipairs(sand.listbox.items) do if v.text == "The Chunkman Challenge" then return i end end end
    check("the page of settings exists, with its name", ourPage() ~= nil and #sand.listbox.items[ourPage()].item.page.settings == 14, pages .. " pages")
    MainScreen.instance = { setDefaultSandboxVars = MainScreen.setDefaultSandboxVars, charCreationProfession = screen("character"), sandOptions = sand }
    local keepMap, keepWorld = MapSpawnSelect.instance, WorldSelect.instance
    MapSpawnSelect.instance, WorldSelect.instance = maps, { hasChoices = function() return false end }
    local new = { setVisible = function() end, updatePreview = function() end }
    local active = ActiveMods.getById("currentGame"); active:setModActive("ChunkmanChallenge", true); active:setModActive("RavenCreekB42", true)
    local raven = getModInfoByID("RavenCreekB42") ~= nil
    local function choose(data) new.selectedItem = { data = data }; NewGameScreen.clickPlay(new) end

    choose({ mode = "Sandbox" }); check("plain Sandbox: map first, no mark", shown == "map" and not S.on())
    sand:setVisible(true); check("and our page is not there", ourPage() == nil and #sand.listbox.items == pages - 1)
    for kind, c in ipairs(S.entries) do
        local item = { mode = c.name, challenge = c }; choose(item)
        check(c.name .. ": map first", shown == "map" and new.selectedItem.data == item and not getCore():isChallenge() and tostring(getWorld():getGameMode()) == "Sandbox" and MainScreen.instance.createWorld == true)
        local names = {}; for _, v in ipairs(maps.listbox.items) do names[v.item.name] = true; if v.item.name == "Test Town" then maps.listbox.selected = _ end end
        if kind == 1 then check("the game's towns and the added map", names["Muldraugh, KY"] and names["West Point, KY"] and names["Rosewood, KY"] and names["Riverside, KY"] and names["Test Town"], #maps.listbox.items .. " places")
            if raven then check("Raven Creek is there, with its starting places", names["Raven Creek B42"] ~= nil); active:setModActive("RavenCreekB42", false); choose(item); local still = false; for _, v in ipairs(maps.listbox.items) do still = still or v.item.name == "Raven Creek B42" end
                check("and gone when its mod is off", not still) else out("   Raven Creek is not on this computer: not tested") end
            for i, v in ipairs(maps.listbox.items) do if v.item.name == "Test Town" then maps.listbox.selected = i end end
        end
        local save = maps.textEntry.text; check("name of the save", string.find(save, S.SAVE[kind], 1, true) == 1 and sanitizeWorldName(save) == save, save)
        maps:onOptionMouseDown(button("NEXT")); check("then the options, our page on top and open", shown == "options" and ourPage() == 1 and sand.listbox.selected == 1 and sand.currentPanel == sand.listbox.items[1].item.panel and #sand.listbox.items == pages and maps.selectedRegion.name == "Test Town")
        sand:onOptionMouseDown(button("BACK")); check("back to the map", shown == "map"); maps:onOptionMouseDown(button("NEXT"))
        sand:onOptionMouseDown(button("PLAY"))
        local v = SandboxVars.Chunkman; check("then the character, with the settings chosen", shown == "character" and S.on() and v.ChallengeType == kind and v.BoundarySize == 30 and v.UnlockPattern == 2 and SandboxVars.Zombies == 2)
        o:resetToDefault(); o:updateFromLua(); o:toLua()                                                     -- as the game does for a new world
        put(3000.5, 11000.5); S.owner, S.grid = nil, nil; me:getModData().Chunkman = nil; step(me, 0, 0)
        check("the world plays by them", S.on() and S.grid.size == 61 and S.grid.type == kind and S.grid.x0 == 2970)
        local saved = o:newCopy(); MainScreen:setDefaultSandboxVars(); getWorld():setGameMode("Sandbox"); local off = S.on(); o:copyValuesFrom(saved); o:toLua()
        check("loaded again: on, same challenge", not off and S.on() and SandboxVars.Chunkman.ChallengeType == kind and SandboxVars.Chunkman.BoundarySize == 30)
    end
    sand.listbox.selected = 3; sand:setVisible(true); check("coming back from the character: same page open", sand.listbox.selected == 3)
    choose({ mode = "Sandbox" }); maps:onOptionMouseDown(button("NEXT")); sand:onOptionMouseDown(button("PLAY"))
    check("plain Sandbox right after: off, no page, usual name", not S.on() and ourPage() == nil and sand.currentPanel.title == firstPage and string.find(maps.textEntry.text, "Chunkman_", 1, true) == nil)
    MainScreen.instance, MapSpawnSelect.instance, WorldSelect.instance, ISPanelJoypad.setVisible = main, keepMap, keepWorld, base
    o:resetToDefault(); o:toLua(); challengeWorld(); put(10000.5, 10000.5); S.newGrid(me)
end)

section("vehicle", function()
    local index = __classmetatables and __classmetatables[BaseVehicle.class] and __classmetatables[BaseVehicle.class].__index
    if index then
        local miss = {}
        for _, m in ipairs({ "getWorldPos", "getWorldTransform", "setWorldTransform", "getLinearVelocity", "setForceBrake" }) do if not index[m] then table.insert(miss, m) end end
        check("the game's vehicles have the five calls used", #miss == 0, table.concat(miss, " "))
    else out("   (vehicle class not reachable from Lua)") end
    -- stand-in physics at 60 updates a second: the pedal is held down; braking as weak as 5 m/s2; being put back does not stop the wheels
    local function drive(x, y, dx, dy, speed, seconds, keepRide)
        local v = { x = x, y = y, s = speed, brake = 0, put = 0, braked = 0 }
        local saved = {}
        v.getWorldPos = function(_, _, _, _, p) p:set(v.x, v.y, 0); return p end
        v.getWorldTransform = function(_, t) saved[t] = { v.x, v.y }; return t end
        v.setWorldTransform = function(_, t) v.x, v.y = saved[t][1], saved[t][2]; v.put = v.put + 1; v.hit = v.hit or v.s end
        v.getLinearVelocity = function(_, p) p:set(dx * v.s, 0, dy * v.s); return p end
        v.setForceBrake = function() v.brake = 60 end
        local far, start = 0, S.outside(x, y, 2)
        for _ = 1, seconds * 60 do
            if v.brake > 0 then v.brake = v.brake - 1; v.braked = v.braked + 1; v.s = math.max(0, v.s - 5 / 60) else v.s = math.min(40, v.s + 4 / 60) end
            v.x, v.y = v.x + dx * v.s / 60, v.y + dy * v.s / 60
            S.holdVehicle(me, v)
            far = math.max(far, S.outside(v.x, v.y, 2))
        end
        return v, far, start
    end
    put(10000.5, 10000.5); S.newGrid(me)
    for _, kmh in ipairs({ 20, 60, 100, 140 }) do
        local v, far = drive(9960, 10000, 1, 0, kmh / 3.6, 20)
        check("east at " .. kmh .. " km/h with the pedal down: stays in", far <= 0.01 and v.x < 10049.01, string.format("centre at %.2f, reached the wall at %.0f km/h", v.x, (v.hit or 0) * 3.6))
    end
    local v, far = drive(10000, 10000, 0.6, 0.8, 25, 20); check("at an angle", far <= 0.01, string.format("%.1f, %.1f", v.x, v.y))
    v = drive(9990, 10000, 1, 0, 5, 1); check("free in the middle", v.braked == 0 and v.put == 0 and v.x > 9995, v.x)
    local _, f2, s2 = drive(10050.5, 10000, 1, 0, 0, 5); check("parked across the border: not further out", f2 <= s2 + 0.02, string.format("%.2f -> %.2f", s2, f2))
    v = drive(10050.5, 10000, -1, 0, 0, 5); check("but it can drive in", v.x < 10040 and v.put == 0, v.x)
    S.complete(k(0, 0)); v = drive(10000, 10000, 1, 0, 15, 4); check("through a gate without braking", v.put == 0 and v.x > 10051, v.x)
end)

-- ---------------------------------------------------------------- the challenges
local function start(kind) zeds = {}; SQUARE = nil; put(10000.5, 10000.5); S.newGrid(me, kind); step(me, 0, 0); said = {} end
local function east() put(10049.5, 10000.5); for _ = 1, 40 do step(me, 0.09, 0) end end
local function bottles() return me:getInventory():getCountType("WaterBottle") end

section("purge", function()
    for _, c in ipairs({ { 270, 1, 30 }, { 9, 1, 5 }, { 270, 2, 60 } }) do
        start(S.PURGE); set("KillMultiplier", c[2]); for i = 1, c[1] do zeds[i] = zed(0, 0) end
        minutes(1); check(c[1] .. " zombies, x" .. c[2], S.info(k(0, 0)).target == c[3], S.info(k(0, 0)).target)
    end
    set("KillMultiplier", 1); set("BoundarySize", 25); start(S.PURGE); for i = 1, 900 do zeds[i] = zed(0, 0) end
    minutes(1); check("a quarter of the area, a quarter of the kills", S.info(k(0, 0)).target == 25, S.info(k(0, 0)).target); set("BoundarySize", 50)
    start(S.PURGE); local before = bottles()
    for _ = 1, 3 do S.onZombieDead(zed(10001, 10001)) end
    minutes(1); check("kills before the target is set count", S.info(k(0, 0)).kills == 3 and S.info(k(0, 0)).target == 5)
    local z = zed(10001, 10001); S.onZombieDead(z); S.onZombieDead(z); check("the same zombie counts once", S.info(k(0, 0)).kills == 4)
    S.onZombieDead(zed(1, 1))
    check("done at the target: neighbours open, one bottle", S.grid.state[k(0, 0)] == S.DONE and S.count(S.AVAIL) == 4 and bottles() == before + 1, bottles() - before)
    S.onZombieDead(zed(10001, 10001)); check("kills in a completed chunk do nothing", S.count(S.AVAIL) == 4)
    east(); S.onZombieDead(zed(10060, 10000)); check("the next chunk counts from zero", S.active() == k(1, 0) and S.info(k(1, 0)).kills == 1)
    start(S.PURGE); for _ = 1, 9 do S.onZombieDead(zed(10001, 10001)) end; minutes(1); check("more kills than needed before it is set: done", S.grid.state[k(0, 0)] == S.DONE)
end)

section("kills", function()
    -- you in a completed chunk or the open one, the zombie in the open one or elsewhere
    local want = { { 1, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 }, { 1, 1, 1 } }
    for rule = 1, 4 do
        set("KillRule", rule); local got = {}
        for n, c in ipairs({ { 10060, 10000 }, { 10000, 10060 }, { 10000, 10000 } }) do
            start(S.PURGE); S.complete(k(0, 0)); east(); put(c[1], 10000.5); step(me, 0, 0)
            S.onZombieDead(zed(c[2], 10000)); got[n] = S.info(k(1, 0)).kills
        end
        check("rule " .. rule .. " (only you, only the zombie, neither)", got[1] == want[rule][1] and got[2] == want[rule][2] and got[3] == want[rule][3], table.concat(got, " "))
    end
    set("KillRule", 1)
end)

section("time", function()
    start(S.TIME); minutes(1); local first = S.info(k(0, 0)).hours
    minutes(60); check("an hour in the chunk is an hour", math.abs(S.info(k(0, 0)).hours - first - 1) < 0.001, S.info(k(0, 0)).hours)
    clock = clock + 500; S.onMinute(); check("a big jump of the clock adds an hour at most", S.info(k(0, 0)).hours < 2.1)
    minutes(60 * 11); check("done after 12 hours", S.grid.state[k(0, 0)] == S.DONE)
    east(); put(10000.5, 10000.5); step(me, 0, 0); minutes(180)
    check("time in the completed chunk does not count", S.info(k(1, 0)).hours == 0, S.info(k(1, 0)).hours)
    put(10060.5, 10000.5); step(me, 0, 0); minutes(1); check("and is not added when you come back", S.info(k(1, 0)).hours < 0.02, S.info(k(1, 0)).hours)
    set("TimeAnyChunk", true); put(10000.5, 10000.5); step(me, 0, 0); minutes(60)
    check("with the option it counts", S.info(k(1, 0)).hours > 0.99); set("TimeAnyChunk", false)
end)

section("hero", function()
    start(S.HERO); local g = S.grid
    local n = 0; for _ in pairs(g.best) do n = n + 1 end
    check("skills found, without headings", n > 20 and g.best.Agility == nil and g.best.Woodwork ~= nil, n .. " skills")
    minutes(5); check("starting levels give nothing", g.credits == 0 and g.state[k(0, 0)] == S.OPEN)
    npc:LevelPerk(Perks.Woodwork); check("a companion's level gives nothing", g.credits == 0 and g.state[k(0, 0)] == S.OPEN)
    me:LevelPerk(Perks.Woodwork)
    check("the first level completes the first chunk at once", g.state[k(0, 0)] == S.DONE and g.credits == 0)
    me:LevelPerk(Perks.Woodwork); me:LevelPerk(Perks.Cooking); check("further levels are banked", g.credits == 2, g.credits)
    east(); minutes(55); check("not in the first hour of a new chunk", g.state[k(1, 0)] == S.OPEN and g.credits == 2)
    minutes(6); check("after an hour, for one level", g.state[k(1, 0)] == S.DONE and g.credits == 1, g.credits)
    me:LoseLevel(Perks.Cooking); me:LevelPerk(Perks.Cooking); check("a level lost and gained again gives nothing", g.credits == 1, g.credits)
    local c = g.credits; for _ = 1, 9 do me:LevelPerk(Perks.Cooking) end
    check("levels 2 to 9 give 8, level 10 none", me:getPerkLevel(Perks.Cooking) == 10 and g.credits == c + 8, g.credits - c)
    local list = PerkFactory.PerkList
    for i = 0, list:size() - 1 do local p = list:get(i); if p:getParent() ~= Perks.None then while me:getPerkLevel(p) < 10 do me:LevelPerk(p) end end end
    check("all skills at 10: free", g.free == true)
    put(10000.5, 10000.5); for _ = 1, 100 do step(me, 0, -1) end; check("and the wall is gone", me:getY() < 9910, me:getY())
end)

section("spawner", function()
    local noise, added = {}, {}
    addSound = function(_, x, y, _, r) table.insert(noise, { x, y, r }) end
    addZombiesInOutfit = function(x, y) table.insert(added, { x, y }) end
    local function open() SQUARE = function() return { isFree = function() return true end, isWaterSquare = function() return false end, isOutside = function() return true end, isCanSee = function() return false end } end end
    start(S.PURGE); open(); zeds = { zed(10000, 10010) }; minutes(30); check("zombies enough: quiet", #noise == 0 and #added == 0)
    zeds = { zed(10200, 10000) }; minutes(9)
    check("none inside: noise from the centre, further each time", #noise == 9 and #added == 0 and noise[1][1] == 10000 and noise[9][3] > noise[1][3], noise[1][3] .. " to " .. noise[9][3] .. " tiles")
    minutes(1); check("after ten minutes one is added", #added == 1)
    minutes(20); local out3, in4 = true, nil
    for i = 1, 3 do if S.allowed(added[i][1], added[i][2]) then out3 = false end end
    check("the first three outside the border", #added == 3 and out3)
    minutes(10); check("then inside, not next to you", #added == 4 and S.allowed(added[4][1], added[4][2]) and (added[4][1] - 10000.5) ^ 2 + (added[4][2] - 10000.5) ^ 2 > 100)
    noise, added = {}, {}; local x = 10200
    for _ = 1, 20 do x = x - 3; zeds = { zed(x, 10000) }; minutes(1) end
    check("one on its way: no more noise, nothing added", #noise <= 1 and #added == 0, #noise)
    start(S.PURGE); open(); noise, added = {}, {}; minutes(1); check("no zombie loaded at all: added at once", #added == 1)
    start(S.PURGE); open(); S.complete(k(0, 0)); noise, added = {}, {}; minutes(20); check("quiet once completed", #added == 0 and #noise == 0)
    east(); minutes(59); check("an hour of peace in a new chunk", #added == 0); minutes(2); check("then it starts", #added >= 1)
    start(S.TIME); open(); noise, added = {}, {}; minutes(20); check("not in Time", #added == 0)
    set("SpawnerAlways", true); minutes(1); check("unless asked for", #added == 1); set("SpawnerAlways", false)
    set("MinZombies", 0); start(S.PURGE); open(); noise, added = {}, {}; minutes(20); check("0 turns it off", #added == 0 and #noise == 0); set("MinZombies", 1)
end)

section("panel", function()
    local function show(name, want) local a, b, c, d = S.hudText(); check(name, b == want and type(d) == "number", a .. " | " .. tostring(b) .. " | " .. tostring(c) .. " | " .. tostring(d)) end
    me = newPlayer(10000.5, 10000.5)                                            -- the last one has mastered everything
    start(S.PURGE); show("counting", getText("IGUI_Chunkman_Counting"))
    minutes(1); S.onZombieDead(zed(10001, 10001)); show("kills", "Kills: 1 / 5")
    S.finish(k(0, 0)); show("completed", getText("IGUI_Chunkman_Next"))
    start(S.TIME); S.info(k(0, 0)).hours = 3.26; show("time", "Time: 3.3 / 12 h")
    start(S.HERO); show("first chunk", getText("IGUI_Chunkman_NeedLevel")); S.complete(k(0, 0)); east(); minutes(15); show("settling in", "Settling in: 45 min")
    S.syncHud(); local h = ChunkmanHud:new(1, 1, 180, 60); h.at = 0; h:refresh(); check("panel fits its text", h.width >= 180 and h.height > 50, h.width .. " x " .. h.height)
end)

section("upgrade", function()
    local g = S.newGrid(me); g.version, g.type, g.info, g.credits, g.best = 1, nil, nil, nil, nil; g.state[k(1, 0)] = S.DONE       -- as saved by version 0.1
    S.owner, S.grid = nil, nil; step(me, 0, 0); minutes(1)
    check("a grid from version 0.1 goes on", S.grid == g and g.version == 2 and g.type == S.PURGE and g.state[k(1, 0)] == S.DONE and S.info(k(0, 0)).target == 5)
end)

section("speed", function()    put(10000.5, 10000.5); S.newGrid(me); local st = S.grid.state
    for i = 0, 99 do st[k(i % 10, math.floor(i / 10))] = S.DONE end; S.rev = S.rev + 1
    local function ms(n, f) local t = getTimestampMs(); for _ = 1, n do f() end; return (getTimestampMs() - t) / n end
    out(string.format("   100 chunks: %d strips, worked out in %.2f ms", #S.strips(), ms(50, function() S.rev = S.rev + 1; S.strips() end)))
    put(10000.5, 10000.5); local wall = ms(20000, function() S.onPlayerUpdate(me) end)
    local keep = addAreaHighlightForPlayer; addAreaHighlightForPlayer = function() end
    local border = ms(20000, S.drawBorder); addAreaHighlightForPlayer = keep
    for i = 1, 500 do zeds[i] = zed(10000 + i, 10000) end; S.newGrid(me, S.PURGE); local minute = ms(200, function() clock = clock + 1 / 60; S.onMinute() end)
    check("a game minute with 500 zombies under 5 ms", minute < 5, string.format("%.2f ms", minute)); zeds = {}
    check("wall and border well under 0.1 ms a frame", wall + border < 0.1, string.format("wall %.4f ms, border %.4f ms", wall, border))
end)

out(bad == 0 and "ALL PASSED" or (bad .. " FAILED"))
w:close()
