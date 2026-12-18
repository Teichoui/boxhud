local Character = require 'classes.hud.character'
local utils = require 'utils.utils'
local state = require 'state'
local comms = require 'utils.comms'

local mq = require 'mq'

function Character:shouldObserveProperty(propSettings)
    if not propSettings.DependsOnName then return true end
    local values = self.ActorValues or self.Properties or {}
    local dependentValue = values[propSettings.DependsOnName]
    if not dependentValue or dependentValue == '' or dependentValue == 'NULL' then return false end
    if not propSettings.DependsOnValue or propSettings.DependsOnValue == '' then return true end
    local matches = false
    for expectedValue in tostring(propSettings.DependsOnValue):gmatch('[^,]+') do
        if expectedValue:match('^%s*(.-)%s*$'):lower() == tostring(dependentValue):lower() then matches = true end
    end
    return matches ~= (propSettings.Inverse == true)
end

-- lists of classes to check against for things like displaying mana % versus endurance %
local casters = utils.Set { 'cleric', 'clr', 'druid', 'dru', 'shaman', 'shm', 'enchanter',
                      'enc', 'magician', 'mag', 'necromancer', 'nec', 'wizard', 'wiz' }
-- melee, hybrid, ranged overlap for compatibility.
-- hybrids is checked before melee as it is a more specific subset of classes
local melee = utils.Set { 'rogue', 'rog', 'monk', 'mnk', 'berserker', 'ber', 'warrior', 'war',
                    'bard', 'brd', 'ranger', 'rng', 'beastlord', 'bst', 'shadow knight',
                    'shd', 'paladin', 'pal' }
local hybrids = utils.Set { 'bard', 'brd', 'ranger', 'rng', 'beastlord', 'bst', 'shadow knight',
                      'shd', 'paladin', 'pal' }
local ranged = utils.Set { 'ranger', 'rng' }

local function format_int(number)

    local i, j, minus, int, fraction = tostring(number):find('([-]?)(%d+)([.]?%d*)')
  
    -- reverse the int-string and append a comma to all blocks of 3 digits
    int = int:reverse():gsub("(%d%d%d)", "%1,")
  
    -- reverse the int-string back remove an optional comma and put the 
    -- optional minus and fractional part back
    return minus .. int:reverse():gsub("^,", "") .. fraction
end

local function SetText(value, thresholds, ascending, percentage, colColor, prettify)
    local col = state.Settings.Colors.Default
    if not colColor then
        if thresholds ~= nil then
            local valueNum = tonumber(value)
            if valueNum == nil then
                -- not a number (e.g. no value yet or 'ERR'): keep the default color but still show the text
            elseif #thresholds == 1 then
                if valueNum >= thresholds[1] then
                    if ascending then
                        col = state.Settings.Colors.High
                    else -- red if above
                        col = state.Settings.Colors.Low
                    end
                else
                    if ascending then
                        col = state.Settings.Colors.Low
                    else -- green if below
                        col = state.Settings.Colors.High
                    end
                end
            elseif #thresholds == 2 then
                if valueNum >= thresholds[2] then
                    if ascending then
                        col = state.Settings.Colors.High
                    else
                        col = state.Settings.Colors.Low
                    end
                elseif valueNum >= thresholds[1] and valueNum < thresholds[2] then
                    col = state.Settings.Colors.Medium
                else
                    if ascending then
                        col = state.Settings.Colors.Low
                    else
                        col = state.Settings.Colors.High
                    end
                end
            end
        end
        local lowerValue = value:lower()
        if lowerValue == 'true' then
            col = state.Settings.Colors.True
        elseif lowerValue == 'false' then
            col = state.Settings.Colors.False
        end
    else
        col = colColor
    end
    ImGui.PushStyleColor(ImGuiCol.Text, col[1], col[2], col[3], 1)
    if tonumber(value) then
        if prettify then value = format_int(value) end
        -- right align number values
        if percentage then value = value..'%' end
        ImGui.SetCursorPosX(ImGui.GetCursorPosX() + ImGui.GetColumnWidth() - ImGui.CalcTextSize(tostring(value)) 
            - ImGui.GetScrollX())
        -- CalcTextSize doesn't consider that `%%` is used to escape the % sign, so add the second % after.
        --if percentage then value = value..'%' end
    end
    ImGui.Text(value)
    ImGui.PopStyleColor(1)
end

function Character:drawCmdButton(label, action)
    if ImGui.SmallButton(label) then
        ImGui.CloseCurrentPopup()
        comms.queueCommand(string.format(action, self.Name))
    end
end

function Character:drawTargetButton(label)
    if ImGui.SmallButton(label) then
        ImGui.CloseCurrentPopup()
        if self.SpawnType == 'PC' then
            comms.queueCommand('/mqt pc ='..self.Name)
        elseif self.SpawnType == 'Corpse' then
            comms.queueCommand('/mqt pccorpse ="'..self.Name..'\'s Corpse"')
        end
    end
