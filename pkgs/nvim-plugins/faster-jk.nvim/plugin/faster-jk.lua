local maps = {
  { lhs = "j", desc = "faster-jk down", wrap_motion = true },
  { lhs = "k", desc = "faster-jk up", wrap_motion = true },
  { lhs = "<C-e>", desc = "faster-jk scroll down" },
  { lhs = "<C-y>", desc = "faster-jk scroll up" },
}

for _, map in ipairs(maps) do
  vim.keymap.set({ "n", "x" }, map.lhs, function()
    return require("faster-jk").expr(map.lhs, map.wrap_motion)
  end, {
    expr = true,
    silent = true,
    desc = map.desc,
  })
end
