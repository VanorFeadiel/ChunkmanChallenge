-- The Chunkman Challenge: right-click menu. Hides or shows the progress panel; with the test option (or in debug mode)
-- it also completes chunks by hand and starts any of the challenges over.
require "Chunkman_Challenges"
local S = Chunkman

function S.menu(playerNum, context, _, test)
    if test or playerNum ~= 0 or not S.on() then return end
    local player, g = getSpecificPlayer(0), S.grid
    if not player or S.owner ~= player then return end
    local hud, testing = S.opt("ShowHUD", true), S.opt("TestMenu", false) or getDebug()
    if not hud and not testing then return end
    local sub = ISContextMenu:getNew(context)
    context:addSubMenu(context:addOption(getText("IGUI_Chunkman_Menu")), sub)
    if hud then sub:addOption(getText(g.hudOff and "IGUI_Chunkman_ShowHud" or "IGUI_Chunkman_HideHud"), nil, function() g.hudOff = not g.hudOff end) end
    if not testing then return end
    local k = S.keyAt(player:getX(), player:getY())
    local o = sub:addOption(getText("IGUI_Chunkman_Complete"), nil, function() S.finish(k) end)
    o.notAvailable = g.state[k] ~= S.OPEN
    for kind, name in ipairs({ "IGUI_Chunkman_Purge", "IGUI_Chunkman_Time", "IGUI_Chunkman_Hero" }) do
        sub:addOption(getText("IGUI_Chunkman_Restart", getText(name)), nil, function() S.newGrid(player, kind) end)
    end
end
Events.OnFillWorldObjectContextMenu.Add(S.menu)
