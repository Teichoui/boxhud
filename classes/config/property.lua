--[[
The Property class represents the static configuration of a property defined in boxhud-settings
--]]
local BaseClass = require 'classes.base'
local state = require 'state'

local Property = BaseClass(function(property,propSettings)
    property.Name = propSettings['Name']
    property.Type = propSettings['Type']
    property.DependsOnName = propSettings['DependsOnName']
    property.DependsOnValue = propSettings['DependsOnValue']
    property.Inverse = propSettings['Inverse']
    property.FromIDProperty = propSettings['FromIDProperty']
end)

function Property:dependsOnItself()
    local visited = {}
    local dependency = self.DependsOnName
    while dependency and not visited[dependency] do
        if dependency == self.Name then return true end
        visited[dependency] = true
        local definition = state.Settings['Properties'][dependency]
        dependency = definition and definition.DependsOnName
    end
    return false
end

function Property:validate()
    local message = nil
    if not self.Name or type(self.Name) ~= 'string' or string.len(self.Name) == 0 then
        message = 'Property name is invalid. Name must be a non-empty string'
        printErr('[%s %s] %s', tostring(self.Type), tostring(self.Name), message)
        return false, message
    else
        if self.Type == 'Observed' then
            if self.Name:find('CWTN.') then
                if not self.DependsOnName and not self.DependsOnValue then
                    printErr('Adding CWTN properties without limiting the classes they apply to can print errors on toons without a CWTN plugin.')
                end
            end
            if self.DependsOnName and type(self.DependsOnName) ~= 'string' then
                message = 'DependsOnName must be a string.'
                printErr('[Properties %s] %s', self.Name, message)
                return false, message
            end
            if self.DependsOnName and not state.Settings['Properties'][self.DependsOnName] then
                message = string.format(
                        '[Properties %s] \'DependsOnName\' must refer to another observed property name. DependsOnName=%s', 
                        self.Name, self.DependsOnName)
                printErr('%s', message)
                return false, message
            end
            if self.DependsOnName and state.Settings['Properties'][self.DependsOnName].Type ~= 'Observed' then
                printErr('[Properties %s] DependsOnName=%s is not an Observed property, so this property may stay blank', self.Name, self.DependsOnName)
            end
            if self:dependsOnItself() then
                printErr('[Properties %s] depends on itself, so this property will stay blank', self.Name)
            end
            if type(self.DependsOnValue) == 'number' then self.DependsOnValue = tostring(self.DependsOnValue) end
            if self.DependsOnValue ~= nil and type(self.DependsOnValue) ~= 'string' then
                message = 'DependsOnValue must be a string or number.'
                printErr('[Properties %s] %s', self.Name, message)
                return false, message
            end
            if self.DependsOnValue and not self.DependsOnName then
                message = string.format('[Properties %s] \'DependsOnValue\' requires \'DependsOnName\' to also be set', self.Name)
                printErr('%s', message)
                return false, message
            end
            if self.Inverse and type(self.Inverse) ~= 'boolean' then
                message = string.format('[Properties %s] \'Inverse\' must be a boolean.', self.Name)
                printErr('%s', message)
                return false, message
            end
        elseif self.Type == 'Spawn' then
            if self.FromIDProperty and not state.Settings['Properties'][self.FromIDProperty] then
                message = string.format(
                        '[Properties %s] \'FromIDProperty\' must refer to a valid Observed or NetBots property. FromIDProperty=%s',
                        self.Name, tostring(self.FromIDProperty))
                printErr('%s', message)
                return false, message
            end
            if self.FromIDProperty and state.Settings['Properties'][self.FromIDProperty].Type == 'Spawn' then
                printErr('[Properties %s] FromIDProperty=%s is a Spawn property, so this property will stay blank', self.Name, self.FromIDProperty)
            end
        elseif self.Type == 'NetBots' then
            state.IsUsingNetBots = true
            state.NetBotsCheckPending = true
        else
            message = string.format('[Properties %s] Property type not supported. Type=%s', self.Name, tostring(self.Type))
            printErr('%s', message)
            return false, message
        end
    end
    return true, nil
end

return Property
