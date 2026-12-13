local support = require('tests.support')
local character = support.Character('alice', nil)
local definitions = {
    ['Target.ID'] = { Type = 'Observed', },
    Distance3D = { Type = 'Spawn', FromIDProperty = 'Target.ID', },
}
support.state.Settings.Properties = definitions
character.Observers['Target.ID'] = true
character.ActorValues = { ['Target.ID'] = '55', }
support.observed['Target.ID'] = '55'
support.mq.TLO.Spawn = function(search)
    return setmetatable({
        ID = function() return 7 end,
        Invis = function() return false end,
        Type = function() return 'PC' end,
        Distance3D = function() return search == 'id 55' and 99 or 0 end,
    }, { __call = function() return 'Alice' end, })
end
local originalPairs = pairs
pairs = function(values)
    if values ~= definitions then return originalPairs(values) end
    local index = 0
    local order = { 'Distance3D', 'Target.ID', }
    return function()
        index = index + 1
        local name = order[index]
        if name then return name, definitions[name] end
    end
end
character:updateCharacterProperties(100, 'all')
assert(tonumber(character.Properties.Distance3D) == 99, 'Spawn properties must use the current observed ID regardless of table iteration order')
