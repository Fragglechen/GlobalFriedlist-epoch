local addonName = ...
local addon = _G.GlobalFriedlistEpoch or CreateFrame("Frame", "GlobalFriedlistEpoch", UIParent)
_G.GlobalFriedlistEpoch = addon

addon.Config = addon.Config or {
  WHO_TIMEOUT_SECONDS = 6,
  PRESENCE_CHANNEL = "GFL",
  PRESENCE_RESERVE_CHANNEL = "GFLReserve",
  PRESENCE_PREFIX = "GFL1",
  PRESENCE_FIELD_SEPARATOR = "~",
  DEFAULT_PRESENCE_HEARTBEAT_SECONDS = 20,
  DEFAULT_PRESENCE_MISSED_HEARTBEATS = 2,
  DEFAULT_GFL_WHO_ENABLED = false,
}

if not addon.T then
  function addon:T(key)
    local fallback = self.fallbackLocale or {}
    return fallback[key] or _G[key] or key
  end
end

addon.Text = addon.Text or {
  ADD_FRIEND = addon:T("ADD_FRIEND"),
  REMOVE = addon:T("REMOVE"),
  SEND_MESSAGE = addon:T("SEND_MESSAGE"),
  PARTY_INVITE = addon:T("PARTY_INVITE"),
  OFFLINE = addon:T("OFFLINE"),
  SAVE = addon:T("SAVE"),
  MODE_ADDON = addon:T("MODE_ADDON"),
  MODE_BLIZZARD = addon:T("MODE_BLIZZARD"),
}
