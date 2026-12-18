local support = require('tests.comms_support')
assert(support.roundtrip({}) == nil, 'An empty actor table must deserialize as nil')
local decoded = support.roundtrip({empty = {}, nested = {empty = {}}, enabled = false})
assert(decoded.empty == nil and decoded.nested == nil and decoded.enabled == false, 'Actor serialization must omit recursive empty tables and preserve false')
local alice = support.newClient('Alice', { ['Me.PctHPs'] = { Type = 'Observed', }, }, { ['Me.PctHPs'] = '95', })
local bob = support.newClient('Bob', {}, { ['Me.PctHPs'] = '88', })
support.connect(alice, bob)
local aliceSubscription = nil
for _, message in ipairs(support.messages) do
    if message.sender.character == 'Alice' and message.content.kind == 'subscribe' then aliceSubscription = message.content end
end
assert(aliceSubscription.properties and aliceSubscription.properties['Me.PctHPs'], 'A default property descriptor must survive actor serialization')
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '88', 'Default properties must reach peers after actor serialization')
assert(bob.state.Characters.alice and next(bob.state.Characters.alice.ActorValues) == nil, 'A character with no Observed properties must still discover peers')
