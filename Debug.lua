local addonName, ns = ...

function ns.DebugPrint(msg, force)
    if force then
        print("|cffffcc00RivTweaks Debug:|r " .. tostring(msg))
        return
    end

    if not ns.GetDB then
        print("|cffffcc00RivTweaks Debug:|r GetDB not available yet")
        return
    end

    local db = ns.GetDB()
    if db and db.debug then
        print("|cffffcc00RivTweaks Debug:|r " .. tostring(msg))
    end
end