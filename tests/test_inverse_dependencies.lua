local support = require('tests.support')
local character = support.Character('alice', nil)
character.Properties = { ['Me.Class.ShortName'] = 'WAR', }
support.observed['Me.Class.ShortName'] = 'WAR'
local property = {
    DependsOnName = 'Me.Class.ShortName',
    DependsOnValue = 'WAR',
    Inverse = true,
}
assert(character:shouldObserveProperty(property) == false, 'An inverse WAR dependency must exclude WAR')
property.DependsOnValue = 'CLR'
assert(character:shouldObserveProperty(property) == true, 'An inverse CLR dependency must include WAR')
property.Inverse = false
assert(character:shouldObserveProperty(property) == false, 'A positive CLR dependency must exclude WAR')
property.DependsOnValue = 'CLR,WAR'
assert(character:shouldObserveProperty(property) == true, 'A positive class list must include WAR')
