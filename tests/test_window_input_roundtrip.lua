require('tests.support')
package.preload['mq.icons'] = function() return {} end
local enum = setmetatable({}, { __index = function() return 0 end, })
ImGuiStyleVar, ImGuiCol = enum, enum
require('impl.window')
local Window = require('classes.config.window')
local WindowInput = require('classes.inputs.windowinput')
for _, value in ipairs({ true, false, }) do
    local source = Window({ Name = 'first', Tabs = {}, Transparency = value, TitleBar = value, })
    local input = WindowInput()
    local result = (input:fromWindow(source) or input):toWindow()
    assert(result.Transparency == value and result.TitleBar == value, 'Editing a window must keep Transparency and TitleBar')
end
