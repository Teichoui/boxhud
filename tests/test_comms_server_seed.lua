local support = require('tests.comms_support')
support.dropKinds.probe = true
local alice = support.newClient('Alice', { ['Me.PctHPs'] = { Type = 'Observed', }, }, { ['Me.PctHPs'] = '95', })
local bob = support.newClient('Bob', {}, { ['Me.PctHPs'] = '88', })
local warnings = {}
print_err = function(message) table.insert(warnings, message) end
support.connect(alice, bob)
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '88', 'EverQuest.Server must be enough to exchange state without a probe reply')
assert(#warnings == 0, 'A missing probe reply must not warn right away')
for _ = 1, 3 do
    support.time = support.time + 5000
    support.connect(alice, bob)
end
assert(#warnings == 2, 'Each toon without a probe reply must warn exactly once')
