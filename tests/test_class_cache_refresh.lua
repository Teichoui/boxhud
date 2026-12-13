local support = require('tests.support')
local character = support.Character('alice', nil)
support.state.Settings.Properties = {
    ['Me.Class.ShortName'] = { Type = 'Observed', },
}
character.Observers['Me.Class.ShortName'] = true
character.ActorValues = { ['Me.Class.ShortName'] = '', }
support.observed['Me.Class.ShortName'] = ''
character:updateCharacterProperties(100, 'all')
character.ActorValues['Me.Class.ShortName'] = 'WAR'
support.observed['Me.Class.ShortName'] = 'WAR'
character:updateCharacterProperties(101, 'all')
assert(character.ClassName == 'war', 'An empty initial class observation must not permanently disable class columns')
