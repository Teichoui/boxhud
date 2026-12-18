local support = require('tests.comms_support')
local alice = support.newClient('Alice', { ['Me.PctHPs'] = { Type = 'Observed', }, }, { ['Me.PctHPs'] = '95', ['Me.PctMana'] = '65', })
local bob = support.newClient('Bob', { ['Me.PctMana'] = { Type = 'Observed', }, }, { ['Me.PctHPs'] = '88', ['Me.PctMana'] = '72', })
support.connect(alice, bob)
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '88', 'Each peer must supply the properties requested by the receiver')
assert(bob.state.Characters.alice.ActorValues['Me.PctMana'] == '65', 'Peers with different settings must exchange both requested property sets')
assert(alice.state.Characters.bob.ActorValues['Me.PctMana'] == nil, 'Peer state must match the requesting property set')
local previousState = nil
for _, message in ipairs(support.messages) do
    if message.content.kind == 'state' and message.sender.character == 'Bob' then previousState = message.content end
end
alice.state.Settings.Properties['Me.PctMana'] = { Type = 'Observed', }
alice.comms.propertiesChanged()
alice.comms.tick()
bob.comms.tick()
assert(alice.state.Characters.bob.ActorValues['Me.PctMana'] == '72', 'Editing requested properties must refresh the subscription')
alice.receive({sender = {server = 'test', character = 'Bob'}, content = previousState})
assert(alice.state.Characters.bob.ActorValues['Me.PctMana'] == '72', 'Delayed snapshots for an earlier property set must be ignored')
for _, message in ipairs(support.messages) do
    if message.content.kind ~= 'probe' then
        assert(message.address.server == 'test', 'Routed actor messages must use the short server name')
    end
end
