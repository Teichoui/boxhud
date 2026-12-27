local support = require('tests.support')
package.preload['mq.icons'] = function() return {} end
package.preload['mq.PackageMan'] = function() return { Require = function() return {} end, } end
package.preload['ImGui'] = function() return {} end
package.preload['lfs'] = function() return {} end
local enum = setmetatable({}, { __index = function() return 0 end, })
ImGuiStyleVar, ImGuiCol, ImGuiWindowFlags, ImGuiCond = enum, enum, enum, enum
bit32 = { bor = function() return 0 end, }
ImVec2 = function() return {} end
ImGui = setmetatable({}, { __index = function() return function() end end, })
local comms = require('utils.comms')
for _, name in ipairs({ 'start', 'tick', 'processCommands', 'stop', }) do comms[name] = function() end end
local settings = require('settings.settings')
local state = support.state
local Window = require('classes.config.window')
settings.LoadSettings = function()
    state.Settings = { Windows = { default = Window({ Name = 'default', }), other = Window({ Name = 'other', }), }, Properties = {}, Columns = {}, Tabs = {}, }
end
local mq = support.mq
local binds = {}
local draw = nil
local drawn = {}
mq.TLO.MacroQuest = { GameState = function() return 'INGAME' end, }
mq.bind = function(name, callback) binds[name] = callback end
mq.unbind = function() end
mq.imgui = { init = function(_, callback) draw = callback end, destroy = function() end, }
require('impl.window')
require('impl.windowstate')
require('classes.hud.windowstate').refreshPeers = function(self) self.Peers = {} end
Window.drawTheme = function() return 0, 0 end
Window.drawTabs = function(self)
    table.insert(drawn, self.Name)
    if self.Name == 'default' or self.Name == 'other' then
        for index = 1, 20 do state.Settings.Windows['added' .. index] = Window({ Name = 'added' .. index, }) end
    end
end
ImGui.Begin = function() return true, true end
ImGui.GetWindowWidth = function() return 100 end
ImGui.GetWindowHeight = function() return 100 end
ImGui.GetWindowPosVec = function() return { x = 0, y = 0, } end
local function visible()
    drawn = {}
    draw()
    return #drawn > 0
end
local checked = false
mq.delay = function(_, condition)
    if condition or checked then return end
    checked = true
    draw()
    table.sort(drawn)
    assert(table.concat(drawn, ',') == 'default,other', 'Windows added while drawing must wait for the next frame')
    binds['/bhadmin']()
    assert(not visible(), 'Admin mode must hide the HUD')
    binds['/boxhud']()
    assert(visible(), '/boxhud must show the HUD')
    binds['/bhadmin']()
    assert(not visible(), 'Admin mode must hide the HUD again after /boxhud showed it')
    binds['/bhadmin']()
    assert(visible(), 'Leaving admin mode must show the HUD')
    binds['/boxhudend']()
end
assert(loadfile(testRoot .. '/init.lua'))()
assert(checked, 'The main loop must run')
