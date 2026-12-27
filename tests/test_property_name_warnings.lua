local support = require('tests.support')
require('impl.property')
local PropertyInput = require('classes.inputs.propertyinput')
local class = { ShortName = {}, }
support.mq.TLO = { Me = { Class = class, Invis = {}, Inventory = {}, }, Target = {}, Group = {}, }
local function warning(name)
    local input = PropertyInput()
    input.Name = name
    input.Type = 1
    input.showsavewarning = true
    input:updateWarning()
    return input.warningText
end
for _, name in ipairs({ 'Me.Class', 'Me.Class.ShortName', 'Me.Invis[1]', 'Me.Inventory[a.b].Item', }) do
    assert(warning(name) == nil, name .. ' must not warn')
end
assert(warning('Nope.Class') == 'TLO "Nope" doesn\'t look familiar.')
assert(warning('Group.Member') == '"Group" TLO Member "Member" doesn\'t look familiar')
assert(warning('Me.Clas.ShortName') == '"Me" TLO Member "Clas" doesn\'t look familiar')
assert(warning('Me.Class.ShortNam') == '"Class" TLO Member "ShortNam" doesn\'t look familiar')
for _, name in ipairs({ 'Me.Class.', '.Me.Class', 'Me..Class', }) do
    assert(warning(name) == '"' .. name .. '" has an empty part between dots')
end
