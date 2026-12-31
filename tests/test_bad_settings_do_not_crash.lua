local configuration = nil
local messages = {}
package.preload['mq'] = function()
    return {
        TLO = { EverQuest = { Server = function() return 'Test' end, }, },
        luaDir = 'lua', configDir = 'config', exit = function() end, gettime = function() return 1 end,
    }
end
package.preload['mq.icons'] = function() return {} end
package.preload['actors'] = function() return {} end
printf = function(text, ...) table.insert(messages, string.format(text, ...)) end
local enum = setmetatable({ COUNT = 40, }, { __index = function(_, name) return type(name) == 'string' and name ~= 'Missing' and 1 or nil end, })
ImGuiCol, ImGuiStyleVar, ImGuiInputTextFlags = enum, enum, enum
ImVec4 = function(...)
    assert(select('#', ...) == 4 and type(select(4, ...)) == 'number', 'MQ only binds ImVec4 with no values or four numbers')
    return { ... }
end
ImGui = setmetatable({
    GetCursorPosX = function() return 0 end, GetColumnWidth = function() return 0 end,
    CalcTextSize = function() return 0 end, GetScrollX = function() return 0 end,
}, { __index = function() return function() end end, })
local utils = require('utils.utils')
utils.FileExists = function(path) return path:find('^config') ~= nil end
loadfile = function() return function() return configuration end end
local good = { Name = 'Good', Color = { [0] = { PropertyName = 'Text', Color = { 1, 1, 1, 1, }, }, }, Style = { [0] = { Size = 1, }, [1] = { X = 1, Y = 2, }, }, }
configuration = { Theme = {
    good, { Name = 'NamedKeys', Color = { Text = { PropertyName = 'Text', Color = { 1, 0, 0, }, }, }, }, { Name = 'BadAlpha', Color = { [0] = { Color = { 1, 1, 1, 'x', }, }, }, }, { Name = 'NoColor', }, 5, { Name = 'BadColor', Color = { [0] = {}, }, }, { Name = 'BadId', Color = { Text = { Color = { 1, 1, 1, 1, }, }, }, },
    { Name = 'BadStyle', Color = {}, Style = { [0] = { X = 1, }, }, }, { Name = 'BadSize', Color = {}, Style = { [0] = { Size = 'x', }, }, },
    { Name = 'BadColorNumber', Color = { [99] = { PropertyName = 'Missing', Color = { 1, 1, 1, 1, }, }, }, }, { Name = 'CountColor', Color = { [0] = { PropertyName = 'COUNT', Color = { 1, 1, 1, }, }, }, }, { Name = 'BadStyleNumber', Color = {}, Style = { [40] = { Size = 1, }, }, },
    { Name = 'SizeForXY', Color = {}, Style = { [1] = { Size = 1, }, }, }, { Name = 'XYForSize', Color = {}, Style = { [0] = { X = 1, Y = 1, }, }, },
}, }
local themes = utils.loadTheme().Theme
assert(themes[1] == good and themes[2] and #utils.TableKeys(themes) == 2 and #messages == 12, 'Themes that are not valid must be left out with a message')

require('impl.window')
assert(require('classes.config.window')({ Name = 'default', Theme = 'NamedKeys', }):drawTheme() == 1, 'A color without alpha must draw')

local settings = require('settings.settings')
local state = require('state')
require('impl.character')
require('impl.property')
state.MyName = 'Alice'
local function load(values)
    configuration, messages = values, {}
    return settings.LoadSettings({}), table.concat(messages, '\n')
end
assert(load({ Properties = { ['Me.PctHPs'] = { Type = 'Observed', }, }, Windows = {}, Columns = {
    Name = { Properties = 'Me.Level', Thresholds = 5, Mappings = 'x', }, HP = { Properties = { all = 'Me.PctHPs', }, Thresholds = false, },
    Pause = { Type = 'button', Action = '/pause', Properties = 'Me.PctHPs', },
}, }))
assert(state.Settings.Windows.default, 'An empty Windows section must add the default window')
local character = require('classes.hud.character')('bob')
character.ClassName = 'war'
character.Properties = { BotInZone = true, ['Me.PctHPs'] = '50', }
character:drawColumnProperty(state.Settings.Columns.HP)
assert(state.Settings.Properties['Me.PctHPs']:references(false), 'A bad Name column must not break the reference check')
local valid, output = load({ Tabs = { General = { Name = 'General', }, }, })
assert(not valid and output:find('[Tabs General] must be a list entry', 1, true), 'A named tab key must print a message')
valid, output = load({ Properties = {
    A = { Type = 'Observed', DependsOnName = 'B', }, B = { Type = 'Observed', DependsOnName = 'A', }, C = { Type = 'Observed', DependsOnName = 'A', },
    TargetID = { Type = 'Spawn', }, Name = { Type = 'Spawn', FromIDProperty = 'TargetID', },
}, })
assert(valid and output:find('[Properties A] depends on itself', 1, true) and output:find('[Properties B] depends on itself', 1, true))
assert(not output:find('[Properties C] depends on itself', 1, true) and output:find('FromIDProperty=TargetID is a Spawn property', 1, true))

local level = state.Settings.Properties['Me.Level']
assert(not level:references(false))
state.Settings.Columns.Name.IncludeLevel = true
assert(level:references(false), 'Me.Level must count as used while Name includes Level is on')

for _, thresholds in ipairs({ { nil, 70, }, { 35, 'x', }, { 70, 35, }, { low = 35, }, { 1, 2, 3, }, 35, }) do
    valid, output = load({ Properties = { hp = { Type = 'Observed', }, }, Columns = { HP = { Properties = { all = 'hp', }, Thresholds = thresholds, }, }, })
    assert(valid and not state.Settings.Columns.HP.Thresholds and output:find('Ignoring its', 1, true), 'Bad thresholds must be ignored with a message')
end
valid, output = load({ Columns = { Empty = { Properties = {}, }, Button = { Type = 'button', Action = '', }, }, })
assert(valid and output:find('[Column Empty] Add at least one property.', 1, true) and output:find('[Column Button] Enter an action.', 1, true), 'Empty columns must print a message without stopping BoxHUD')
assert(not output:find('No windows', 1, true))
settings.ImportSettings({ Columns = { Second = { selected = true, Properties = {}, }, Press = { selected = true, Type = 'button', Action = '', }, }, })
assert(not state.Settings.Columns.Second and not state.Settings.Columns.Press, 'Empty columns must not be imported')
assert(load({ DanNetPeerGroup = 'all', Windows = { default = {}, Other = {}, }, }))
assert(state.Settings.Windows.default.PeerGroup == 'all' and state.Settings.Windows.Other.PeerGroup == 'zone')
