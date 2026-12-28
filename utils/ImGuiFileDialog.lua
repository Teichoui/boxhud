--- @type ImGui
require 'ImGui'
local lfs = require 'lfs'

local ImGuiFileDialog = {}

-- GUI Control variables
local openGUI = false
local shouldDrawGUI = true
local selected = ''
local internalSelected = ''
local submitted = false
local needsScan = true

local sortedItems = {}

local columnIdName = 0
local columnIdSize = 1
local columnIdDate = 2

local sortMappings = {
    [0]='name',
    [1]='size',
    [2]='date',
}
local currentSortSpecs = nil
local function CompareWithSortSpecs(left, right)
    for n = 1, currentSortSpecs.SpecsCount, 1 do
        local sortSpec = currentSortSpecs:Specs(n)
        local delta = 0

        local leftValue = left[sortMappings[sortSpec.ColumnUserID]]
        local rightValue = right[sortMappings[sortSpec.ColumnUserID]]
        if sortSpec.ColumnUserID == columnIdName then
            leftValue = leftValue:lower()
            rightValue = rightValue:lower()
        end
        if leftValue < rightValue then
            delta = -1
        elseif rightValue < leftValue then
            delta = 1
        else
            delta = 0
        end

        if delta ~= 0 then
            if sortSpec.SortDirection == ImGuiSortDirection.Ascending then
                return delta < 0
            end
            return delta > 0
        end
    end

    -- Always return a way to differentiate items.
    return left.name < right.name
end

-- ImGui main function for rendering the UI window
ImGuiFileDialog.drawFileSelector = function(path, pattern)
    openGUI, shouldDrawGUI = ImGui.Begin('Select a file...', openGUI)
    if shouldDrawGUI then
        if ImGui.Button('Open') then
            openGUI = false
            selected = internalSelected
        end
        ImGui.SameLine()
        if ImGui.Button('Cancel') then
            openGUI = false
            selected = ''
        end
        ImGui.SameLine()
        internalSelected, submitted = ImGui.InputTextWithHint('##filename', 'Enter file name here...', internalSelected, ImGuiInputTextFlags.EnterReturnsTrue)
        if submitted then
            openGUI = false
            selected = internalSelected
        end
        local rescanned = needsScan
        if rescanned then
            needsScan = false
            sortedItems = {}
            for file in lfs.dir(path) do
                if file ~= '.' and file ~= '..' and file:find(pattern) then
                    local attr = lfs.attributes(path..'/'..file)
                    if attr then
                        table.insert(sortedItems, {name=file,size=attr.size,date=attr.modification})
                    end
                end
            end
        end
        if ImGui.BeginChild('FileTable') then
            local flags = bit32.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Sortable, ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.NoBordersInBody, ImGuiTableFlags.ScrollY)
            if ImGui.BeginTable('File Dialog', 3, flags) then
                ImGui.TableSetupColumn('File Name', ImGuiTableColumnFlags.DefaultSort, -1.0, columnIdName)
                ImGui.TableSetupColumn('Size', ImGuiTableColumnFlags.DefaultSort, -1.0, columnIdSize)
                ImGui.TableSetupColumn('Last Updated', ImGuiTableColumnFlags.DefaultSort, -1.0, columnIdDate)
                ImGui.TableSetupScrollFreeze(0, 1)

                local sortSpecs = ImGui.TableGetSortSpecs()
                if sortSpecs then
                    if sortSpecs.SpecsDirty or rescanned then
                        if #sortedItems > 1 then
                            currentSortSpecs = sortSpecs
                            table.sort(sortedItems, CompareWithSortSpecs)
                            currentSortSpecs = nil
                        end
                        sortSpecs.SpecsDirty = false
                    end
                end
                ImGui.TableHeadersRow()

                local clipper = ImGuiListClipper.new()
                clipper:Begin(#sortedItems)
                while clipper:Step() do
                    for row = clipper.DisplayStart, clipper.DisplayEnd - 1, 1 do
                        local file = sortedItems[row + 1]
                        if file then
                            ImGui.TableNextRow()
                            ImGui.TableNextColumn()
                            if ImGui.Selectable(file.name, internalSelected == file.name, ImGuiSelectableFlags.SpanAllColumns) then
                                if internalSelected ~= file.name then
                                    internalSelected = file.name
                                end
                            end
                            if ImGui.IsItemHovered() and ImGui.IsMouseDoubleClicked(0) then
                                openGUI = false
                                selected = internalSelected
                            end
                            ImGui.TableNextColumn()
                            ImGui.Text(file.size)
                            ImGui.TableNextColumn()
                            ImGui.Text(os.date("%c", file.date))
                        end
                    end
                end
                ImGui.EndTable()
            end
        end
        ImGui.EndChild()
    end
    ImGui.End()
end

ImGuiFileDialog.isFileSelectorOpen = function()
    return openGUI
end

ImGuiFileDialog.setFileSelectorOpen = function(open)
    openGUI = open
    -- rescan the folder each time the dialog is opened
    if open then needsScan = true end
    internalSelected = selected
end

ImGuiFileDialog.getFilename = function()
    return selected
end

ImGuiFileDialog.resetFilename = function()
    selected = ''
end

return ImGuiFileDialog
