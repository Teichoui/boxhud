--[[
The WindowInput class holds the inputs for creating a new Window
--]]
local BaseClass = require 'classes.base'
local Input = require 'classes.inputs.input'

local WindowInput = BaseClass(Input(), function(input)
    input.PeerGroup = 'zone'
    input.Tabs = {}
    input.TabCount = 0
end)

return WindowInput