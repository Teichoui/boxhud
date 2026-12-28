--[[
Create a class whose instances share its methods and those of an optional base class
--]]
local BaseClass = function(base, init)
    local class = {}    -- a new class instance
    if not init and type(base) == 'function' then
        init = base
        base = nil
    elseif type(base) == 'table' then
        -- our new class is a shallow copy of the base class!
        for key, value in pairs(base) do
            class[key] = value
        end
        class._base = base
    end
    -- the class will be the metatable for all its objects,
    -- and they will look up their methods in it.
    class.__index = class

    -- expose a constructor which can be called by <classname>(<args>)
    local metatable = {}
    metatable.__call = function(classTable, ...)
    local obj = {}
    setmetatable(obj,class)
    if init then
        init(obj,...)
    else 
        -- make sure that any stuff from the base class is initialized!
        if base and base.init then
        base.init(obj, ...)
        end
    end
    return obj
    end
    class.init = init
    class.is_a = function(self, klass)
        local parent = getmetatable(self)
        while parent do 
            if parent == klass then return true end
            parent = parent._base
        end
        return false
    end
    setmetatable(class, metatable)
    return class
end

return BaseClass