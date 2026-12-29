local configuration = nil
local messages = {}
package.preload['mq'] = function()
    return {
        TLO = {
            Me = { CleanName = function() return 'Alice' end, Name = function() return 'Alice' end, },
            EverQuest = { Server = function() return 'Test' end, },
        },
        luaDir = 'lua',
        configDir = 'config',
        exit = function() error('Unexpected mq.exit') end,
        pickle = function() end,
    }
end
package.preload['actors'] = function() return {} end
package.preload['lfs'] = function() return {} end
package.preload['utils.utils'] = function()
    return {
        LoadTable = function(path) return loadfile(path)() end,
        IsColor = function() return false end,
        IsWritable = function() return true end,
        IsLocked = function() return false end,
        NamedTables = function(values) return values end,
        FileExists = function(path) return path == 'config/boxhud-settings-test-alice.lua' end,
        CopyFile = function() error('Existing settings must not be copied') end,
    }
end
loadfile = function() return function() return configuration end end
printMsg = function(message, ...) table.insert(messages, string.format(message, ...)) end
printErr = function() end
local settings = require('settings.settings')
require('state').MyName = 'Alice'
local state = require('state')
for _, case in ipairs({ { 3, 15, true, }, { 10, 15, true, }, { 15, 15, false, }, { 20, 20, false, }, }) do
    configuration = { StaleDataTimeout = case[1], Properties = {}, Columns = {}, Tabs = {}, }
    messages = {}
    settings.LoadSettings({})
    assert(state.StaleDataTimeout == case[2], string.format('StaleDataTimeout %s must load as %s', case[1], case[2]))
    local warned = false
    for _, message in ipairs(messages) do
        if message:find('StaleDataTimeout') then warned = true end
    end
    assert(warned == case[3], string.format('StaleDataTimeout %s must %sprint the minimum message', case[1], case[3] and '' or 'not '))
end
