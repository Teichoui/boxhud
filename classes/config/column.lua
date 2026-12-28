--[[
The Column class represents the static configuration of a column defined in boxhud-settings
--]]
local BaseClass = require 'classes.base'
local state = require 'state'
local utils = require 'utils.utils'

local Column = BaseClass(function(column,columnSettings)
    column.Name = columnSettings['Name']
    column.Type = columnSettings['Type']
    column.Properties = columnSettings['Properties']
    column.Mappings = columnSettings['Mappings']
    column.Thresholds = columnSettings['Thresholds']
    column.Percentage = columnSettings['Percentage']
    column.Ascending = columnSettings['Ascending']
    column.InZone = columnSettings['InZone']
    column.Action = columnSettings['Action']
    column.IncludeLevel = columnSettings['IncludeLevel']
    column.OwnColor = columnSettings['OwnColor']
    column.Color = columnSettings['Color']
    column.Prettify = columnSettings['Prettify']
end)

function Column:validateProperties()
    local message = nil
    local valid = true
    for _,propName in pairs(self.Properties) do
        if type(propName) == 'string' and string.len(propName) > 0 then
            if not state.Settings['Properties'][propName] then
                message = string.format('Column \'Properties\' must reference a valid \'Observed\', \'NetBots\' or \'Spawn\' property. Name=%s', propName)
                printErr('[Column %s] %s', self.Name, message)
                valid = false
            end
        else
            message = 'Column \'Properties\' must be non-empty \'string\''
            printErr('[Column %s] %s', self.Name, message)
            valid = false
        end
    end
    return valid, message
end

function Column:validateMappings()
    local mappings = {}
    for key, value in pairs(self.Mappings) do
        if type(key) == 'table' or type(key) == 'function' or type(value) == 'table' or type(value) == 'function' then
            local message = 'Column \'Mappings\' must map one text, number or true/false value to another'
            printErr('[Column %s] %s', self.Name, message)
            return false, message
        end
        local name = type(key) == 'boolean' and tostring(key):upper() or tostring(key)
        if type(key) == 'string' or mappings[name] == nil then mappings[name] = tostring(value) end
    end
    self.Mappings = mappings
    return true
end

function Column:validateThresholds()
    local message = nil
    if #self.Thresholds > 2 then
        message = 'Column \'Thresholds\' may contain either 1 or 2 number values, no more'
        printErr('[Column %s] %s', self.Name, message)
        return false, message
    else
        for thresholdIdx, value in ipairs(self.Thresholds) do
            if type(value) ~= 'number' then
                message = 'Column \'Thresholds\' values must be numbers in ascending order'
                printErr('[Column %s] %s', self.Name, message)
                return false, message
            end
            if thresholdIdx == 2 and value < self.Thresholds[1] then
                message = 'Column \'Thresholds\' values must be numbers in ascending order'
                printErr('[Column %s] %s', self.Name, message)
                return false, message
            end
        end
    end
    return true, message
end

function Column:validate()
    local message = nil
    if not self.Name or type(self.Name) ~= 'string' or string.len(self.Name) == 0 then
        message = 'Columns name is invalid. Name must be a non-empty string.'
        printErr('[Column %s] %s', self.Name, message)
        return false, message
    elseif self.Name == 'Name' then
        -- special case name column
        self.Properties, self.Mappings, self.Thresholds = nil, nil, nil
        return true, nil
    end
    if self.Type then
        if type(self.Type) ~= 'string' or (self.Type ~= 'button' and self.Type ~= 'property') then
            message = string.format('Column Type must be \'property\' or \'button\'. Type=%s', tostring(self.Type))
            printErr('[Column %s] %s', self.Name, message)
            return false, message
        end
    else
        self.Type = 'property'
    end
    local valid = true
    if self.Type == 'property' then
        if not self.Properties or type(self.Properties) ~= 'table' then
            message = 'Property Columns must have a \'Properties\' table'
            printErr('[Column %s] %s', self.Name, message)
            valid = false
        else
            local ok, failure = self:validateProperties()
            if not ok then
                message = failure
                valid = false
            end
        end
        if self.Mappings then
            if type(self.Mappings) ~= 'table' then
                message = 'Column \'Mappings\' must be a table'
                printErr('[Column %s] %s', self.Name, message)
                valid = false
            else
                local ok, failure = self:validateMappings()
                if not ok then
                    message = failure
                    valid = false
                end
            end
        end
        if self.Thresholds then 
            if type(self.Thresholds) ~= 'table' then
                message = 'Column \'Thresholds\' must be a table'
                printErr('[Column %s] %s', self.Name, message)
                valid = false
            else
                local ok, failure = self:validateThresholds()
                if not ok then
                    message = failure
                    valid = false
                end
            end
        end
        if self.Percentage and type(self.Percentage) ~= 'boolean' then
            message = 'Columns \'Percentage\' must be true or false'
            printErr('[Column %s] %s', self.Name, message)
            valid = false
        end
        if self.Ascending and type(self.Ascending) ~= 'boolean' then
            message = 'Columns \'Ascending\' must be true or false'
            printErr('[Column %s] %s', self.Name, message)
            valid = false
        end
        if self.InZone and type(self.InZone) ~= 'boolean' then
            message = 'Column \'InZone\' must be true or false'
            printErr('[Column %s] %s', self.Name, message)
            valid = false
        end
        if not utils.IsColor(self.Color) then
            if self.Color then printErr('[Column %s] Column \'Color\' must be three numbers, ignoring it', self.Name) end
            self.Color = nil
        end
    elseif self.Type == 'button' then
        self.Properties = nil
        if not self.Action or type(self.Action) ~= 'string' then
            message = 'Button Columns must have an \'Action\' property'
            printErr('[Column %s] %s', self.Name, message)
            valid = false
        end
    end
    return valid, message
end

return Column