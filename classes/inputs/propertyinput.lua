--[[
The PropertyInput class holds the inputs for creating a new Property
--]]
local BaseClass = require 'classes.base'
local Input = require 'classes.inputs.input'

local PropertyInput = BaseClass(Input(), function(input)
    input.Type=1
    input.DependsOnName=''
    input.DependsOnValue=''
    input.Inverse=false
    input.FromIDProperty=''
    input.showsavewarning = false
    input.savewarningname = ''
    input.saveWarningType = nil
end)

return PropertyInput
