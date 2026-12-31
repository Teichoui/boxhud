local configuration = nil
local messages = {}
package.preload['mq'] = function()
    return {
        TLO = { EverQuest = { Server = function() return 'Test' end, }, },
        luaDir = 'lua',
        configDir = 'config',
        exit = function() error('Unexpected mq.exit') end,
    }
end
package.preload['actors'] = function() return {} end
package.preload['lfs'] = function() return {} end
printf = function(text, ...) table.insert(messages, string.format(text, ...)) end
require('utils.utils').FileExists = function() return true end
loadfile = function() return function() return configuration end end
local settings = require('settings.settings')
local state = require('state')
require('impl.tab')
state.MyName = 'Alice'
configuration = {
    Properties = {
        Distance3D = { Type = 'Spawn', },
        ['Me.PctHPs'] = { Type = 'Observed', DependsOnName = 'Me.Class.ShortName', DependsOnValue = 'war', },
        ['Me.PctMana'] = { Type = 'Observed', DependsOnName = 'Distance3D', },
        ['Me.Class.ShortName'] = { Type = 'Observed', },
    },
    Tabs = { { Name = 'General', }, },
    Windows = { raid = { Name = 'default', }, },
}
settings.LoadSettings({})
assert(state.Settings.Windows.raid.Name == 'raid', 'A window must take its name from its settings key')
assert(#state.Settings.Windows.raid.Tabs == 0, 'A window without tabs must load with an empty list')
assert(#state.Settings.Tabs[1].Columns == 0, 'A tab without columns must load with an empty list')
assert(require('classes.inputs.tabinput'):fromTab(state.Settings.Tabs[1]).ColumnCount == 0, 'A tab without columns must be editable')
local output = table.concat(messages, '\n')
assert(output:find('[Properties Me.PctMana] DependsOnName=Distance3D is not an Observed property', 1, true))
assert(not output:find('Me.PctHPs', 1, true), 'An Observed dependency must not warn')
messages = {}
configuration = { RefreshInterval = '500', StaleDataTimeout = '60', }
settings.LoadSettings({})
output = table.concat(messages, '\n')
assert(state.RefreshInterval == 250 and state.StaleDataTimeout == 30)
assert(output:find('RefreshInterval must be a number', 1, true) and output:find('StaleDataTimeout must be a number', 1, true), 'A quoted number must print a message')
