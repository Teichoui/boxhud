local support = require('tests.support')
local character = support.Character('bob', nil)
support.state.Settings.Properties = { Distance3D = { Type = 'Spawn', }, }
support.mq.TLO.Zone = {ID = function() return 10 end}
support.mq.TLO.Me.Instance = function() return 0 end
local spawn = support.mq.TLO.Spawn
local searches = 0
support.mq.TLO.Spawn = function(search)
    searches = searches + 1
    return spawn(search)
end
character.ActorSession = 'active'
character.ActorZone = 11
character.ActorInstance = 0
character:updateCharacterProperties(100)
assert(searches == 0, 'A toon in another zone must not cost spawn searches')
assert(character.SpawnID == 0 and not character.Properties.BotInZone and character.Properties.Distance3D == nil)
character.ActorZone = 10
character:updateCharacterProperties(101)
assert(searches == 1 and character.Properties.BotInZone and character.Properties.Distance3D == '10.00', 'A toon in this zone must still be found')
