local support = require('tests.support')
require('impl.property')
local PropertyInput = require('classes.inputs.propertyinput')
local values = { ['${Me.Class}'] = 'Warrior', ['${Me.Invis[1]}'] = 'FALSE', ['${Me.Casting.Name}'] = '', ['${Me.Class.}'] = 'Warrior', }
values['${Type[NetBots].Member[PctMana]}'] = '18'
values['${Type[NetBots].Member[1]}'] = 'Enable'
local parsed = 0
support.mq.TLO = setmetatable({}, { __index = function() error('Reading a plugin TLO ties the script to that plugin') end, })
support.mq.parse = function(expression)
    parsed = parsed + 1
    return values[expression] or 'NULL'
end
support.state.PeerSource = 'actors'
local function warning(name, propertyType)
    local input = PropertyInput()
    input.Name = name
    input.Type = propertyType or 1
    input.showSaveWarning = true
    input:updateWarning()
    input:updateWarning()
    return input.warningText
end
for _, name in ipairs({ 'Me.Class', 'Me.Invis[1]', 'Me.Casting.Name', }) do
    assert(warning(name) == nil, name .. ' must not warn')
end
assert(parsed == 3, 'A name must be checked once, so an unknown member does not print an error every loop')
assert(warning('CWTN.Mode') == '"CWTN.Mode" has no value on this toon right now, check the spelling')
assert(warning('PctHPs', 2) == nil, 'Actors mode must not read the NetBots TLO')
support.state.PeerSource = 'netbots'
assert(warning('PctMana', 2) == nil)
assert(warning('1', 2), 'A member number is not a member name')
assert(warning('PctHPs', 2):find('NetBots', 1, true), 'An unknown NetBots member must warn')
for _, name in ipairs({ 'Me.Class.', '.Me.Class', 'Me..Class', }) do
    assert(warning(name) == '"' .. name .. '" has an empty part between dots')
end
