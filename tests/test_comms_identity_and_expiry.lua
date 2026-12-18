local support = require('tests.comms_support')
local alice = support.newClient('Alice', { ['Me.PctHPs'] = { Type = 'Observed', }, }, { ['Me.PctHPs'] = '95', })
local bob = support.newClient('Bob', {}, { ['Me.PctHPs'] = '88', })
support.connect(alice, bob)
local acceptedState = nil
for _, message in ipairs(support.messages) do
    if message.content.kind == 'state' and message.sender.character == 'Bob' then acceptedState = message.content end
end
assert(acceptedState)
alice.receive({sender = {server = 'other', character = 'Mallory'}, content = acceptedState})
assert(alice.state.Characters.mallory == nil, 'Cross-server actor messages must be ignored')
local casedValues = {}
for key, value in pairs(acceptedState.values) do casedValues[key] = value end
casedValues['Me.PctHPs'] = '77'
local cased = {}
for key, value in pairs(acceptedState) do cased[key] = value end
cased.values = casedValues
cased.sequence = acceptedState.sequence + 1
alice.receive({sender = {server = 'TEST', character = 'Bob'}, content = cased})
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '77', 'Actor server names must match without case sensitivity')
alice.receive({sender = {server = 'test', character = 'Alice'}, content = acceptedState})
assert(alice.state.Characters.alice.ActorValues['Me.PctHPs'] == '95', 'Self-delivered actor messages must be ignored')
alice.receive({sender = {server = 'test', character = 'Charlie'}, content = acceptedState})
assert(not alice.state.Characters.charlie, 'An unsolicited snapshot must not create a toon')
assert(#alice.comms.getPeers('zone') == 2)
support.time = support.time + 5001
bob.comms.requestRefresh()
bob.comms.tick()
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '88', 'A periodic full snapshot must replace merged values')
local refreshedAt = alice.state.Characters.bob.ActorUpdated
support.time = support.time + 1
alice.receive({sender = {server = 'test', character = 'Bob'}, content = acceptedState})
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '88', 'A heartbeat must not reset snapshot ordering')
assert(alice.state.Characters.bob.ActorUpdated == refreshedAt, 'Duplicates must not refresh the stale timer')
bob.values['Me.PctHPs'] = '63'
bob.comms.tick()
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '63')
support.time = support.time + 30001
assert(#alice.comms.getPeers('all') == 0, 'Stale state must stop appearing before the next cleanup tick')
alice.comms.tick()
assert(alice.state.Characters.bob == nil and alice.state.Characters.charlie == nil, 'Expired peers must be removed')
assert(#alice.comms.getPeers('all') == 1, 'The local character must remain active after cleanup')
alice.receive({sender = {server = 'test', character = 'Bob'}, content = cased})
assert(not alice.state.Characters.bob, 'A delayed snapshot must not revive a purged toon')
local receive = alice.receive
alice.receive = function(message)
    if message.content.kind == 'subscribe' then receive(message) end
end
bob.comms.tick()
alice.receive = receive
alice.receive({sender = {server = 'test', character = 'Bob'}, content = cased})
assert(not alice.state.Characters.bob, 'A new subscription must reject snapshots from before reconnection')
support.time = support.time + 5000
support.connect(alice, bob)
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '63', 'A live toon must reconnect after expiry')
