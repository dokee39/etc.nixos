--- @since 26.8.15

local pathfmt = require("ranger-like.pathfmt")

local function styled_sep(text, fg, bg)
  local span = ui.Span(text):fg(fg)
  if bg then
    span = span:bg(bg)
  end
  return span
end

local function format_mtime(mtime)
  if not mtime then
    return nil
  end

  -- Yazi 26.9.1 returns numeric seconds; upcoming versions return a Time userdata with `.unix`.
  local raw = type(mtime) == "userdata" and mtime.unix or mtime
  local time = math.floor(raw)
  if time <= 0 then
    return nil
  end

  if os.date("%Y", time) == os.date("%Y") then
    return os.date("%b %d %H:%M", time)
  end

  return os.date("%b %d  %Y", time)
end

local function user_group_info(h)
  if ya.target_family() ~= "unix" or h.cha.is_dummy then
    return nil
  end

  local uid = h.cha.uid
  local gid = h.cha.gid
  if uid == nil or gid == nil then
    return nil
  end

  return {
    user = ya.user_name(uid) or tostring(uid),
    group = ya.group_name(gid) or tostring(gid),
  }
end

local function render_mode(self, has_alt)
  local mode = tostring(self._tab.mode):sub(1, 3):upper()
  local style = self:style()
  local main_bg = style.main:bg()

  return ui.Line {
    styled_sep(th.status.sep_left.open, main_bg, App.bg()),
    ui.Span(" " .. mode .. " "):style(style.main),
    styled_sep(th.status.sep_left.close, main_bg, has_alt and style.alt:bg() or nil),
  }
end

local function render_user_group(self)
  local h = self._current.hovered
  if not h then
    return ""
  end

  local info = user_group_info(h)
  if not info then
    return ""
  end

  local style = self:style()
  local user_color = info.user == "root" and "red" or "green"

  return ui.Line {
    ui.Span(" "):style(style.alt),
    ui.Span(info.user):style(style.alt):fg(user_color),
    ui.Span(":"):style(style.alt),
    ui.Span(info.group):style(style.alt):fg("green"),
    ui.Span(" "):style(style.alt),
    styled_sep(th.status.sep_left.close, style.alt:bg()),
  }
end

local function render_position(self, has_alt)
  local cursor = self._current.cursor
  local length = #self._current.files
  local style = self:style()
  local main_bg = style.main:bg()

  return ui.Line {
    styled_sep(th.status.sep_right.open, main_bg, has_alt and style.alt:bg() or nil),
    ui.Span(string.format(" %2d/%-2d ", math.min(cursor + 1, length), length)):style(style.main),
    styled_sep(th.status.sep_right.close, main_bg, App.bg()),
  }
end

