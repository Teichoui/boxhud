local mq = require 'mq'
local actors = require 'actors'
local Character = require 'classes.hud.character'
local state = require 'state'
local utils = require 'utils.utils'

local comms = {}
local mailbox = nil
local myServer = nil
local serverConfirmed = false
local probeWarningAt = nil
local mySession = nil
local subscriptions = {}
local superseded = {}
local requestedProperties = {}
local requestId = ''
local lastRequest = -5000
local snapshotSequence = 0
local sessionGeneration = 0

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
    mailbox:send({character = state.MyName, script = 'boxhud', mailbox = 'boxhud'}, {protocol = 1, kind = 'probe', session = mySession})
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
        if definition and definition.DependsOnName then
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
    if type(data) ~= 'table' or data.protocol ~= 1 or not sender or not sender.server or not sender.character then return end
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
            state.Characters[name] = nil
            lastRequest = -5000
        elseif not previous or now - previous.updated > state.StaleDataTimeout * 1000 then
            lastRequest = -5000
        end
        local lastSequence = previous and previous.session == data.session and previous.lastSequence or nil
        if type(data.sequence) == 'number' then lastSequence = math.max(lastSequence or 0, data.sequence) end
        subscriptions[name] = {
            address = sender, properties = data.properties or {}, session = data.session, requestId = data.requestId, updated = now,
            lastSequence = lastSequence,
        }
    elseif data.kind == 'state' and data.recipientSession == mySession and data.requestId == requestId and (data.values == nil or type(data.values) == 'table') then
        local subscription = subscriptions[name]
        if not subscription or subscription.session ~= data.session then return end
        if mq.gettime() - subscription.updated > math.max(15000, state.StaleDataTimeout * 1000) then return end
        if data.sequence ~= nil and type(data.sequence) ~= 'number' then return end
        if subscription.lastSequence and (not data.sequence or data.sequence <= subscription.lastSequence) then return end
        subscription.lastSequence = data.sequence
        local character = state.Characters[name] or Character(name, nil)
        if character.ActorSession ~= data.session then
            sessionGeneration = sessionGeneration + 1
            character.ActorGeneration = sessionGeneration
        end
        character.ActorValues = data.values or {}
        character.ActorZone = data.zone
        character.ActorInstance = data.instance
        character.ActorSession = data.session
        character.ActorUpdated = mq.gettime()
        state.Characters[name] = character
    elseif data.kind == 'command' and data.recipientSession == mySession and type(data.command) == 'string' then
        if activeSession(name, data.session) then
            table.insert(state.CommandQueue, {command = data.command, sender = name, session = data.session, generation = sessionGeneration, queuedAt = mq.gettime()})
        end
    end
end

function comms.start()
    mySession = string.format('%s:%s', mq.TLO.EverQuest.PID(), mq.gettime())
    myServer = mq.TLO.EverQuest.Server()
    probeWarningAt = mq.gettime() + 10000
    mailbox = actors.register('boxhud', receive)
    probe()
end

function comms.requestRefresh()
    lastRequest = -5000
end

