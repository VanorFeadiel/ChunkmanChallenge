-- The Chunkman Challenge: its three entries in the game's Challenge menu. They start a world with the game's default settings in a
-- random house of one of the four classic towns. The challenge runs only in worlds started here: see S.on.
require "Chunkman_Core"
require "OptionScreens/ChallengeList"
require "OptionScreens/NewGameScreen"
local S = Chunkman

-- The game only knows its own game modes: with any other name here the saves would end up in a folder called "null" and not be
-- recognized as a challenge when loaded. All three share S.GAME_MODE; which challenge it is, is in the save's sandbox settings.
S.TOWNS = { "Muldraugh, KY", "West Point, KY", "Riverside, KY", "Rosewood, KY" }

-- every starting place the game has in those towns, whatever the occupation
local places
function S.startingPlaces()
    if places then return places end
    local found = {}
    for _, town in ipairs(S.TOWNS) do
        local seen = {}
        for _, list in pairs(SpawnRegionMgr.loadSpawnPointsFile("media/maps/" .. town .. "/spawnpoints.lua") or {}) do
            for _, p in ipairs(list) do
                local id = tostring(p.posX) .. "," .. tostring(p.posY)
                if p.posX and not p.worldX and not seen[id] then seen[id] = true; table.insert(found, { posX = p.posX, posY = p.posY, posZ = p.posZ or 0 }) end
            end
        end
    end
    if #found == 0 then found = { { posX = 10770, posY = 10271, posZ = 0 } } end
    places = found
    return places
end

S.entries = {}
for kind, id in ipairs({ "ChunkmanPurge", "ChunkmanTime", "ChunkmanHero" }) do
    local c = { id = id, kind = kind, gameMode = S.GAME_MODE, world = "Muldraugh, KY", x = 10770, y = 10271, z = 0 }
    c.image = "media/textures/Chunkman/challenge.png"
    c.preview = "media/textures/Chunkman/preview.png"
    function c.getSpawnRegion() return { { name = c.name, points = { unemployed = S.startingPlaces() } } } end
    -- for a save that is loaded, the game puts the saved settings back right after this
    function c.OnInitWorld()
        SandboxVars.Chunkman = SandboxVars.Chunkman or {}
        SandboxVars.Chunkman.Enabled = true
        SandboxVars.Chunkman.ChallengeType = kind
    end
    function c.AddPlayer(playerNum, player) end
    function c.RemovePlayer(player) end
    function c.Render() end
    S.entries[kind] = c
end
Events.OnChallengeQuery.Add(function() for _, c in ipairs(S.entries) do addChallenge(c) end end)

-- the large preview shows videos only: show our picture there instead
local updatePreview = NewGameScreen.updatePreview
function NewGameScreen:updatePreview(...)
    local data = self.selectedItem and self.selectedItem.data
    local c = data and data.challenge
    if not c or S.entries[c.kind] ~= c then return updatePreview(self, ...) end
    local v = self.viewDimensions
    self.richText.text = string.format(" <IMAGECENTRE:%s,%d,%d> ", c.preview, math.floor(v.previewWidth), math.floor(v.previewHeight))
    self.richText:paginate()
end
