--- @type Mq
local mq = require 'mq'
local Property = require 'classes.config.property'
local PropertyInput = require 'classes.inputs.propertyinput'
local helpers = require 'utils.uihelpers'
local state = require 'state'
local settings = require 'settings.settings'
local utils = require 'utils.utils'

local function isNameLevel(propertyName)
    local nameColumn = state.Settings['Columns']['Name']
    return nameColumn and nameColumn.IncludeLevel and (propertyName == 'Me.Level' or propertyName == 'Level')
end

local function isRequired(propertyName)
    return propertyName == 'Me.Class.ShortName' or propertyName == state.ClassVar or propertyName == (state.PeerSource == 'netbots' and 'Level' or 'Me.Level')
end

local function renameProperty(oldName, newName)
    for _, column in pairs(state.Settings['Columns']) do
        for propKey, propName in pairs(column['Properties'] or {}) do
            if propName == oldName then column['Properties'][propKey] = newName end
        end
    end
    for _, property in pairs(state.Settings['Properties']) do
        if property['DependsOnName'] == oldName then property['DependsOnName'] = newName end
        if property['FromIDProperty'] == oldName then property['FromIDProperty'] = newName end
    end
    state.Settings['Properties'][oldName] = nil
end

function PropertyInput:toProperty()
    local property = Property({})
    property['Name'] = self.Name
    property['Type'] = 'Observed'
    if self.Type == 2 then
        property['Type'] = 'NetBots'
    elseif self.Type == 3 then
        property['Type'] = 'Spawn'
        if self.FromIDProperty ~= '' then property['FromIDProperty'] = self.FromIDProperty end
    else
        if self.DependsOnName ~= '' then property['DependsOnName'] = self.DependsOnName end
        if self.DependsOnValue ~= '' then property['DependsOnValue'] = self.DependsOnValue end
        property['Inverse'] = self.Inverse
    end
    return property
end

function PropertyInput:fromProperty(property)
    local input = PropertyInput()
    input.Name = property.Name
    input.Inverse = property.Inverse == true
    if property['Type'] == 'Observed' then
        input.Type = 1
        input.DependsOnName = property['DependsOnName'] or ''
        input.DependsOnValue = property['DependsOnValue'] or ''
    elseif property['Type'] == 'Spawn' then
        input.Type = 3
        input.FromIDProperty = property['FromIDProperty'] or ''
    else
        input.Type = 2
    end
    return input
end

function PropertyInput:updateWarning()
    if not self.showSaveWarning or self.warningName == self.Name and self.warningType == self.Type then return end
    local propertyName = self.Name
    local propertyType = self.Type
    local warningText = nil
    if propertyType == 1 then
        if mq.parse('${' .. propertyName .. '}') == 'NULL' then
            warningText = string.format('"%s" has no value on this toon right now, check the spelling', propertyName)
        end
        if ('.' .. propertyName:gsub('%[.*', '') .. '.'):find('..', 1, true) then
            warningText = string.format('"%s" has an empty part between dots', propertyName)
        end
    elseif propertyType == 2 then
        if state.PeerSource == 'netbots' and not utils.IsNetBotsMember(propertyName) then
            warningText = string.format('"NetBots" TLO Member "%s" doesn\'t look familiar.', propertyName)
        end
    elseif propertyType == 3 then
        if not mq.TLO['Spawn'][propertyName] then
            warningText = string.format('"Spawn" TLO Member "%s" doesn\'t look familiar', propertyName)
        end
    end
    self.warningName = propertyName
    self.warningType = propertyType
    self.warningText = warningText
end

