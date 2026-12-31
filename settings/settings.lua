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
local settingsFile = nil
local FOLDER = 'boxhud'

local function ValidateSections()
    if type(state.Settings) ~= 'table' then
        printErr('The settings file did not return a table')
        return false
    end
    local valid = true
    for _, section in ipairs({'Properties', 'Columns', 'Tabs', 'Windows'}) do
        local entries = state.Settings[section]
        if entries and type(entries) ~= 'table' then
            printErr('%s must be a table', section)
            valid = false
        else
            for name, entry in pairs(entries or {}) do
                if type(entry) ~= 'table' then
                    printErr('[%s %s] must be a table', section, tostring(name))
                    valid = false
                elseif section ~= 'Tabs' and type(name) ~= 'string' then
                    printErr('[%s %s] needs a name', section, tostring(name))
                    valid = false
                elseif section == 'Tabs' and type(name) ~= 'number' then
                    printErr('[Tabs %s] must be a list entry with a Name, not a named key', tostring(name))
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
        printErr('PeerSource must be either \'actors\', \'dannet\' or \'netbots\'')
        return false
    end
    local defaultGroup = state.Settings['DanNetPeerGroup']
    if defaultGroup == nil or defaultGroup == '' then defaultGroup = 'zone' end
    if not state.Settings['Windows'] or not next(state.Settings['Windows']) then
        state.Settings['Windows'] = {
            ['default'] = Window({Name='default',Tabs={},Transparency=false,TitleBar=false,pos={x=400,y=400},size={w=460,h=177},Locked=false,SavePos=true,OverrideWindowName=false,AutoScaleHeight=false,RoundedEdges=false})
        }
        for _,tab in ipairs(state.Settings['Tabs']) do
            table.insert(state.Settings['Windows']['default']['Tabs'], tab['Name'])
        end
        if state.PeerSource == 'actors' then
            state.Settings['Windows']['default']['PeerGroup'] = defaultGroup
        end
    else
        for name,window in pairs(state.Settings['Windows']) do
            window.Name = name
            if window.SavePos == nil then window.SavePos = true end
            if window.PeerGroup == nil or window.PeerGroup == '' then window.PeerGroup = name == 'default' and defaultGroup or 'zone' end
            state.Settings['Windows'][name] = Window(window)
        end
    end
    if state.PeerSource == 'actors' then
        for name, window in pairs(state.Settings['Windows']) do
            if window.PeerGroup ~= 'all' and window.PeerGroup ~= 'zone' and window.PeerGroup ~= 'group' then
                printMsg('Toon group \ay%s\at for window \ay%s\at is not all, zone or group, using zone', tostring(window.PeerGroup), name)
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
        if #utils.TableKeys(state.Settings['Windows']) > 1 then
            printErr('NetBots only supports 1 window')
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
    if type(state.Settings['RefreshInterval']) == 'number' then
        state.RefreshInterval = math.min(math.max(state.Settings['RefreshInterval'], 50), 5000)
        if state.RefreshInterval ~= state.Settings['RefreshInterval'] then
            printMsg('RefreshInterval %s is outside 50 to 5000 milliseconds, using %d', state.Settings['RefreshInterval'], state.RefreshInterval)
        end
    elseif state.Settings['RefreshInterval'] ~= nil then
        printErr('RefreshInterval must be a number without quotes, using %d', state.RefreshInterval)
    end
    if type(state.Settings['StaleDataTimeout']) == 'number' then
        state.StaleDataTimeout = state.Settings['StaleDataTimeout']
        if state.StaleDataTimeout < 15 then
            printMsg('StaleDataTimeout %s is below the 15 second minimum, using 15', state.StaleDataTimeout)
            state.StaleDataTimeout = 15
        end
    elseif state.Settings['StaleDataTimeout'] ~= nil then
        printErr('StaleDataTimeout must be a number without quotes, using %d', state.StaleDataTimeout)
    end
    if state.Settings['AcceptCommands'] == nil then state.Settings['AcceptCommands'] = true end
    if type(state.Settings['AcceptCommands']) ~= 'boolean' then
        printErr('AcceptCommands must be true or false')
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
        printErr('Exiting due to invalid configuration. Review the output above.')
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
        if columnName ~= 'Name' and column.Thresholds and (type(column.Thresholds) ~= 'table' or not column:validateThresholds()) then
            printErr('[Column %s] Ignoring its \'Thresholds\'', columnName)
            column.Thresholds = nil
        end
        local columnValid = column:validate()
        valid = columnValid and valid
        local emptyMessage = columnValid and column:emptyMessage()
        if emptyMessage then printErr('[Column %s] %s', columnName, emptyMessage) end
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
        printErr('Exiting due to invalid configuration. Review the output above.')
        mq.exit()
    end
    return valid
end

local function LoadFile(path)
    local loaded, failure = utils.LoadTable(path)
    if not loaded then printErr('Unable to read \ay%s\ar: %s', path, failure) end
    return loaded
