-- The Chunkman Challenge: its three entries in the game's Challenge menu. Choosing one goes on through the screens of the game's Sandbox
-- mode: map (added maps too), name of the save, sandbox options, character. The world is an ordinary Sandbox world with a hidden mark.
require "Chunkman_Core"
require "OptionScreens/ChallengeList"
require "OptionScreens/NewGameScreen"
require "OptionScreens/MapSpawnSelect"
require "OptionScreens/SandboxOptions"
local S = Chunkman

-- Only for worlds started with versions 0.3 to 0.5, which the game loads as a challenge: where a new character starts there.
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
    -- old worlds only, see above; the game puts the saved settings back right after this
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

-- ---------------------------------------------------------------- from the entry to the game's Sandbox screens
S.SAVE = { "Chunkman_Purge_", "Chunkman_Time_", "Chunkman_Hero_" }        -- the suggested name of the save starts with this
function S.mark(c)
    local o = getSandboxOptions()
    o:set("Chunkman.Started", true)
    o:set("Chunkman.ChallengeType", c.kind)
    o:toLua()
end
local clickPlay = NewGameScreen.clickPlay
function NewGameScreen:clickPlay(...)
    local item = self.selectedItem
    local c = item and item.data and item.data.challenge
    if c and S.entries[c.kind] ~= c then c = nil end
    S.picked, S.fresh = c, c ~= nil
    local name = MapSpawnSelect.instance and MapSpawnSelect.instance.textEntry
    if name and string.find(name:getText(), "Chunkman_", 1, true) == 1 then name:setText("") end       -- left from an earlier choice
    if not c then return clickPlay(self, ...) end
    self.selectedItem = { data = { mode = GameMode.SANDBOX:toString() } }
    clickPlay(self, ...)
    self.selectedItem = item
    S.mark(c)
    if name then name:setText(S.SAVE[c.kind] .. SimpleDateFormat.new("yyyy-MM-dd_HH-mm-ss", Locale.ENGLISH):format(Calendar.getInstance():getTime())) end
end

-- our page of settings: on top for our challenges, not there in any other Sandbox game
function S.showPage(screen)
    local list, at = screen.listbox, nil
    if not list then return end
    for i, v in ipairs(list.items) do
        local first = v.item and v.item.page and v.item.page.settings and v.item.page.settings[1]
        if first and string.find(first.name, "Chunkman.", 1, true) == 1 then at = i; S.page = v end
    end
    if not S.page then return end
    if at and (S.fresh or not S.picked) then list:removeItemByIndex(at); at = nil end
    if S.picked and not at then list:insertItem(0, S.page.text, S.page.item) end
    for i, v in ipairs(list.items) do v.itemindex = i end
    if S.fresh or not S.picked and screen.currentPanel == S.page.item.panel then
        list.selected = 1
        screen:onMouseDownListbox(list.items[1].item)
    end
    S.fresh = false
end
local setVisible = SandboxOptionsScreen.setVisible
function SandboxOptionsScreen:setVisible(visible, ...)
    setVisible(self, visible, ...)
    if visible then S.showPage(self) end
end
local onButton = SandboxOptionsScreen.onOptionMouseDown
function SandboxOptionsScreen:onOptionMouseDown(button, ...)
    onButton(self, button, ...)
    if button.internal == "PLAY" and S.picked then S.mark(S.picked) end
end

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
