local Property = require 'classes.config.property'
local Column = require 'classes.config.column'
local Tab = require 'classes.config.tab'
local Window = require 'classes.config.window'
local utils = require 'utils.utils'
local state = require 'state'
local comms = require 'utils.comms'

--- @type Mq
local mq = require 'mq'

local settings = {}
local settings_file = nil
local FOLDER = 'boxhud'

local function ValidateSections()
    if type(state.Settings) ~= 'table' then
        print_err('The settings file did not return a table')
        return false
    end
    local valid = true
    for _, section in ipairs({'Properties', 'Columns', 'Tabs', 'Windows'}) do
        local entries = state.Settings[section]
        if entries ~= nil and type(entries) ~= 'table' then
            print_err('%s must be a table', section)
            valid = false
        else
            for name, entry in pairs(entries or {}) do
                if type(entry) ~= 'table' then
                    print_err('[%s %s] must be a table', section, tostring(name))
                    valid = false
                elseif section ~= 'Tabs' and type(name) ~= 'string' then
                    print_err('[%s %s] needs a name', section, tostring(name))
                    valid = false
                end
            end
        end
    end
    return valid
end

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
        for name, window in pairs(state.Settings['Windows']) do
            if window.PeerGroup ~= 'all' and window.PeerGroup ~= 'zone' and window.PeerGroup ~= 'group' then
                print_msg('Toon group \ay%s\at for window \ay%s\at is not all, zone or group, using zone', tostring(window.PeerGroup), name)
                window.PeerGroup = 'zone'
            end
        end
    end

    if state.PeerSource == 'actors' then
        local shortName = state.Settings['Properties']['Me.Class.ShortName']
        local className = state.Settings['Properties']['Me.Class']
        if className and className['Type'] == 'Observed' and not (shortName and shortName['Type'] == 'Observed') then
            state.ClassVar = 'Me.Class'
        else
            state.ClassVar = 'Me.Class.ShortName'
        end
        if state.ClassVar == 'Me.Class.ShortName' and not (shortName and shortName['Type'] == 'Observed') then
            state.Settings['Properties'][state.ClassVar] = { Type='Observed' }
        end
        local levelProperty = state.Settings['Properties']['Me.Level']
        if not (levelProperty and levelProperty['Type'] == 'Observed') then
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
        state.RefreshInterval = math.min(math.max(state.Settings['RefreshInterval'], 50), 5000)
        if state.RefreshInterval ~= state.Settings['RefreshInterval'] then
            print_msg('RefreshInterval %s is outside 50 to 5000 milliseconds, using %d', state.Settings['RefreshInterval'], state.RefreshInterval)
        end
    end
    if state.Settings['StaleDataTimeout'] and type(state.Settings['StaleDataTimeout']) == 'number' then
        state.StaleDataTimeout = state.Settings['StaleDataTimeout']
        if state.StaleDataTimeout < 10 then
            print_msg('StaleDataTimeout %s is below the 10 second minimum, using 10', state.StaleDataTimeout)
            state.StaleDataTimeout = 10
        end
    end
    if state.Settings['AcceptCommands'] == nil then state.Settings['AcceptCommands'] = true end
    if type(state.Settings['AcceptCommands']) ~= 'boolean' then
        print_err('AcceptCommands must be true or false')
        return false
    end
    if type(state.Settings['Colors']) ~= 'table' then state.Settings['Colors'] = {} end
    for name, color in pairs({Default={1,1,1}, Low={1,0,0}, Medium={1,1,0}, High={0,1,0}, True={0,1,0}, False={1,0,0}, InZone={0,1,0},
        Invis={0.26,0.98,0.98}, IVU={0.95,0.98,0.26}, DoubleInvis={0.68,0.98,0.98}, NotInZone={1,0,0}}) do
        if not utils.IsColor(state.Settings['Colors'][name]) then state.Settings['Colors'][name] = color end
    end
    return true
end

local function ValidateSettings()
    local valid = true
    if not ValidateSections() or not ValidateOptionalSettings() then
        print_err('Exiting due to invalid configuration. Review the output above.')
        mq.exit()
        return false
    end
    for propName,propSettings in pairs(state.Settings['Properties']) do
        local property = Property(propSettings)
        property['Name'] = propName
        valid = property:validate() and valid
        state.Settings['Properties'][propName] = property
    end
    if not state.Settings['Columns'] then
        state.Settings['Columns'] = {}
    end
    for columnName,columnSettings in pairs(state.Settings['Columns']) do
        local column = Column(columnSettings)
        column['Name'] = columnName
        valid = column:validate() and valid
        state.Settings['Columns'][columnName] = column
    end
    if not state.Settings['Columns']['Name'] then
        state.Settings['Columns']['Name'] = Column({Name='Name',Type='property',InZone=false,Percentage=false,IncludeLevel=false})
    else
        state.Settings['Columns']['Name']['IncludeLevel'] = state.Settings['Columns']['Name']['IncludeLevel'] or false
    end
    if not state.Settings['Tabs'] then
        state.Settings['Tabs'] = {}
    end
    for idx,tabSettings in pairs(state.Settings['Tabs']) do
        local tab = Tab(tabSettings)
        valid = tab:validate() and valid
        state.Settings['Tabs'][idx] = tab
    end
    for _, window in pairs(state.Settings.Windows) do
        valid = window:validate() and valid
    end
    if not valid then
        print_err('Exiting due to invalid configuration. Review the output above.')
        mq.exit()
    end
    return valid
end

local function LoadFile(path)
    local loaded, failure = utils.LoadTable(path)
    if not loaded then print_err('Unable to read \ay%s\ar: %s', path, failure) end
    return loaded
end

settings.LoadSettings = function(arg)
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
        state.Settings = LoadFile(settings_path)
    elseif not arg[1] and utils.FileExists(characterPath) then
        print_msg('Copying config/%s to config/%s', characterFile, settings_file)
        if not utils.CopyFile(characterPath, settings_path) then
            print_err('Could not write config/%s, using config/%s', settings_file, characterFile)
            settings_file = characterFile
            settings_path = characterPath
        end
        print_msg('Loading settings from file: %s', settings_file)
        state.Settings = LoadFile(settings_path)
    elseif utils.FileExists(old_settings_path) then
        -- copy old settings to new location in boxhud folder
        print_msg('Copying lua/%s/settings/%s to config/%s', FOLDER, arg[1] or characterFile, settings_file)
        if utils.CopyFile(old_settings_path, settings_path) then
            print_msg('Loading settings from file: %s', settings_file)
            state.Settings = LoadFile(settings_path)
        else
            print_err('Could not write config/%s, loading lua/%s/settings/%s', settings_file, FOLDER, arg[1] or characterFile)
            state.Settings = LoadFile(old_settings_path)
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

    return ValidateSettings()
end

settings.SaveSettings = function()
    local settings_path = string.format('%s/%s', mq.configDir, settings_file)
    mq.pickle(settings_path, state.Settings)
    comms.propertiesChanged()
    if not utils.IsWritable(settings_path) then
        print_err('Could not write config/%s, changes will be lost when BoxHUD ends', settings_file)
        return false
    end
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
    if property:validate() then
        state.Settings['Properties'][propName] = property
    end
end

settings.ImportSettings = function(new_settings)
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
                    if column:validate() then
                        state.Settings['Columns'][columnName] = column
                    end
                else
                    print_err('Column \'%s\' already exists, skipping import.', columnName)
                end
            end
        end
    end
end

return settings
