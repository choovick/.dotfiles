-- float_toggle: bind a key that toggles a program in a floating pane over the current window.
--
--   local float = require("float_toggle")
--   float({ name = "lazygit", command = { "lazygit" }, key = "cmd+shift+g" })
--
-- First press opens the program in the focused pane's working directory. Pressing again minimizes
-- the float; the program keeps running, so the next press brings it back as it was. Quitting the
-- program closes the float, and the next press starts a fresh one in the then-current directory.
-- Showing one float minimizes the other floats defined here, so only one is visible at a time.
--
-- Options:
--   name     required; the action is "<name>_float" and the float's block label "<name>-float"
--   command  required; argv list, e.g. { "lazygit" }
--   key      optional; shortcut bound to the action
--   title    optional; shown in the command palette (default "Toggle <name>")
--   cwd      optional; false starts in Rex's default directory instead of the focused pane's
--   bounds   optional; { x, y, w, h } as fractions of the window
--
-- The float is found by its block label rather than a Lua variable, so it survives
-- `rex config reload` and each window gets its own.

local DEFAULT_BOUNDS = { 0.02, 0.02, 0.96, 0.96 }

-- Labels of every float defined through this module, so showing one can hide the others.
-- Floating layers made some other way (e.g. rexdiff) are left alone.
local managed_labels = {}

-- Minimize every other visible float of ours in win, so only one shows at a time.
local function minimize_others(win, keep_layer_id)
  for _, layer in ipairs(win.layers or {}) do
    if layer.kind ~= "tiled" and layer.layer_id ~= keep_layer_id and layer.state ~= "minimized" then
      for _, b in ipairs(layer.blocks or {}) do
        if managed_labels[b.label] then
          rex.session.set_layer_state({ layer_id = layer.layer_id, state = "minimized" })
          break
        end
      end
    end
  end
end

-- True if the layout tree under node holds block_id.
local function layout_has(node, block_id)
  if not node then
    return false
  end
  if node.block_id then
    return node.block_id == block_id
  end
  return layout_has(node.split.before, block_id) or layout_has(node.split.after, block_id)
end

-- The window to act on: the one holding the pressed block, else the active one.
local function current_window(view, block_id)
  for _, win in ipairs(view.windows or {}) do
    for _, layer in ipairs(win.layers or {}) do
      if block_id and layout_has(layer.layout, block_id) then
        return win
      end
    end
  end
  for _, win in ipairs(view.windows or {}) do
    if win.window_id == view.active_window_id then
      return win
    end
  end
end

-- The floating layer in win holding a block with this label, and that block's ID.
local function find_float(win, label)
  for _, layer in ipairs(win.layers or {}) do
    if layer.kind ~= "tiled" then
      for _, b in ipairs(layer.blocks or {}) do
        if b.label == label then
          return layer, b.block_id
        end
      end
    end
  end
end

local function terminal_call(block_id, method)
  local ok, res = pcall(rex.block.call, "com.superlogical.terminal", method, { block_id = block_id })
  return ok and type(res) == "table" and res or {}
end

-- The focused terminal's directory as a plain path: what the shell last reported (OSC 7, a file:// URL),
-- else the foreground process's actual cwd (a shell that hasn't reported yet, or doesn't report at all).
local function focused_cwd(block_id)
  if not block_id then
    return nil
  end
  local pwd = terminal_call(block_id, "pwd").pwd
  if not pwd then
    local fg = terminal_call(block_id, "process").foreground
    return fg and fg.cwd or nil
  end
  pwd = pwd:gsub("^file://[^/]*", "")
  return (pwd:gsub("%%(%x%x)", function(h)
    return string.char(tonumber(h, 16))
  end))
end

local function float_toggle(opts)
  assert(opts.name and opts.command, "float_toggle needs name and command")
  local label = opts.name .. "-float"
  local action = opts.name .. "_float"
  managed_labels[label] = true

  rex.action({
    name = action,
    title = opts.title or ("Toggle " .. opts.name),
    description = "Show or hide " .. opts.name .. " in a floating pane.",
    category = "Pane",
    run = function(ctx)
      local view, err = rex.session.view({})
      if not view then
        return { error = err }
      end
      local win = current_window(view, ctx.block_id)
      if not win then
        return { error = "no window to open " .. opts.name .. " in" }
      end

      local layer, block_id = find_float(win, label)
      if layer then
        -- Visible and focused: hide it. Otherwise (minimized, or behind something): show and focus it.
        if layer.state ~= "minimized" and win.focused_block_id == block_id then
          return rex.session.set_layer_state({ layer_id = layer.layer_id, state = "minimized" })
        end
        minimize_others(win, layer.layer_id)
        return rex.session.set_layer_state({ layer_id = layer.layer_id, state = "normal", focus = true })
      end

      local options = { command = opts.command }
      if opts.cwd ~= false then
        options.cwd = focused_cwd(ctx.block_id or win.focused_block_id)
      end
      minimize_others(win)
      local created, cerr = rex.session.new_layer({
        window_id = win.window_id,
        bounds = opts.bounds or DEFAULT_BOUNDS,
        focus = true,
        layout = rex.layout.block({ flavor = "com.superlogical.terminal.shell", options = options }),
      })
      if not created then
        return { error = cerr }
      end
      return rex.session.set_block_label({ block_id = created.block_ids[1], label = label })
    end,
  })

  if opts.key then
    rex.bind(opts.key, action)
  end
end

return float_toggle
