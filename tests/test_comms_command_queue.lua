local support = require('tests.comms_support')
local alice = support.newClient('Alice', {}, {})
local bob = support.newClient('Bob', {}, {})
support.connect(alice, bob)
alice.comms.queueCommand('/dex Bob /echo ${Me.Name}')
alice.comms.processCommands()
assert(#bob.commands == 0, 'An actor callback must queue remote commands')
assert(bob.state.CommandQueue[1].command == '/echo Alice', 'Normal remote commands must expand on the sending character')
bob.comms.processCommands()
assert(bob.commands[1] == '/echo Alice')
alice.comms.queueCommand('/noparse /dex Bob /echo ${Me.Name}')
alice.comms.processCommands()
assert(bob.state.CommandQueue[1].command == '/echo ${Me.Name}', 'Noparse must preserve receiver-side macro expansion')
bob.comms.processCommands()
assert(bob.commands[2] == '/echo Bob', 'Noparse expansion must use the receiving character')
alice.comms.queueCommand('/dex Charlie /mqp', 'Bob')
alice.comms.processCommands()
assert(bob.state.CommandQueue[#bob.state.CommandQueue].command == '/dex Charlie /mqp', 'A remote popup must forward a typed /dex command unchanged')
alice.comms.queueCommand('/dex Bob /echo popup', 'Alice')
alice.comms.processCommands()
assert(bob.state.CommandQueue[#bob.state.CommandQueue].command == '/echo popup', 'A local popup must route /dex to the named character')
bob.comms.processCommands()
alice.comms.queueCommand('/echo local')
alice.comms.processCommands()
assert(alice.commands[1] == '/echo local')
alice.values['Target.CleanName'] = 'Bob'
local cases = {
    {'/echo ${Me.Name}', 'Bob', '/echo Alice'},
    {'/NoParse /echo ${Me.Name}', 'Bob', '/echo Bob'},
    {'/dex ${Target.CleanName} /sit', nil, '/sit'},
    {'/DEX Bob /echo KeepCase', nil, '/echo KeepCase'},
    {'/dex "Bob" /echo ${Me.Name}', nil, '/echo Alice'},
    {'/NoParse /DeX Bob /echo ${Me.Name}', nil, '/echo Bob'},
}
for _, commandCase in ipairs(cases) do
    local count = #bob.commands
    alice.comms.queueCommand(commandCase[1], commandCase[2])
    alice.comms.processCommands()
    assert(#bob.state.CommandQueue == 1, commandCase[1])
    bob.comms.processCommands()
    assert(#bob.commands == count + 1 and bob.commands[count + 1] == commandCase[3], commandCase[1])
end
local deliveredCommand = nil
for _, message in ipairs(support.messages) do
    if message.sender.character == 'Alice' and message.content.kind == 'command' then deliveredCommand = message.content end
end
assert(deliveredCommand)
local oldSession = deliveredCommand.session
deliveredCommand.session = 'old-sender-run'
bob.receive({sender = {server = 'test', character = 'Alice'}, content = deliveredCommand, reply = function() end})
assert(#bob.state.CommandQueue == 0, 'Commands from an old sender run must be ignored')
deliveredCommand.session = oldSession
bob.receive({sender = {server = 'test', character = 'Alice'}, content = deliveredCommand, reply = function() end})
assert(#bob.state.CommandQueue == 1)
local executedCount = #bob.commands
support.time = support.time + 30001
bob.comms.processCommands()
assert(#bob.commands == executedCount, 'A command must expire while waiting in the queue')
bob.receive({sender = {server = 'test', character = 'Alice'}, content = deliveredCommand, reply = function() end})
assert(#bob.state.CommandQueue == 0, 'Commands from stale toons must be ignored')
support.connect(alice, bob)
local sent = #bob.commands
alice.comms.queueCommand('/echo waiting', 'Bob')
alice.comms.processCommands()
assert(#bob.state.CommandQueue == 1)
bob.state.Settings.AcceptCommands = false
bob.comms.queueCommand('/echo own')
bob.comms.processCommands()
assert(#bob.commands == sent + 1 and bob.commands[#bob.commands] == '/echo own', 'A waiting command must not run after commands are refused')
