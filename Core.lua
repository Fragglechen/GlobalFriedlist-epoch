local addonName = ...
local addon = _G.GlobalFriedlistEpoch or CreateFrame("Frame", "GlobalFriedlistEpoch", UIParent)
_G.GlobalFriedlistEpoch = addon

function addon:InitializeDB()
  GlobalFriedlistEpochDB = GlobalFriedlistEpochDB or {}
  local db = GlobalFriedlistEpochDB

  db.friends = db.friends or {}
  db.config = db.config or {}

  if db.config.useAddonList == nil then
    db.config.useAddonList = true
  end
  if db.config.presenceHeartbeatSeconds == nil then
    db.config.presenceHeartbeatSeconds = self.Config.DEFAULT_PRESENCE_HEARTBEAT_SECONDS
  end
  if db.config.presenceMissedHeartbeats == nil then
    db.config.presenceMissedHeartbeats = self.Config.DEFAULT_PRESENCE_MISSED_HEARTBEATS
  end
  if db.config.useGflWho == nil then
    db.config.useGflWho = self.Config.DEFAULT_GFL_WHO_ENABLED
  end

  db.dungeonIgnores = db.dungeonIgnores or {}
  for _, entry in ipairs(db.dungeonIgnores) do
    entry.name = self.NormalizeName(entry.name)
    entry.key = self.KeyForName(entry.name)
    entry.note = entry.note or ""
  end

  if db.hasImportedBlizzardFriends == nil then
    db.hasImportedBlizzardFriends = false
  end

  for _, friend in ipairs(db.friends) do
    friend.name = self.NormalizeName(friend.name)
    friend.key = self.KeyForName(friend.name)
    friend.note = friend.note or ""
    if friend.online == nil then
      friend.online = false
    end
    friend.pending = false
    friend.pendingSince = nil
    friend.presenceOnline = nil
    friend.presenceSeenAt = nil
  end

  self.DB = db
  return db
end