end

function Character:drawNavToTargetButton(label)
    if ImGui.SmallButton(label) then
        ImGui.CloseCurrentPopup()
        if self.SpawnType == 'PC' then
            comms.queueCommand('/nav spawn pc ='..self.Name)
        elseif self.SpawnType == 'Corpse' then
            comms.queueCommand('/nav spawn pccorpse ="'..self.Name..'\'s Corpse"')
        end
    end
end

function Character:getDisplayName()
    if state.Anonymize then
        if self.ClassName then
            return string.upper(self.ClassName)
        else
            return 'UNKNOWN'
        end
    else
        return utils.TitleCase(self.Name)
    end
end

function Character:drawContextMenu()
    if ImGui.BeginPopupContextItem("##popup"..self.Name) then
        self:drawTargetButton('Target##'..self.Name)
        ImGui.SameLine()
        self:drawNavToTargetButton('Nav To##'..self.Name)
        ImGui.SameLine()
        self:drawCmdButton('Come To Me##'..self.Name, '/dex %s /nav id ${Me.ID}')

        self:drawCmdButton('G Inv##'..self.Name, '/invite %s')
        ImGui.SameLine()
        self:drawCmdButton('R Inv##'..self.Name, '/raidinvite %s')
        ImGui.SameLine()
        self:drawCmdButton('DZAdd##'..self.Name, '/dzadd %s')
        ImGui.SameLine()
        self:drawCmdButton('TAdd##'..self.Name, '/taskadd %s')

        if ImGui.SmallButton("Refresh##"..self.Name) then
            print_msg('Refreshing Actor properties for %s', self:getDisplayName())
            ImGui.CloseCurrentPopup()
            comms.requestRefresh(self.Name)
        end
        ImGui.Text('Send Command to '..self:getDisplayName()..': ')
        self.CommandInput = self.CommandInput or ""
        local selected = false
        self.CommandInput, selected = ImGui.InputText("##input"..self.Name, self.CommandInput, ImGuiInputTextFlags.EnterReturnsTrue)
        if selected then
            print_msg("Sending command to %s: %s", self:getDisplayName(), self.CommandInput)
            ImGui.CloseCurrentPopup()
            comms.queueCommand(self.CommandInput, self.Name)
            self.CommandInput = ''
        end
        ImGui.EndPopup()
    end
end

function Character:drawNameButton()
    local buttonText = self:getDisplayName()
    local col = nil
    if self.Properties.BotInZone then
        if self.Properties['Me.Type'] == 'Corpse' then
            col = state.Settings.Colors.NotInZone or {1,0,0}
            buttonText = buttonText .. '\'s Corpse'
        elseif self.Properties['Me.Invis'] == true then -- Me.Invis* isn't observed, just getting ANY invis from spawn data
            col = state.Settings.Colors.Invis or {0.26, 0.98, 0.98}
            buttonText = '('..self:getDisplayName()..')'
        elseif self.Properties['Me.Invis'] == 1 then -- Me.Invis[1] is observed and toon has regular invis
            col = state.Settings.Colors.Invis or {0.26, 0.98, 0.98}
            buttonText = '('..self:getDisplayName()..')'
        elseif self.Properties['Me.Invis'] == 2 then -- Me.Invis[2] is observed and toon  has ivu
            col = state.Settings.Colors.IVU or {0.95, 0.98, 0.26}
            buttonText = '('..self:getDisplayName()..')'
        elseif self.Properties['Me.Invis'] == 3 then -- Me.Invis[1,2] is observed and toon has double invis
            col = state.Settings.Colors.DoubleInvis or {0.68, 0.98, 0.98}
            buttonText = '('..self:getDisplayName()..')'
        else -- toon has no invis
            col = state.Settings.Colors.InZone or {0,1,0}
        end
    else
        col = state.Settings.Colors.NotInZone or {1,0,0}
    end
    ImGui.PushStyleColor(ImGuiCol.Text, col[1], col[2], col[3], 1)
    if state.Settings.Columns.Name.IncludeLevel and self.Properties['Me.Level'] then
        buttonText = buttonText .. ' (' .. self.Properties['Me.Level'] .. ')'
    end

    if ImGui.SmallButton(buttonText..'##'..self.Name) then
        comms.queueCommand('/foreground', self.Name)
    end
    ImGui.PopStyleColor(1)
    self:drawContextMenu()
end

