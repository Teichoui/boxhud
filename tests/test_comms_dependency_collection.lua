local support = require('tests.comms_support')
local definitions = {
    ['Me.Class.ShortName'] = { Type = 'Observed', },
    ['CWTN.Mode'] = { Type = 'Observed', DependsOnName = 'Me.Class.ShortName', DependsOnValue = 'WAR,CLR', Inverse = false, },
    ['Custom.NonWar'] = { Type = 'Observed', DependsOnName = 'Me.Class.ShortName', DependsOnValue = 'WAR', Inverse = true, },
}
local alice = support.newClient('Alice', definitions, { ['Me.Class.ShortName'] = 'CLR', ['CWTN.Mode'] = '1', ['Custom.NonWar'] = 'yes', })
local bob = support.newClient('Bob', {}, { ['Me.Class.ShortName'] = 'WAR', ['CWTN.Mode'] = '2', ['Custom.NonWar'] = 'must not be read', })
support.connect(alice, bob)
assert(alice.state.Characters.alice.ActorValues['Custom.NonWar'] == 'yes')
assert(alice.state.Characters.bob.ActorValues['CWTN.Mode'] == '2')
assert(alice.state.Characters.bob.ActorValues['Custom.NonWar'] == '', 'Inverse dependencies must suppress properties on the publishing character')
bob.values['Me.Class.ShortName'] = 'WIZ'
bob.comms.tick()
assert(alice.state.Characters.bob.ActorValues['CWTN.Mode'] == '', 'Unsupported classes must not publish their CWTN property')
assert(alice.state.Characters.bob.ActorValues['Custom.NonWar'] == 'must not be read')
definitions['Target.ID'] = {Type = 'Observed'}
definitions['Target.Name'] = {Name = 'Target.Name', Type = 'Observed', DependsOnName = 'Target.ID', DependsOnValue = 55}
package.loaded.state = alice.state
local property = require('classes.config.property')(definitions['Target.Name'])
assert(property:validate() and property.DependsOnValue == '55')
bob.values['Target.ID'] = '55'
bob.values['Target.Name'] = 'Example'
alice.comms.propertiesChanged()
alice.comms.tick()
bob.comms.tick()
assert(alice.state.Characters.bob.ActorValues['Target.Name'] == 'Example')
bob.values['Target.ID'] = '155'
bob.comms.tick()
assert(alice.state.Characters.bob.ActorValues['Target.Name'] == '')
