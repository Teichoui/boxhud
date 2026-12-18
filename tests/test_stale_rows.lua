local support = require('tests.support')
local character = support.Character('bob', nil)
support.state.Settings.Properties = {}
character.ActorUpdated = 1000
character:updateCharacterProperties(6, 'all')
assert(not character.Stale, 'A recent update must not be stale')
character:updateCharacterProperties(12, 'all')
assert(character.Stale, 'A row without updates for over 10 seconds must be stale')
character.ActorUpdated = nil
character:updateCharacterProperties(12, 'all')
assert(not character.Stale, 'NetBots rows have no Actors update time and are never stale')
