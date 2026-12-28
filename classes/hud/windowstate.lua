--[[
Internal runtime settings of a boxhud window, separate from the
static window settings stored in boxhud-settings.lua
--]]
local BaseClass = require 'classes.base'

local WindowState = BaseClass(function(windowState, name, toonGroup, configPanel)
    windowState.Name = name
    windowState.ToonGroup = toonGroup
    windowState.Toons = nil
    windowState.ToonsDirty = false
    windowState.SortedToons = nil
    windowState.ConfigPanel = configPanel
end)

return WindowState