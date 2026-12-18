local support = require('tests.comms_support')
local definitions = { ['Me.PctHPs'] = { Type = 'Observed', }, }
local alice = support.newClient('Alice', definitions, { ['Me.PctHPs'] = '95', })
local bob = support.newClient('Bob', definitions, { ['Me.PctHPs'] = '88', })
support.connect(alice, bob)
local oldSubscribe = nil
local oldState = nil
for _, message in ipairs(support.messages) do
    if message.sender.character == 'Bob' and message.content.kind == 'subscribe' then oldSubscribe = message.content end
    if message.sender.character == 'Alice' and message.content.kind == 'state' then oldState = message.content end
end
local oldSession = bob.state.Characters.bob.ActorSession
bob.comms.queueCommand('/echo previous', 'Alice')
bob.comms.processCommands()
assert(#alice.state.CommandQueue == 1)
alice.comms.queueCommand('/dex Bob /echo old-target')
bob.comms.stop()
assert(bob.receive == nil, 'Stopping BoxHUD must unregister its actor')
support.time = support.time + 1
local restartedBob = support.newClient('Bob', definitions, { ['Me.PctHPs'] = '89', })
support.connect(alice, restartedBob)
assert(restartedBob.state.Characters.bob.ActorSession ~= oldSession, 'A rapid restart must produce a different run identity')
assert(restartedBob.state.Characters.alice.ActorValues['Me.PctHPs'] == '95', 'A restarted peer must receive current remote data')
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '89', 'Peers must discover a rapid restart without waiting for stale expiry')
alice.comms.processCommands()
assert(#alice.commands == 0, 'A queued command from the previous run must be discarded')
assert(#restartedBob.state.CommandQueue == 0, 'A pending click must not target the replacement run')
restartedBob.comms.queueCommand('/echo current', 'Alice')
restartedBob.comms.processCommands()
alice.comms.processCommands()
assert(alice.commands[1] == '/echo current')
local currentSession = alice.state.Characters.bob.ActorSession
alice.receive({sender = {server = 'test', character = 'Bob'}, content = oldSubscribe})
assert(alice.state.Characters.bob and alice.state.Characters.bob.ActorSession == currentSession, 'A delayed subscribe from the previous run must not replace the current session')
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '89')
local acceptedValues = restartedBob.state.Characters.alice.ActorValues
restartedBob.receive({sender = {server = 'test', character = 'Alice'}, content = oldState})
assert(restartedBob.state.Characters.alice.ActorValues == acceptedValues, 'Delayed state for the previous recipient run must be ignored')
alice.comms.queueCommand('/echo restarted', 'Bob')
alice.comms.processCommands()
assert(#restartedBob.state.CommandQueue == 1, 'Commands must target the current recipient run')
