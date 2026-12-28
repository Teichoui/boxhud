-- Runtime state shared between modules
local state = {
    Version = '3.1.0',

    -- Get name once at startup so we don't get name while dead or anything weird
    MyName = nil,

    -- Destination for content loaded from boxhud-settings.lua
    Settings = {},
    -- Table of observed toon data
    Characters = {},
    -- Table of runtime window data such as toon group and list of toons
    WindowStates = {},

    -- Whether to show class names instead of toon names
    Anonymize = false,
    -- Commands queued for execution in the main loop
    CommandQueue = {},

    -- Default source of other toons
    PeerSource = 'actors',
    -- Default observed property to use to determine characters class
    ClassVar = 'Me.Class.ShortName',
    -- Default sampling interval (0.25 seconds)
    RefreshInterval = 250,
    -- Default stale observed data timeout (30 seconds)
    StaleDataTimeout = 30,

    IsUsingNetBots = false,
    NetBotsCheckPending = false,
}

return state
