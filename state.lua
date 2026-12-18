--- @type Mq
local mq = require 'mq'
--[[
Leftover stuff i didn't squeeze into a class somewhere, mostly shared info
accessed from several places.
--]]
local state = {
    Version = '2.9.1',

    -- Get name once at startup so we don't get name while dead or anything weird
    MyName = nil,

    -- Destination for content loaded from boxhud-settings.lua
    Settings = {},
    -- Table of observed character data
    Characters = {},
    -- Table of runtime window data such as peer group and list of peers
    WindowStates = {},

    -- Whether to anonymize data in the Name column
    Anonymize = false,
    -- Commands queued for execution in the main loop
    CommandQueue = {},
    -- Temporary storage for Actor refresh requests
    AdminPeerName = nil,

    -- Default peer source
    PeerSource = 'actors',
    -- Default observed property to use to determine characters class
    ClassVar = 'Me.Class.ShortName',
    -- Default observer polling interval (0.25 seconds)
    RefreshInterval = 250,
    -- Default stale observed data timeout (30 seconds)
    StaleDataTimeout = 30,

    IsUsingActors = true,
    IsUsingNetBots = false,
    NetBotsCheckPending = false,
}

return state