end

settings.LoadSettings = function(arg)
    local characterFile = string.format('boxhud-settings-%s.lua', state.MyName:lower())
    local server = mq.TLO.EverQuest.Server()
    settingsFile = arg[1] or characterFile
    if not arg[1] and server and server ~= '' then
        settingsFile = string.format('boxhud-settings-%s-%s.lua', server:lower(), state.MyName:lower())
    end
    local settingsPath = string.format('%s/%s', mq.configDir, settingsFile)
    local characterPath = string.format('%s/%s', mq.configDir, characterFile)
    local oldSettingsPath = string.format('%s/%s/settings/%s', mq.luaDir, FOLDER, arg[1] or characterFile)
    local defaultSettingsPath = string.format('%s/%s/settings/%s', mq.luaDir, FOLDER, 'boxhud-settings.lua')

    local oldPath = settingsPath..'.old'
    if utils.IsLocked(settingsPath) or utils.IsLocked(oldPath)
        or not utils.FileExists(settingsPath) and utils.FileExists(oldPath) and not os.rename(oldPath, settingsPath) then
        printErr('Could not read config/%s or its .old copy. Close any program using them, then start BoxHUD again', settingsFile)
        mq.exit()
        return false
    end
    if utils.FileExists(settingsPath) then
        printMsg('Loading settings from file: %s', settingsFile)
        state.Settings = LoadFile(settingsPath)
    elseif not arg[1] and utils.FileExists(characterPath) then
        printMsg('Copying config/%s to config/%s', characterFile, settingsFile)
        if not utils.CopyFile(characterPath, settingsPath) then
            printErr('Could not write config/%s, using config/%s', settingsFile, characterFile)
            settingsFile = characterFile
            settingsPath = characterPath
        end
        printMsg('Loading settings from file: %s', settingsFile)
        state.Settings = LoadFile(settingsPath)
    elseif utils.FileExists(oldSettingsPath) then
        -- copy old settings from the boxhud folder to the MQ config folder
        printMsg('Copying lua/%s/settings/%s to config/%s', FOLDER, arg[1] or characterFile, settingsFile)
        if utils.CopyFile(oldSettingsPath, settingsPath) then
            printMsg('Loading settings from file: %s', settingsFile)
            state.Settings = LoadFile(settingsPath)
        else
            printErr('Could not write config/%s, loading lua/%s/settings/%s', settingsFile, FOLDER, arg[1] or characterFile)
            state.Settings = LoadFile(oldSettingsPath)
        end
    else
        printMsg('Loading default settings from file: boxhud-settings')
        -- Default settings
        state.Settings = require(FOLDER..'.settings.boxhud-settings')
        -- Copy defaults into toon specific settings
        if not utils.CopyFile(defaultSettingsPath, settingsPath) then
            printErr('Could not write config/%s', settingsFile)
        end
    end

    return ValidateSettings()
end

settings.SaveSettings = function()
    local settingsPath = string.format('%s/%s', mq.configDir, settingsFile)
    local newPath, oldPath = settingsPath..'.new', settingsPath..'.old'
    comms.propertiesChanged()
    if not utils.FileExists(settingsPath) or utils.IsWritable(settingsPath) then
        os.remove(newPath)
        mq.pickle(newPath, state.Settings)
        if utils.LoadTable(newPath) then
            if utils.FileExists(settingsPath) then
                os.remove(oldPath)
                os.rename(settingsPath, oldPath)
            end
            if os.rename(newPath, settingsPath) then
                os.remove(oldPath)
                return true
            end
            os.rename(oldPath, settingsPath)
        end
        os.remove(newPath)
    end
    printErr('Could not write config/%s, changes will be lost when BoxHUD ends', settingsFile)
    return false
end

local function ImportProperty(newProperties, propName, visited)
    if not propName or visited[propName] then return end
    visited[propName] = true
    local propSettings = newProperties[propName]
    if not propSettings or not propSettings.selected then return end
    if state.Settings['Properties'][propName] then
        printErr('Property \'%s\' already exists, skipping import.', propName)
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

settings.ImportSettings = function(newSettings)
    if newSettings['Properties'] then
        local visited = {}
        for propName in pairs(newSettings['Properties']) do
            ImportProperty(newSettings['Properties'], propName, visited)
        end
    end
    if newSettings['Columns'] then
        for columnName,columnSettings in pairs(newSettings['Columns']) do
            if columnSettings.selected then
                if not state.Settings['Columns'][columnName] then
                    local column = Column(columnSettings)
                    column['Name'] = columnName
                    if column:validate() then
                        local emptyMessage = column:emptyMessage()
                        if emptyMessage then
                            printErr('[Column %s] %s Skipping import.', columnName, emptyMessage)
                        else
                            state.Settings['Columns'][columnName] = column
                        end
                    end
                else
                    printErr('Column \'%s\' already exists, skipping import.', columnName)
                end
            end
        end
    end
end

return settings
