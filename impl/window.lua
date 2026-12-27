--- @type Mq
local mq = require 'mq'
local Window = require 'classes.config.window'
local WindowInput = require 'classes.inputs.windowinput'
local helpers = require 'utils.uihelpers'
local utils = require 'utils.utils'
local state = require 'state'
local settings = require 'settings.settings'
local comms = require 'utils.comms'
local theme = utils.loadTheme()

math.randomseed(os.time())
local tableRandom = math.random(1,100)

local current_sort_specs = {}
local current_columns = {}
local function CompareWithSortSpecs(a, b)
    for n = 1, current_sort_specs.SpecsCount, 1 do
        -- Here we identify columns using the ColumnUserID value that we ourselves passed to TableSetupColumn()
        -- We could also choose to identify columns based on their index (sort_spec.ColumnIndex), which is simpler!
        local sort_spec = current_sort_specs:Specs(n)
        local delta = 0

        local columnName = current_columns[sort_spec.ColumnUserID]
        local column = state.Settings.Columns[columnName]
        if not column then
            return a < b
        end
        local aVal = nil
        local bVal = nil
        if column.Name == 'Name' or not column.Properties or not column.Properties.all then
            aVal = tostring(a)
            bVal = tostring(b)
        elseif (state.Characters[a] and state.Characters[a].Properties) and (state.Characters[b] and state.Characters[b].Properties) then
            aVal = tostring((state.Characters[a] and state.Characters[a].Properties[column.Properties.all]) or -1)
            bVal = tostring((state.Characters[b] and state.Characters[b].Properties[column.Properties.all]) or -1)
        else
            aVal = tostring(a)
            bVal = tostring(b)
        end
        local aNum, bNum = tonumber(aVal), tonumber(bVal)
        if aNum ~= nil and bNum ~= nil then
            if aNum < bNum then
                delta = -1
            elseif bNum < aNum then
                delta = 1
            else
                delta = 0
            end
        elseif aNum ~= nil then
            -- numbers sort before non-numbers so the ordering stays consistent for table.sort
            delta = -1
        elseif bNum ~= nil then
            delta = 1
        else
            if aVal < bVal then
                delta = -1
            elseif bVal < aVal then
                delta = 1
            else
                delta = 0
            end
        end
        if delta ~= 0 then
            if sort_spec.SortDirection == ImGuiSortDirection.Ascending then
                return delta < 0
            end
            return delta > 0
        end
    end

    -- Always return a way to differentiate items.
    -- Your own compare function may want to avoid fallback on implicit sort specs e.g. a Name compare if it wasn't already part of the sort specs.
    return a < b
end

