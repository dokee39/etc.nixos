--- @since 26.8.15

local refresh_symlink_after_seconds = 1
local max_cache_entries = 1024

local entries = {}
local entry_count = 0
local loading = {}

local function mtime_key(mtime)
  if not mtime then
    return ""
  end

  -- Yazi 26.9.1 returns numeric seconds; upcoming versions return a Time userdata with `.unix`.
  local raw = type(mtime) == "userdata" and mtime.unix or mtime
  return tostring(raw)
end

local function dir_signature(cha)
  return tostring(cha.is_link) .. "|" .. mtime_key(cha.mtime)
end

local function is_fresh(entry, sig, is_link)
  if not entry or entry.sig ~= sig then
    return false
  end

  if not is_link then
    return true
  end

  return os.time() - entry.refreshed_at < refresh_symlink_after_seconds
end

local function put_entry(url, entry)
  if not entries[url] then
    if entry_count >= max_cache_entries then
      entries = {}
      entry_count = 0
    end
    entry_count = entry_count + 1
  end

  entries[url] = entry
end

local function count_dir(url)
  local files = fs.read_dir(url, { resolve = false })
  return files and #files or nil
end

local function schedule_dir_load(url, sig, file_url, is_link)
  if loading[url] == sig then
    return
  end

  loading[url] = sig

  ya.async(function()
    local ok, count_or_err = pcall(count_dir, file_url)
    local is_current = loading[url] == sig
    if is_current then
      loading[url] = nil
    end

    if not ok then
      error(count_or_err, 0)
    end

    if not is_current then
      return
    end

    local text = count_or_err and tostring(count_or_err) or "?"
    if is_link then
      text = "-> " .. text
    end

    put_entry(url, {
      sig = sig,
      text = text,
      refreshed_at = os.time(),
    })

    ui.render()
  end)
end

local function render_non_dir(cha)
  if cha.is_fifo then
    return "fifo"
  end

  if cha.is_sock then
    return "sock"
  end

  if cha.is_char or cha.is_block then
    return "dev"
  end

  return ya.readable_size(cha.len or 0)
end

local function render(file)
  local cha = file.cha
  if cha.is_dummy or cha.is_orphan then
    return ""
  end

  if not cha.is_dir then
    local text = render_non_dir(cha)
    return cha.is_link and ("-> " .. text) or text
  end

  if not file.url.spec.is_regular then
    return ""
  end

  local url = tostring(file.url)
  local sig = dir_signature(cha)
  local entry = entries[url]

  if is_fresh(entry, sig, cha.is_link) then
    return entry.text
  end

  schedule_dir_load(url, sig, file.url, cha.is_link)
  return entry and entry.text or ""
end

local setup_done = false
local M = {}

function M.setup()
  if setup_done then
    return
  end
  setup_done = true

  function Linemode:ranger_like()
    return render(self._file)
  end
end

return M
