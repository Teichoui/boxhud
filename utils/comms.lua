local mq = require 'mq'
local actors = require 'actors'
local Character = require 'classes.hud.character'
local state = require 'state'
local utils = require 'utils.utils'

local comms = {}
local snapshotInterval = 5000
local subscriptionTimeout = 15000
local mailbox = nil
local myServer = nil
local serverConfirmed = false
local probeWarningAt = nil
local mySession = nil
local subscriptions = {}
local superseded = {}
local requestedProperties = {}
local propertySignature = nil
local propertiesDirty = true
local requestId = 0
local lastRequest = -snapshotInterval
local pendingRefresh = nil
local snapshotSequence = 0
local sessionGeneration = 0
local sessionEnded = {}

local function sameText(left, right)
    return type(left) == 'string' and type(right) == 'string' and left:lower() == right:lower()
end

local function sessionPid(session)
    return tonumber(session:match('^(%d+):'))
end

local function sessionClock(session)
    return tonumber(session:match(':(%d+)$')) or 0
end

local function address(character)
    return {server = myServer, character = character, script = 'boxhud', mailbox = 'boxhud'}
end

local function probe()
    mailbox:send({character = state.MyName, script = 'boxhud', mailbox = 'boxhud'}, {protocol = 2, kind = 'probe', session = mySession})
end

local function forgetToon(name)
    local character = state.Characters[name]
    if character and character.ActorSession then
        sessionEnded[name] = math.min(mq.gettime(), character.ActorUpdated + state.StaleDataTimeout * 1000)
    end
    state.Characters[name] = nil
end

local function propertyListSignature(properties)
    local entries = {}
    for name, definition in pairs(properties) do
        table.insert(entries, table.concat({name, tostring(definition.DependsOnName or ''), tostring(definition.DependsOnValue or ''), tostring(definition.Inverse == true)}, '\001'))
    end
    table.sort(entries)
    return table.concat(entries, '\002')
end

local function evaluate(expression)
    local value = mq.parse('${' .. expression .. '}')
    if value == 'NULL' then return '' end
    return value or ''
end

local function collect(properties, readExpression)
    local values = {}
    readExpression = readExpression or evaluate
    local evaluating = {}
    local function readProperty(name)
        if values[name] ~= nil then return values[name] end
        if evaluating[name] then return '' end
        evaluating[name] = true
        local definition = properties[name]
        local shouldRead = true
        if definition and type(definition.DependsOnName) == 'string' then
            local dependentValue = readProperty(definition.DependsOnName)
            shouldRead = dependentValue ~= ''
            if shouldRead and definition.DependsOnValue and definition.DependsOnValue ~= '' then
                local matches = false
                for expectedValue in tostring(definition.DependsOnValue):gmatch('[^,]+') do
                    if expectedValue:match('^%s*(.-)%s*$'):lower() == dependentValue:lower() then matches = true end
                end
                shouldRead = matches ~= (definition.Inverse == true)
            end
        end
        values[name] = shouldRead and readExpression(name) or ''
        evaluating[name] = nil
        return values[name]
    end
    for name in pairs(properties) do readProperty(name) end
    return values
end

local function activeSession(name, session)
    local character = state.Characters[name]
    return session and character and character.ActorSession == session and mq.gettime() - character.ActorUpdated <= state.StaleDataTimeout * 1000
end

