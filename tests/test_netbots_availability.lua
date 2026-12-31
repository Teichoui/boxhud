local support = require('tests.support')
local utils = require('utils.utils')
local Property = require('classes.config.property')
require('impl.windowstate')
local window = require('classes.hud.windowstate')('default', 'all', {})
local character = support.Character('bob')
local state = support.state
state.Settings.Windows = {default = {PeerGroup = 'all'}}
state.Settings.Properties = {}
utils.PluginCheck()
assert(#support.sentCommands == 0)
for _, name in ipairs({'PctMana', 'TargetID', 'Class'}) do
    local property = Property({Name = name, Type = 'NetBots'})
    assert(property:validate())
    state.Settings.Properties[name] = property
end
state.Settings.Properties.Distance3D = {Type = 'Spawn', FromIDProperty = 'TargetID'}
assert(#support.sentCommands == 0)
character:updateCharacterProperties(100)
assert(character.Properties.PctMana == nil and character.Properties.Distance3D == nil)
utils.PluginCheck()
utils.PluginCheck()
assert(#support.sentCommands == 2, 'Request each plugin once per configuration change')
state.PeerSource = 'netbots'
window:refreshToons()
assert(#window.Toons == 0)
support.mq.TLO.Plugin = function() return {IsLoaded = function() return true end} end
support.mq.parse = function() return 'NULL' end
character:updateCharacterProperties(101)
assert(character.Properties.PctMana == nil)
setmetatable(support.mq.TLO, {__index = function(_, name) assert(name ~= 'NetBots', 'Reading the NetBots TLO ends the script when the plugin unloads') end})
local values = {['${NetBots.Client}'] = 'Bob', ['${NetBots[Bob].Name}'] = 'Bob', ['${NetBots[Bob].PctMana}'] = '42', ['${NetBots[Bob].Class}'] = 'Warrior',
    ['${NetBots[Bob].TargetID}'] = '55', ['${NetBots[Bob].InZone}'] = 'TRUE'}
support.mq.parse = function(expression)
    if expression:find('${Type[NetBots].Member[', 1, true) then return '1' end
    return values[expression] or 'NULL'
end
window:refreshToons()
assert(window.Toons[1] == 'bob')
character:updateCharacterProperties(102)
assert(character.Properties.PctMana == '42' and character.Properties.Class == 'Warrior')
assert(character.Properties.Distance3D == 10)
local missing = support.Character('missing')
missing:updateCharacterProperties(102)
assert(missing.Properties.PctMana == nil and missing.Properties.Distance3D == nil)
values['${NetBots[Bob].InZone}'] = 'FALSE'
character:updateCharacterProperties(103)
assert(character.Properties.Distance3D == nil)
support.mq.TLO.Plugin = function() return {IsLoaded = function() return false end} end
window:refreshToons()
character:updateCharacterProperties(103)
assert(#window.Toons == 0 and character.Properties.PctMana == nil and character.Properties.Class == nil)
assert(character.Properties.TargetID == nil and character.Properties.Distance3D == nil)
