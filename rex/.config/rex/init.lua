-- Rex config (stowed from .dotfiles/rex). Apply changes with: rex config reload
-- Docs: https://www.superlogical.com/rex/docs/customize/keyboard-shortcuts

-- Pane focus: Cmd+Opt+hjkl (vim directions) alongside Rex's default Cmd+Opt+arrows.
rex.bind("cmd+alt+h", "pane.focus.left")
rex.bind("cmd+alt+j", "pane.focus.down")
rex.bind("cmd+alt+k", "pane.focus.up")
rex.bind("cmd+alt+l", "pane.focus.right")

-- Cmd+S → Ctrl+S (nvim save), same as Ghostty's keybind = super+s=text:\x13
rex.bind("cmd+s", "pane.send_key", { key = "ctrl+s" })

-- Move pane: Cmd+Opt+Shift+hjkl alongside Rex's default Cmd+Opt+Shift+arrows.
rex.bind("cmd+alt+shift+h", "pane.move.left")
rex.bind("cmd+alt+shift+j", "pane.move.down")
rex.bind("cmd+alt+shift+k", "pane.move.up")
rex.bind("cmd+alt+shift+l", "pane.move.right")

-- Resize by edge: Cmd+Ctrl+hjkl push that edge of the focused pane out (grow),
-- Cmd+Ctrl+yuio (the row above) pull the same edge back in (shrink). Cmd+Ctrl+; balances splits.
-- Cmd+Ctrl+i replaces Rex's default "Insert Path…" (still in the command palette).
require("resize_edge") -- defines the resize_edge action

local RESIZE_KEYS = {
  { grow = "h", shrink = "y", edge = "left" },
  { grow = "j", shrink = "u", edge = "bottom" },
  { grow = "k", shrink = "i", edge = "top" },
  { grow = "l", shrink = "o", edge = "right" },
}
for _, k in ipairs(RESIZE_KEYS) do
  rex.bind("cmd+ctrl+" .. k.grow, "resize_edge", { edge = k.edge, grow = true })
  rex.bind("cmd+ctrl+" .. k.shrink, "resize_edge", { edge = k.edge, grow = false })
end
rex.bind("cmd+ctrl+;", "pane.balance")

-- Cmd+I: View Activity… (jump to a program that is working, blocked, failed or done). Rex has no default for it.
rex.bind("cmd+i", "pane.view_activity")
require("rexdiff")

-- Floating tool panes: the key opens the tool in the focused pane's directory, the next press hides it
-- (it keeps running). Cmd+Shift+G replaces Rex's default Go to Directory… / Find Previous.
local float = require("float_toggle")
float({ name = "lazygit", command = { "lazygit" }, key = "cmd+shift+g" })
float({ name = "yazi", command = { "yazi" }, key = "cmd+shift+e" })
float({ name = "btop", command = { "btop" }, key = "cmd+shift+o", cwd = false })
