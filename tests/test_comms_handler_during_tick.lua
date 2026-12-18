local support = require('tests.comms_support')
local alice = support.newClient('Alice', { ['Me.PctHPs'] = { Type = 'Observed', }, }, { ['Me.PctHPs'] = '95', })
local bob = support.newClient('Bob', { ['Me.PctHPs'] = { Type = 'Observed', }, }, { ['Me.PctHPs'] = '88', })
support.connect(alice, bob)
local injected = false
support.onSend = function(sender, address, content)
    if injected or sender.character ~= 'Alice' or content.kind ~= 'state' then return end
    injected = true
    for index = 1, 50 do
        local subscribe = { protocol = 1, kind = 'subscribe', session = '9:' .. index, }
        alice.receive({ sender = { server = 'test', character = 'Extra' .. index, }, content = subscribe, })
        bob.receive({ sender = { server = 'test', character = 'Extra' .. index, }, content = subscribe, })
    end
end
local firstMessage = #support.messages + 1
support.time = support.time + 5000
alice.comms.tick()
assert(injected, 'The test must deliver subscriptions while the tick is sending')
for index = firstMessage, #support.messages do
    local message = support.messages[index]
    assert(not (message.content.kind == 'state' and message.address.character and message.address.character:find('^Extra')),
        'Subscriptions added by a handler during a tick must wait for the next tick')
end
alice.comms.tick()
local extraStates = 0
for index = firstMessage, #support.messages do
    local message = support.messages[index]
    if message.content.kind == 'state' and message.address.character and message.address.character:find('^Extra') then extraStates = extraStates + 1 end
end
assert(extraStates == 50, 'Subscriptions added during a tick must be served on the next tick')
