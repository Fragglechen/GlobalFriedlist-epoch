local addonName = ...
local addon = _G.GlobalFriedlistEpoch or CreateFrame("Frame", "GlobalFriedlistEpoch", UIParent)
_G.GlobalFriedlistEpoch = addon

addon.PresenceByKey = addon.PresenceByKey or {}
addon.PresenceRosterByKey = addon.PresenceRosterByKey or {}

function addon:GetPresenceHeartbeatSeconds()
  local db = self.DB or GlobalFriedlistEpochDB
  local value = db and db.config and tonumber(db.config.presenceHeartbeatSeconds) or self.Config.DEFAULT_PRESENCE_HEARTBEAT_SECONDS
  if not value or value < 5 then
    return self.Config.DEFAULT_PRESENCE_HEARTBEAT_SECONDS
  end

  return value
end

function addon:GetPresenceMissedHeartbeats()
  local db = self.DB or GlobalFriedlistEpochDB
  local value = db and db.config and tonumber(db.config.presenceMissedHeartbeats) or self.Config.DEFAULT_PRESENCE_MISSED_HEARTBEATS
  if not value or value < 1 then
    return self.Config.DEFAULT_PRESENCE_MISSED_HEARTBEATS
  end

  return value
end

function addon:GetPresenceTimeoutSeconds()
  return self:GetPresenceHeartbeatSeconds() * self:GetPresenceMissedHeartbeats()
end

local function encodePresenceField(value)
  value = tostring(value or "")
  value = string.gsub(value, "%%", "%%25")
  value = string.gsub(value, "~", "%%7E")
  return value
end

local function decodePresenceField(value)
  value = tostring(value or "")
  value = string.gsub(value, "%%7E", "~")
  value = string.gsub(value, "%%25", "%%")
  return value
end

local function buildPresencePayload(kind)
  local playerName = UnitName and addon.NormalizeName(UnitName("player") or "") or ""
  if playerName == "" then
    return nil
  end

  local level = UnitLevel and UnitLevel("player") or ""
  local race = UnitRace and UnitRace("player") or ""
  local class = UnitClass and UnitClass("player") or ""
  local zone = GetRealZoneText and GetRealZoneText() or (GetZoneText and GetZoneText() or "")

  return addon.Config.PRESENCE_PREFIX .. " " .. kind .. " " .. table.concat({
    encodePresenceField(playerName),
    encodePresenceField(level),
    encodePresenceField(race),
    encodePresenceField(class),
    encodePresenceField(zone),
  }, addon.Config.PRESENCE_FIELD_SEPARATOR)
end

function addon:HidePresenceChannelFromChat(channelName)
  if type(ChatFrame_RemoveChannel) ~= "function" then
    return
  end

  channelName = channelName or self.Config.PRESENCE_CHANNEL
  for index = 1, NUM_CHAT_WINDOWS or 7 do
    local frame = _G["ChatFrame" .. index]
    if frame then
      ChatFrame_RemoveChannel(frame, channelName)
    end
  end
end

function addon:LeavePresenceReserveChannel()
  if type(GetChannelName) ~= "function" or type(LeaveChannelByName) ~= "function" then
    return
  end

  local reserveName = self.Config.PRESENCE_RESERVE_CHANNEL
  if reserveName and GetChannelName(reserveName) and GetChannelName(reserveName) > 0 then
    LeaveChannelByName(reserveName)
  end
end

local function isChannelOneFree()
  if type(GetChannelName) ~= "function" then
    return false
  end

  local id = GetChannelName(1)
  return not id or id == 0
end

local function joinChannel(channelName)
  if type(JoinChannelByName) == "function" then
    JoinChannelByName(channelName)
  elseif type(JoinTemporaryChannel) == "function" then
    JoinTemporaryChannel(channelName)
  end
end

function addon:GetPresenceChannelId()
  if type(GetChannelName) ~= "function" then
    return nil
  end

  local id = GetChannelName(self.Config.PRESENCE_CHANNEL)
  if id and id > 0 then
    self.presenceChannelId = id
    return id
  end

  return nil
end

function addon:JoinPresenceChannel()
  local currentId = self:GetPresenceChannelId()
  if currentId and currentId > 1 then
    self:LeavePresenceReserveChannel()
    self:HidePresenceChannelFromChat()
    return currentId
  end

  if currentId == 1 and type(LeaveChannelByName) == "function" then
    LeaveChannelByName(self.Config.PRESENCE_CHANNEL)
    self.presenceChannelId = nil
  end

  local usedReserve = isChannelOneFree()
  if usedReserve then
    joinChannel(self.Config.PRESENCE_RESERVE_CHANNEL)
    self:HidePresenceChannelFromChat(self.Config.PRESENCE_RESERVE_CHANNEL)
  else
    self:LeavePresenceReserveChannel()
  end

  joinChannel(self.Config.PRESENCE_CHANNEL)
  self:HidePresenceChannelFromChat()
  local id = self:GetPresenceChannelId()

  if usedReserve then
    self:LeavePresenceReserveChannel()
    id = self:GetPresenceChannelId()
  end

  self.presenceBlockedUntilSlotOneOccupied = nil
  return id
