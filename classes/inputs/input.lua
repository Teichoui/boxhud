--[[
The Input class provides common properties to all input classes
--]]
local BaseClass = require 'classes.base'

local Input = BaseClass(function(input)
    input.Name=''
    input.Valid=true
    input.Message=nil
    input.EditedName=nil
end)

return Input