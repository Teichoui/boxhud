local configuration = nil
local exits = 0
local messages = {}
package.preload['mq'] = function()
    return {
        TLO = { EverQuest = { Server = function() return 'Test' end, }, },
        luaDir = 'lua',
        configDir = 'config',
        exit = function() exits = exits + 1 end,
    }
end
package.preload['actors'] = function() return {} end
package.preload['lfs'] = function() return {} end
printf = function(text, ...) table.insert(messages, string.format(text, ...)) end
require('utils.utils').FileExists = function() return true end
loadfile = function() return function() return configuration end end
local settings = require('settings.settings')
require('state').MyName = 'Alice'
for index, windows in ipairs({ false, { default = { Name = 'default', Tabs = {}, }, }, }) do
    configuration = { PeerSource = 'bogus', Windows = windows or nil, }
    messages = {}
    settings.LoadSettings({})
    local output = table.concat(messages, '\n')
    assert(exits == index, 'An invalid PeerSource must exit once')
    assert(output:find('PeerSource must be', 1, true) and output:find('Exiting due to invalid configuration', 1, true))
end
