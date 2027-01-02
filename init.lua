--[[
BoxHUD 3.1.0, originally by aquietone, Actors version maintained by Teichou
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
        /boxhud anon         - toggle showing toon names or class names
        /boxhud reset [name] - request fresh Actor properties from all toons or one toon
        /boxhud unlock       - unlock every window and move it to the top left of the screen
        /boxhud tabs         - hide the tabs and the lock button, or show them again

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
    printf('\at[\ayBOXHUD\at] \arError loading LuaFileSystem dependency, ending script')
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
local windowPlaced = {}

local adminMode = false

if utils.FileExists(mq.luaDir..'/boxhud.lua') then
    printMsg('lua/boxhud.lua is from an old version and is not used, you can delete it')
end

-- ImGui main function for rendering the UI window
local HUDGUI = function()
    if not openGUI then return end
    for index, name in ipairs(utils.TableKeys(state.Settings.Windows)) do
        local window = state.Settings.Windows[name]
        if window and windowOpen[window.Name] == nil then windowOpen[window.Name] = true end
        if window and windowOpen[window.Name] then
            local flags = 0
            if not window.TitleBar then flags = ImGuiWindowFlags.NoTitleBar end
            if window.Transparency then flags = bit32.bor(flags, ImGuiWindowFlags.NoBackground) end
            if window.Locked then flags = bit32.bor(flags, ImGuiWindowFlags.NoMove, ImGuiWindowFlags.NoResize) end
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
                -- docked state is only known after Begin, so use what was seen on the previous frame
                local dockStateKnown = windowDocked[window.Name] ~= nil
                if windowPlaced[window.Name] == false then
                    local viewportPos = ImGui.GetMainViewport().Pos
                    ImGui.SetNextWindowPos(ImVec2(viewportPos.x + 30 * index, viewportPos.y + 30 * index))
                elseif dockStateKnown and not windowPlaced[window.Name] and not windowDocked[window.Name] and window.SavePos then
                    if window.pos then ImGui.SetNextWindowPos(ImVec2(window.pos.x, window.pos.y)) end
                    if window.size then ImGui.SetNextWindowSize(ImVec2(window.size.w, window.size.h)) end
                end
                if dockStateKnown then windowPlaced[window.Name] = true end
                local open, shouldDrawGUI = ImGui.Begin(windowName, windowOpen[window.Name], flags)
                windowOpen[window.Name] = open
                windowDocked[window.Name] = ImGui.GetWindowDockID() ~= 0
                if shouldDrawGUI then
                    local curWidth = ImGui.GetWindowWidth()
                    local curHeight = ImGui.GetWindowHeight()
                    if curWidth == 32 and curHeight == 32 then
                        ImGui.SetWindowSize(460, 177)
                    elseif dockStateKnown then
                        if window.AutoScaleHeight then
                            local currentSize = ImGui.GetWindowWidth()
                            local height = math.max(160, 25*#state.WindowStates[window.Name].Toons+40) * math.max(window.TextSize or 100, 100) / 100
                            if window.TitleBar then height = height + ImGui.GetFrameHeight() end
                            ImGui.SetWindowSize(currentSize, height)
                        end
                        window.size = {w=curWidth, h=curHeight}
                    end
                    if dockStateKnown then
                        local curPos = ImGui.GetWindowPosVec()
                        window.pos = {x=curPos.x, y=curPos.y}
                    end
                    ImGui.PushFont(ImGui.GetFont(), ImGui.GetStyle().FontSizeBase * (window.TextSize or 100) / 100)
                    window:drawTabs()
                    ImGui.PopFont()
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

local function UnlockWindows()
    for name, window in pairs(state.Settings.Windows) do
        window.Locked = false
        window.pos = nil
        windowOpen[name] = true
        windowPlaced[name] = false
    end
    openGUI = true
    adminMode = false
    settings.SaveSettings()
    printMsg('Unlocked every window and moved it to the top left of the screen')
end

local function ToggleTabs()
    local anyHidden = false
    for _, window in pairs(state.Settings.Windows) do
        if window.HideTabs then anyHidden = true end
    end
    for _, window in pairs(state.Settings.Windows) do window.HideTabs = not anyHidden end
    settings.SaveSettings()
    printMsg('Tabs are \ay%s', anyHidden and 'shown' or 'hidden')
end

local function StopScript()
    mq.imgui.destroy('BOXHUDUI')
    terminate = true
end

local function ShowVersion()
    printMsg('Version %s', state.Version)
end

local function Help()
    printMsg('Available commands:')
    printMsg('\ao/boxhud\aw or \ao/boxhud toggle\aw: Toggle the HUD')
    printMsg('\ao/boxhud help\aw: Display this help')
    printMsg('\ao/boxhud version\aw: Display the version')
    printMsg('\ao/boxhud stop\aw or \ao/boxhud end\aw: End the script')
    printMsg('\ao/boxhud admin\aw: Hide the HUD, or show it again')
    printMsg('\ao/boxhud anon\aw: Toggle class names instead of toon names')
    printMsg('\ao/boxhud reset [name]\aw: Refresh Actor properties for all toons or one toon')
    printMsg('\ao/boxhud unlock\aw: Unlock every window and move it to the top left of the screen')
    printMsg('\ao/boxhud tabs\aw: Hide the tabs and the lock button, or show them again')
end

local function Admin(action, name)
    action = action and action:lower()
    if action == nil then
        adminMode = not adminMode
        openGUI = not adminMode
        printMsg('Admin mode is \ay%s', adminMode and 'on, the HUD is hidden' or 'off')
    elseif action == 'anon' then
        state.Anonymize = not state.Anonymize
        printMsg('Showing \ay%s', state.Anonymize and 'class names' or 'toon names')
    elseif action == 'reset' then
        local target = name and name:lower() ~= 'all' and name:lower() or nil
        local character = target and state.Characters[target]
        if target and not character then
            printErr('No toon named \ay%s', state.Anonymize and 'UNKNOWN' or name)
        else
            comms.requestRefresh(target)
            printMsg('Requested fresh Actor properties from \ay%s', character and character:getDisplayName() or 'all toons')
        end
    else
        printErr('Unknown command \ay%s', action)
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
    elseif action == 'unlock' then
        UnlockWindows()
    elseif action == 'tabs' then
        ToggleTabs()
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

local function CheckGameState()
    if mq.TLO.EverQuest.GameState() ~= 'INGAME' then
        printErr('Not in game, stopping BoxHUD')
        openGUI = false
        StopScript()
    end
end

local function main()
    local folder = debug.getinfo(1, 'S').source:match('([^/\\]+)[/\\]init%.lua$')
    if folder ~= 'boxhud' or not utils.FileExists(mq.luaDir..'/boxhud/init.lua') then
        printErr('BoxHUD must be in lua/boxhud and started in lower case with \ay/lua run boxhud')
        return
    end
    mq.delay(10000, function()
        local name = mq.TLO.Me.Name()
        return mq.TLO.EverQuest.GameState() == 'INGAME' and name ~= nil and name ~= ''
    end)
    state.MyName = (mq.TLO.Me.Name() or ''):gsub("'s[ _][Cc]orpse%d*$", '')
    if mq.TLO.EverQuest.GameState() ~= 'INGAME' or not state.MyName or state.MyName == '' then
        printErr('A logged-in character is required')
        return
    end
    if not settings.LoadSettings(arg) then return end
    comms.start()
    comms.tick()
    SetupBindings()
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
                windowPlaced[windowName] = nil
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
