local support = require('tests.comms_support')
local definitions = { ['Me.PctHPs'] = { Type = 'Observed', }, }
local alice = support.newClient('Alice', definitions, { ['Me.PctHPs'] = '95', })
alice.comms.tick()
local states = {}
support.onSend = function(_, address, content)
    if content.kind == 'state' then states[address.character] = content end
end
local function subscribe(name, properties)
    alice.receive({ sender = { server = 'test', character = name, }, content = { protocol = 2, kind = 'subscribe', session = '9:1', requestId = 1, properties = properties, }, })
end
subscribe('Good', { ['Me.PctHPs'] = { DependsOnName = '', }, })
subscribe('Junk', { ['Me.PctHPs'] = true, [5] = {}, ['Me.Level'] = { DependsOnName = {}, DependsOnValue = {}, }, })
for index = 1, 50 do subscribe('Toon' .. index, { ['Me.PctHPs'] = {}, ['Me.Level'] = {}, }) end
local lists = 0
local originalPairs = pairs
pairs = function(values)
    if values['Me.Level'] and values['Me.PctHPs'] and type(values['Me.Level']) == 'table' then lists = lists + 1 end
    return originalPairs(values)
end
alice.comms.tick()
pairs = originalPairs
assert(states.Junk and states.Junk.values['Me.PctHPs'] == nil, 'Malformed properties must be dropped')
assert(states.Toon50.values['Me.PctHPs'] == '95' and states.Toon50.values['Me.Level'] == '')
assert(lists == 1, 'Toons asking for the same properties must share one evaluation')
subscribe('Late', { ['Late.Only'] = {}, })
local injected = false
local parse = alice.mq.parse
alice.mq.parse = function(expression)
    if expression == '${Late.Only}' and not injected then
        injected = true
        alice.receive({ sender = { server = 'test', character = 'Late', }, content = { protocol = 2, kind = 'refresh', session = '9:1', }, })
    end
    return parse(expression)
end
alice.comms.tick()
assert(injected and states.Late.full)
states = {}
alice.comms.tick()
assert(states.Late and states.Late.full, 'A refresh that arrives while values are being read must get another full snapshot')
alice.comms.tick()
