--- @since 26.8.15

local function match_store(name)
  local hash, rest = name:match("^([0-9a-z]+)%-(.+)$")
  if not hash or #hash ~= 32 then
    return nil
  end

  if rest == "home-manager-files" then
    return {
      { text = "<nix-hm:" .. hash:sub(1, 6) .. ">", dim = true },
    }
  end

  return {
    { text = "<nix:" .. hash:sub(1, 6) .. ">", dim = true },
    { text = "-" .. rest },
  }
end

local M = {}

function M.split_path(path)
  local out = {}

  for part in path:gmatch("[^/]+") do
    out[#out + 1] = part
  end

  return out
end

function M.store_parts(name, suffix)
  local parts = match_store(name)
  if not parts then
    return nil
  end

  if suffix and suffix ~= "" then
    parts[#parts + 1] = { text = suffix }
  end

  return parts
end

function M.parts(name, in_store)
  return in_store and match_store(name) or { { text = name } }
end

function M.text(parts)
  local out = {}

  for i, part in ipairs(parts) do
    out[i] = part.text
  end

  return table.concat(out)
end

function M.path(path)
  local out = {}
  local is_abs = path:sub(1, 1) == "/"
  local parts = M.split_path(path)
  local i = 1

  if is_abs then
    out[#out + 1] = { text = "/" }
  end

  if is_abs and parts[1] == "nix" and parts[2] == "store" and parts[3] then
    local collapsed = match_store(parts[3])
    if collapsed then
      for _, part in ipairs(collapsed) do
        out[#out + 1] = part
      end
      if #parts > 3 then
        out[#out + 1] = { text = "/" }
      end
      i = 4
    end
  end

  for j = i, #parts do
    out[#out + 1] = {
      text = parts[j] .. (j < #parts and "/" or ""),
    }
  end

  return out
end

return M
