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
local function fullStates(first, from)
    local count = 0
    for index = first, #support.messages do
        local message = support.messages[index]
        if message.sender.character == from and message.content.kind == 'state' and message.content.full and message.address.character == 'Alice' then
            count = count + 1
        end
    end
    return count
end
local first = #support.messages + 1
support.time = support.time + 250
tickAll()
assert(fullStates(first, 'Bob') == 0 and fullStates(first, 'Charlie') == 0)
first = #support.messages + 1
alice.comms.requestRefresh('bob')
support.time = support.time + 250
tickAll()
assert(fullStates(first, 'Bob') == 1, 'Refreshing one toon must request its full snapshot')
assert(fullStates(first, 'Charlie') == 0, 'Refreshing one toon must not touch the others')
first = #support.messages + 1
alice.comms.requestRefresh()
support.time = support.time + 250
tickAll()
assert(fullStates(first, 'Bob') == 1 and fullStates(first, 'Charlie') == 1, 'Refreshing all toons must request every full snapshot')
