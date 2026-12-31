--[[
Stores all information about a given character to be displayed
in a boxhud window.
--]]
local BaseClass = require 'classes.base'

local Character = BaseClass(function(character, name)
    character.Name = name
    character.ClassName = nil
    character.Properties = nil
end)

return Character