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
local deliveredCommand = nil
for _, message in ipairs(support.messages) do
    if message.sender.character == 'Alice' and message.content.kind == 'command' then deliveredCommand = message.content end
end
assert(deliveredCommand)
local oldSession = deliveredCommand.session
deliveredCommand.session = 'old-sender-run'
bob.receive({sender = {server = 'test', character = 'Alice'}, content = deliveredCommand})
assert(#bob.state.CommandQueue == 0, 'Commands from an old sender run must be ignored')
deliveredCommand.session = oldSession
support.time = support.time + 30001
bob.receive({sender = {server = 'test', character = 'Alice'}, content = deliveredCommand})
assert(#bob.state.CommandQueue == 0, 'Commands from stale peers must be ignored')