local function receive(message)
    local data = message.content
    local sender = message.sender
    if type(data) ~= 'table' or data.protocol ~= 2 or not sender or not sender.server or not sender.character then return end
    if data.kind == 'probe' and data.session == mySession and sameText(sender.character, state.MyName) then
        myServer = sender.server
        serverConfirmed = true
        return
    end
    if not sameText(sender.server, myServer) or sameText(sender.character, state.MyName) then return end
    local name = sender.character:lower()
    if data.kind == 'subscribe' and (data.properties == nil or type(data.properties) == 'table') and type(data.session) == 'string' then
        local previous = subscriptions[name]
        local now = mq.gettime()
        if previous and previous.session ~= data.session then
            local incomingPid = sessionPid(data.session)
            local blocked = superseded[name]
            if blocked and blocked.pid == incomingPid and now <= blocked.untilTime then return end
            local fresh = now - previous.updated <= state.StaleDataTimeout * 1000
            if fresh and incomingPid == sessionPid(previous.session) and sessionClock(data.session) < sessionClock(previous.session) then
                return
            end
            if incomingPid ~= sessionPid(previous.session) then
                superseded[name] = {pid = sessionPid(previous.session), untilTime = now + state.StaleDataTimeout * 1000}
            end
            forgetToon(name)
            lastRequest = -snapshotInterval
        elseif not previous or now - previous.updated > state.StaleDataTimeout * 1000 then
            lastRequest = -snapshotInterval
        end
        if previous and previous.session == data.session and previous.requestId == data.requestId then
            previous.address = sender
            previous.updated = now
            return
        end
        local lastSequence = type(data.sequence) == 'number' and data.sequence or nil
        if previous and previous.session == data.session then
            lastSequence = previous.lastSequence
        else
            mailbox:send(sender, {protocol = 2, kind = 'refresh', session = mySession})
        end
        local properties = utils.NamedTables(data.properties)
        subscriptions[name] = {
            address = sender, properties = properties, signature = propertyListSignature(properties), session = data.session, requestId = data.requestId, updated = now,
            lastSequence = lastSequence,
        }
    elseif data.kind == 'refresh' then
        local subscription = subscriptions[name]
        if subscription and subscription.session == data.session then subscription.fullAt = nil end
    elseif data.kind == 'state' and data.recipientSession == mySession and data.requestId == requestId and (data.values == nil or type(data.values) == 'table') then
        local subscription = subscriptions[name]
        if not subscription or subscription.session ~= data.session then return end
        if mq.gettime() - subscription.updated > math.max(subscriptionTimeout, state.StaleDataTimeout * 1000) then return end
        if type(data.sequence) ~= 'number' then return end
        if subscription.lastSequence and data.sequence <= subscription.lastSequence then return end
        local character = state.Characters[name]
        if data.full then
            character = character or Character(name)
            if character.ActorSession ~= data.session then
                sessionGeneration = sessionGeneration + 1
                character.ActorGeneration = sessionGeneration
            end
            character.ActorValues = data.values or {}
            subscription.refreshRequested = nil
        elseif character and character.ActorSession == data.session and data.previous == subscription.lastSequence then
            for propertyName, value in pairs(data.values or {}) do character.ActorValues[propertyName] = value end
        else
            if not subscription.refreshRequested then
                mailbox:send(subscription.address, {protocol = 2, kind = 'refresh', session = mySession})
                subscription.refreshRequested = true
            end
            return
        end
        subscription.lastSequence = data.sequence
        character.ActorZone = data.zone
        character.ActorInstance = data.instance
        character.ActorSession = data.session
        character.ActorUpdated = mq.gettime()
        state.Characters[name] = character
    elseif data.kind == 'command' then
        if state.Settings.AcceptCommands == false then
            message:reply(2, {})
            return
        end
        local accepted = data.recipientSession == mySession and type(data.command) == 'string' and activeSession(name, data.session)
        if accepted then
            table.insert(state.CommandQueue, {command = data.command, sender = name, session = data.session, generation = sessionGeneration, queuedAt = mq.gettime()})
        end
        message:reply(accepted and 0 or 1, {})
    elseif data.kind == 'leave' then
        local subscription = subscriptions[name]
        if subscription and subscription.session == data.session then subscriptions[name] = nil end
        local character = state.Characters[name]
        if character and character.ActorSession == data.session then forgetToon(name) end
    end
end

function comms.start()
    mySession = string.format('%s:%s', mq.TLO.EverQuest.PID(), mq.gettime())
    myServer = mq.TLO.EverQuest.Server()
    probeWarningAt = mq.gettime() + 10000
    mailbox = actors.register('boxhud', receive)
    probe()
end

function comms.requestRefresh(name)
    if pendingRefresh and pendingRefresh ~= name then name = nil end
    pendingRefresh = name or true
end

function comms.propertiesChanged()
    propertiesDirty = true
end

