local files = {
    ['lua/boxhud/settings/boxhud-settings-alice.lua'] = true,
}
local deletedPaths = {}
local copiedPaths = {}
local loadedLegacy = false
local pickled = nil
local pickledPath = nil
local copyFails = false
local errors = 0
local serverName = 'Test'
local loadedPath = nil
local configuration = {
    PeerSource = 'dannet',
    DanNetPeerGroup = 'zone',
    Properties = {},
    Columns = {},
    Tabs = {},
}
package.preload['mq'] = function()
    return {
        TLO = {
            Me = { CleanName = function() return 'Alice' end, Name = function() return 'Alice' end, },
            EverQuest = { Server = function() return serverName end, },
        },
        luaDir = 'lua',
        configDir = 'config',
        exit = function() error('Unexpected mq.exit') end,
        pickle = function(path, value) pickledPath = path pickled = value files[path] = true end,
    }
end
package.preload['actors'] = function() return {} end
package.preload['lfs'] = function()
    return {
        dir = function()
            local index = 0
            local names = { '.', '..', 'boxhud-settings-alice.lua', }
            return function() index = index + 1 return names[index] end
        end,
    }
end
package.preload['utils.utils'] = function()
    return {
        LoadTable = function(path) return loadfile(path)() end,
        IsColor = function() return false end,
        IsWritable = function() return true end,
        IsLocked = function() return false end,
        NamedTables = function(values) return values end,
        FileExists = function(path) return files[path] or false end,
        CopyFile = function(source, destination)
            assert(files[source], 'Migration source must exist')
            table.insert(copiedPaths, { source, destination, })
            if copyFails then return false end
            files[destination] = true
            return true
        end,
    }
end
package.preload['boxhud.settings.boxhud-settings'] = function()
    error('Legacy settings were replaced with defaults')
end
os.remove = function(path)
    table.insert(deletedPaths, path)
    files[path] = nil
end
os.rename = function(source, destination)
    if not files[source] or files[destination] then return nil end
    files[source], files[destination] = nil, true
    return true
end
loadfile = function(path)
    assert(files[path], 'Load target must exist')
    loadedLegacy = true
    loadedPath = path
    return function() return configuration end
end
printMsg = function() end
printErr = function() errors = errors + 1 end
local settings = require('settings.settings')
require('state').MyName = 'Alice'
settings.LoadSettings({})
assert(loadedLegacy, 'Legacy per-character settings must load')
assert(#copiedPaths == 1, 'Legacy settings must copy into the config directory')
assert(files['config/boxhud-settings-test-alice.lua'], 'Migrated settings must remain in config under the server and character name')
assert(#deletedPaths == 0, 'Loading settings must not delete legacy settings')
local state = require('state')
assert(state.StaleDataTimeout == 30, 'Settings that omit StaleDataTimeout must use the 30 second fallback')
assert(state.Settings.Windows.default.PeerGroup == 'zone', 'A missing peer group must default to zone')
assert(state.PeerSource == 'actors', 'A dannet PeerSource must run as actors')
settings.SaveSettings()
assert(pickled.PeerSource == 'dannet', 'Saving must keep the PeerSource the file had')
files = { ['config/boxhud-settings-alice.lua'] = true, }
copiedPaths = {}
deletedPaths = {}
settings.LoadSettings({})
assert(#copiedPaths == 1 and copiedPaths[1][1] == 'config/boxhud-settings-alice.lua' and copiedPaths[1][2] == 'config/boxhud-settings-test-alice.lua',
    'Settings saved under the character name alone must be copied to the server and character name')
assert(files['config/boxhud-settings-alice.lua'] and #deletedPaths == 0, 'The character-only settings file must be kept')
copiedPaths = {}
settings.LoadSettings({})
assert(#copiedPaths == 0, 'An existing server and character settings file must be used as is')
for _, missingServer in ipairs({ false, '', }) do
    serverName = missingServer or nil
    copiedPaths = {}
    loadedPath = nil
    settings.LoadSettings({})
    assert(#copiedPaths == 0 and loadedPath == 'config/boxhud-settings-alice.lua',
        'Without a server name the character-only settings file must be used as is')
end
serverName = 'Test'
copyFails = true
files = { ['config/boxhud-settings-alice.lua'] = true, }
loadedPath = nil
errors = 0
settings.LoadSettings({})
assert(loadedPath == 'config/boxhud-settings-alice.lua' and errors == 1,
    'A failed copy of the character-only settings file must report an error and load the character-only file')
settings.SaveSettings()
assert(pickledPath == 'config/boxhud-settings-alice.lua.new' and files['config/boxhud-settings-alice.lua'], 'After a failed copy, saving must update the character-only settings file that was loaded')
files = { ['lua/boxhud/settings/boxhud-settings-alice.lua'] = true, }
loadedPath = nil
errors = 0
settings.LoadSettings({})
assert(loadedPath == 'lua/boxhud/settings/boxhud-settings-alice.lua' and errors == 1,
    'A failed copy of legacy settings must report an error and load the legacy file')
settings.SaveSettings()
assert(pickledPath == 'config/boxhud-settings-test-alice.lua.new' and files['config/boxhud-settings-test-alice.lua'], 'After a failed legacy copy, saving must target the config directory')
files = { ['lua/boxhud/settings/boxhud-settings.lua'] = true, }
package.preload['boxhud.settings.boxhud-settings'] = function() return configuration end
errors = 0
settings.LoadSettings({})
assert(errors == 1 and not files['config/boxhud-settings-test-alice.lua'], 'A failed copy of the default settings must report an error')
