local support = require('tests.support')
require('impl.property')
local PropertyInput = require('classes.inputs.propertyinput')
local helpers = require('utils.uihelpers')
local settings = require('settings.settings')
local rendering = false
local clickedButton = ''
local renderedText = {}
local confirmDisabled = nil
local saveCount = 0
local reads = 0

support.state.Settings.Properties = {}
support.mq.TLO = setmetatable({}, {
    __index = function(_, name)
        assert(not rendering, 'Property warnings must not read TLOs during render')
        reads = reads + 1
        if name == 'Spawn' then return {Distance3D = true} end
        return nil
    end,
})
support.mq.parse = function()
    assert(not rendering, 'Property warnings must not parse during render')
    reads = reads + 1
    return 'NULL'
end
settings.SaveSettings = function() saveCount = saveCount + 1 end
helpers.HelpMarker = function() end
helpers.DrawLabelAndTextInput = function(_, _, value) return value end
helpers.DrawCheckBox = function(_, _, value) return value end
ImGui = setmetatable({
    RadioButton = function(_, value) return value, false end,
    Button = function(label) return label == clickedButton end,
    BeginDisabled = function(disabled) confirmDisabled = disabled end,
    TextColored = function(_, _, _, _, text) table.insert(renderedText, text) end,
}, {__index = function() return function() end end})

local configPanel = {Name = 'default', clearSelection = function() end}
local function draw(input, button)
    clickedButton = button or ''
    renderedText = {}
    confirmDisabled = nil
    rendering = true
    input:draw(400, configPanel)
    rendering = false
    return table.concat(renderedText, '\n')
end

local input = PropertyInput()
input.Name = 'Unknown'
draw(input, 'Save##newpropdefault')
draw(input, 'Confirm')
assert(saveCount == 0, 'Confirm must wait for main-loop warning checks')
assert(confirmDisabled == true, 'Pending confirmation must be visibly disabled')
assert(reads == 0, 'Opening confirmation must not query TLOs from render')
input:updateWarning()
assert(draw(input):find('"Unknown" has no value', 1, true), 'Completed checks must display the warning')
assert(confirmDisabled == false)
draw(input, 'Confirm')
assert(saveCount == 1 and support.state.Settings.Properties.Unknown, 'Acknowledged warnings must remain overridable')

input = PropertyInput()
input.Name = 'Distance3D'
draw(input, 'Save##newpropdefault')
input:updateWarning()
input.Type = 3
draw(input, 'Confirm')
assert(saveCount == 1, 'Changing type must invalidate pending confirmation')
assert(not input.showSaveWarning and input.warningName == nil, 'Changing type must discard stale warning data')
draw(input, 'Save##newpropdefault')
draw(input, 'Confirm')
assert(saveCount == 1 and confirmDisabled == true, 'A new type must complete its own staged check')
input:updateWarning()
assert(input.warningText == nil, 'Valid Spawn members must not show a warning')
draw(input, 'Confirm')
assert(saveCount == 2 and support.state.Settings.Properties.Distance3D.Type == 'Spawn')

input = PropertyInput()
input.Name = 'FirstName'
draw(input, 'Save##newpropdefault')
input:updateWarning()
input.Name = 'SecondName'
draw(input, 'Confirm')
assert(saveCount == 2, 'Changing name must invalidate pending confirmation')
assert(not input.showSaveWarning and input.warningName == nil, 'Changing name must discard stale warning data')
draw(input, 'Save##newpropdefault')
draw(input, 'Confirm')
assert(saveCount == 2 and confirmDisabled == true, 'A new name must complete its own staged check')
input:updateWarning()
draw(input, 'Confirm')
assert(saveCount == 3 and support.state.Settings.Properties.SecondName)
