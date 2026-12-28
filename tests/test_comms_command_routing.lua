local support = require('tests.comms_support')
local alice = support.newClient('Alice', {}, {})
local bob = support.newClient('Bob', {}, {})
local errors = {}
print_err = function(message, ...) table.insert(errors, string.format(message, ...)) end
alice.plugins.mq2dannet = true
alice.plugins.mq2eqbc = true
support.connect(alice, bob)
for _, command in ipairs({ '/dex Bob /mqp', '/noparse /dex Bob /mqp', }) do
    alice.comms.queueCommand(command)
    alice.receive({ sender = { server = 'test', character = 'Bob', }, content = { protocol = 2, kind = 'leave', session = alice.state.Characters.bob.ActorSession, }, })
    errors = {}
    alice.comms.processCommands()
    assert(#alice.commands == 0 and #errors == 1, 'A toon that stopped BoxHUD after the click must not get the command through DanNet')
    support.time = support.time + 5000
    support.connect(alice, bob)
end
alice.comms.queueCommand('/mqp', 'Bob')
support.time = support.time + 29000
bob.state.Characters = {}
local restarted = support.newClient('Bob', {}, {})
table.remove(support.clients, 2)
restarted.comms.tick()
errors = {}
alice.comms.processCommands()
assert(#alice.commands == 0 and #errors == 1, 'A restarting toon must not get the command through DanNet')
support.connect(alice, restarted)
alice.comms.queueCommand('/mqp', 'Bob')
alice.comms.processCommands()
restarted.comms.processCommands()
assert(restarted.commands[1] == '/mqp', 'Commands must work again after a restart')
restarted.state.Settings.AcceptCommands = false
errors = {}
alice.comms.queueCommand('/mqp', 'Bob')
alice.comms.processCommands()
restarted.comms.processCommands()
assert(#restarted.commands == 1 and #alice.commands == 0, 'Refused commands must not run or use a fallback')
assert(#errors == 1 and errors[1]:find('does not accept commands', 1, true))
alice.comms.queueCommand('/mqp', 'Zed')
alice.comms.processCommands()
assert(alice.commands[1] == '/noparse /dex Zed /mqp', 'A toon that never ran BoxHUD must still use DanNet')
alice.state.StaleDataTimeout = 10
restarted.state.Settings.AcceptCommands = true
support.connect(alice, restarted)
support.time = support.time + 10250
alice.comms.tick()
alice.comms.queueCommand('/mqp', 'Bob')
alice.comms.processCommands()
assert(alice.commands[2] == '/noparse /dex Bob /mqp', 'A toon that timed out must use DanNet again')
