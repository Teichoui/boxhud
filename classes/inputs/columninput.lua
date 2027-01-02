--[[
The ColumnInput class holds the inputs for creating a new Column
--]]
local BaseClass = require 'classes.base'
local Input = require 'classes.inputs.input'

local ColumnInput = BaseClass(Input(), function(input)
    input.Type=1
    input.Properties={[1]={[1]='',[2]=''}}
    input.PropertyCount=1
    input.Mappings={}
    input.MappingCount=0
    input.Thresholds={}
    input.ThresholdCount=0
    input.Percentage=false
    input.Ascending=true
    input.InZone=true
    input.OwnColor=false
    input.Prettify=false
    input.Action=''
    input.Classes=''
end)

return ColumnInput