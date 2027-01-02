--[[
The Window class represents the static configuration of a window defined in boxhud-settings
--]]
local BaseClass = require 'classes.base'
local state = require 'state'
local utils = require 'utils.utils'

local Window = BaseClass(function(window,windowSettings)
    window.Name = windowSettings['Name']
    window.PeerGroup = windowSettings['PeerGroup']
    window.Tabs = windowSettings['Tabs'] or {}
    window.Transparency = windowSettings['Transparency']
    window.TitleBar = windowSettings['TitleBar']
    local pos, size = windowSettings.pos, windowSettings.size
    if type(pos) == 'table' and type(pos.x) == 'number' and type(pos.y) == 'number' then
        window.pos = {x=pos.x, y=pos.y}
    end
    if type(size) == 'table' and type(size.w) == 'number' and type(size.h) == 'number' then
        window.size = {w=size.w, h=size.h}
    end
    window.Locked = windowSettings['Locked']
    window.SavePos = windowSettings['SavePos']
    window.OverrideWindowName = windowSettings['OverrideWindowName']
    window.AutoScaleHeight = windowSettings['AutoScaleHeight']
    window.RoundedEdges = windowSettings['RoundedEdges']
    window.Theme = windowSettings['Theme']
    window.HideTabs = windowSettings['HideTabs']
    window.ScrollColumns = windowSettings['ScrollColumns']
    local textSize = windowSettings['TextSize']
    if type(textSize) == 'number' then window.TextSize = math.min(math.max(textSize, 50), 200) end
end)

function Window:validate()
    local message = nil
    local valid = true
    if not self.Name or type(self.Name) ~= 'string' or string.len(self.Name) == 0 then
        message = 'Window name is invalid. Name must be a non-empty string'
        printErr('[Window %s] %s', self.Name, message)
        return false, message
    end
    if state.PeerSource == 'actors' and self.PeerGroup and self.PeerGroup ~= 'all' and self.PeerGroup ~= 'zone' and self.PeerGroup ~= 'group' then
        message = 'Actors toon groups must be all, zone or group.'
        printErr('[Window %s] %s', self.Name, message)
        return false, message
    end
    if self.Tabs then
        if type(self.Tabs) == 'table' then
            for _,tab in ipairs(self.Tabs) do
                if type(tab) == 'string' and string.len(tab) > 0 then
                    if not utils.GetTabByName(tab) then
                        message = string.format('Window references a tab which does not exist. Tab=%s', tab)
                        printErr('[Window %s] %s', self.Name, message)
                        valid = false
                    end
                else
                    message = 'Window \'Tab\' values must be non-empty \'string\''
                    printErr('[Window %s] %s', self.Name, message)
                    valid = false
                end
            end
        else
            message = 'Window \'Tab\' is an unexpected format. \'Tabs\' must be a table.'
            printErr('[Window %s] %s', self.Name, message)
            valid = false
        end
    end
    return valid, message
end

return Window