function Character:drawColumnProperty(column)
    if not column.InZone or self.Properties.BotInZone then
        local value = 'NULL'
        if column.Properties[self.ClassName] then
            value = self.Properties[column.Properties[self.ClassName]]
        elseif column.Properties.ranged and ranged[self.ClassName] then
            value = self.Properties[column.Properties['ranged']]
        elseif column.Properties.hybrids and hybrids[self.ClassName] then
            value = self.Properties[column.Properties['hybrids']]
        elseif column.Properties.caster and casters[self.ClassName] then
            value = self.Properties[column.Properties['caster']]
        elseif column.Properties.melee and melee[self.ClassName] then
            value = self.Properties[column.Properties['melee']]
        end
        if (value == 'NULL' or value == '') and column.Properties['all'] then
            value = self.Properties[column.Properties['all']]
        end
        local thresholds = column.Thresholds
        if value and value ~= 'NULL' then
            if column.Mappings and column.Mappings[value] then
                value = column.Mappings[value]
            end
            SetText(tostring(value), thresholds, column.Ascending, column.Percentage, column.Color, column.Prettify)
        end
    end
end

function Character:drawColumnButton(columnName, columnAction)
    if ImGui.SmallButton(columnName..'##'..self.Name) then
        comms.queueCommand((columnAction:gsub('#botName#', self.Name)))
    end
end

function Character:updateCharacterProperties(currTime)
    if not self.Properties then self.Properties = {} end
    local properties = self.Properties
    local actorValues = self.ActorValues
    local actorZone, actorInstance = self.ActorZone, self.ActorInstance
    local elsewhere = actorZone ~= nil and (actorZone ~= mq.TLO.Zone.ID() or actorInstance ~= (mq.TLO.Me.Instance() or 0))
    local charSpawnData = nil
    if not elsewhere then
        charSpawnData = mq.TLO.Spawn('pc ='..self.Name)
        if not charSpawnData() then
            charSpawnData = mq.TLO.Spawn('pccorpse ="'..self.Name..'\'s Corpse"')
        end
    end
    local spawnId = charSpawnData and tonumber(charSpawnData.ID()) or 0
    self.SpawnID = spawnId
    self.SpawnType = charSpawnData and charSpawnData.Type()
    properties['Me.ID'] = spawnId
    properties['Me.Invis'] = charSpawnData and charSpawnData.Invis()
    properties['Me.Type'] = self.SpawnType

    properties.BotInZone = spawnId > 0 and (not actorZone and not self.ActorSession or actorZone ~= nil and not elsewhere)
    local netBots = utils.getNetBots()
    local netBot = netBots and netBots(utils.TitleCase(self.Name))
    if netBot and not netBot.Name() then netBot = nil end
    local propertyNames = utils.TableKeys(state.Settings.Properties)
    -- Fill in data from this toons observed properties
    for _, propName in ipairs(propertyNames) do
        local propSettings = state.Settings.Properties[propName]
        if not propSettings then
            properties[propName] = nil
        elseif propSettings.Type == 'Observed' then
            properties[propName] = actorValues and actorValues[propName] or ''
        elseif propSettings.Type == 'NetBots' then
            -- tostring instead of ending with () because class returned a number instead of class string
            if not netBot then
                properties[propName] = nil
            elseif propName:find('Class') then
                properties[propName] = tostring(netBot[propName])
            else
                local tempValue = netBot[propName]()
                if type(tempValue) == 'number' then
                    tempValue = string.format("%.2f", tempValue)
                end
                properties[propName] = tempValue
            end
        end
    end
    for _, propName in ipairs(propertyNames) do
        local propSettings = state.Settings.Properties[propName]
        if propSettings and propSettings.Type == 'Spawn' then
            if propSettings.FromIDProperty then
                local source = state.Settings.Properties[propSettings.FromIDProperty]
                local sourceId = tonumber(properties[propSettings.FromIDProperty])
                properties[propName] = nil
                if properties.BotInZone and sourceId and sourceId > 0 and source
                    and (source.Type == 'Observed' or source.Type == 'NetBots' and netBot and netBot.InZone()) then
                    properties[propName] = mq.TLO.Spawn('id '..sourceId)[propName]()
                end
            else
                local tempValue = charSpawnData and charSpawnData[propName]()
                if type(tempValue) == 'number' then
                    properties[propName] = string.format("%.2f", tempValue)
                else
                    properties[propName] = tempValue
                end
            end
        end
    end

    if properties['Me.Invis[1]'] == 'TRUE' then
        if type(properties['Me.Invis']) ~= 'number' then properties['Me.Invis'] = 0 end
        properties['Me.Invis'] = properties['Me.Invis'] + 1
    end
    if properties['Me.Invis[2]'] == 'TRUE' then
        if type(properties['Me.Invis']) ~= 'number' then properties['Me.Invis'] = 0 end
        properties['Me.Invis'] = properties['Me.Invis'] + 2
    end
    properties.lastUpdated = self.ActorUpdated and self.ActorUpdated / 1000 or currTime
    self.Stale = self.ActorUpdated ~= nil and currTime * 1000 - self.ActorUpdated > 10000
    if properties[state.ClassVar] and properties[state.ClassVar] ~= '' then
        self.ClassName = properties[state.ClassVar]:lower()
    end
    --self.Properties = properties
end
