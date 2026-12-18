local support = require('tests.comms_support')
local function dependsOnClass(classes, inverse)
    return { Type = 'Observed', DependsOnName = 'Me.Class.ShortName', DependsOnValue = classes, Inverse = inverse, }
end
local definitions = {
    ['Me.Class.ShortName'] = { Type = 'Observed', },
    InverseWar = dependsOnClass('WAR', true),
    InverseClr = dependsOnClass('CLR', true),
    PositiveClr = dependsOnClass('CLR', false),
    PositiveList = dependsOnClass('CLR,WAR', false),
}
local alice = support.newClient('Alice', definitions, {})
local bob = support.newClient('Bob', {}, { ['Me.Class.ShortName'] = 'WAR', InverseWar = '1', InverseClr = '1', PositiveClr = '1', PositiveList = '1', })
support.connect(alice, bob)
local values = alice.state.Characters.bob.ActorValues
assert(values.InverseWar == '', 'An inverse WAR dependency must exclude WAR')
assert(values.InverseClr == '1', 'An inverse CLR dependency must include WAR')
assert(values.PositiveClr == '', 'A positive CLR dependency must exclude WAR')
assert(values.PositiveList == '1', 'A positive class list must include WAR')
