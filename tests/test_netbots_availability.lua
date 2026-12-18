local support = require('tests.support')
local inZone = true
local utils = require('utils.utils')
local Property = require('classes.config.property')
require('impl.windowstate')
local window = require('classes.hud.windowstate')('default', 'all', {})
local character = support.Character('bob', nil)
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
character:updateCharacterProperties(100, 'all')
assert(character.Properties.PctMana == nil and character.Properties.Distance3D == nil)
utils.PluginCheck()
utils.PluginCheck()
assert(#support.sentCommands == 2, 'Request each plugin once per configuration change')
state.PeerSource = 'netbots'
window:refreshPeers()
assert(#window.Peers == 0)
support.mq.TLO.Plugin = function() return {IsLoaded = function() return true end} end
character:updateCharacterProperties(101, 'all')
assert(character.Properties.PctMana == nil)
support.mq.TLO.NetBots = setmetatable({Client = function() return 'Bob' end}, {
    __call = function(_, name)
        if name ~= 'Bob' then return {Name = function() return nil end} end
        return {Name = function() return 'Bob' end, PctMana = function() return 42 end, Class = 'WAR', TargetID = function() return 55 end, InZone = function() return inZone end}
    end,
})
window:refreshPeers()
assert(window.Peers[1] == 'bob')
character:updateCharacterProperties(102, 'all')
assert(character.Properties.PctMana == '42.00' and character.Properties.Class == 'WAR')
assert(character.Properties.Distance3D == 10)
local missing = support.Character('missing', nil)
missing:updateCharacterProperties(102, 'all')
assert(missing.Properties.PctMana == nil and missing.Properties.Distance3D == nil)
inZone = false
character:updateCharacterProperties(103, 'all')
assert(character.Properties.Distance3D == nil)
support.mq.TLO.NetBots = nil
window:refreshPeers()
character:updateCharacterProperties(103, 'all')
assert(#window.Peers == 0 and character.Properties.PctMana == nil and character.Properties.Class == nil)
assert(character.Properties.TargetID == nil and character.Properties.Distance3D == nil)
