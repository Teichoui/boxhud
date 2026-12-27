local Property = require 'classes.config.property'
local Column = require 'classes.config.column'
local Tab = require 'classes.config.tab'
local Window = require 'classes.config.window'
local utils = require 'utils.utils'
local state = require 'state'
local comms = require 'utils.comms'
local lfs = require 'lfs'



--- @type Mq
local mq = require 'mq'

local s = {}
local settings_file = nil
local FOLDER = 'boxhud'

local function ValidateOptionalSettings()
    state.Settings.Properties = state.Settings.Properties or {}
    state.Settings.Tabs = state.Settings.Tabs or {}
    local peerSource = state.Settings['PeerSource']
    if peerSource == nil or peerSource == 'dannet' or peerSource == 'actors' then
        state.PeerSource = 'actors'
    elseif peerSource == 'netbots' then
        state.PeerSource = 'netbots'
    else
        print_err('PeerSource must be either \'actors\', \'dannet\' or \'netbots\'')
        return false
    end
    if not state.Settings['Windows'] then
        print_msg('No windows defined, adding default')
        state.Settings['Windows'] = {
            ['default'] = Window({Name='default',Tabs={},Transparency=false,TitleBar=false,pos={x=400,y=400},size={w=460,h=177},Locked=false,SavePos=true,OverrideWindowName=false,AutoScaleHeight=false,RoundedEdges=false})
        }
        for _,tab in ipairs(state.Settings['Tabs']) do
            table.insert(state.Settings['Windows']['default']['Tabs'], tab['Name'])
        end
        if state.PeerSource == 'actors' then
            local defaultGroup = state.Settings['DanNetPeerGroup']
            if defaultGroup == '' then defaultGroup = nil end
            state.Settings['Windows']['default']['PeerGroup'] = defaultGroup or 'zone'
        end
    else
        for name,window in pairs(state.Settings['Windows']) do
            window.Name = name
            if window.SavePos == nil then window.SavePos = true end
            if window.PeerGroup == nil or window.PeerGroup == '' then window.PeerGroup = 'zone' end
            state.Settings['Windows'][name] = Window(window)
        end
    end

    if state.PeerSource == 'actors' then
        local classPropertyFound = false
        local levelPropertyFound = false
        for propName, propSettings in pairs(state.Settings['Properties']) do
            if (propName == 'Me.Class' or propName == 'Me.Class.ShortName') and propSettings['Type'] == 'Observed' then
                classPropertyFound = true
                state.ClassVar = propName
            elseif propName == 'Me.Level' and propSettings['Type'] == 'Observed' then
                levelPropertyFound = true
            end
        end
        if not classPropertyFound then
            state.ClassVar = 'Me.Class.ShortName'
            state.Settings['Properties'][state.ClassVar] = { Type='Observed' }
        end
        if not levelPropertyFound then
            state.Settings['Properties']['Me.Level'] = { Type='Observed' }
        end
    elseif state.PeerSource == 'netbots' then
        state.IsUsingNetBots = true
        state.NetBotsCheckPending = true
        local windowCount = 0
        for _ in pairs(state.Settings['Windows']) do windowCount = windowCount + 1 end
        if windowCount > 1 then
            print_err('NetBots only supports 1 window')
            return false
        end
        local classPropertyFound = false
        local levelPropertyFound = false
        for propName, propSettings in pairs(state.Settings['Properties']) do
            if propName == 'Class' and propSettings['Type'] == 'NetBots' then
                classPropertyFound = true
                state.ClassVar = propName
            elseif propName == 'Level' and propSettings['Type'] == 'NetBots' then
                levelPropertyFound = true
            end
        end
        if not classPropertyFound then
            state.ClassVar = 'Class'
            state.Settings['Properties'][state.ClassVar] = { Type='NetBots' }
        end
        if not levelPropertyFound then
            state.Settings['Properties']['Level'] = { Type='NetBots' }
        end
    end
    if state.Settings['RefreshInterval'] and type(state.Settings['RefreshInterval']) == 'number' then
        state.RefreshInterval = state.Settings['RefreshInterval']
    end
    if state.Settings['StaleDataTimeout'] and type(state.Settings['StaleDataTimeout']) == 'number' then
        state.StaleDataTimeout = state.Settings['StaleDataTimeout']
        if state.StaleDataTimeout < 10 then
            print_msg('StaleDataTimeout %s is below the 10 second minimum, using 10', state.StaleDataTimeout)
            state.StaleDataTimeout = 10
        end
    end
    if not state.Settings['Colors'] then
        state.Settings['Colors'] = {}
    end
    state.Settings['Colors']['Default'] = state.Settings['Colors']['Default'] or {1,1,1}
    state.Settings['Colors']['Low'] = state.Settings['Colors']['Low'] or {1,0,0}
    state.Settings['Colors']['Medium'] = state.Settings['Colors']['Medium'] or {1,1,0}
    state.Settings['Colors']['High'] = state.Settings['Colors']['High'] or  {0,1,0}
    state.Settings['Colors']['True'] = state.Settings['Colors']['True'] or {0,1,0}
    state.Settings['Colors']['False'] = state.Settings['Colors']['False'] or {1,0,0}
    state.Settings['Colors']['InZone'] = state.Settings['Colors']['InZone'] or {0,1,0}
    state.Settings['Colors']['Invis'] = state.Settings['Colors']['Invis'] or {0.26, 0.98, 0.98}
    state.Settings['Colors']['IVU'] = state.Settings['Colors']['IVU'] or {0.95, 0.98, 0.26}
    state.Settings['Colors']['DoubleInvis'] = state.Settings['Colors']['DoubleInvis'] or {0.68, 0.98, 0.98}
    state.Settings['Colors']['NotInZone'] = state.Settings['Colors']['NotInZone'] or {1,0,0}
    state.Settings['Transparency'] = state.Settings['Transparency'] or false
    state.Settings['TitleBar'] = state.Settings['TitleBar'] or false
    return true
