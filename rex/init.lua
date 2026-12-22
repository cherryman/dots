-- https://www.superlogical.com/rex/docs/customize/config

-- panes
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("alt+" .. key, "pane.focus", { direction = dir })
  rex.bind("ctrl+cmd+" .. key, "pane.move", { direction = dir })
end