local function updateRequest()
    local properties = {}
    for _, name in ipairs(utils.TableKeys(state.Settings.Properties)) do
        local definition = state.Settings.Properties[name]
        if definition and definition.Type == 'Observed' then
            properties[name] = {DependsOnName = definition.DependsOnName, DependsOnValue = definition.DependsOnValue, Inverse = definition.Inverse == true}
        end
    end
    local newSignature = propertyListSignature(properties)
    if newSignature ~= propertySignature then
        propertySignature = newSignature
        requestedProperties = properties
        requestId = requestId + 1
        lastRequest = -snapshotInterval
    end
end

function comms.tick()
    local now = mq.gettime()
    if not serverConfirmed then
        probe()
        if probeWarningAt and now >= probeWarningAt then
            printErr('No reply from the Actors post office yet, other toons may not appear. Check that the MacroQuest launcher is running.')
            probeWarningAt = nil
        end
    end
    if propertiesDirty then
        propertiesDirty = false
        updateRequest()
    end
    if myServer and pendingRefresh then
        mailbox:send(address(pendingRefresh ~= true and pendingRefresh or nil), {protocol = 2, kind = 'refresh', session = mySession})
        pendingRefresh = nil
        lastRequest = -snapshotInterval
    end
    if myServer and now - lastRequest >= snapshotInterval then
        mailbox:send(address(), {protocol = 2, kind = 'subscribe', session = mySession, sequence = snapshotSequence, requestId = requestId, properties = requestedProperties})
        lastRequest = now
    end
    local myName = state.MyName:lower()
    local character = state.Characters[myName] or Character(myName)
    local sampledValues = {}
    local function readExpression(name)
        if sampledValues[name] == nil then sampledValues[name] = evaluate(name) end
        return sampledValues[name]
    end
    local collectedValues = {}
    local function readProperties(properties, signature)
        if not collectedValues[signature] then collectedValues[signature] = collect(properties, readExpression) end
        return collectedValues[signature]
    end
    character.ActorValues = readProperties(requestedProperties, propertySignature)
    character.ActorZone = mq.TLO.Zone.ID()
    character.ActorInstance = mq.TLO.Me.Instance() or 0
    character.ActorSession = mySession
    character.ActorUpdated = now
    state.Characters[myName] = character
    if not myServer then return end
    snapshotSequence = snapshotSequence + 1
    for _, name in ipairs(utils.TableKeys(subscriptions)) do
        local subscription = subscriptions[name]
        if subscription and now - subscription.updated > math.max(subscriptionTimeout, state.StaleDataTimeout * 1000) then
            subscriptions[name] = nil
        elseif subscription then
            local full = not subscription.fullAt or now - subscription.fullAt >= snapshotInterval
            if full then subscription.fullAt = now end
            local values = readProperties(subscription.properties, subscription.signature)
            local message = {
                protocol = 2, kind = 'state', session = mySession, recipientSession = subscription.session, sequence = snapshotSequence,
                requestId = subscription.requestId, zone = character.ActorZone, instance = character.ActorInstance,
            }
            if full then
                message.full = true
                message.values = values
            else
                local changes = {}
                local changed = character.ActorZone ~= subscription.sentZone or character.ActorInstance ~= subscription.sentInstance
                for propertyName, value in pairs(values) do
                    if subscription.sentValues[propertyName] ~= value then
                        changes[propertyName] = value
                        changed = true
                    end
                end
                message.values = changes
                message.previous = subscription.sentSequence
                if not changed then message = nil end
            end
            if message then
                mailbox:send(subscription.address, message)
                subscription.sentValues = values
                subscription.sentZone = character.ActorZone
                subscription.sentInstance = character.ActorInstance
                subscription.sentSequence = snapshotSequence
            end
        end
    end
    for _, name in ipairs(utils.TableKeys(superseded)) do
        if superseded[name] and now > superseded[name].untilTime then superseded[name] = nil end
    end
    for _, name in ipairs(utils.TableKeys(sessionEnded)) do
        if now - sessionEnded[name] > state.StaleDataTimeout * 1000 then sessionEnded[name] = nil end
    end
    for _, name in ipairs(utils.TableKeys(state.Characters)) do
        local toon = state.Characters[name]
        local updated = toon and (toon.ActorUpdated or toon.Properties and toon.Properties.lastUpdated and toon.Properties.lastUpdated * 1000)
        if updated and now - updated > state.StaleDataTimeout * 1000 then forgetToon(name) end
    end
