--[[
BoxHUD 3.1.0, originally by aquietone, Actors version maintained by Teichoui
https://www.redguides.com/community/resources/boxhud.2088/

Recreates the traditional MQ2NetBots/MQ2HUD based HUD with an Actors
based lua/ImGui UI.

The tabs, columns and contents are all customizable through the included
boxhud-settings.lua file or individual characters boxhud-settings-server-name.lua files.
See boxhud-settings.lua for more information on configuration options.

The provided boxhud-settings.lua includes some tabs and columns to get started.

Individual character settings files will always take precedence over the default
settings file.
A specific settings file to use can also be passed in as an argument to the script.

Usage:  /lua run boxhud [settings.lua]
        /boxhud              - toggle the HUD
        /boxhud help         - list the commands
        /boxhud version      - display the running version
        /boxhud stop         - end the script
        /boxhud admin        - hide the HUD, or show it again
        /boxhud anon         - toggle showing names or class names in the Name column
        /boxhud reset [name] - request fresh Actor properties from all toons or one toon

The older /bhhelp, /bhversion, /boxhudend and /bhadmin commands still work.
--]]
--- @type Mq
local mq = require 'mq'
--- @type ImGui
require 'ImGui'

-- LFS must be downloaded from the luarocks server before anything can work
-- so do that first. This will open a dialog prompting to download lfs.dll
-- if not already present.
-- Include helper function so we can give user friendly messages
local PackageMan = require('mq.PackageMan')
local lfs = PackageMan.Require('luafilesystem', 'lfs')
if not lfs then
    print('\arError loading LuaFileSystem dependency, ending script\ax')
    mq.exit()
end

local WindowState = require 'classes.hud.windowstate'
local ConfigurationPanel = require 'classes.config.configurationpanel'
require 'impl.window'
require 'impl.windowstate'
require 'impl.character'
require 'impl.property'
require 'impl.column'
require 'impl.tab'
require 'impl.configurationpanel'

local utils = require 'utils.utils'
local settings = require 'settings.settings'
local state = require 'state'
local comms = require 'utils.comms'

local arg = {...}

-- GUI Control variables
local openGUI = true
local terminate = false
-- Per window runtime state, so closing or docking one window does not affect the others
local windowOpen = {}
local windowDocked = {}

-- Stores all live observed toon information that will be displayed
local adminMode = false

if utils.FileExists(mq.luaDir..'/boxhud.lua') then
    print_msg('lua/boxhud.lua is from an old version and is not used, you can delete it')
end

