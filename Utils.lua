local addonName = ...
local addon = _G.GlobalFriedlistEpoch or CreateFrame("Frame", "GlobalFriedlistEpoch", UIParent)
_G.GlobalFriedlistEpoch = addon

function addon.Trim(text)
  if not text then
    return ""
  end

  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

function addon.NormalizeName(name)
  name = addon.Trim(name or "")
  name = name:gsub("%-.+$", "")

  if name == "" then
    return ""
  end

  return name:sub(1, 1):upper() .. name:sub(2):lower()
end

function addon.KeyForName(name)
  return addon.NormalizeName(name):lower()
end
