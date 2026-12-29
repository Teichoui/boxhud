local support = require('tests.support')
assert(support.state.StaleDataTimeout == 30, 'Omitted settings must expire toons after 30 seconds')
local character = support.Character('alice', nil)
support.state.Settings.Properties = {
    ['Me.ID'] = { Type = 'Observed', },
    ['Me.Type'] = { Type = 'Observed', },
    SpawnType = { Type = 'Observed', },
}
character.ActorValues = { ['Me.ID'] = '', ['Me.Type'] = 'Corpse', SpawnType = 'Corpse', }
character:updateCharacterProperties(100)
assert(character.SpawnID == 7, 'The local spawn id must stay numeric')
assert(character.Properties.SpawnType == 'PC', 'Target actions must use the local spawn type')
assert(character.Properties.BotInZone == true, 'An empty observed Me.ID must not replace the local spawn id')
character.ActorValues['Me.ID'] = '50'
character:updateCharacterProperties(101)
assert(character.Properties.BotInZone == true, 'A remote Me.ID must not decide whether the spawn is local')
support.mq.TLO.Spawn = function()
    return setmetatable({
        ID = function() return nil end,
        Invis = function() return false end,
        Type = function() return nil end,
    }, { __call = function() return nil end, })
end
character:updateCharacterProperties(102)
assert(character.Properties.BotInZone == false, 'No local spawn means the character is not in zone')
assert(character.SpawnID == 0)