function Window:drawTableTab(columns, tabName)
    local flags = bit32.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable, ImGuiTableFlags.Sortable, ImGuiTableFlags.SortMulti,
            ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.BordersH, ImGuiTableFlags.ScrollY, ImGuiTableFlags.NoSavedSettings)
    if ImGui.BeginTable('##bhtable'..tabName..tostring(tableRandom), #columns, flags, 0, 0, 0.0) then
        for i, columnName in ipairs(columns) do
            local column = state.Settings['Columns'][columnName]
            if columnName == 'Name' then
                local name = ('Name (%s)###Name'):format(#state.WindowStates[self.Name].Peers)
                ImGui.TableSetupColumn(name,       bit32.bor(ImGuiTableColumnFlags.DefaultSort, ImGuiTableColumnFlags.WidthFixed),   -1.0, i)
            elseif column['Type'] ~= 'button' then
                ImGui.TableSetupColumn(columnName, ImGuiTableColumnFlags.WidthFixed,                                                 -1.0, i)
            else
                ImGui.TableSetupColumn(columnName, bit32.bor(ImGuiTableColumnFlags.NoSort, ImGuiTableColumnFlags.WidthFixed),        -1.0, i)
            end
        end
        ImGui.TableSetupScrollFreeze(0, 1) -- Make row always visible
        local sort_specs = ImGui.TableGetSortSpecs()
        if sort_specs then
            local windowState = state.WindowStates[self.Name]
            if sort_specs.SpecsDirty or windowState.PeersDirty then
                if #state.WindowStates[self.Name].Peers > 0 then
                    current_sort_specs = sort_specs
                    current_columns = columns
                    state.WindowStates[self.Name].SortedPeers = utils.TableClone(state.WindowStates[self.Name].Peers)
                    table.sort(state.WindowStates[self.Name].SortedPeers, CompareWithSortSpecs)
                    current_sort_specs = nil
                    current_columns = nil
                end
                sort_specs.SpecsDirty = false
                windowState.SortByValue = sort_specs.SpecsCount > 1 or (sort_specs.SpecsCount == 1 and columns[sort_specs:Specs(1).ColumnUserID] ~= 'Name')
                windowState.PeersDirty = false
            end
        end

        -- Display data
        ImGui.TableHeadersRow()
        local clipper = ImGuiListClipper.new()
        if state.WindowStates[self.Name].SortedPeers == nil then
            state.WindowStates[self.Name].SortedPeers = utils.TableClone(state.WindowStates[self.Name].Peers)
        end
        clipper:Begin(#state.WindowStates[self.Name].SortedPeers)
        while clipper:Step() do
            for row_n = clipper.DisplayStart, clipper.DisplayEnd - 1, 1 do
                local clipName = state.WindowStates[self.Name].SortedPeers[row_n+1]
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
                                char:drawColumnButton(columnName, column['Action'])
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
    local lockedIcon = self.Locked and icons.FA_LOCK .. '##lock'..self.Name or icons.FA_UNLOCK .. '##lock'..self.Name
    if ImGui.Button(lockedIcon) then
        --ImGuiWindowFlags.NoMove
        self.Locked = not self.Locked
        if self.Locked then
            settings.SaveSettings()
        end
    end
    ImGui.SameLine()
    if ImGui.BeginTabBar('BOXHUDTABS##'..self.Name, ImGuiTabBarFlags.Reorderable) then
        for _,tabName in ipairs(self.Tabs) do
            local tab = utils.GetTabByName(tabName)
            if not tab then
                -- window lists a tab that is not defined in the settings; show it instead of erroring
                tab = {Name = tostring(tabName)..' (missing)', Columns = {}}
            end
            if ImGui.BeginTabItem(tab['Name']) then
                local windowState = state.WindowStates[self.Name]
                if windowState.CurrentTab ~= tab.Name then
                    windowState.PeersDirty = true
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

        if state.PeerSource == 'actors' and ImGui.BeginTabItem('Actors') then
            ImGui.Text('Toon group: '..state.WindowStates[self.Name].PeerGroup)
            ImGui.Text('Run BoxHUD on each character to share properties.')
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

local function TableLength(T)
    local count = 0
    for _ in pairs(T) do count = count + 1 end
    return count
end

function WindowInput:toWindow()
    local window  = Window({})
    window.Name = self.Name
    window.PeerGroup = self.PeerGroup
    window.Tabs = {}
    for idx,tab in ipairs(self.Tabs) do
        window.Tabs[idx] = tab
    end
    if self.pos then
        window.pos = {x=self.pos.x, y=self.pos.y}
    end
    if self.size then
        window.size = {w=self.size.w, h=self.size.h}
    end
    window.Transparency = self.Transparency
    window.TitleBar = self.TitleBar
    window.Locked = self.Locked
    window.SavePos = self.SavePos
    window.OverrideWindowName = self.OverrideWindowName
    window.RoundedEdges = self.RoundedEdges
    window.AutoScaleHeight = self.AutoScaleHeight
    window.Theme = self.Theme
    return window
end

function WindowInput:fromWindow(window)
    local o = WindowInput()
    o.Name = window.Name
    o.PeerGroup = window.PeerGroup
    for idx,tab in ipairs(window.Tabs) do
        o.Tabs[idx] = tab
    end
    o.TabCount = #window['Tabs']
    if window.pos then
        o.pos = {x=window.pos.x, y=window.pos.y}
    end
    if window.size then
        o.size = {w=window.size.w, h=window.size.h}
    end
    o.Transparency = window.Transparency
    o.TitleBar = window.TitleBar
    o.Locked = window.Locked
    o.SavePos = window.SavePos
    o.OverrideWindowName = window.OverrideWindowName
    o.RoundedEdges = window.RoundedEdges
    o.AutoScaleHeight = window.AutoScaleHeight
    o.Theme = window.Theme
    return o
end

function WindowInput:draw(width, configPanel)
    ImGui.TextColored(1, 0, 1, 1, "Add New Window")
    ImGui.Separator()
    self.Name = helpers.DrawLabelAndTextInput('Name(*): ', '##newwindowname', self.Name, 'The name of the window to be added.')
    if state.PeerSource == 'actors' then
        local peerGroup = self.PeerGroup
        if peerGroup == '' then peerGroup = nil end
        self.PeerGroup = helpers.DrawComboBox('Toon Group', peerGroup or 'zone', {'all', 'group', 'zone'}, false)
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
                local tabIter = tabIdx
                for tabs = tabIdx+1, #self.Tabs do
                    self.Tabs[tabIter] = self.Tabs[tabs]
                    tabIter = tabIter+1
                end
                self.Tabs[tabIter] = nil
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
        if ok then
            if state.Settings.Windows[self.Name] then
                state.Settings.Windows[self.Name].Tabs = window.Tabs
                state.Settings.Windows[self.Name].PeerGroup = window.PeerGroup
            else
                state.Settings.Windows[self.Name] = window
            end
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
        configPanel:selectItem(nil, 'addnewwindow')
    end
    if TableLength(state.Settings['Windows']) > 1 then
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

---@return integer, integer -- returns the new counter values 
function Window:drawTheme()
    local StyleCounter = 0
    local ColorCounter = 0
    for tID, tData in pairs(theme.Theme) do
        if tData.Name == self.Theme then
            for pID, cData in pairs(tData.Color) do
                ImGui.PushStyleColor(pID, ImVec4(cData.Color[1], cData.Color[2], cData.Color[3], cData.Color[4]))
                ColorCounter = ColorCounter + 1
            end
            if tData['Style'] ~= nil then
                if next(tData['Style']) ~= nil then
                    for sID, sData in pairs (tData.Style) do
                        if sData.Size ~= nil then
                            ImGui.PushStyleVar(sID, sData.Size)
                            StyleCounter = StyleCounter + 1
                            elseif sData.X ~= nil then
                            ImGui.PushStyleVar(sID, sData.X, sData.Y)
                            StyleCounter = StyleCounter + 1
                        end
                    end
                end
            end
        end
    end
    return ColorCounter, StyleCounter
end
