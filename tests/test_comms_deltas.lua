local support = require('tests.comms_support')
local definitions = { ['Me.PctHPs'] = { Type = 'Observed', }, ['Me.PctMana'] = { Type = 'Observed', }, }
local alice = support.newClient('Alice', definitions, { ['Me.PctHPs'] = '95', ['Me.PctMana'] = '50', })
local bob = support.newClient('Bob', definitions, { ['Me.PctHPs'] = '88', ['Me.PctMana'] = '40', })
support.connect(alice, bob)
local function bobStates(first)
    local states = {}
    for index = first, #support.messages do
        local message = support.messages[index]
        if message.sender.character == 'Bob' and message.content.kind == 'state' then table.insert(states, message.content) end
    end
    return states
end
for _, message in ipairs(support.messages) do
    if message.content.kind == 'subscribe' or message.content.kind == 'state' then
        assert(type(message.content.requestId) == 'number', 'Messages must carry a short request id')
    end
end
local first = #support.messages + 1
support.time = support.time + 250
bob.comms.tick()
assert(#bobStates(first) == 0, 'Unchanged values must not be sent every tick')
bob.values['Me.PctHPs'] = '70'
support.time = support.time + 250
bob.comms.tick()
local states = bobStates(first)
assert(#states == 1 and not states[1].full, 'A changed value must be sent as a delta')
assert(states[1].values['Me.PctHPs'] == '70' and states[1].values['Me.PctMana'] == nil, 'A delta must hold only changed values')
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '70' and alice.state.Characters.bob.ActorValues['Me.PctMana'] == '40', 'Deltas must merge into the previous values')
first = #support.messages + 1
support.time = support.time + 5000
bob.comms.tick()
states = bobStates(first)
assert(#states == 1 and states[1].full and states[1].values['Me.PctMana'] == '40', 'A full snapshot must be sent periodically')
support.dropKinds.state = true
bob.values['Me.PctMana'] = '30'
support.time = support.time + 250
bob.comms.tick()
support.dropKinds.state = nil
bob.values['Me.PctHPs'] = '60'
support.time = support.time + 250
bob.comms.tick()
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '70', 'A delta after a missed delta must be ignored')
first = #support.messages + 1
support.time = support.time + 250
bob.comms.tick()
states = bobStates(first)
assert(#states == 1 and states[1].full, 'A sequence gap must request a full snapshot')
assert(alice.state.Characters.bob.ActorValues['Me.PctHPs'] == '60' and alice.state.Characters.bob.ActorValues['Me.PctMana'] == '30')
bob.zone = 11
support.time = support.time + 250
bob.comms.tick()
assert(alice.state.Characters.bob.ActorZone == 11, 'A zone change alone must be sent')
