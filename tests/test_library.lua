local support = require('tests.support')
package.preload['mq.icons'] = function() return {} end
local enum = setmetatable({}, { __index = function() return 0 end, })
ImGuiStyleVar, ImGuiCol = enum, enum
require('impl.property')
require('impl.column')
local PropertyInput = require('classes.inputs.propertyinput')
local ColumnInput = require('classes.inputs.columninput')
local library = require('library')
local state = support.state
state.PeerSource = 'actors'
state.Settings = { Properties = { ['Me.Class.ShortName'] = { Type = 'Observed', }, }, Columns = {}, }
for _, entry in ipairs(library.Properties) do
    local property = PropertyInput:fromProperty(entry):toProperty()
    assert(property:validate(), entry.Name .. ' must be valid')
    state.Settings.Properties[entry.Name] = property
    if entry.Name:find('CWTN', 1, true) then
        local _, classCount = property.DependsOnValue:gsub('%a+', '')
        assert(classCount == 16)
        for class in ('war,clr,pal,rng,shd,dru,mnk,brd,rog,shm,nec,wiz,mag,enc,bst,ber'):gmatch('%a+') do
            assert((',' .. property.DependsOnValue .. ','):find(',' .. class .. ',', 1, true), entry.Name .. ' must cover ' .. class)
        end
    end
end
local seen = {}
for _, entry in ipairs(library.Columns) do
    assert(not seen[entry.Name], entry.Name .. ' must be in the library once')
    seen[entry.Name] = true
    assert(ColumnInput:fromColumn(entry):toColumn():validate(), entry.Name .. ' must be valid')
    assert(state.Settings.Properties[entry.Properties.all], entry.Name .. ' must show a property from the library')
end
