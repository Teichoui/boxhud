--[[
The TabInput class holds the inputs for creating a new Tab
--]]
local BaseClass = require 'classes.base'
local Input = require 'classes.inputs.input'

local TabInput = BaseClass(Input(), function(input)
    input.Columns = {[1]='Name'}
    input.ColumnCount = 1
end)

return TabInput