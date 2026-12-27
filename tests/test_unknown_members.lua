local support = require('tests.support')
support.mq.TLO.Zone = { ID = function() return 1 end, }
support.mq.TLO.Me.Instance = function() return 0 end
support.state.Settings = {
    Properties = {
        ['Class.ShortName'] = { Type = 'Spawn', },
        Distance3D = { Type = 'Spawn', },
        ['Target.ID'] = { Type = 'Observed', },
        Missing = { Type = 'Spawn', FromIDProperty = 'Target.ID', },
        Unknown = { Type = 'NetBots', },
        ClassName = { Type = 'NetBots', },
    },
    Columns = {},
}
require('utils.utils').getNetBots = function()
    return function() return { Name = function() return 'Alice' end, InZone = function() return true end, } end
end
local character = support.Character('alice', nil)
character.ActorValues = { ['Target.ID'] = '7', }
character:updateCharacterProperties(1)
assert(character.Properties.BotInZone, 'The FromIDProperty lookup must run')
for _, name in ipairs({ 'Class.ShortName', 'Missing', 'Unknown', 'ClassName', }) do
    assert(character.Properties[name] == nil, name .. ' must have no value')
end
assert(character.Properties.Distance3D == '10.00', 'Known members must still be read')
