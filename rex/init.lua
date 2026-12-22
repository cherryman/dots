-- https://www.superlogical.com/rex/docs/customize/config

-- panes
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("alt+" .. key, "pane.focus", { direction = dir })
  rex.bind("ctrl+cmd+" .. key, "pane.move", { direction = dir })
end

rex.action{
  name = "rw",
  title = "New jj Workspace…",
  run = function(ctx)
    local input = rex.ui.input{
      title = "New jj Workspace",
      placeholder = "name [revision]  ·  defaults to trunk()",
      confirm = "Create",
    }
    if not input then return end

    local name, rev = input:match("^%s*(%S+)%s*(.-)%s*$")
    if not name then return end
    -- Let the app that opened the dialog select the new session.
    local result, err = rex.exec.session({ "rw", "--no-select", name, rev }, {
      block = ctx.block_id, timeout = 60,
    })
    if not result then error(err, 0) end
    if result.code ~= 0 then error(result.output, 0) end
    local id = result.output:match("(session:[%w-]+)%s*$")
    if not id then error("rw: missing session ID", 0) end
    rex.client.queue("session.select", { session_id = id })
  end,
}

rex.bind("ctrl+cmd+n", "rw")
