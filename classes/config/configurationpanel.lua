--[[
The ConfigurationPanel class stores the runtime settings of the configuration tab,
including what is selected, and the input objects for creating new configurations.
--]]
local BaseClass = require 'classes.base'

local ConfigurationPanel = BaseClass(function(panel, name)
    panel.Name = name
    panel.Selected = false
    panel.SelectedItem = nil
    panel.SelectedItemType = nil
    panel.NewProperty = nil
    panel.NewColumn = nil
    panel.NewTab = nil
    panel.NewWindow = nil
    panel.LeftPaneSize = 200
    panel.BaseLeftPaneSize = 200
    panel.ImportFileName = ''
    panel.importedSettings = nil
end)

function ConfigurationPanel:clearSelection()
    self.Selected = false
    self.SelectedItem = nil
    self.SelectedItemType = nil
end

function ConfigurationPanel:selectItem(item, itemType)
    self.SelectedItem = item
    self.SelectedItemType = itemType
end

return ConfigurationPanel