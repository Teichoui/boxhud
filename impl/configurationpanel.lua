--- @type Mq
local mq = require 'mq'
local utils = require 'utils.utils'
local helpers = require 'utils.uihelpers'
local PropertyInput = require 'classes.inputs.propertyinput'
local ColumnInput = require 'classes.inputs.columninput'
local TabInput = require  'classes.inputs.tabinput'
local WindowInput = require 'classes.inputs.windowinput'
local ConfigurationPanel = require 'classes.config.configurationpanel'
local state = require 'state'
local settings = require 'settings.settings'
local library = require 'library'
local filedialog = require 'utils.ImGuiFileDialog'
local theme = utils.loadTheme()

function ConfigurationPanel:drawDisplaySettingsSelector()
    ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 1, 1)
    self.Selected = ImGui.Selectable('Display Settings', self.SelectedItemType == 'displaysettings')
    ImGui.PopStyleColor(1)
    if self.Selected then
        self:selectItem(nil, 'displaysettings')
    end
end

function ConfigurationPanel:drawPropertiesTreeSelector()
    ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 1, 1)
    if ImGui.TreeNodeEx('Properties##'..self.Name, ImGuiTreeNodeFlags.SpanFullWidth) then
        ImGui.PopStyleColor(1)
        ImGui.TableNextRow()
        ImGui.TableNextColumn()
        local _, addPressed = ImGui.Selectable('Add new property...', self.SelectedItemType == 'addnewproperty')
        if addPressed then
            if self.SelectedItemType ~= 'addnewproperty' or self.NewProperty.EditedName then
                self.NewProperty = PropertyInput()
            end
            self:selectItem(nil, 'addnewproperty')
        end
        self.Selected = ImGui.Selectable('Add from library...##property', self.SelectedItemType == 'addpfromlibrary')
        if self.Selected then
            if self.SelectedItemType ~= 'addpfromlibrary' then
                self:selectItem(nil, 'addpfromlibrary')
            else
                self:selectItem(self.SelectedItem, 'addpfromlibrary')
            end

        end
        for propName, _ in pairs(state.Settings['Properties']) do
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 0, 1)
            self.Selected = ImGui.Selectable(propName, self.SelectedItem == propName and self.SelectedItemType == 'property')
            if self.Selected then
                self:selectItem(propName, 'property')
            end
            ImGui.PopStyleColor(1)
        end
        ImGui.TreePop()
    else
        ImGui.PopStyleColor(1)
        if self.SelectedItemType == 'property' or self.SelectedItemType == 'addnewproperty' then
            self:selectItem(nil, nil)
        end
    end
end

function ConfigurationPanel:drawColumnTreeSelector()
    ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 1, 1)
    if ImGui.TreeNodeEx('Columns##'..self.Name, ImGuiTreeNodeFlags.SpanFullWidth) then
        ImGui.PopStyleColor(1)
        ImGui.TableNextRow()
        ImGui.TableNextColumn()
        local _, addPressed = ImGui.Selectable('Add new column...', self.SelectedItemType == 'addnewcolumn')
        if addPressed then
            if self.SelectedItemType ~= 'addnewcolumn' or self.NewColumn.EditedName then
                self.NewColumn = ColumnInput()
            end
            self:selectItem(nil, 'addnewcolumn')
        end
        self.Selected = ImGui.Selectable('Add from library...##column', self.SelectedItemType == 'addcfromlibrary')
        if self.Selected then
            if self.SelectedItemType ~= 'addcfromlibrary' then
                self:selectItem(nil, 'addcfromlibrary')
            else
                self:selectItem(self.SelectedItem, 'addcfromlibrary')
            end
        end
        for columnName, _ in pairs(state.Settings['Columns']) do
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 0, 1)
            self.Selected = ImGui.Selectable(columnName, self.SelectedItem == columnName and self.SelectedItemType == 'column')
            if self.Selected then
                self:selectItem(columnName, 'column')
            end
            ImGui.PopStyleColor(1)
        end
        ImGui.TreePop()
    else
        ImGui.PopStyleColor(1)
        if self.SelectedItemType == 'column' or self.SelectedItemType == 'addnewcolumn' then
            self:selectItem(nil, nil)
        end
    end
end

