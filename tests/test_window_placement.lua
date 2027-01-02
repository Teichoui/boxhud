local support = require('tests.support')
package.preload['mq.icons'] = function() return {} end
package.preload['mq.PackageMan'] = function() return { Require = function() return {} end, } end
package.preload['ImGui'] = function() return {} end
package.preload['lfs'] = function() return {} end
local enum = setmetatable({}, { __index = function() return 0 end, })
ImGuiStyleVar, ImGuiCol, ImGuiCond = enum, enum, enum
ImGuiWindowFlags = { NoTitleBar = 1, NoMove = 2, NoResize = 4, NoBackground = 8, }
bit32 = { bor = function(...)
    local total = 0
    for _, flag in ipairs({ ..., }) do total = total + flag end
    return total
end, }
ImVec2 = function(x, y) return { x = x, y = y, } end
ImGui = setmetatable({}, { __index = function() return function() end end, })
local comms = require('utils.comms')
for _, name in ipairs({ 'start', 'tick', 'processCommands', 'stop', }) do comms[name] = function() end end
local settings = require('settings.settings')
local state = support.state
local Window = require('classes.config.window')
local saves = 0
settings.SaveSettings = function() saves = saves + 1 end
settings.LoadSettings = function()
    state.Settings = { Windows = {
        docked = Window({ Name = 'docked', SavePos = true, pos = { x = 5, y = 6, }, size = { w = 300, h = 200, }, }),
        floating = Window({ Name = 'floating', SavePos = true, Locked = true, TitleBar = true, AutoScaleHeight = true, TextSize = 400, pos = { x = 7, y = 8, }, size = { w = 300, h = 200, }, }),
    }, Properties = {}, Columns = {}, Tabs = {}, }
    return true
end
local mq = support.mq
mq.luaDir = testRoot .. '/..'
mq.TLO.MacroQuest = { GameState = function() return 'INGAME' end, }
local binds, draw = {}, nil
mq.bind = function(name, callback) binds[name] = callback end
mq.unbind = function() end
mq.imgui = { init = function(_, callback) draw = callback end, destroy = function() end, }
require('impl.window')
require('impl.windowstate')
require('classes.hud.windowstate').refreshToons = function(self) self.Toons = {} end
Window.drawTheme = function() return 0, 0 end
Window.drawTabs = function() end
local current, nextPos = nil, nil
local positions, sizes, flags, scales = {}, {}, {}, {}
ImGui.SetNextWindowPos = function(pos) nextPos = pos end
ImGui.SetNextWindowSize = function() end
ImGui.GetStyle = function() return { FontSizeBase = 13, } end
local fonts = 0
ImGui.PushFont = function(_, value)
    scales[current] = value
    fonts = fonts + 1
end
ImGui.PopFont = function() fonts = fonts - 1 end
ImGui.GetFrameHeight = function() return 20 end
ImGui.SetWindowSize = function(_, value) sizes[current] = value end
ImGui.Begin = function(name, _, windowFlags)
    current = name:match('^%a+')
    positions[current], flags[current], nextPos = nextPos, windowFlags, nil
    return true, true
end
ImGui.GetWindowDockID = function() return current == 'docked' and 9 or 0 end
ImGui.GetWindowWidth = function() return 100 end
ImGui.GetWindowHeight = function() return 100 end
ImGui.GetWindowPosVec = function() return { x = 1, y = 2, } end
ImGui.GetMainViewport = function() return { Pos = { x = 1000, y = 500, }, } end
local checked = false
mq.delay = function(_, condition)
    if condition or checked then return end
    checked = true
    local windows = state.Settings.Windows
    draw()
    assert(not positions.docked and not positions.floating, 'The dock state is not known on the first frame')
    assert(windows.floating.pos.x == 7, 'The saved position must survive the first frame')
    draw()
    assert(not positions.docked, 'A docked window must stay docked')
    assert(positions.floating.x == 7 and positions.floating.y == 8, 'A floating window must open at its saved position')
    assert(flags.floating == 6 and flags.docked == 1, 'A locked window must not move or resize')
    assert(windows.floating.TextSize == 200 and scales.floating == 26 and scales.docked == 13 and fonts == 0 and sizes.floating == 340, 'Auto height must allow for text size and the title bar')
    draw()
    assert(not positions.floating, 'The saved position must be used once')
    binds['/boxhud']()
    binds['/boxhud']('unlock')
    assert(saves == 1 and not windows.floating.Locked and not windows.floating.pos, 'The off screen position must not be saved')
    draw()
    assert(math.min(positions.docked.x, positions.floating.x) == 1030 and math.max(positions.docked.y, positions.floating.y) == 560, 'Unlocked windows must open apart at the top left')
    assert(flags.floating == 0, 'Unlocked windows must move')
    draw()
    assert(not positions.docked and not positions.floating)
    binds['/boxhud']('tabs')
    assert(windows.docked.HideTabs and windows.floating.HideTabs)
    windows.docked.HideTabs = false
    binds['/boxhud']('tabs')
    assert(not windows.docked.HideTabs and not windows.floating.HideTabs and saves == 3, 'Any hidden tabs must be shown first')
    binds['/boxhud']('stop')
end
local file = assert(io.open(testRoot .. '/init.lua', 'r'))
local source = file:read('*a')
file:close()
assert(loadstring(source, '@C:\\MQ\\lua\\boxhud\\init.lua'))()
assert(checked, 'The main loop must run')