end

function comms.getToons(toonGroup)
    local toons = {}
    local groupMembers = {[state.MyName:lower()] = true}
    if toonGroup == 'group' then
        for index = 1, mq.TLO.Group.Members() or 0 do
            local name = mq.TLO.Group.Member(index).Name()
            if name then groupMembers[name:lower()] = true end
        end
    end
    local zone = mq.TLO.Zone.ID()
    local instance = mq.TLO.Me.Instance() or 0
    for _, name in ipairs(utils.TableKeys(state.Characters)) do
        local character = state.Characters[name]
        if character and character.ActorUpdated and mq.gettime() - character.ActorUpdated <= state.StaleDataTimeout * 1000 then
            if toonGroup == 'all' or toonGroup == 'group' and groupMembers[name]
                or toonGroup == 'zone' and character.ActorZone == zone and character.ActorInstance == instance then
                table.insert(toons, name)
            end
        end
    end
    table.sort(toons)
    return toons
end

function comms.queueCommand(command, character)
    table.insert(state.CommandQueue, {command = command, character = character, generation = sessionGeneration, queuedAt = mq.gettime()})
end

local function sendCommand(target, command, generation, queuedAt)
    local name = target:lower()
    local toon = state.Characters[name]
    local shownName = state.Anonymize and (toon and toon:getDisplayName() or 'UNKNOWN') or target
    local endedAt = toon and toon.ActorSession and toon.ActorUpdated + state.StaleDataTimeout * 1000 or sessionEnded[name]
    if myServer and toon and activeSession(name, toon.ActorSession) then
        if toon.ActorGeneration <= generation then
            mailbox:send(address(target), {protocol = 2, kind = 'command', session = mySession, recipientSession = toon.ActorSession, command = command}, function(status)
                if status == 2 then
                    printErr('\ay%s\ar does not accept commands from other toons', shownName)
                elseif status ~= 0 then printErr('Command to \ay%s\ar was not delivered (status %d)', shownName, status) end
            end)
        else
            printErr('BoxHUD restarted on \ay%s\ar before the command was sent', shownName)
        end
    elseif subscriptions[name] and mq.gettime() - subscriptions[name].updated <= state.StaleDataTimeout * 1000 or endedAt and endedAt >= queuedAt then
        printErr('BoxHUD stopped responding on \ay%s\ar before the command was sent', shownName)
    elseif mq.TLO.Plugin('mq2dannet').IsLoaded() then
        mq.cmdf('/noparse /dex %s %s', target, command)
    elseif mq.TLO.Plugin('mq2eqbc').IsLoaded() then
        mq.cmdf('/noparse /bct %s %s', target, (command:gsub('^/*', '//', 1)))
    else
        printErr('\ay%s\ar is not running BoxHUD, and MQ2DanNet and MQ2EQBC are not loaded', shownName)
    end
end

function comms.processCommands()
    local commands = state.CommandQueue
    state.CommandQueue = {}
    for _, action in ipairs(commands) do
        if mq.gettime() - action.queuedAt <= state.StaleDataTimeout * 1000 and (not action.sender or state.Settings.AcceptCommands ~= false and activeSession(action.sender, action.session)) then
            local command, noParseCount = action.command:gsub('^/[Nn][Oo][Pp][Aa][Rr][Ss][Ee]%s+', '', 1)
            local target = action.character
            if target and sameText(target, state.MyName) then target = nil end
            if not target and not command:match('^/[Dd][Ee][Xx]%s') then
                mq.cmd(action.command)
            else
                if noParseCount == 0 then command = mq.parse(command) end
                if not target then
                    local recipient, body = command:match('^/[Dd][Ee][Xx]%s+(%S+)%s+(.+)$')
                    target = recipient and (recipient:match('^"(.+)"$') or recipient)
                    command = body or action.command
                end
                if target and not sameText(target, state.MyName) then
                    sendCommand(target, command, action.generation, action.queuedAt)
                else
                    mq.cmd(command)
                end
            end
        end
    end
end

function comms.stop()
    if mailbox and myServer then mailbox:send(address(), {protocol = 2, kind = 'leave', session = mySession}) end
    if mailbox then mailbox:unregister() end
    mailbox = nil
end

return comms
