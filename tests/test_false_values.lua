local support = require('tests.support')
local shown = {}
ImGuiCol = { Text = 1, }
ImGui = setmetatable({
    Text = function(text) table.insert(shown, text) end,
    GetCursorPosX = function() return 0 end,
    GetColumnWidth = function() return 0 end,
    CalcTextSize = function() return 0 end,
    GetScrollX = function() return 0 end,
}, { __index = function() return function() end end, })
local color = { 1, 1, 1, }
support.state.Settings = { Colors = { Default = color, True = color, False = color, High = color, Low = color, }, }
local character = support.Character('alice', nil)
character.ClassName = 'war'
for _, value in ipairs({ true, false, 'NULL', }) do
    character.Properties = { Levitating = value, }
    character:drawColumnProperty({ Properties = { all = 'Levitating', }, })
end
character.Properties = {}
character:drawColumnProperty({ Properties = { all = 'Levitating', }, })
assert(table.concat(shown, ',') == 'true,false', 'True and false must be drawn, NULL and missing values must not')
shown = {}
for _, mappings in ipairs({ { TRUE = 'UP', FALSE = '', }, { [true] = 'UP', [false] = '', }, }) do
    local column = require('classes.config.column')({ Name = 'Levitating', Mappings = mappings, })
    assert(column:validateMappings())
    for _, value in ipairs({ true, false, 'TRUE', }) do
        character.Properties = { Levitating = value, }
        character:drawColumnProperty({ Properties = { all = 'Levitating', }, Mappings = column.Mappings, })
    end
end
assert(table.concat(shown, ',') == 'UP,,UP,UP,,UP', 'Mappings must apply to true and false however the key is written')