end

local function ValidateSettings()
    local valid = true
    if not ValidateOptionalSettings() then
        print_err('Exiting due to invalid configuration. Review the output above.')
        mq.exit()
        return
    end
    if not state.Settings['Properties'] then
        state.Settings['Properties'] = {}
    end
    for propName,propSettings in pairs(state.Settings['Properties']) do
        local property = Property(propSettings)
        property['Name'] = propName
        valid,_ = property:validate() and valid
        state.Settings['Properties'][propName] = property
    end
    if not state.Settings['Columns'] then
        state.Settings['Columns'] = {}
    end
    for columnName,columnSettings in pairs(state.Settings['Columns']) do
        local column = Column(columnSettings)
        column['Name'] = columnName
        valid,_ = column:validate() and valid
        state.Settings['Columns'][columnName] = column
    end
    if not state.Settings['Columns']['Name'] then
        state.Settings['Columns']['Name'] = {
            ["Name"] = "Name",
            ["Type"] = "property",
			["InZone"] = false,
			["Percentage"] = false,
            ["IncludeLevel"] = false,
        }
    else
        state.Settings['Columns']['Name']['IncludeLevel'] = state.Settings['Columns']['Name']['IncludeLevel'] or false
    end
    if not state.Settings['Tabs'] then
        state.Settings['Tabs'] = {}
    end
    for idx,tabSettings in pairs(state.Settings['Tabs']) do
        local tab = Tab(tabSettings)
        valid,_ = tab:validate() and valid
        state.Settings['Tabs'][idx] = tab
    end
    for _, window in pairs(state.Settings.Windows) do
        valid = window:validate() and valid
    end
    if not valid then
        print_err('Exiting due to invalid configuration. Review the output above.')
        mq.exit()
    end
end

