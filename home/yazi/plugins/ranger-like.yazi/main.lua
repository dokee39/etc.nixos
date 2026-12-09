--- @since 26.8.15

local header = require("ranger-like.header")
local linemode = require("ranger-like.linemode")
local status = require("ranger-like.status")

local setup_done = false
local M = {}

function M:setup()
  if setup_done then
    return
  end
  setup_done = true

  header.setup()
  linemode.setup()
  status.setup()
end

return M
