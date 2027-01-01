-- The Chunkman Challenge: a small progress panel. Drag it where you like; hide it from the right-click menu.
require "Chunkman_Challenges"
require "ISUI/ISPanel"
local S = Chunkman

local NAMES = { "IGUI_Chunkman_Purge", "IGUI_Chunkman_Time", "IGUI_Chunkman_Hero" }

-- what to show: title, progress, a remark (or nil), how full the bar is (0 to 1)
function S.hudText()
    local g, p = S.grid, S.owner
    local title = getText(NAMES[g.type]) .. "  -  " .. getText("IGUI_Chunkman_Chunks", tostring(S.count(S.DONE)))
    if g.free then return title, getText("IGUI_Chunkman_Free"), nil, 1 end
    local k = S.active()
    local banked = g.type == S.HERO and getText("IGUI_Chunkman_Banked", tostring(g.credits)) or nil
    if not k then return title, getText("IGUI_Chunkman_Next"), banked, 1 end
    local i = S.info(k)
    local here = S.keyAt(p:getX(), p:getY())
    if g.type == S.PURGE then
        if not i.target then return title, getText("IGUI_Chunkman_Counting"), nil, 0 end
        local away = here ~= k and S.opt("KillRule", 1) == 1
        return title, getText("IGUI_Chunkman_Kills", tostring(i.kills), tostring(i.target)), away and getText("IGUI_Chunkman_Away") or nil, i.kills / i.target
    elseif g.type == S.TIME then
        local target = S.opt("TimeHours", 12)
        local away = here ~= k and not S.opt("TimeAnyChunk", false)
        return title, getText("IGUI_Chunkman_Hours", string.format("%.1f", i.hours), tostring(target)), away and getText("IGUI_Chunkman_Away") or nil, i.hours / target
    end
    if S.settled(k) then return title, getText("IGUI_Chunkman_NeedLevel"), banked, 1 end
    local part = (S.age() - i.since) / S.SETTLE
    return title, getText("IGUI_Chunkman_Settle", tostring(math.ceil((1 - part) * S.SETTLE * 60 - 0.01))), banked, part
end

ChunkmanHud = ISPanel:derive("ChunkmanHud")
local PAD = 8
function ChunkmanHud:refresh()
    self.title, self.line, self.remark, self.part = S.hudText()
    self.part = math.max(0, math.min(1, self.part))
    local tm = getTextManager()
    self.small, self.medium = tm:getFontHeight(UIFont.Small), tm:getFontHeight(UIFont.Medium)
    local w = math.max(tm:MeasureStringX(UIFont.Small, self.title), tm:MeasureStringX(UIFont.Medium, self.line), self.remark and tm:MeasureStringX(UIFont.Small, self.remark) or 0)
    self:setWidth(math.max(180, w + PAD * 2))
    self:setHeight(PAD * 2 + self.small + self.medium + 12 + (self.remark and self.small + 2 or 0))
end
function ChunkmanHud:prerender()
    local now = getTimestampMs()
    if now - self.at > 500 then self.at = now; self:refresh() end
    ISPanel.prerender(self)
end
function ChunkmanHud:render()
    local y = PAD
    self:drawText(self.title, PAD, y, 0.75, 0.75, 0.75, 1, UIFont.Small); y = y + self.small
    self:drawText(self.line, PAD, y, 1, 1, 1, 1, UIFont.Medium); y = y + self.medium + 4
    local w = self.width - PAD * 2
    self:drawRect(PAD, y, w, 5, 0.6, 0.2, 0.2, 0.2)
    self:drawRect(PAD, y, w * self.part, 5, 0.9, 0.2, 0.8, 0.35); y = y + 8
    if self.remark then self:drawText(self.remark, PAD, y, 1, 0.8, 0.3, 1, UIFont.Small) end
end
local function keep(self)                    -- the place is saved with the character
    self:setX(math.max(0, math.min(getCore():getScreenWidth() - self.width, self.x)))
    self:setY(math.max(0, math.min(getCore():getScreenHeight() - self.height, self.y)))
    if S.grid then S.grid.hudX, S.grid.hudY = self.x, self.y end
end
function ChunkmanHud:onMouseUp(x, y) ISPanel.onMouseUp(self, x, y); keep(self) end
function ChunkmanHud:onMouseUpOutside(x, y) ISPanel.onMouseUpOutside(self, x, y); keep(self) end

function S.hudWanted()
    local p = getSpecificPlayer(0)
    return p ~= nil and p == S.owner and S.grid ~= nil and not S.grid.hudOff and not p:isDead() and S.on() and S.opt("ShowHUD", true)
end
local panel, panelFor
function S.syncHud()
    local want = S.hudWanted() and S.grid or nil
    if want == panelFor then return end
    if panel then panel:removeFromUIManager(); panel = nil end
    panelFor = want
    if not want then return end
    panel = ChunkmanHud:new(want.hudX or 75, want.hudY or 10, 180, 60)
    panel.moveWithMouse, panel.at = true, getTimestampMs()
    panel.backgroundColor = { r = 0, g = 0, b = 0, a = 0.55 }
    panel:initialise()
    panel:refresh()
    panel:addToUIManager()
end
Events.OnTick.Add(S.syncHud)
