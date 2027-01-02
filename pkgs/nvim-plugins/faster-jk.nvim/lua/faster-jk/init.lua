local M = {}

local uv = vim.uv
local ns = vim.api.nvim_create_namespace("faster-jk")

local defaults = {
  threshold = 120, -- ms
  max_step = 6,
}

M.opts = vim.deepcopy(defaults)

local state = {
  last_key = nil,
  last_mode = nil,
  last_time = 0,
  streak = 0,
}

local RAMP_EVERY = 4

local function reset()
  state.last_key = nil
  state.last_mode = nil
  state.last_time = 0
  state.streak = 0
end

local function get_step(streak)
  return math.min(1 + math.floor(streak / RAMP_EVERY), M.opts.max_step)
end

local function is_active_mode(mode)
  return mode == "n" or mode == "v" or mode == "V" or mode == "\22"
end

vim.on_key(function(_, typed)
  if not state.last_key or not typed or typed == "" then
    return
  end

  -- keytrans normalizes both legacy control bytes and CSI u keycodes.
  if not is_active_mode(vim.api.nvim_get_mode().mode)
    or vim.fn.keytrans(typed) ~= state.last_key
  then
    reset()
  end
end, ns)

function M.setup(opts)
  opts = opts or {}

  vim.validate("threshold", opts.threshold, "number", true)
  vim.validate("max_step", opts.max_step, "number", true)

  M.opts = vim.tbl_extend("force", defaults, opts)
end

function M.expr(key, wrap_motion)
  local rhs = vim.keycode(key)
  local id = vim.fn.keytrans(rhs)
  local mode = vim.api.nvim_get_mode().mode

  if vim.v.count > 0 then
    reset()
    return rhs
  end

  local now = uv.hrtime()

  if state.last_key == id
    and state.last_mode == mode
    and (now - state.last_time) <= M.opts.threshold * 1e6
  then
    state.streak = state.streak + 1
  else
    state.streak = 0
  end

  state.last_key = id
  state.last_mode = mode
  state.last_time = now

  local step = get_step(state.streak)
  local action = (wrap_motion and vim.wo.wrap and (mode == "n" or mode == "v"))
    and ("g" .. rhs)
    or rhs
  return step == 1 and action or (tostring(step) .. action)
end

return M
