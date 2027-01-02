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
local settingsValid = true
settings.LoadSettings = function()
    state.Settings = { Windows = { default = Window({ Name = 'default', SavePos = true, pos = { x = 1, y = 1, }, }), other = Window({ Name = 'other', }), }, Properties = {}, Columns = {}, Tabs = {}, }
    return settingsValid
end
local mq = support.mq
mq.luaDir = testRoot .. '/..'
local binds = {}
local draw = nil
local drawn = {}
local positioned, begun = 0, 0
mq.TLO.MacroQuest = { GameState = function() return 'INGAME' end, }
mq.bind = function(name, callback) binds[name] = callback end
mq.unbind = function() end
mq.imgui = { init = function(_, callback)
    draw = callback
    draw()
    assert(positioned == begun, 'A position must only be set for a window that is drawn')
end, destroy = function() end, }
require('impl.window')
require('impl.windowstate')
require('classes.hud.windowstate').refreshToons = function(self) self.Toons = {} end
Window.drawTheme = function() return 0, 0 end
Window.drawTabs = function(self)
    table.insert(drawn, self.Name)
    if self.Name == 'default' or self.Name == 'other' then
        for index = 1, 20 do state.Settings.Windows['added' .. index] = Window({ Name = 'added' .. index, }) end
    end
end
ImGui.GetStyle = function() return { FontSizeBase = 13, } end
ImGui.SetNextWindowPos = function() positioned = positioned + 1 end
ImGui.Begin = function() begun = begun + 1 return true, true end
ImGui.GetWindowWidth = function() return 100 end
ImGui.GetWindowHeight = function() return 100 end
ImGui.GetWindowPosVec = function() return { x = 0, y = 0, } end
local function visible()
    drawn = {}
    draw()
    return #drawn > 0
end
local printed = {}
printf = function(message, ...) table.insert(printed, string.format(message, ...)) end
local function printedText(text) return table.concat(printed, '\n'):find(text, 1, true) ~= nil end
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
    binds['/boxhud']('admin')
    assert(not visible(), '/boxhud admin must hide the HUD')
    binds['/boxhud']('ADMIN')
    assert(visible(), '/boxhud admin must show the HUD again')
    binds['/boxhud']('toggle')
    assert(not visible(), '/boxhud toggle must hide the HUD')
    binds['/boxhud']('toggle')
    binds['/boxhud']('anon')
    assert(state.Anonymize, '/boxhud anon must show class names')
    binds['/boxhud']('admin', 'anon')
    assert(not state.Anonymize and visible(), '/boxhud admin anon must not hide the HUD')
    binds['/boxhud']('version')
    assert(printedText('Version ' .. state.Version))
    binds['/boxhud']('help')
    assert(printedText('/boxhud reset [name]'))
    binds['/boxhud']('reset', 'nobody')
    assert(printedText('No toon named'))
    state.Characters.bob = { getDisplayName = function() return state.Anonymize and 'WAR' or 'Bob' end, }
    binds['/boxhud']('reset', 'bob')
    assert(printedText('Bob'))
    state.Anonymize, printed = true, {}
    binds['/boxhud']('reset', 'bob')
    binds['/boxhud']('reset', 'Stranger')
    assert(printedText('WAR') and not printedText('bob') and not printedText('Stranger'), 'Anonymous mode must hide names in reset messages')
    state.Anonymize, state.Characters.bob = false, nil
    binds['/boxhud']('bogus')
    assert(printedText('Unknown command') and visible(), 'An unknown command must not change the HUD')
    binds['/boxhud']('stop')
end
os.remove = function() error('BoxHUD must not delete files') end
local file = assert(io.open(testRoot .. '/init.lua', 'r'))
local source = file:read('*a')
file:close()
for _, folder in ipairs({ 'BoxHUD', 'boxhud-main', }) do
    printed = {}
    assert(loadstring(source, '@C:/MQ/lua/' .. folder .. '/init.lua'))()
    assert(not checked and next(binds) == nil and printedText('/lua run boxhud'), folder .. ' must stop with a message')
end
settingsValid = false
assert(loadstring(source, '@C:\\MQ\\lua\\boxhud\\init.lua'))()
assert(not checked and next(binds) == nil, 'Invalid settings must stop startup')
settingsValid = true
assert(loadstring(source, '@C:\\MQ\\lua\\boxhud\\init.lua'))()
assert(checked, 'The main loop must run')
