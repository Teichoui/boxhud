local support = require('tests.comms_support')
local alice = support.newClient('Alice', {}, {})
local bob = support.newClient('Bob', {}, {})
support.connect(alice, bob)
local function countParses(client)
    local parse = client.mq.parse
    client.parseCount = 0
    client.mq.parse = function(expression)
        client.parseCount = client.parseCount + 1
        return parse(expression)
    end
end
countParses(alice)
countParses(bob)
alice.comms.queueCommand('/echo ${Me.Name}')
alice.comms.processCommands()
assert(alice.parseCount == 1 and alice.commands[1] == '/echo Alice', 'A local command must be parsed once, by MQ')
alice.parseCount = 0
alice.comms.queueCommand('/echo ${Me.Name}', 'Bob')
alice.comms.processCommands()
bob.comms.processCommands()
assert(alice.parseCount == 1, 'The sender must parse a peer command once')
assert(bob.parseCount == 1 and bob.commands[1] == '/echo Alice', 'The receiver must only parse through mq.cmd')
alice.parseCount = 0
bob.parseCount = 0
alice.comms.queueCommand('/noparse /dex Bob /echo ${Me.Name}')
alice.comms.processCommands()
bob.comms.processCommands()
assert(alice.parseCount == 0 and bob.parseCount == 1 and bob.commands[2] == '/echo Bob', 'Noparse must leave evaluation to the receiver')
