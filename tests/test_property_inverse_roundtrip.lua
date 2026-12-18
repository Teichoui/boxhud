require('tests.support')
require('impl.property')
local PropertyInput = require('classes.inputs.propertyinput')
local property = {
    Name = 'CWTN.Mode',
    Type = 'Observed',
    DependsOnName = 'Me.Class.ShortName',
    DependsOnValue = 'WAR',
    Inverse = true,
}
local editedProperty = PropertyInput:fromProperty(property):toProperty()
assert(editedProperty.Inverse == true, 'Editing and saving a property must preserve Inverse=true')
assert(editedProperty.DependsOnName == property.DependsOnName)
assert(editedProperty.DependsOnValue == property.DependsOnValue)