function comms.tick()
    local now = mq.gettime()
    if not serverConfirmed then
        probe()
        if probeWarningAt and now >= probeWarningAt then
            print_err('No reply from the Actors post office yet, other toons may not appear. Check that the MacroQuest launcher is running.')
            probeWarningAt = nil
        end
    end
    local properties = {}
    local signature = {}
    for name, definition in pairs(state.Settings.Properties) do
        if definition.Type == 'Observed' then
            properties[name] = {DependsOnName = definition.DependsOnName, DependsOnValue = definition.DependsOnValue, Inverse = definition.Inverse == true}
            table.insert(signature, table.concat({name, definition.DependsOnName or '', definition.DependsOnValue or '', tostring(definition.Inverse == true)}, '\001'))
        end
    end
    table.sort(signature)
    local newRequestId = table.concat(signature, '\002')
    if newRequestId ~= requestId then
        requestId = newRequestId
        lastRequest = -5000
    end
    requestedProperties = properties
    if myServer and now - lastRequest >= 5000 then
        mailbox:send(address(), {protocol = 1, kind = 'subscribe', session = mySession, sequence = snapshotSequence, requestId = requestId, properties = requestedProperties})
        lastRequest = now
    end
    local myName = state.MyName:lower()
    local character = state.Characters[myName] or Character(myName, nil)
    local sampledValues = {}
    local function readExpression(name)
        if sampledValues[name] == nil then sampledValues[name] = evaluate(name) end
        return sampledValues[name]
    end
    character.ActorValues = collect(requestedProperties, readExpression)
    character.ActorZone = mq.TLO.Zone.ID()
    character.ActorInstance = mq.TLO.Me.Instance() or 0
    character.ActorSession = mySession
    character.ActorUpdated = now
    state.Characters[myName] = character
    if not myServer then return end
    local expired = {}
    snapshotSequence = snapshotSequence + 1
    for name, subscription in pairs(subscriptions) do
        if now - subscription.updated > math.max(15000, state.StaleDataTimeout * 1000) then
            expired[name] = subscription
        else
            mailbox:send(subscription.address, {
                protocol = 1, kind = 'state', session = mySession, recipientSession = subscription.session, sequence = snapshotSequence,
                requestId = subscription.requestId, zone = character.ActorZone, instance = character.ActorInstance,
                values = collect(subscription.properties, readExpression),
            })
        end
    end
    for name, subscription in pairs(expired) do
        if subscriptions[name] == subscription then subscriptions[name] = nil end
    end
    local expiredSessions = {}
    for name, blocked in pairs(superseded) do
        if now > blocked.untilTime then expiredSessions[name] = blocked end
    end
    for name, blocked in pairs(expiredSessions) do
        if superseded[name] == blocked then superseded[name] = nil end
    end
    local stale = {}
    for name, peer in pairs(state.Characters) do
        local updated = peer.ActorUpdated or peer.Properties and peer.Properties.lastUpdated and peer.Properties.lastUpdated * 1000
        if updated and now - updated > state.StaleDataTimeout * 1000 then stale[name] = peer end
    end
    for name, peer in pairs(stale) do
        if state.Characters[name] == peer and (not peer.ActorUpdated or now - peer.ActorUpdated > state.StaleDataTimeout * 1000) then
            state.Characters[name] = nil
        end
    end
end

function comms.getPeers(peerGroup)
    local peers = {}
    local groupMembers = {[state.MyName:lower()] = true}
    if peerGroup == 'group' then
        for index = 1, mq.TLO.Group.Members() or 0 do
            local name = mq.TLO.Group.Member(index).Name()
            if name then groupMembers[name:lower()] = true end
        end
    end
    local zone = mq.TLO.Zone.ID()
    local instance = mq.TLO.Me.Instance() or 0
    for name, character in pairs(state.Characters) do
        if character.ActorUpdated and mq.gettime() - character.ActorUpdated <= state.StaleDataTimeout * 1000 then
            if peerGroup == 'all' or peerGroup == 'group' and groupMembers[name]
                or peerGroup == 'zone' and character.ActorZone == zone and character.ActorInstance == instance then
                table.insert(peers, name)
            end
        end
    end
    table.sort(peers)
    return peers
end

function comms.queueCommand(command, character)
    table.insert(state.CommandQueue, {command = command, character = character, generation = sessionGeneration, queuedAt = mq.gettime()})
end

function comms.processCommands()
    local commands = state.CommandQueue
    state.CommandQueue = {}
    for _, action in ipairs(commands) do
        if mq.gettime() - action.queuedAt <= state.StaleDataTimeout * 1000 and (not action.sender or activeSession(action.sender, action.session)) then
            local command, noParseCount = action.command:gsub('^/[Nn][Oo][Pp][Aa][Rr][Ss][Ee]%s+', '', 1)
            if noParseCount == 0 then command = mq.parse(command) end
            local target = action.character
            if not target or sameText(target, state.MyName) then
                local recipient, body = command:match('^/[Dd][Ee][Xx]%s+(%S+)%s+(.+)$')
                target = recipient and (recipient:match('^"(.+)"$') or recipient)
                command = body or command
            end
            if target and not sameText(target, state.MyName) then
                local name = target:lower()
                local peer = state.Characters[name]
                if myServer and peer and activeSession(name, peer.ActorSession) and peer.ActorGeneration <= action.generation then
                    mailbox:send(address(target), {protocol = 1, kind = 'command', session = mySession, recipientSession = peer.ActorSession, command = command})
                else
                    print_err('No active BoxHUD actor for %s', target)
                end
            else
                if noParseCount > 0 and not target then command = action.command end
                mq.cmd(command)
            end
        end
    end
end

function comms.stop()
    if mailbox then mailbox:unregister() end
    mailbox = nil
end

return comms
