--- @since 26.8.15

local pathfmt = require("ranger-like.pathfmt")

local max_cache_entries = 256
local min_content_budget = 16

local home = (function()
  if ya.target_family() ~= "unix" then
    return nil
  end

  local dir = os.getenv("HOME")
  if not dir or dir == "" or dir == "/" then
    return nil
  end

  return dir:gsub("/+$", "")
end)()

local identity = (function()
  if ya.target_family() ~= "unix" then
    return nil
  end

  local user = ya.user_name()
  local host = ya.host_name()
  if not user or not host then
    return nil
  end

  local text = user .. "@" .. host
  return {
    text = text,
    width = ui.width(text .. " "),
    color = user == "root" and "red" or "green",
  }
end)()

local entries = {}
local entry_count = 0
local loading = {}

local function put_entry(url, segments)
  if not entries[url] then
    if entry_count >= max_cache_entries then
      entries = {}
      entry_count = 0
    end
    entry_count = entry_count + 1
  end

  entries[url] = segments
end

local function append_range(out, segments, from_i, to_i)
  for i = from_i, to_i do
    out[#out + 1] = segments[i]
  end
end

local function width_of_segments(segments)
  local total = 0

  for _, segment in ipairs(segments) do
    total = total + segment.width
  end

  return total
end

local function starts_with_path(path, prefix)
  if path == prefix then
    return true
  end

  if #path <= #prefix then
    return false
  end

  return path:sub(1, #prefix) == prefix and path:sub(#prefix + 1, #prefix + 1) == "/"
end

local function segment_link(url, resolve_link)
  if not resolve_link or not url then
    return false
  end

  local cha = fs.cha(Url(Path.os(url)), false)
  return cha and cha.is_link or false
end

local function push_segment(segments, parts, url, resolve_link)
  segments[#segments + 1] = {
    parts = parts,
    width = ui.width(pathfmt.text(parts)),
    is_link = segment_link(url, resolve_link),
  }
end

local function build_segments(cwd_str, resolve_link)
  local segments = {}
  local current = ""
  local rest = cwd_str

  if home and starts_with_path(cwd_str, home) then
    push_segment(segments, { { text = "~/" } }, home, resolve_link)

    current = home
    rest = cwd_str:sub(#home + 1)
    if rest:sub(1, 1) == "/" then
      rest = rest:sub(2)
    end
  else
    push_segment(segments, { { text = "/" } }, nil, resolve_link)
    rest = cwd_str == "/" and "" or cwd_str:sub(2)
  end

  local parts = pathfmt.split_path(rest)
  local start = 1

  if current == "" and parts[1] == "nix" and parts[2] == "store" and parts[3] then
    local store = pathfmt.store_parts(ui.printable(parts[3]), "/")
    if store then
      current = "/nix/store/" .. parts[3]
      push_segment(segments, store, current, resolve_link)
      start = 4
    end
  end

  for i = start, #parts do
    current = (current == "" or current == "/") and ("/" .. parts[i]) or (current .. "/" .. parts[i])
    push_segment(segments, { { text = ui.printable(parts[i]) .. "/" } }, current, resolve_link)
  end

  return segments
end

local ellipsis_segment = {
  parts = {
    { text = "…/" },
  },
  width = ui.width("…/"),
  is_link = false,
}

local function compact_path(segments, tail_count, keep_head)
  local limit = keep_head and (tail_count + 1) or tail_count
  if #segments <= limit then
    return segments
  end

  local out = {}
  if keep_head then
    out[#out + 1] = segments[1]
  end

  out[#out + 1] = ellipsis_segment
  append_range(out, segments, #segments - tail_count + 1, #segments)
  return out
end

local function truncated_last_path(segments, max)
  if max <= 0 or #segments == 0 then
    return {}, 0
  end

  local last = segments[#segments]
  local text = pathfmt.text(last.parts)
  if #segments > 1 then
    text = "…/" .. text
  end

  local truncated = ui.truncate(text, { max = max, rtl = true })
  local width = ui.width(truncated)
  return {
    {
      parts = { { text = truncated } },
      width = width,
      is_link = last.is_link,
    },
  }, width
end

local function pick_path_segments(segments, max)
  if max <= 0 or #segments == 0 then
    return {}, 0
  end

  local candidates = {
    segments,
    compact_path(segments, 2, true),
    compact_path(segments, 1, true),
    compact_path(segments, 2, false),
    compact_path(segments, 1, false),
  }

  for _, candidate in ipairs(candidates) do
    local width = width_of_segments(candidate)
    if width <= max then
      return candidate, width
    end
  end

  return truncated_last_path(segments, max)
end

local function hovered_parts(current)
  local hovered = current.hovered
  if not hovered or not hovered.name then
    return nil
  end

  local name = ui.printable(hovered.name)
  return pathfmt.parts(name, tostring(current.cwd) == "/nix/store")
end

local function append_parts(line, parts, color)
  for _, part in ipairs(parts) do
    local span = ui.Span(part.text):fg(color)
    if part.dim then
      span = span:dim()
    end
    line[#line + 1] = span
  end
end

local function append_path(line, segments)
  for _, segment in ipairs(segments) do
    append_parts(line, segment.parts, segment.is_link and "cyan" or "blue")
  end
end

local function schedule_load(url)
  if loading[url] then
    return
  end

  loading[url] = true

  ya.async(function()
    local ok, result = pcall(build_segments, url, true)
    loading[url] = nil

    if not ok then
      error(result, 0)
    end

    put_entry(url, result)
    ui.render()
  end)
end

local setup_done = false
local M = {}

function M.setup()
  if setup_done then
    return
  end
  setup_done = true

  Header:children_remove(1, Header.LEFT)

  Header:children_add(function(self)
    local current = self._current
    local cwd = current.cwd
    if not cwd then
      return ""
    end

    if not cwd.spec.is_regular then
      return self:cwd()
    end

    local max = self._area.w - self._right_width
    if max <= 0 then
      return ""
    end

    local flags = ui.printable(self:flags())
    local flags_width = ui.width(flags)
    if flags_width >= max then
      return ui.Span(ui.truncate(flags, { max = max })):fg("magenta")
    end

    local url = tostring(cwd)
    local segments = entries[url]
    if not segments then
      schedule_load(url)
      segments = build_segments(url, false)
    end

    local hovered = hovered_parts(current)
    local hovered_text = hovered and pathfmt.text(hovered) or nil
    local hovered_width = hovered_text and ui.width(hovered_text) or 0
    local avail = max - flags_width
    local content_needed = width_of_segments(segments) + hovered_width
    local show_identity = identity ~= nil and (avail - identity.width >= math.min(min_content_budget, content_needed))
    local budget = avail - (show_identity and identity.width or 0)

    local line = {}

    if show_identity then
      line[#line + 1] = ui.Span(identity.text):fg(identity.color):bold()
      line[#line + 1] = " "
    end

    if budget > 0 then
      if not hovered then
        local path = pick_path_segments(segments, budget)
        append_path(line, path)
      else
        local min_path = compact_path(segments, 1, false)
        local min_path_width = math.min(width_of_segments(segments), width_of_segments(min_path))

        if min_path_width + hovered_width <= budget then
          local path = pick_path_segments(segments, budget - hovered_width)
          append_path(line, path)
          append_parts(line, hovered, "white")
        else
          local path_cap = math.max(budget - hovered_width, math.min(min_path_width, math.floor(budget / 2)))
          local path, path_width = pick_path_segments(segments, path_cap)
          append_path(line, path)

          local hovered_budget = budget - path_width
          if hovered_width <= hovered_budget then
            append_parts(line, hovered, "white")
          elseif hovered_budget > 0 then
            line[#line + 1] = ui.Span(ui.truncate(hovered_text, { max = hovered_budget, rtl = true })):fg("white")
          end
        end
      end
    end

    if flags ~= "" then
      line[#line + 1] = ui.Span(flags):fg("magenta")
    end

    return ui.Line(line)
  end, 1000, Header.LEFT)

  ps.sub("cd", function()
    local cwd = cx.active.current.cwd
    if not cwd or not cwd.spec.is_regular then
      return
    end

    schedule_load(tostring(cwd))
  end)
end

return M
