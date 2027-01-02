local Window = require 'classes.config.window'
local WindowInput = require 'classes.inputs.windowinput'
local helpers = require 'utils.uihelpers'
local utils = require 'utils.utils'
local state = require 'state'
local settings = require 'settings.settings'
local comms = require 'utils.comms'
local theme = utils.loadTheme()

local currentSortSpecs = {}
local currentColumns = {}
local function GetSortValue(name, column)
    local character = state.Characters[name]
    local value = nil
    if character and character.Properties and (not column.InZone or character.Properties.BotInZone) then
        value = character:getColumnValue(column)
    end
    if value == nil or value == 'NULL' then value = -1 end
    return tostring(value)
end

local function GetSortNumber(value)
    if not value:find('^%d[%d:]*:%d%d$') then return tonumber(value) end
    local seconds = 0
    for part in value:gmatch('%d+') do seconds = seconds * 60 + tonumber(part) end
    return seconds
end

local function CompareWithSortSpecs(left, right)
    for n = 1, currentSortSpecs.SpecsCount, 1 do
        local sortSpec = currentSortSpecs:Specs(n)
        local delta = 0

        local columnName = currentColumns[sortSpec.ColumnUserID]
        local column = state.Settings.Columns[columnName]
        if not column then
            return left < right
        end
        local leftValue = nil
        local rightValue = nil
        if column.Name == 'Name' or not column.Properties then
            leftValue = tostring(left)
            rightValue = tostring(right)
        else
            leftValue = GetSortValue(left, column)
            rightValue = GetSortValue(right, column)
        end
        local leftNumber, rightNumber = GetSortNumber(leftValue), GetSortNumber(rightValue)
        if leftNumber ~= nil and rightNumber ~= nil then
            if leftNumber < rightNumber then
                delta = -1
            elseif rightNumber < leftNumber then
                delta = 1
            else
                delta = 0
            end
        elseif leftNumber ~= nil then
            -- numbers sort before non-numbers so the ordering stays consistent for table.sort
            delta = -1
        elseif rightNumber ~= nil then
            delta = 1
        else
            if leftValue < rightValue then
                delta = -1
            elseif rightValue < leftValue then
                delta = 1
            else
                delta = 0
            end
        end
        if delta ~= 0 then
            if sortSpec.SortDirection == ImGuiSortDirection.Ascending then
                return delta < 0
            end
            return delta > 0
        end
    end

    return left < right
end

