-- ⌃⇧V while Arc is in front: open the link from the clipboard in a split.
local M = {}
local here = debug.getinfo(1, "S").source:match("^@(.*/)")

function M.run()
    M.task = hs.task.new(here .. "arc-split", function(code, _, err)
        if code ~= 0 then hs.alert.show((err or ""):gsub("%s+$", "")) end
    end, { "--clip" })
    M.task:start()
end

function M.start()
    M.key = hs.hotkey.new({ "ctrl", "shift" }, "v", M.run)
    local function sync(id) if id == "company.thebrowser.Browser" then M.key:enable() else M.key:disable() end end
    M.watcher = hs.application.watcher.new(function(_, event, app)
        if event == hs.application.watcher.activated then sync(app and app:bundleID()) end
    end):start()
    local front = hs.application.frontmostApplication()
    sync(front and front:bundleID())
    return M
end

return M
