local support = require('tests.support')
package.preload['mq.icons'] = function() return {} end
ImGuiCol = setmetatable({ Tab = 35, }, { __index = function(_, name) if name ~= 'Mine' then return 0 end end, })
ImGuiStyleVar = setmetatable({}, { __index = function() return 1 end, })
ImVec4 = function(...) return { ... } end
local pushed, vars, messages = {}, 0, {}
ImGui = setmetatable({
    PushStyleColor = function(id, color) pushed[id] = color end,
    PushStyleVar = function() vars = vars + 1 end,
}, { __index = function() return function() end end, })
local custom = nil
printf = function(message, ...) table.insert(messages, string.format(message, ...)) end
local utils = require('utils.utils')
utils.FileExists = function() return true end
loadfile = function() return custom end
custom = function() error('typo') end
local theme = utils.loadTheme()
assert(#theme.Theme > 1 and #messages == 1 and messages[1]:find('typo', 1, true), 'A broken theme file must fall back to the included themes')
theme.Theme = { { Name = 'Test', Color = { [33] = { PropertyName = 'Tab', Color = { 1, 2, 3, 4, }, }, [99] = { PropertyName = 'Mine', Color = { 1, 1, 1, 1, }, }, }, Style = { { Size = 3, }, { X = 1, Y = 2, }, }, }, }
require('impl.window')
local Window = require('classes.config.window')
local colors, styles = Window({ Name = 'default', Theme = 'Test', }):drawTheme()
assert(colors == 2 and styles == 2 and vars == 2)
assert(pushed[35] and not pushed[33], 'Colors must be found by name because their numbers change between ImGui versions')
assert(pushed[99], 'Unknown names must use their number')
colors, styles = Window({ Name = 'default', }):drawTheme()
assert(colors == 0 and styles == 0)
