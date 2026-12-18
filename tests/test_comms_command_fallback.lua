local support = require('tests.comms_support')
local alice = support.newClient('Alice', {}, {})
alice.comms.tick()
local errors = {}
print_err = function(message, ...) table.insert(errors, string.format(message, ...)) end
alice.comms.queueCommand('/sit', 'Dave')
alice.comms.processCommands()
assert(#errors == 1 and #alice.commands == 0, 'Without an actor or a fallback plugin a command must report an error')
alice.plugins.mq2eqbc = true
alice.comms.queueCommand('/sit', 'Dave')
alice.comms.processCommands()
assert(alice.commands[1] == '/noparse /bct Dave //sit', 'Without an actor a command must fall back to EQBC')
alice.plugins.mq2dannet = true
alice.comms.queueCommand('/echo ${Me.Name}', 'Dave')
alice.comms.processCommands()
assert(alice.commands[2] == '/noparse /dex Dave /echo Alice', 'DanNet must be preferred and the command parsed once on the sender')
assert(#errors == 1)
