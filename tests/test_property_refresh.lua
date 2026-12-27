local support = require('tests.support')
local character = support.Character('alice', nil)
support.state.Settings.Properties = { ['Me.Invis[1]'] = { Type = 'Observed', }, ['Me.Invis[2]'] = { Type = 'Observed', }, }
character.ActorValues = { ['Me.Invis[1]'] = 'TRUE', ['Me.Invis[2]'] = 'TRUE', }
character:updateCharacterProperties(100)
local shown = character.Properties
assert(shown['Me.Invis'] == 3)
support.mq.TLO.Spawn = function()
    assert(character.Properties == shown and shown['Me.Invis'] == 3, 'Rows drawn during an update must keep the finished values')
    return setmetatable({ ID = function() return 7 end, Invis = function() return false end, Type = function() return 'PC' end, }, { __call = function() return 'Alice' end, })
end
support.state.Settings.Properties = {}
character:updateCharacterProperties(101)
assert(character.Properties['Me.Invis'] == false and character.Properties['Me.Invis[1]'] == nil, 'Deleted properties must not keep affecting a toon')
character.ClassName = 'war'
character.Properties = { hp = '90', }
assert(character:getColumnValue({ Properties = { war = 'disc', all = 'hp', }, }) == '90', 'A missing class value must use the all property')