-- ImGui main function for rendering the UI window
local HUDGUI = function()
    if not openGUI then return end
    for _, name in ipairs(utils.TableKeys(state.Settings.Windows)) do
        local window = state.Settings.Windows[name]
        if window and windowOpen[window.Name] == nil then windowOpen[window.Name] = true end
        if window and windowOpen[window.Name] then
            local flags = 0
            if not window.TitleBar then flags = ImGuiWindowFlags.NoTitleBar end
            if window.Transparency then flags = bit32.bor(flags, ImGuiWindowFlags.NoBackground) end
            if window.Locked then flags = bit32.bor(flags, ImGuiWindowFlags.NoMove) end
            -- docked state is only known after Begin, so use what was seen on the previous frame
            if not windowDocked[window.Name] and window.SavePos then
                if window.pos then ImGui.SetNextWindowPos(ImVec2(window.pos.x, window.pos.y), ImGuiCond.Once) end
                if window.size then ImGui.SetNextWindowSize(ImVec2(window.size.w, window.size.h), ImGuiCond.Once) end
            end
            local colorCount, styleCount = window:drawTheme()
            local doPopRounding = false
            if window.RoundedEdges then
                ImGui.PushStyleVar(ImGuiStyleVar.WindowRounding, 10)
                doPopRounding = true
            end
            if state.WindowStates[window.Name] and state.WindowStates[window.Name].Toons then
                local windowVisibleName = 'Box HUD'
                if window.Name ~= 'default' then
                    windowVisibleName = window.Name
                end
                local windowName = windowVisibleName..'##'..state.MyName..window.Name
                if window.OverrideWindowName then
                    windowName =  windowVisibleName
                end
                local open, shouldDrawGUI = ImGui.Begin(windowName, windowOpen[window.Name], flags)
                windowOpen[window.Name] = open
                if shouldDrawGUI then
                    windowDocked[window.Name] = ImGui.IsWindowDocked()
                    local curWidth = ImGui.GetWindowWidth()
                    local curHeight = ImGui.GetWindowHeight()
                    if curWidth == 32 and curHeight == 32 then
                        ImGui.SetWindowSize(460, 177)
                        window.size = {w=460, h=177}
                    else
                        if window.AutoScaleHeight then
                            local currentSize = ImGui.GetWindowWidth()
                            local height = math.max(160, 25*(#state.WindowStates[window.Name].Toons or 0)+40)
                            ImGui.SetWindowSize(currentSize, height)
                        end
                        window.size = {w=curWidth, h=curHeight}
                    end
                    local curPos = ImGui.GetWindowPosVec()
                    window.pos = {x=curPos.x, y=curPos.y}
                    window:drawTabs()
                end
                ImGui.End()
            end
            if colorCount > 0 then ImGui.PopStyleColor(colorCount) end
            if styleCount > 0 then ImGui.PopStyleVar(styleCount) end
            if doPopRounding then ImGui.PopStyleVar(1) end
        end
    end
end

local function ToggleHud()
    -- if any window was closed with its own X, bring them all back first
    local anyClosed = false
    for _, open in pairs(windowOpen) do
        if not open then anyClosed = true end
    end
    if anyClosed then
        for name in pairs(windowOpen) do windowOpen[name] = true end
        openGUI = true
    else
        openGUI = not openGUI
    end
    if openGUI then adminMode = false end
end

local function StopScript()
    mq.imgui.destroy('BOXHUDUI')
    terminate = true
end

local function ShowVersion()
    print_msg('Version %s', state.Version)
end

local function Help()
    print_msg('Available commands:')
    print_msg('\ao/boxhud\aw: Toggle the HUD')
    print_msg('\ao/boxhud help\aw: Display this help')
    print_msg('\ao/boxhud version\aw: Display the version')
    print_msg('\ao/boxhud stop\aw: End the script')
    print_msg('\ao/boxhud admin\aw: Hide the HUD, or show it again')
    print_msg('\ao/boxhud anon\aw: Toggle class names instead of toon names')
    print_msg('\ao/boxhud reset [name]\aw: Refresh Actor properties for all toons or one toon')
end

local function Admin(action, name)
    action = action and action:lower()
    if action == nil then
        adminMode = not adminMode
        openGUI = not adminMode
        print_msg('Admin mode is \ay%s', adminMode and 'on, the HUD is hidden' or 'off')
    elseif action == 'anon' then
        state.Anonymize = not state.Anonymize
        print_msg('Showing \ay%s\at in the Name column', state.Anonymize and 'class names' or 'toon names')
    elseif action == 'reset' then
        local target = name and name:lower() ~= 'all' and name:lower() or nil
        if target and not state.Characters[target] then
            print_err('No toon named \ay%s', name)
        else
            comms.requestRefresh(target)
            print_msg('Requested fresh Actor properties from \ay%s', target or 'all toons')
        end
    else
        print_err('Unknown command \ay%s', action)
        Help()
    end
end

local function Command(action, name, target)
    action = action and action:lower()
    if action == nil or action == 'toggle' then
        ToggleHud()
    elseif action == 'help' then
        Help()
    elseif action == 'version' then
        ShowVersion()
    elseif action == 'stop' or action == 'end' then
        StopScript()
    elseif action == 'admin' then
        Admin(name, target)
    else
        Admin(action, name)
    end
end

local function SetupBindings()
    mq.bind('/boxhud', Command)
    mq.bind('/bhversion', ShowVersion)
    mq.bind('/bhhelp', Help)
    mq.bind('/boxhudend', StopScript)
    mq.bind('/bhadmin', Admin)
end

local function SetupWindowStates()
    for _,window in pairs(state.Settings.Windows) do
        state.WindowStates[window.Name] = WindowState(window.Name, window.PeerGroup or 'zone', ConfigurationPanel(window.Name))
        state.WindowStates[window.Name]:refreshToons()
    end
end

local function CheckGameState()
    if mq.TLO.MacroQuest.GameState() ~= 'INGAME' then
        print_err('Not in game, stopping BoxHUD')
        openGUI = false
        StopScript()
    end
end

local function main()
    local folder = debug.getinfo(1, 'S').source:match('([^/\\]+)[/\\]init%.lua$')
    if folder ~= 'boxhud' or not utils.FileExists(mq.luaDir..'/boxhud/init.lua') then
        print_err('BoxHUD must be in lua/boxhud and started in lower case with \ay/lua run boxhud')
        return
    end
    mq.delay(10000, function()
        local name = mq.TLO.Me.Name()
        return mq.TLO.EverQuest.GameState() == 'INGAME' and name ~= nil and name ~= ''
    end)
    state.MyName = (mq.TLO.Me.Name() or ''):gsub("'s[ _][Cc]orpse%d*$", '')
    if mq.TLO.EverQuest.GameState() ~= 'INGAME' or not state.MyName or state.MyName == '' then
        print_err('A logged-in character is required')
        return
    end
    if not settings.LoadSettings(arg) then return end
    comms.start()
    comms.tick()
    SetupBindings()
    SetupWindowStates()
    mq.imgui.init('BOXHUDUI', HUDGUI)

    -- Main run loop to populate observed property data of toons
    while not terminate do
        utils.PluginCheck()
        CheckGameState()
        if terminate then break end
        comms.processCommands()
        comms.tick()
        for _, windowName in ipairs(utils.TableKeys(state.WindowStates)) do
            if not state.Settings.Windows[windowName] then
                state.WindowStates[windowName] = nil
                windowOpen[windowName] = nil
                windowDocked[windowName] = nil
            end
        end
        local currTime = mq.gettime() / 1000
        local updatedCharacters = {}
        for _, windowName in ipairs(utils.TableKeys(state.Settings.Windows)) do
            local window = state.Settings.Windows[windowName]
            if window and openGUI and windowOpen[windowName] ~= false then
                if not state.WindowStates[windowName] then
                    state.WindowStates[windowName] = WindowState(windowName, window.PeerGroup or 'zone', ConfigurationPanel(windowName))
                end
                local windowState = state.WindowStates[windowName]
                local configPanel = windowState.ConfigPanel
                if configPanel.SelectedItemType == 'addnewproperty' and configPanel.NewProperty then
                    configPanel.NewProperty:updateWarning()
                end
                windowState:refreshToons()
                if windowState.Toons then
                    for _, charName in ipairs(windowState.Toons) do
                        local char = state.Characters[charName]
                        if char and not updatedCharacters[charName] then
                            char:updateCharacterProperties(currTime)
                            updatedCharacters[charName] = true
                        end
                    end
                    if windowState.SortByValue then windowState.ToonsDirty = true end
                end
            end
        end
        mq.delay(state.RefreshInterval)
    end
end

local succeeded, failure = xpcall(main, debug.traceback)
mq.imgui.destroy('BOXHUDUI')
comms.stop()
for _, binding in ipairs({'/bhversion', '/bhhelp', '/boxhud', '/boxhudend', '/bhadmin'}) do mq.unbind(binding) end
if not succeeded then error(failure) end