function ConfigurationPanel:drawTabTreeSelector()
    ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 1, 1)
    if ImGui.TreeNodeEx('Tabs##'..self.Name, ImGuiTreeNodeFlags.SpanFullWidth) then
        ImGui.PopStyleColor(1)
        ImGui.TableNextRow()
        ImGui.TableNextColumn()
        local _, addPressed = ImGui.Selectable('Add new tab...', self.SelectedItemType == 'addnewtab')
        if addPressed then
            if self.SelectedItemType ~= 'addnewtab' or self.NewTab.EditedName then
                self.NewTab = TabInput()
            end
            self:selectItem(nil, 'addnewtab')
        end
        for tabIdx, tab in pairs(state.Settings['Tabs']) do
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 0, 1)
            self.Selected = ImGui.Selectable(tab['Name'], self.SelectedItem == tabIdx and self.SelectedItemType == 'tab')
            if self.Selected then
                self:selectItem(tabIdx, 'tab')
            end
            ImGui.PopStyleColor(1)
        end
        ImGui.TreePop()
    else
        ImGui.PopStyleColor(1)
        if self.SelectedItemType == 'tab' or self.SelectedItemType == 'addnewtab' then
            self:selectItem(nil, nil)
        end
    end
end

function ConfigurationPanel:drawWindowTreeSelector()
    ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 1, 1)
    if ImGui.TreeNodeEx('Windows##'..self.Name, ImGuiTreeNodeFlags.SpanAvailWidth) then
        ImGui.PopStyleColor(1)
        ImGui.TableNextRow()
        ImGui.TableNextColumn()
        local _, addPressed = ImGui.Selectable('Add new window...', self.SelectedItemType == 'addnewwindow')
        if addPressed then
            if self.SelectedItemType ~= 'addnewwindow' or self.NewWindow.EditedName then
                self.NewWindow = WindowInput()
            end
            self:selectItem(nil, 'addnewwindow')
        end
        for windowName, _ in pairs(state.Settings['Windows']) do
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 0, 1)
            self.Selected = ImGui.Selectable(windowName, self.SelectedItem == windowName and self.SelectedItemType == 'window')
            if self.Selected then
                self:selectItem(windowName, 'window')
            end
            ImGui.PopStyleColor(1)
        end
        ImGui.TreePop()
    else
        ImGui.PopStyleColor(1)
        if self.SelectedItemType == 'window' or self.SelectedItemType == 'addnewwindow' then
            self:selectItem(nil, nil)
        end
    end
end

function ConfigurationPanel:drawImportSelector()
    ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 1, 1)
    self.Selected = ImGui.Selectable('Import Configuration', self.SelectedItemType == 'import')
    ImGui.PopStyleColor(1)
    if self.Selected then
        self:selectItem(nil, 'import')
    end
end

function ConfigurationPanel:drawAboutSelector()
    ImGui.PushStyleColor(ImGuiCol.Text, 1, 1, 1, 1)
    self.Selected = ImGui.Selectable('About', self.SelectedItemType == 'about')
    ImGui.PopStyleColor(1)
    if self.Selected then
        self:selectItem(nil, 'about')
    end
end

function ConfigurationPanel:drawLeftPaneWindow()
    local _, height = ImGui.GetContentRegionAvail()
    if ImGui.BeginChild("left##"..self.Name, self.LeftPaneSize, height-1, ImGuiChildFlags.Border) then
        local flags = bit32.bor(ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.ScrollY)
        if ImGui.BeginTable('##configmenu'..self.Name, 1, flags, 0, 0, 0.0) then
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            self:drawDisplaySettingsSelector()
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            self:drawPropertiesTreeSelector()
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            self:drawColumnTreeSelector()
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            self:drawTabTreeSelector()
            if state.PeerSource == 'actors' then
                ImGui.TableNextRow()
                ImGui.TableNextColumn()
                self:drawWindowTreeSelector()
            end
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            self:drawImportSelector()
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            self:drawAboutSelector()

            ImGui.EndTable()
        end
    end
    ImGui.EndChild()
end

local function DrawThemeComboBox(label, resultVar, options, helpText)
    if ImGui.BeginCombo(label, resultVar) then
        for _, themeData in pairs(options) do
            if ImGui.Selectable(themeData.Name, themeData.Name == resultVar) then
                resultVar = themeData.Name
            end
        end
        ImGui.EndCombo()
    end
    helpers.HelpMarker(helpText)
    return resultVar
end

