-- resize_edge: move one edge of the focused pane outward (grow) or inward (shrink).
--
-- Rex's built-in pane.resize only grows, so this moves the divider itself with session.resize_pane.
-- Rex stores ratios relative to each split, so moving one divider would drag nested dividers along
-- (in a stack of 3 the middle pane would slide instead of grow). After moving the divider, every
-- other divider on the same axis inside it is put back where it was, so only the two panes touching
-- that edge change size, like tmux.

local STEP = 0.03 -- fraction of the window per press, like herdr default_amount
local MIN_SIZE = 0.04 -- smallest pane, as a fraction of the window

-- edge → split direction, the side of that split the pane is on, and which rect fields are the axis
local EDGES = {
  left = { dir = "horizontal", side = "after" },
  right = { dir = "horizontal", side = "before" },
  top = { dir = "vertical", side = "after" },
  bottom = { dir = "vertical", side = "before" },
}
local AXIS = { horizontal = { 1, 3 }, vertical = { 2, 4 } } -- rect = { x, y, w, h }

local function first_block(node)
  while not node.block_id do
    node = node.split.before
  end
  return node.block_id
end

-- Path of { node, side } from the root down to the block, or nil.
local function find_path(node, block_id, path)
  if node.block_id then
    return node.block_id == block_id and path or nil
  end
  for _, side in ipairs({ "before", "after" }) do
    table.insert(path, { node = node, side = side })
    if find_path(node.split[side], block_id, path) then
      return path
    end
    table.remove(path)
  end
end

-- Absolute position of every divider on this axis under node.
local function dividers(node, dir, out)
  if node.split then
    if node.split.direction == dir then
      local a = AXIS[dir]
      out[node] = node.rect[a[1]] + node.split.ratio * node.rect[a[2]]
    end
    dividers(node.split.before, dir, out)
    dividers(node.split.after, dir, out)
  end
  return out
end

-- Walk node laid out at [start, start+span] on the axis; set each divider back to its old position.
local function restore(node, dir, start, span, old, calls)
  if not node.split then
    return
  end
  local s = node.split
  if s.direction ~= dir then
    restore(s.before, dir, start, span, old, calls)
    restore(s.after, dir, start, span, old, calls)
    return
  end
  local ratio = (old[node] - start) / span
  table.insert(calls, {
    direction = dir,
    before_block_id = first_block(s.before),
    after_block_id = first_block(s.after),
    ratio = ratio,
  })
  restore(s.before, dir, start, ratio * span, old, calls)
  restore(s.after, dir, start + ratio * span, (1 - ratio) * span, old, calls)
end

local function locate(view, block_id)
  for _, win in ipairs(view.windows or {}) do
    local id = block_id or (win.window_id == view.active_window_id and win.focused_block_id)
    for _, layer in ipairs(win.layers or {}) do
      if id and layer.kind == "tiled" and layer.layout then
        local path = find_path(layer.layout, id, {})
        if path then
          return path
        end
      end
    end
  end
end

rex.action({
  name = "resize_edge",
  title = "Resize Pane Edge",
  description = "Move one edge of the focused pane outward (grow) or inward (shrink).",
  category = "Pane",
  args = { edge = "string", grow = "boolean" },
  repeats = true,
  run = function(ctx, args)
    local spec = EDGES[args.edge]
    if not spec then
      return { error = "edge must be left, right, top or bottom" }
    end
    local view, err = rex.session.view({})
    if not view then
      return { error = err }
    end
    local path = locate(view, ctx.block_id)
    if not path then
      return { error = "focused pane not found in a tiled layout" }
    end

    -- The edge's divider: innermost split on this axis with the pane on the matching side.
    local node
    for i = #path, 1, -1 do
      if path[i].node.split.direction == spec.dir and path[i].side == spec.side then
        node = path[i].node
        break
      end
    end
    if not node then
      return { changed = false, reason = "no divider on the " .. args.edge .. " edge" }
    end

    local a = AXIS[spec.dir]
    local start, span = node.rect[a[1]], node.rect[a[2]]
    local s = node.split
    local before_old = dividers(s.before, spec.dir, {})
    local after_old = dividers(s.after, spec.dir, {})

    -- New divider position, kept clear of every divider it would otherwise cross.
    local lo, hi = start, start + span
    for _, p in pairs(before_old) do
      lo = math.max(lo, p)
    end
    for _, p in pairs(after_old) do
      hi = math.min(hi, p)
    end
    local outward = (spec.side == "before") == args.grow -- divider moves toward the "after" side
    local pos = start + s.ratio * span + (outward and STEP or -STEP)
    pos = math.max(lo + MIN_SIZE, math.min(hi - MIN_SIZE, pos))
    local ratio = (pos - start) / span
    if lo + MIN_SIZE > hi - MIN_SIZE or math.abs(ratio - s.ratio) < 1e-6 then
      return { changed = false, reason = "pane is at its limit" }
    end

    local calls = { {
      direction = spec.dir,
      before_block_id = first_block(s.before),
      after_block_id = first_block(s.after),
      ratio = ratio,
    } }
    restore(s.before, spec.dir, start, pos - start, before_old, calls)
    restore(s.after, spec.dir, pos, start + span - pos, after_old, calls)
    for _, c in ipairs(calls) do
      local ok, e = rex.session.resize_pane(c)
      if not ok then
        return { error = e }
      end
    end
    return { changed = true, calls = #calls }
  end,
})