local function append_parts(line, parts)
  for _, part in ipairs(parts) do
    local span = ui.Span(part.text)
    if part.dim then
      span = span:dim()
    end
    line[#line + 1] = span
  end
end

local function render_link_meta(h, max)
  if max <= 0 then
    return ""
  end

  local target = h.link_to and ui.printable(tostring(h.link_to)) or nil
  if not target or target == "" then
    return ""
  end

  local arrow_width = ui.width(" ->")
  local prefix_width = ui.width(" -> ")
  if max < arrow_width then
    return ""
  end

  if max <= prefix_width then
    return ui.Line {
      " ",
      ui.Span("->"):dim(),
    }
  end

  local remain = max - prefix_width
  local target_parts = pathfmt.path(target)
  local target_text = pathfmt.text(target_parts)
  local line = {
    " ",
    ui.Span("->"):dim(),
    " ",
  }

  if ui.width(target_text) <= remain then
    append_parts(line, target_parts)
  else
    line[#line + 1] = ui.truncate(target_text, { max = remain, rtl = true })
  end

  return ui.Line(line)
end

local function render_stat_meta(h, max)
  if max <= 0 or h.cha.is_dummy then
    return ""
  end

  local mtime = format_mtime(h.cha.mtime)
  if not mtime then
    return ""
  end

  local nlink = ya.target_family() == "unix" and h.cha.nlink ~= nil and tostring(h.cha.nlink) or nil
  if nlink then
    local full = ui.Line {
      " ",
      ui.Span(nlink):dim(),
      " ",
      mtime,
    }
    if ui.width(full) <= max then
      return full
    end
  end

  local mtime_only = " " .. mtime
  if ui.width(mtime_only) <= max then
    return mtime_only
  end

  return ""
end

local function render_meta(self, max)
  local h = self._current.hovered
  if not h or max <= 0 then
    return ""
  end

  if h.link_to then
    return render_link_meta(h, max)
  end

  return render_stat_meta(h, max)
end

local function collect_blocks(self)
  local user_group = render_user_group(self)
  local percent = self:percent()
  local user_group_width = ui.width(user_group)
  local percent_width = ui.width(percent)
  local mode_has_alt = user_group_width > 0
  local position_has_alt = percent_width > 0

  local blocks = {
    mode = render_mode(self, mode_has_alt),
    mode_has_alt = mode_has_alt,
    user_group = user_group,
    perm = self:perm(),
    percent = percent,
    position = render_position(self, position_has_alt),
    position_has_alt = position_has_alt,
    user_group_width = user_group_width,
    percent_width = percent_width,
  }

  blocks.mode_width = ui.width(blocks.mode)
  blocks.perm_width = ui.width(blocks.perm)
  blocks.position_width = ui.width(blocks.position)

  return blocks
end

local function visible_blocks(blocks, total)
  local show = {
    mode = true,
    user_group = blocks.user_group_width > 0,
    perm = blocks.perm_width > 0,
    percent = blocks.percent_width > 0,
    position = blocks.position_width > 0,
  }

  local width = blocks.mode_width
    + blocks.user_group_width
    + blocks.perm_width
    + blocks.percent_width
    + blocks.position_width

  local drop_order = {
    { key = "perm", width = blocks.perm_width },
    { key = "user_group", width = blocks.user_group_width },
    { key = "percent", width = blocks.percent_width },
    { key = "position", width = blocks.position_width },
    { key = "mode", width = blocks.mode_width },
  }

  for _, item in ipairs(drop_order) do
    if width <= total then
      break
    end
    if show[item.key] then
      show[item.key] = false
      width = width - item.width
    end
  end

  return show, width
end

local function build_plan(self)
  local blocks = collect_blocks(self)
  local show, fixed = visible_blocks(blocks, self._area.w)

  local has_right = show.perm or show.percent or show.position
  local gap = has_right and 1 or 0
  local meta = render_meta(self, self._area.w - fixed - gap)

  local left = {}
  if show.mode then
    left[#left + 1] = show.user_group == blocks.mode_has_alt and blocks.mode or render_mode(self, show.user_group)
  end
  if show.user_group then
    left[#left + 1] = blocks.user_group
  end
  if meta ~= "" then
    left[#left + 1] = meta
  end

  local right = {}
  if show.perm then
    right[#right + 1] = blocks.perm
  end
  if show.percent then
    right[#right + 1] = blocks.percent
  end
  if show.position then
    right[#right + 1] = show.percent == blocks.position_has_alt and blocks.position or render_position(self, show.percent)
  end

  return {
    left = ui.Line(left),
    right = ui.Line(right),
  }
end

local function get_plan(self)
  if not self._ranger_plan then
    self._ranger_plan = build_plan(self)
  end

  return self._ranger_plan
end

local function render_left(self)
  return get_plan(self).left
end

local function render_right(self)
  return get_plan(self).right
end

local setup_done = false
local M = {}

function M.setup()
  if setup_done then
    return
  end
  setup_done = true

  Status:children_remove(1, Status.LEFT)
  Status:children_remove(2, Status.LEFT)
  Status:children_remove(3, Status.LEFT)

  Status:children_remove(4, Status.RIGHT)
  Status:children_remove(5, Status.RIGHT)
  Status:children_remove(6, Status.RIGHT)

  Status:children_add(render_left, 1000, Status.LEFT)
  Status:children_add(render_right, 1000, Status.RIGHT)
end

return M
