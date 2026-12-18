local support = require('tests.comms_support')
local definitions = { ['Me.PctHPs'] = { Type = 'Observed', }, }
local alice = support.newClient('Alice', definitions, { ['Me.PctHPs'] = '95', })
local bob = support.newClient('Bob', definitions, { ['Me.PctHPs'] = '88', })
local charlie = support.newClient('Charlie', definitions, { ['Me.PctHPs'] = '70', })
local function tickAll()
    alice.comms.tick()
    bob.comms.tick()
    charlie.comms.tick()
end
tickAll()
tickAll()
local errors = {}
print_err = function(message, ...) table.insert(errors, string.format(message, ...)) end
alice.receive({sender = {server = 'test', character = 'Bob'}, content = {protocol = 2, kind = 'leave', session = 'old-run'}})
assert(alice.state.Characters.bob, 'A leave from another run must be ignored')
bob.comms.stop()
assert(alice.state.Characters.bob == nil, 'A stopped toon must be removed right away')
local first = #support.messages + 1
support.time = support.time + 5000
alice.comms.tick()
for index = first, #support.messages do
    local message = support.messages[index]
    assert(not (message.content.kind == 'state' and message.address.character == 'Bob'), 'A stopped toon must lose its subscription')
end
support.dropKinds.leave = true
charlie.comms.stop()
assert(alice.state.Characters.charlie, 'A missed leave must keep the toon until it expires')
alice.comms.queueCommand('/echo hello', 'Charlie')
alice.comms.processCommands()
assert(#errors == 1 and errors[1]:find('Charlie', 1, true), 'A command that cannot be routed must report an error')
