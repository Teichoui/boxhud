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
printf = function(text, ...) table.insert(messages, string.format(text, ...)) end
require('utils.utils').FileExists = function(path) return path:find('^config') ~= nil end
loadfile = function()
    if configuration == 'broken' then return nil, 'unexpected symbol' end
    return function() return configuration end
end
local settings = require('settings.settings')
local state = require('state')
local Column = require('classes.config.column')
state.MyName = 'Alice'
local function load(values)
    configuration, messages, exits = values, {}, 0
    local valid = settings.LoadSettings({})
    return valid, table.concat(messages, '\n')
end
for _, case in ipairs({
    { 'broken', 'unexpected symbol', }, { 5, 'Unable to read', },
    { { Properties = 'x', }, 'Properties must be a table', }, { { Properties = { ['Me.Level'] = 'Observed', }, }, '[Properties Me.Level] must be a table', },
    { { Columns = { [1] = {}, }, }, '[Columns 1] needs a name', }, { { Columns = { HP = { Properties = { all = {}, }, }, }, }, 'must be non-empty', },
    { { Columns = { HP = { Properties = {}, Mappings = { A = {}, }, }, }, }, "'Mappings' must map", },
    { { Tabs = { 'General', }, }, '[Tabs 1] must be a table', }, { { Tabs = { { Name = 'General', Columns = { {}, }, }, }, }, 'must be non-empty', },
    { { Windows = { default = true, }, }, '[Windows default] must be a table', }, { { Windows = { default = { Tabs = { 5, }, }, }, }, 'must be non-empty', },
    { { AcceptCommands = 'no', }, 'AcceptCommands must be true or false', },
    { { Properties = { A = { Type = 'Observed', DependsOnName = {}, }, }, }, 'DependsOnName must be a string', },
}) do
    local valid, output = load(case[1])
    assert(not valid and exits == 1 and output:find(case[2], 1, true), 'Expected "' .. case[2] .. '", got: ' .. output)
end
local valid, output = load({
    Properties = { ['Me.Class'] = { Type = 'Observed', }, ['Me.Class.ShortName'] = { Type = 'Observed', }, }, RefreshInterval = 0, Colors = { Low = { 'x', }, },
    Columns = { Up = { Properties = { all = 'Me.Class', }, Mappings = { [true] = 'UP', [false] = false, }, }, },
    Windows = { default = { PeerGroup = 'raidteam', pos = { x = 'a', }, size = 5, }, },
})
assert(valid and exits == 0, output)
assert(state.Settings.Windows.default.PeerGroup == 'zone' and output:find('raidteam', 1, true), 'An old DanNet group must become zone with a message')
assert(state.Settings.Windows.default.pos == nil and state.Settings.Windows.default.size == nil, 'A position without numbers must be ignored')
assert(state.ClassVar == 'Me.Class.ShortName', 'The class short name must be preferred')
assert(state.RefreshInterval == 50 and output:find('RefreshInterval', 1, true))
assert(state.Settings.Colors.Low[1] == 1 and state.Settings.AcceptCommands == true)
assert(getmetatable(state.Settings.Columns.Name) == Column, 'The built-in Name column must be usable in the Configuration tab')
assert(state.Settings.Columns.Up.Mappings.TRUE == 'UP' and state.Settings.Columns.Up.Mappings.FALSE == 'false')
valid, output = load({ Properties = { A = { Type = 'Observed', DependsOnName = false, }, }, Tabs = false, Windows = false,
    Columns = { HP = { Properties = {}, Color = { 1, }, }, MP = { Properties = {}, Color = false, }, }, })
assert(valid and exits == 0 and state.Settings.Columns.HP.Color == nil and state.Settings.Columns.MP.Color == nil, output)
assert(output:find("'Color' must be three numbers, ignoring it", 1, true))
assert(load({ Properties = false, Columns = false, }), 'Sections set to false must load as empty')
valid = load({ Properties = { ['Me.Class'] = { Type = 'Observed', }, }, })
assert(valid and state.ClassVar == 'Me.Class', 'Me.Class must still work alone')
