-- While Arc is in front:
--   ⌃⇧V  open the link from the clipboard in a split
--   ⌃⇧C  copy the addresses of every pane of the split, one per line
local M = {}
local here = debug.getinfo(1, "S").source:match("^@(.*/)")

function M.run()
    M.task = hs.task.new(here .. "arc-split", function(code, _, err)
        if code ~= 0 then hs.alert.show((err or ""):gsub("%s+$", "")) end
    end, { "--clip" })
    M.task:start()
end

function M.copy()
    M.copyTask = hs.task.new(here .. "arc-split", function(code, out, err)
        if code ~= 0 then return hs.alert.show((err or ""):gsub("%s+$", "")) end
        local _, n = (out or ""):gsub("%S+", "")
        hs.alert.show(n == 1 and "Copied 1 link" or ("Copied " .. n .. " links"))
    end, { "--copy" })
    M.copyTask:start()
end

function M.start()
    M.key = hs.hotkey.new({ "ctrl", "shift" }, "v", M.run)
    M.copyKey = hs.hotkey.new({ "ctrl", "shift" }, "c", M.copy)
    local function sync(id)
        local on = id == "company.thebrowser.Browser"
        for _, k in ipairs({ M.key, M.copyKey }) do if on then k:enable() else k:disable() end end
    end
    M.watcher = hs.application.watcher.new(function(_, event, app)
        if event == hs.application.watcher.activated then sync(app and app:bundleID()) end
    end):start()
    local front = hs.application.frontmostApplication()
    sync(front and front:bundleID())
    return M
end

return M