function ConfigurationPanel:drawDisplaySettings()
    local window = state.Settings.Windows[self.Name]
    if ImGui.Button('Save Settings##displaysettings') then
        settings.SaveSettings()
        self:clearSelection()
    end
    ImGui.Separator()
    window.OverrideWindowName = helpers.DrawCheckBox('Use global window name: ', '##overridewindowname', window.OverrideWindowName, 'Do not add the toon name to the ImGui window name, so every toon shares one saved window layout.')
    window.Transparency = helpers.DrawCheckBox('Transparent Window: ', '##transparency', window.Transparency, 'Check this box to toggle transparency of the window.')
    window.TitleBar = helpers.DrawCheckBox('Show Title Bar: ', '##titlebar', window.TitleBar, 'Check this box to toggle showing the title bar.')
    window.SavePos = helpers.DrawCheckBox('Save Window Position in BoxHUD: ', '##savepos', window.SavePos, 'Open the window at the position saved in the BoxHUD settings file. It is written when you lock or unlock the window or save any setting.')
    window.AutoScaleHeight = helpers.DrawCheckBox('Auto Scale Height: ', '##autoscale', window.AutoScaleHeight, 'Auto scale height to fit toons')
    window.ScrollColumns = helpers.DrawCheckBox('Scroll Sideways: ', '##scrollcolumns', window.ScrollColumns == true, 'Scroll sideways when the columns do not fit. The first column of the tab stays in front and in view.')
    local hideTabs = helpers.DrawCheckBox('Hide Tabs: ', '##hidetabs', window.HideTabs == true, 'Hide the tabs and the lock button, and only show the tab you had open last. Saved as soon as you change it. Type /boxhud tabs to show them again.')
    if hideTabs ~= (window.HideTabs == true) then
        window.HideTabs = hideTabs
        settings.SaveSettings()
    end
    window.TextSize = ImGui.SliderInt('Text Size', window.TextSize or 100, 50, 200, '%d%%', ImGuiSliderFlags.AlwaysClamp)
    window.RoundedEdges = helpers.DrawCheckBox('Round Edges: ', '##roundedges', window.RoundedEdges, 'Use rounded edges for window style')
    window.Theme = DrawThemeComboBox('Theme', window.Theme, theme.Theme, 'Select a ThemeZ theme')
    ImGui.Separator()
    ImGui.Text('All windows on this toon:')
    local acceptCommands = helpers.DrawCheckBox('Accept commands from other toons: ', '##acceptcommands', state.Settings.AcceptCommands, 'Let your other toons run commands on this toon with BoxHUD buttons and Send Command. Saved as soon as you change it.')
    if acceptCommands ~= state.Settings.AcceptCommands then
        state.Settings.AcceptCommands = acceptCommands
        settings.SaveSettings()
    end
    local nameColumn = state.Settings.Columns.Name
    nameColumn['IncludeLevel'] = helpers.DrawCheckBox('Name includes Level: ', '##namewithlevel', nameColumn['IncludeLevel'], 'Check this box to toggle showing name and level together in the Name column.')
    ImGui.Text('Column Text Colors:')
    local colors = state.Settings.Colors
    colors['Default'] = helpers.DrawColorEditor("Default Color", colors['Default'])
    ImGui.SameLine()
    ImGui.SetCursorPosX(175 * window.TextSize / 100)
    colors['InZone'] = helpers.DrawColorEditor("Toon names in zone", colors['InZone'])
    colors['Low'] = helpers.DrawColorEditor("Below Threshold", colors['Low'])
    ImGui.SameLine()
    ImGui.SetCursorPosX(175 * window.TextSize / 100)
    colors['Invis'] = helpers.DrawColorEditor("Invis toons in zone", colors['Invis'])
    colors['Medium'] = helpers.DrawColorEditor("Medium Threshold", colors['Medium'])
    ImGui.SameLine()
    ImGui.SetCursorPosX(175 * window.TextSize / 100)
    colors['IVU'] = helpers.DrawColorEditor("IVU toons in zone", colors['IVU'])
    colors['High'] = helpers.DrawColorEditor("Above Threshold", colors['High'])
    ImGui.SameLine()
    ImGui.SetCursorPosX(175 * window.TextSize / 100)
    colors['DoubleInvis'] = helpers.DrawColorEditor("Double Invis toons in zone", colors['DoubleInvis'])
    colors['True'] = helpers.DrawColorEditor("True values", colors['True'])
    ImGui.SameLine()
    ImGui.SetCursorPosX(175 * window.TextSize / 100)
    colors['NotInZone'] = helpers.DrawColorEditor("Toons not in zone", colors['NotInZone'])
    colors['False'] = helpers.DrawColorEditor("False values", colors['False'])
end