function PropertyInput:draw(width, configPanel)
    ImGui.TextColored(1, 0, 1, 1, self.EditedName and 'Edit Property: '..self.EditedName or 'Add New Property')
    ImGui.Separator()
    ImGui.Text('Type: ')
    ImGui.SameLine()
    helpers.HelpMarker('Read Observed values through Actors, NetBots values through MQ2NetBots, or local Spawn values.')
    self.Type = ImGui.RadioButton("Observed", self.Type, 1)
    ImGui.SameLine()
    self.Type = ImGui.RadioButton("NetBots", self.Type, 2)
    ImGui.SameLine()
    self.Type = ImGui.RadioButton("Spawn", self.Type, 3)

    self.Name = helpers.DrawLabelAndTextInput('Name(*): ', '##newpropname', self.Name, 'The data member this property should display. Examples:\nObserved: \'Me.PctHPs\'\nNetBots: \'PctHPs\'\nSpawn: \'Distance3D\'\n')
    self.Name = self.Name:gsub('^${','')
    self.Name = self.Name:gsub('}$','')

    if self.Type == 1 then
        ImGui.PushTextWrapPos(width-17)
        ImGui.TextColored(1, 0, 0, 1, 'WARNING: Observed property names are case sensitive and must be valid TLO members on each toon that will be observed. They MUST NOT include the brackets around them like ${ }.')
        ImGui.PopTextWrapPos()
        self.DependsOnName = helpers.DrawLabelAndTextInput('DependsOnName: ', '##newpropdepname', self.DependsOnName, 'Optional. The name of another property which this property depends on. This property will be ignored for a toon if the property it depends on doesn\'t have the desired value.')
        self.DependsOnValue = helpers.DrawLabelAndTextInput('DependsOnValue: ', '##newpropdepvalue', self.DependsOnValue, 'Optional. The value of another property which this property depends on. This property will be ignored for a toon if the property it depends on doesn\'t have the desired value.')
        self.Inverse = helpers.DrawCheckBox('Inverse', '##newpropinverse', self.Inverse, 'Optional. Validate that the dependency condition is false instead of true.')
    elseif self.Type == 3 then
        self.FromIDProperty = helpers.DrawLabelAndTextInput('FromIDProperty: ', '##newpropfromid', self.FromIDProperty, 'Optional. The name of another property to use as the ID in the Spawn search. The property MUST return a Spawn ID.')
    end
    ImGui.Separator()
    if self.saveWarningName ~= self.Name or self.saveWarningType ~= self.Type then
        self.showSaveWarning = false
        self.saveWarningName = ''
        self.saveWarningType = nil
        self.warningName = nil
        self.warningType = nil
        self.warningText = nil
    end
    if not self.showSaveWarning then
        if ImGui.Button('Save##newprop'..configPanel.Name) then
            self.showSaveWarning = true
            self.saveWarningName = self.Name
            self.saveWarningType = self.Type
        end
    else
        local warningReady = self.warningName == self.Name and self.warningType == self.Type
        ImGui.BeginDisabled(not warningReady)
        if ImGui.Button('Confirm') and warningReady then
            local property = self:toProperty()
            local renamed = self.EditedName and self.Name ~= self.EditedName
            local ok = false
            if self.Name ~= self.EditedName and state.Settings['Properties'][self.Name] then
                self.Message = 'That name is already used.'
            elseif self.EditedName and not state.Settings['Properties'][self.EditedName] then
                self.Message = 'This item was renamed or deleted in another window.'
            else
                ok, self.Message = property:validate()
            end
            if ok then
                state.Settings['Properties'][self.Name] = property
                if renamed then renameProperty(self.EditedName, self.Name) end
                settings.SaveSettings()
                configPanel:clearSelection()
            else
                self.Valid = false
            end
            self.showSaveWarning = false
            self.saveWarningName = ''
            self.saveWarningType = nil
        end
        ImGui.EndDisabled()
        ImGui.PushTextWrapPos(width-10)
        if warningReady and self.warningText then
            ImGui.TextColored(1, 1, 0, 1, self.warningText)
        end
        if self.Type == 1 then
            if self.Name:find('%[') and not self.Name:find(']') then
                ImGui.TextColored(1, 1, 0, 1, string.format('Mismatched [ ] in property "%s"', self.Name))
            end
        end
        ImGui.TextColored(1, 1, 0, 1, string.format('Are you sure you want to %s property: %s', self.EditedName and 'save' or 'add', self.Name))
        ImGui.PopTextWrapPos()

    end
    if not self.Valid then
        ImGui.SameLine()
        ImGui.PushTextWrapPos(width-10)
        ImGui.TextColored(1, 0, 0, 1, string.format('Invalid input! %s', self.Message))
        ImGui.PopTextWrapPos()
    end
end

function Property:references(draw)
    local refFound = false
    for columnName,column in pairs(state.Settings['Columns']) do
        if column['Properties'] then
            for propKey,propValue in pairs(column['Properties']) do
                if propValue == self.Name then
                    refFound = true
                    if draw then
                        helpers.DrawReferenceText('Column: ', columnName, ' Property Key: ', propKey)
                    end
                end
            end
        end
    end
    for propNameIter,property in pairs(state.Settings['Properties']) do
        if property['DependsOnName'] == self.Name then
            refFound = true
            if draw then
                helpers.DrawReferenceText('Property: ', propNameIter, ' DependsOnName: ', self.Name)
            end
        elseif property['FromIDProperty'] == self.Name then
            refFound = true
            if draw then
                helpers.DrawReferenceText('Property: ', propNameIter, ' FromIDProperty: ', self.Name)
            end
        end
    end
    if isNameLevel(self.Name) then
        refFound = true
        if draw then
            helpers.DrawReferenceText('Display Settings: ', 'Name includes Level', nil, nil)
        end
    end
    return refFound
end

function Property:draw(configPanel)
    ImGui.TextColored(1, 0, 1, 1, self.Name)
    ImGui.Separator()
    if not isRequired(self.Name) then
        if ImGui.SmallButton('Edit##'..self.Name) then
            configPanel.NewProperty = PropertyInput:fromProperty(self)
            configPanel.NewProperty.EditedName = self.Name
            configPanel:selectItem(nil, 'addnewproperty')
        end
        ImGui.SameLine()
        if ImGui.SmallButton('Delete##'..self.Name) then
            if not self:references(false) then
                state.Settings['Properties'][self.Name] = nil
                settings.SaveSettings()
                configPanel:clearSelection()
            else
                printErr('Cannot delete property \ay%s\ar, it is still in use', self.Name)
            end
        end
    end
    helpers.DrawLabelAndTextValue('Type: ', self.Type)
    if self.DependsOnName then
        helpers.DrawLabelAndTextValue('DependsOnName: ', self.DependsOnName)
    end
    if self.DependsOnValue then
        helpers.DrawLabelAndTextValue('DependsOnValue: ', self.DependsOnValue)
    end
    if self.DependsOnName then
        helpers.DrawLabelAndTextValue('Inverse: ', tostring(self.Inverse))
    end
    if self.FromIDProperty then
        helpers.DrawLabelAndTextValue('FromIDProperty: ', self.FromIDProperty)
    end
    ImGui.Separator()
    ImGui.Text('References:')
    ImGui.Indent(10)
    self:references(true)
    ImGui.Indent(-10)
end
