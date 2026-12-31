require('tests.support')
package.preload['mq.icons'] = function() return {} end
local enum = setmetatable({}, { __index = function() return 0 end, })
ImGuiStyleVar, ImGuiCol = enum, enum
require('impl.window')
local Window = require('classes.config.window')
local WindowInput = require('classes.inputs.windowinput')
local source = Window({ Name = 'first', PeerGroup = 'group', Tabs = { 'one', 'two', }, })
local input = WindowInput:fromWindow(source)
table.remove(input.Tabs, 1)
local result = input:toWindow()
assert(#source.Tabs == 2 and #result.Tabs == 1 and result.PeerGroup == 'group', 'Editing must work on a copy of the tabs')
assert(result.SavePos, 'A new window must save its position before the first restart too')