function ConfigurationPanel:drawPropertyLibrary()
    ImGui.Text('Property Library:')
    ImGui.SameLine()
    if ImGui.Button('Add Selected Property') and self.SelectedItem then
        self.NewProperty = PropertyInput:fromProperty(library.Properties[self.SelectedItem])
        self:selectItem(nil, 'addnewproperty')
        return
    end
    local flags = bit32.bor(ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.ScrollY)
    if ImGui.BeginTable('##proplibrary'..self.Name, 1, flags, 0, 0, 0.0) then
        for idx,property in ipairs(library.Properties) do
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            self.Selected = ImGui.Selectable(property.Name, self.SelectedItem == idx)
            if self.Selected then
                self:selectItem(idx, 'addpfromlibrary')
            end
        end
        ImGui.EndTable()
    end
end

function ConfigurationPanel:drawColumnLibrary()
    ImGui.Text('Column Library:')
    ImGui.SameLine()
    if ImGui.Button('Add Selected Column') and self.SelectedItem then
        self.NewColumn = ColumnInput:fromColumn(library.Columns[self.SelectedItem])
        self:selectItem(nil, 'addnewcolumn')
        return
    end
    local flags = bit32.bor(ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.ScrollY)
    if ImGui.BeginTable('##columnlibrary'..self.Name, 1, flags, 0, 0, 0.0) then
        for idx,column in ipairs(library.Columns) do
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            self.Selected = ImGui.Selectable(column.Name, self.SelectedItem == idx)
            if self.Selected then
                self:selectItem(idx, 'addcfromlibrary')
            end
        end
        ImGui.EndTable()
    end
end

function ConfigurationPanel:drawImport()
    if ImGui.Button('Choose...') then
        filedialog.setFileSelectorOpen(true)
    end
    ImGui.SameLine()
    if ImGui.Button('Import') then
        if self.importedSettings then
            settings.ImportSettings(self.importedSettings)
            self.importedSettings = nil
            self.ImportFileName = ''
            settings.SaveSettings()
        end
    end
    if filedialog.isFileSelectorOpen() then
        filedialog.drawFileSelector(mq.configDir, '%.lua$')
    end
    if not filedialog.isFileSelectorOpen() and filedialog.getFilename() ~= '' then
        self.ImportFileName = filedialog.getFilename()
        filedialog.resetFilename()
        self.importedSettings = nil
    end
    ImGui.Text('Choosing a file runs it to read its settings. Only choose files you trust.')
    ImGui.Text('Import settings from: ' .. self.ImportFileName)
    if not self.importedSettings and self.ImportFileName ~= '' then
        local result, failure = utils.LoadTable(mq.configDir..'/'..self.ImportFileName)
        if result then
            self.importedSettings = {Properties = utils.NamedTables(result.Properties), Columns = utils.NamedTables(result.Columns)}
        else
            -- report once and clear the file name so this is not retried every frame
            printErr('Unable to import \ay%s\ar: %s', self.ImportFileName, failure)
            self.ImportFileName = ''
        end
    end
    if self.importedSettings then
        local flags = bit32.bor(ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.ScrollY)
        if ImGui.BeginTable('Import Properties', 2, flags, ImGui.GetContentRegionAvail() - 100, 200, 0.0) then
            ImGui.TableSetupColumn('Select',        bit32.bor(ImGuiTableColumnFlags.NoSort, ImGuiTableColumnFlags.WidthFixed),   -1.0, 0)
            ImGui.TableSetupColumn('Property Name', bit32.bor(ImGuiTableColumnFlags.NoSort, ImGuiTableColumnFlags.WidthFixed),   -1.0, 1)
            ImGui.TableSetupScrollFreeze(0, 1) -- Make row always visible
            ImGui.TableHeadersRow()
            for name, entry in pairs(self.importedSettings['Properties']) do
                ImGui.TableNextRow()
                ImGui.TableNextColumn()
                entry.selected = ImGui.Checkbox('##'..name, entry.selected == true)
                ImGui.TableNextColumn()
                ImGui.Text(name)
            end
            ImGui.EndTable()
        end
        if ImGui.BeginTable('Import Columns', 2, flags, ImGui.GetContentRegionAvail() - 100, 200, 0.0) then
            ImGui.TableSetupColumn('Select',        bit32.bor(ImGuiTableColumnFlags.NoSort, ImGuiTableColumnFlags.WidthFixed),   -1.0, 0)
            ImGui.TableSetupColumn('Column Name', bit32.bor(ImGuiTableColumnFlags.NoSort, ImGuiTableColumnFlags.WidthFixed),   -1.0, 1)
            ImGui.TableSetupScrollFreeze(0, 1) -- Make row always visible
            ImGui.TableHeadersRow()
            for name, entry in pairs(self.importedSettings['Columns']) do
                ImGui.TableNextRow()
                ImGui.TableNextColumn()
                entry.selected = ImGui.Checkbox('##'..name, entry.selected == true)
                ImGui.TableNextColumn()
                ImGui.Text(name)
            end
            ImGui.EndTable()
        end
    end