s.LoadSettings = function(arg)
    local characterFile = string.format('boxhud-settings-%s.lua', state.MyName:lower())
    local server = mq.TLO.EverQuest.Server()
    settings_file = arg[1] or characterFile
    if not arg[1] and server and server ~= '' then
        settings_file = string.format('boxhud-settings-%s-%s.lua', server:lower(), state.MyName:lower())
    end
    local settings_path = string.format('%s/%s', mq.configDir, settings_file)
    local characterPath = string.format('%s/%s', mq.configDir, characterFile)
    local old_settings_path = string.format('%s/%s/settings/%s', mq.luaDir, FOLDER, arg[1] or characterFile)
    local default_settings_path = string.format('%s/%s/settings/%s', mq.luaDir, FOLDER, 'boxhud-settings.lua')

    if utils.FileExists(settings_path) then
        print_msg('Loading settings from file: %s', settings_file)
        state.Settings = assert(loadfile(settings_path))()
    elseif not arg[1] and utils.FileExists(characterPath) then
        print_msg('Copying config/%s to config/%s', characterFile, settings_file)
        if not utils.CopyFile(characterPath, settings_path) then
            print_err('Could not write config/%s, using config/%s', settings_file, characterFile)
            settings_file = characterFile
            settings_path = characterPath
        end
        print_msg('Loading settings from file: %s', settings_file)
        state.Settings = assert(loadfile(settings_path))()
    elseif utils.FileExists(old_settings_path) then
        -- copy old settings to new location in boxhud folder
        print_msg('Moving lua/%s/settings/%s to config/%s', FOLDER, arg[1] or characterFile, settings_file)
        if utils.CopyFile(old_settings_path, settings_path) then
            print_msg('Loading settings from file: %s', settings_file)
            state.Settings = assert(loadfile(settings_path))()
        else
            print_err('Could not write config/%s, loading lua/%s/settings/%s', settings_file, FOLDER, arg[1] or characterFile)
            state.Settings = assert(loadfile(old_settings_path))()
        end
    else
        print_msg('Loading default settings from file: boxhud-settings')
        -- Default settings
        state.Settings = require(FOLDER..'.settings.boxhud-settings')
        -- Copy defaults into toon specific settings
        if not utils.CopyFile(default_settings_path, settings_path) then
            print_err('Could not write config/%s', settings_file)
        end
    end

    ValidateSettings()
end

s.SaveSettings = function()
    local settings_path = string.format('%s/%s', mq.configDir, settings_file)
    mq.pickle(settings_path, state.Settings)
    comms.propertiesChanged()
    return true
end

local function ImportProperty(newProperties, propName, visited)
    if not propName or visited[propName] then return end
    visited[propName] = true
    local propSettings = newProperties[propName]
    if not propSettings or not propSettings.selected then return end
    if state.Settings['Properties'][propName] then
        print_err('Property \'%s\' already exists, skipping import.', propName)
        return
    end
    if propSettings.Type == 'Observed' then
        ImportProperty(newProperties, propSettings.DependsOnName, visited)
    elseif propSettings.Type == 'Spawn' then
        ImportProperty(newProperties, propSettings.FromIDProperty, visited)
    end
    local property = Property(propSettings)
    property['Name'] = propName
    local valid,_ = property:validate()
    if valid then
        state.Settings['Properties'][propName] = property
    end
end

s.ImportSettings = function(new_settings)
    if new_settings['Properties'] then
        local visited = {}
        for propName in pairs(new_settings['Properties']) do
            ImportProperty(new_settings['Properties'], propName, visited)
        end
    end
    if new_settings['Columns'] then
        for columnName,columnSettings in pairs(new_settings['Columns']) do
            if columnSettings.selected then
                if not state.Settings['Columns'][columnName] then
                    local column = Column(columnSettings)
                    column['Name'] = columnName
                    local valid,_ = column:validate()
                    if valid then
                        state.Settings['Columns'][columnName] = column
                    end
                else
                    print_err('Column \'%s\' already exists. skipping import.', columnName)
                end
            end
        end
    end
end

return s