end

function addon:EnsurePresenceChannel()
  local id = self:GetPresenceChannelId()
  if not id or id == 1 then
    id = self:JoinPresenceChannel()
  else
    self:LeavePresenceReserveChannel()
    self:HidePresenceChannelFromChat()
  end

  if id and not self.presenceAnnounced then
    self:SendPresenceMessage("HELLO")
    self.presenceAnnounced = true
  end

  return id
end

function addon:SendPresenceMessage(kind)
  local id = self:GetPresenceChannelId() or self:JoinPresenceChannel()
  if not id or not UnitName or type(SendChatMessage) ~= "function" then
    return
  end

  local payload = buildPresencePayload(kind)
  if not payload then
    return
  end

  SendChatMessage(payload, "CHANNEL", nil, id)
end

function addon:MarkPresenceOnline(name, level, race, class, zone)
  local key = self.KeyForName(name or "")
  if key == "" then
    return
  end

  local now = time()
  self.PresenceByKey[key] = now
  self.PresenceRosterByKey[key] = {
    key = key,
    name = self.NormalizeName(name),
    level = tonumber(level),
    race = race and race ~= "" and race or nil,
    class = class and class ~= "" and class or nil,
    zone = zone and zone ~= "" and zone or nil,
    seenAt = now,
  }

  local friend = self.GetFriendByKey and self:GetFriendByKey(key)
  if not friend or friend.inBlizzardList then
    return
  end

  friend.online = true
  friend.pending = false
  friend.pendingSince = nil
  friend.lastSeen = nil
  friend.lastOnlineSignal = now
  friend.presenceOnline = true
  friend.presenceSeenAt = now
  friend.level = tonumber(level) or friend.level
  friend.race = race and race ~= "" and race or friend.race
  friend.class = class and class ~= "" and class or friend.class
  friend.zone = zone and zone ~= "" and zone or friend.zone
end

function addon:MarkPresenceOffline(name)
  local key = self.KeyForName(name or "")
  if key == "" then
    return
  end

  self.PresenceByKey[key] = nil
  self.PresenceRosterByKey[key] = nil

  local friend = self.GetFriendByKey and self:GetFriendByKey(key)
  if not friend or friend.inBlizzardList or not friend.presenceOnline then
    return
  end

  if self.SetFriendOffline then
    self:SetFriendOffline(friend)
  end
  friend.presenceOnline = nil
  friend.presenceSeenAt = nil
end

function addon:ExpirePresence()
  local now = time()
  local timeout = self:GetPresenceTimeoutSeconds()

  for key, seenAt in pairs(self.PresenceByKey) do
    if seenAt and (now - seenAt) > timeout then
      self.PresenceByKey[key] = nil
      self.PresenceRosterByKey[key] = nil
      local friend = self.GetFriendByKey and self:GetFriendByKey(key)
      if friend and not friend.inBlizzardList and friend.presenceOnline then
        if self.SetFriendOffline then
          self:SetFriendOffline(friend)
        end
        friend.presenceOnline = nil
        friend.presenceSeenAt = nil
      end
    end
  end
end

function addon:HandlePresenceChannelMessage(message, sender)
  if type(message) ~= "string" then
    return false
  end

  local kind, payload = string.match(message, "^" .. self.Config.PRESENCE_PREFIX .. "%s+(%S+)%s+(.+)$")
  if not kind or not payload then
    return false
  end

  local fields = {}
  for field in string.gmatch(payload .. self.Config.PRESENCE_FIELD_SEPARATOR, "([^" .. self.Config.PRESENCE_FIELD_SEPARATOR .. "]*)" .. self.Config.PRESENCE_FIELD_SEPARATOR) do
    table.insert(fields, decodePresenceField(field))
    if table.getn(fields) >= 5 then
      break
    end
  end

  local name = fields[1]
  local level = fields[2]
  local race = fields[3]
  local class = fields[4]
  local zone = fields[5]
  local playerName = UnitName and self.NormalizeName(UnitName("player") or "") or ""
  local senderName = self.NormalizeName(sender or "")
  name = self.NormalizeName(name)
  if name == "" or name == playerName or senderName == playerName then
    return true
  end

  if kind == "HELLO" or kind == "PING" then
    self:MarkPresenceOnline(name, level, race, class, zone)
    if self.RefreshList then
      self:RefreshList()
    end
  elseif kind == "BYE" then
    self:MarkPresenceOffline(name)
    if self.RefreshList then
      self:RefreshList()
    end
  else
    return false
  end

  return true
end