end

function ConfigurationPanel:drawAbout()
    ImGui.TextColored(1, 0, 1, 1, 'About')
    ImGui.Separator()
    helpers.DrawLabelAndTextValue('Version: ', state.Version)
    ImGui.Text('Originally written by aquietone. Actors version maintained by Teichou.')
end

function ConfigurationPanel:drawInfo(width)
    ImGui.PushTextWrapPos(width-17)
    ImGui.Text('To get started with configuring boxhud, select an item from the menu on the left.')
    ImGui.Text('Properties define the data members which will be either observed with Actors, read from MQ2NetBots or read from Spawn data.')
    ImGui.Text('Columns define how specific properties should be displayed.')
    ImGui.Text('Tabs define groupings of columns and will appear in the top tab bar.')
    ImGui.Text('Windows define separate instances of the boxhud window to be displayed for different groups of toons. (Actors only)')
    ImGui.PopTextWrapPos()
end

function ConfigurationPanel:drawRightPaneWindow()
    local width, height = ImGui.GetContentRegionAvail()
    if ImGui.BeginChild("right##"..self.Name, width, height-1, ImGuiChildFlags.Border) then
        if self.SelectedItemType == 'displaysettings' then
            self:drawDisplaySettings()
        elseif self.SelectedItemType == 'addnewproperty' then
            self.NewProperty:draw(width, self)
        elseif self.SelectedItemType == 'addpfromlibrary' then
            self:drawPropertyLibrary()
        elseif self.SelectedItemType == 'addnewcolumn' then
            self.NewColumn:draw(width, self)
        elseif self.SelectedItemType == 'addcfromlibrary' then
            self:drawColumnLibrary()
        elseif self.SelectedItemType == 'addnewtab' then
            self.NewTab:draw(width, self)
        elseif self.SelectedItemType == 'addnewwindow' then
            self.NewWindow:draw(width, self)
        elseif self.SelectedItemType == 'property' then
            local property = state.Settings['Properties'][self.SelectedItem]
            if property then
                property:draw(self)
            end
        elseif self.SelectedItemType == 'column' then
            local column = state.Settings['Columns'][self.SelectedItem]
            if column ~= nil then
                column:draw(self)
            end
        elseif self.SelectedItemType == 'tab' then
            local tab = state.Settings['Tabs'][self.SelectedItem]
            if tab then
                tab:draw(self)
            end
        elseif self.SelectedItemType == 'window' then
            local window = state.Settings['Windows'][self.SelectedItem]
            if window then
                window:draw(self)
            end
        elseif self.SelectedItemType == 'import' then
            self:drawImport()
        elseif self.SelectedItemType == 'about' then
            self:drawAbout()
        else
            self:drawInfo(width)
        end
    end
    ImGui.EndChild()
end

function ConfigurationPanel:drawSplitter(thickness, size, minSize)
    local cursorX, cursorY = ImGui.GetCursorPos()
    local delta = 0
    ImGui.SetCursorPosX(cursorX + size)

    ImGui.PushStyleColor(ImGuiCol.Button, 0, 0, 0, 0)
    ImGui.PushStyleColor(ImGuiCol.ButtonActive, 0, 0, 0, 0)
    ImGui.PushStyleColor(ImGuiCol.ButtonHovered, 0.6, 0.6, 0.6, 0.1)
    ImGui.Button('##splitter', thickness, -1)
    ImGui.PopStyleColor(3)

    ImGui.SetItemAllowOverlap()

    if ImGui.IsItemActive() then
        local dragDelta = ImGui.GetMouseDragDelta()
        delta = type(dragDelta) == 'number' and dragDelta or dragDelta.x

        if delta < minSize - size then
            delta = minSize - size
        end
        if delta > 275 - size then
            delta = 275 - size
        end

        size = size + delta
        self.LeftPaneSize = size
    else
        self.BaseLeftPaneSize = self.LeftPaneSize
    end
    ImGui.SetCursorPosX(cursorX)
    ImGui.SetCursorPosY(cursorY)
end

function ConfigurationPanel:draw()
    self:drawSplitter(8, self.BaseLeftPaneSize, 135)
    ImGui.PushStyleVar(ImGuiStyleVar.WindowPadding, 6, 6)
    self:drawLeftPaneWindow()
    ImGui.PopStyleVar()
    ImGui.SameLine()
    ImGui.PushStyleVar(ImGuiStyleVar.WindowPadding, 6, 6)
    self:drawRightPaneWindow()
    ImGui.PopStyleVar()
end