function Window:drawTableTab(columns, tabName)
    local flags = bit32.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable, ImGuiTableFlags.Sortable, ImGuiTableFlags.SortMulti,
            ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.BordersH, ImGuiTableFlags.ScrollY, self.ScrollColumns and ImGuiTableFlags.ScrollX or 0)
    local lockFlag = self.Locked and ImGuiTableColumnFlags.NoReorder or 0
    if ImGui.BeginTable('##bhtable'..tabName..'\n'..table.concat(columns, '\n'), #columns, flags, 0, 0, 0.0) then
        for i, columnName in ipairs(columns) do
            local column = state.Settings['Columns'][columnName]
            if columnName == 'Name' then
                local name = ('Name (%s)###Name'):format(#state.WindowStates[self.Name].Toons)
                ImGui.TableSetupColumn(name,       bit32.bor(ImGuiTableColumnFlags.DefaultSort, ImGuiTableColumnFlags.WidthFixed, lockFlag), -1.0, i)
            elseif column['Type'] ~= 'button' then
                ImGui.TableSetupColumn(columnName, bit32.bor(ImGuiTableColumnFlags.WidthFixed, lockFlag), -1.0, i)
            else
                ImGui.TableSetupColumn(columnName, bit32.bor(ImGuiTableColumnFlags.NoSort, ImGuiTableColumnFlags.WidthFixed, lockFlag), -1.0, i)
            end
        end
        ImGui.TableSetupScrollFreeze(self.ScrollColumns and 1 or 0, 1) -- Make row always visible
        ImGui.BeginDisabled(self.Locked == true)
        local sortSpecs = ImGui.TableGetSortSpecs()
        ImGui.EndDisabled()
        if sortSpecs then
            local windowState = state.WindowStates[self.Name]
            if sortSpecs.SpecsDirty or windowState.ToonsDirty then
                if #state.WindowStates[self.Name].Toons > 0 then
                    currentSortSpecs = sortSpecs
                    currentColumns = columns
                    state.WindowStates[self.Name].SortedToons = utils.TableClone(state.WindowStates[self.Name].Toons)
                    table.sort(state.WindowStates[self.Name].SortedToons, CompareWithSortSpecs)
                    currentSortSpecs = nil
                    currentColumns = nil
                end
                sortSpecs.SpecsDirty = false
                windowState.SortByValue = sortSpecs.SpecsCount > 1 or (sortSpecs.SpecsCount == 1 and columns[sortSpecs:Specs(1).ColumnUserID] ~= 'Name')
                windowState.ToonsDirty = false
            end
        end

        -- Display data
        ImGui.TableHeadersRow()
        local clipper = ImGuiListClipper.new()
        if state.WindowStates[self.Name].SortedToons == nil then
            state.WindowStates[self.Name].SortedToons = utils.TableClone(state.WindowStates[self.Name].Toons)
        end
        clipper:Begin(#state.WindowStates[self.Name].SortedToons)
        while clipper:Step() do
            for row = clipper.DisplayStart, clipper.DisplayEnd - 1, 1 do
                local clipName = state.WindowStates[self.Name].SortedToons[row+1]
                local char = state.Characters[clipName]
                if char and char.Properties then
                    local stale = char.Stale
                    ImGui.PushID(clipName)
                    if stale then ImGui.PushStyleVar(ImGuiStyleVar.Alpha, 0.5) end
                    ImGui.TableNextRow()
                    ImGui.TableNextColumn()
                    for i,columnName in ipairs(columns) do
                        local column = state.Settings['Columns'][columnName]
                        if columnName == 'Name' then
                            char:drawNameButton()
                        else
                            -- Default column type is property (observed or spawn properties)
                            if not column['Type'] or column['Type'] == 'property' then
                                char:drawColumnProperty(column)
                            elseif column['Type'] == 'button' then
                                char:drawColumnButton(columnName, column['Action'], column['Classes'])
                            end
                        end
                        if i < #columns then
                            ImGui.TableNextColumn()
                        end
                    end
                    if stale then ImGui.PopStyleVar(1) end
                    ImGui.PopID()
                else
                    ImGui.TableNextRow()
                    ImGui.TableNextColumn()
                end
            end
        end
        clipper:End()
        ImGui.EndTable()
    end
end

local icons = require('mq.icons')
function Window:drawTabs()
    if self.HideTabs then
        local windowState = state.WindowStates[self.Name]
        local currentTab = windowState.CurrentTab
        local tab = utils.GetTabByName(utils.Set(self.Tabs)[currentTab] and currentTab or self.Tabs[1])
        if tab and tab.Columns and #tab.Columns > 0 then
            if currentTab ~= tab.Name then
                windowState.ToonsDirty = true
                windowState.CurrentTab = tab.Name
            end
            ImGui.PushID('BOXHUDTABS##'..self.Name)
            self:drawTableTab(tab.Columns, tab.Name)
            ImGui.PopID()
            return
        end
    end
    local lockedIcon = self.Locked and icons.FA_LOCK .. '##lock'..self.Name or icons.FA_UNLOCK .. '##lock'..self.Name
    if ImGui.Button(lockedIcon) then
        self.Locked = not self.Locked
        settings.SaveSettings()
    end
    ImGui.SameLine()
    if ImGui.BeginTabBar('BOXHUDTABS##'..self.Name, ImGuiTabBarFlags.Reorderable) then
        for _,tabName in ipairs(self.Tabs) do
            local tab = utils.GetTabByName(tabName)
            if not tab then
                -- window lists a tab that is not defined in the settings; show it instead of erroring
                tab = {Name = tostring(tabName)..' (missing)', Columns = {}}
            end
            if ImGui.BeginTabItem(tab['Name'], nil, ImGuiTabItemFlags.NoPushId) then
                local windowState = state.WindowStates[self.Name]
                if windowState.CurrentTab ~= tab.Name then
                    windowState.ToonsDirty = true
                    windowState.CurrentTab = tab.Name
                end
                if tab['Columns'] and #tab['Columns'] > 0 then
                    self:drawTableTab(tab['Columns'], tab['Name'])
                    ImGui.EndTabItem()
                else
                    ImGui.Text('No columns defined for tab')
                    ImGui.EndTabItem()
                end
            end
        end

        if state.PeerSource == 'actors' and ImGui.BeginTabItem('Actors##BoxHUDActors') then
            ImGui.Text('Toon group: '..state.WindowStates[self.Name].ToonGroup)
            ImGui.Text('Run BoxHUD on each toon to share properties.')
            if ImGui.Button('Refresh Properties') then comms.requestRefresh() end
            ImGui.EndTabItem()
        end

        if ImGui.BeginTabItem('Configuration##'..self.Name) then
            local currentSize = ImGui.GetWindowSizeVec()
            ImGui.SetWindowSize(currentSize.x, -1)
            state.WindowStates[self.Name].ConfigPanel:draw()
            ImGui.SetWindowSize(currentSize.x, currentSize.y)
            ImGui.EndTabItem()
        end
        ImGui.EndTabBar()
    end
end

function WindowInput:toWindow()
    return Window({Name=self.Name, PeerGroup=self.PeerGroup, Tabs=utils.TableClone(self.Tabs), SavePos=true})
end

function WindowInput:fromWindow(window)
    local input = WindowInput()
    input.Name = window.Name
    input.PeerGroup = window.PeerGroup
    input.Tabs = utils.TableClone(window.Tabs)
    input.TabCount = #window.Tabs
    return input
end

function WindowInput:draw(width, configPanel)
    ImGui.TextColored(1, 0, 1, 1, self.EditedName and 'Edit Window: '..self.EditedName or 'Add New Window')
    ImGui.Separator()
    self.Name = helpers.DrawLabelAndTextInput('Name(*): ', '##newwindowname', self.Name, 'The name of the window to be added.')
    if state.PeerSource == 'actors' then
        local toonGroup = self.PeerGroup
        if toonGroup == '' then toonGroup = nil end
        self.PeerGroup = helpers.DrawComboBox('Toon Group', toonGroup or 'zone', {'all', 'group', 'zone'}, false)
    end

    ImGui.Text('Tabs: ')
    ImGui.SameLine()
    helpers.HelpMarker('The list of tabs which will be displayed in the window.')
    for tabIdx, _ in ipairs(self.Tabs) do
        if self.Tabs[tabIdx] ~= nil then
            local tabNameList = {}
            for _,tab in ipairs(state.Settings['Tabs']) do
                table.insert(tabNameList, tab['Name'])
            end
            self.Tabs[tabIdx] = helpers.DrawComboBox("##tabcombo"..tabIdx, self.Tabs[tabIdx], tabNameList, false)
            ImGui.SameLine()
            if ImGui.Button('X##deleteRow'..tabIdx) then
                table.remove(self.Tabs, tabIdx)
                self.TabCount = self.TabCount - 1
            end
        end
    end
    if ImGui.Button('+') then
        self.TabCount = self.TabCount + 1
        self.Tabs[self.TabCount] = ''
    end

    ImGui.Separator()
    if ImGui.Button('Save##newwindow'..configPanel.Name) then
        local ok = false
        local window = self:toWindow()
        ok, self.Message = window:validate()
        if ok and self.Name ~= self.EditedName and state.Settings.Windows[self.Name] then
            ok, self.Message = false, 'That name is already used.'
        end
        if self.EditedName and not state.Settings.Windows[self.EditedName] then
            ok, self.Message = false, 'This item was renamed or deleted in another window.'
        end
        if ok then
            local edited = state.Settings.Windows[self.EditedName or self.Name]
            if edited and self.Name ~= edited.Name then
                state.Settings.Windows[edited.Name] = nil
                edited = Window(edited)
                edited.Name = self.Name
            end
            edited = edited or window
            edited.Tabs = window.Tabs
            edited.PeerGroup = window.PeerGroup
            state.Settings.Windows[self.Name] = edited
            settings.SaveSettings()
            configPanel:clearSelection()
        else
            self.Valid = false
        end
    end
    if not self.Valid then
        ImGui.SameLine()
        ImGui.PushTextWrapPos(width-10)
        ImGui.TextColored(1, 0, 0, 1, string.format('Invalid input! %s', self.Message))
        ImGui.PopTextWrapPos()
    end
end

function Window:draw(configPanel)
    ImGui.TextColored(1, 0, 1, 1, self.Name)
    ImGui.Separator()
    if ImGui.SmallButton('Edit##'..self.Name) then
        configPanel.NewWindow = WindowInput:fromWindow(self)
        configPanel.NewWindow.EditedName = self.Name
        configPanel:selectItem(nil, 'addnewwindow')
    end
    if #utils.TableKeys(state.Settings['Windows']) > 1 then
        ImGui.SameLine()
        if ImGui.SmallButton('Delete##'..self.Name) then
            state.Settings['Windows'][self.Name] = nil
            settings.SaveSettings()
            configPanel:clearSelection()
        end
    end
    helpers.DrawLabelAndTextValue('Toon Group: ', self.PeerGroup)
    ImGui.Text('Tabs:')
    if self.Tabs then
        for tabIdx,tab in ipairs(self.Tabs) do
            ImGui.Text(string.format('%d: ', tabIdx))
            ImGui.SameLine()
            ImGui.TextColored(0, 1, 0, 1, tab)
        end
    end
end

---@return integer, integer -- returns the number of pushed colors and style variables
function Window:drawTheme()
    local selected = nil
    for _, themeData in pairs(theme.Theme) do
        if themeData.Name == self.Theme then selected = themeData end
    end
    if not selected then return 0, 0 end
    local colorCount = 0
    local styleCount = 0
    for colorId, colorData in pairs(selected.Color) do
        ImGui.PushStyleColor(ImGuiCol[colorData.PropertyName] or colorId, ImVec4(colorData.Color[1], colorData.Color[2], colorData.Color[3], colorData.Color[4] or 1))
        colorCount = colorCount + 1
    end
    for styleId, styleData in pairs(selected.Style or {}) do
        if styleData.Size ~= nil then
            ImGui.PushStyleVar(ImGuiStyleVar[styleData.PropertyName] or styleId, styleData.Size)
            styleCount = styleCount + 1
        elseif styleData.X ~= nil then
            ImGui.PushStyleVar(ImGuiStyleVar[styleData.PropertyName] or styleId, styleData.X, styleData.Y)
            styleCount = styleCount + 1
        end
    end
    return colorCount, styleCount
end
