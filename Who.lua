local addon = _G.GlobalFriedlistEpoch
if not addon then
  return
end

local gflWhoResults = {}
local gflWhoQuery = ""
local gflWhoSelectedIndex
local originalWhoSlash
local originalWhoScripts = {}

local function trim(text)
  return addon.Trim and addon.Trim(text) or tostring(text or "")
end

local function storeOriginalScript(frame, scriptName)
  originalWhoScripts[frame] = originalWhoScripts[frame] or {}
  if originalWhoScripts[frame][scriptName] == nil then
    originalWhoScripts[frame][scriptName] = frame:GetScript(scriptName)
  end
end

local function runOriginalScript(frame, scriptName, ...)
  local scripts = originalWhoScripts[frame]
  local handler = scripts and scripts[scriptName]
  if handler then
    handler(frame, ...)
  end
end

function addon:IsGflWhoEnabled()
  return self.DB and self.DB.config and self.DB.config.useGflWho == true
end

local function hasWhoDetails(entry)
  return entry and entry.name and entry.name ~= "" and entry.level and entry.class and entry.zone and entry.zone ~= ""
end

local function normalizeWhoText(value)
  return string.lower(tostring(value or ""))
end

local function compactWhoText(value)
  return string.gsub(normalizeWhoText(value), "[%s%p]+", "")
end

local WHO_CLASS_ALIASES = {
  warrior = "warrior", krieger = "warrior",
  paladin = "paladin",
  hunter = "hunter", jaeger = "hunter",
  rogue = "rogue", schurke = "rogue",
  priest = "priest", priester = "priest",
  shaman = "shaman", schamane = "shaman",
  mage = "mage", magier = "mage",
  warlock = "warlock", hexenmeister = "warlock",
  druid = "druid", druide = "druid",
}

local WHO_RACE_ALIASES = {
  human = "human", mensch = "human",
  dwarf = "dwarf", zwerg = "dwarf",
  nightelf = "nightelf", nachtelf = "nightelf", nachtelfe = "nightelf",
  gnome = "gnome", gnom = "gnome",
  draenei = "draenei",
  orc = "orc", ork = "orc",
  troll = "troll",
  tauren = "tauren",
  undead = "undead", untoter = "undead", untote = "undead",
  forsaken = "undead",
  bloodelf = "bloodelf", blutelf = "bloodelf", blutelfe = "bloodelf",
  goblin = "goblin",
  highelf = "highelf", hochelf = "highelf", hochelfe = "highelf",
}

local function whoClassKey(value)
  return WHO_CLASS_ALIASES[compactWhoText(value)] or compactWhoText(value)
end

local function whoRaceKey(value)
  return WHO_RACE_ALIASES[compactWhoText(value)] or compactWhoText(value)
end

local function tokenizeWhoQuery(query)
  local tokens = {}
  local token = ""
  local quoted = false

  for index = 1, string.len(query or "") do
    local char = string.sub(query, index, index)
    if char == "\"" then
      quoted = not quoted
    elseif not quoted and string.match(char, "%s") then
      if token ~= "" then
        table.insert(tokens, token)
        token = ""
      end
    else
      token = token .. char
    end
  end

  if token ~= "" then
    table.insert(tokens, token)
  end

  return tokens
end

local function addWhoFieldFilter(filter, field, value)
  value = trim(value or "")
  if value == "" then
    return
  end

  filter[field] = filter[field] or {}
  table.insert(filter[field], normalizeWhoText(value))
end

local function addWhoPlainTerm(filter, token)
  local compact = compactWhoText(token)
  if compact == "" then
    return
  end

  local classAlias = WHO_CLASS_ALIASES[compact]
  if classAlias then
    filter.classes[classAlias] = true
    return
  end

  local raceAlias = WHO_RACE_ALIASES[compact]
  if raceAlias then
    filter.races[raceAlias] = true
    return
  end

  table.insert(filter.terms, normalizeWhoText(token))
end

local function parseGflWhoQuery(query)
  local filter = { terms = {}, names = {}, zones = {}, classes = {}, races = {}, guilds = {} }
  query = trim(query or "")

  for _, token in ipairs(tokenizeWhoQuery(query)) do
    local lower = string.lower(token)
    local minLevel, maxLevel = string.match(lower, "^(%d+)%-(%d+)$")
    if minLevel and maxLevel then
      filter.minLevel = tonumber(minLevel)
      filter.maxLevel = tonumber(maxLevel)
    elseif string.match(lower, "^%d+$") then
      filter.minLevel = tonumber(lower)
      filter.maxLevel = tonumber(lower)
    elseif string.sub(lower, 1, 2) == "n-" then
      addWhoFieldFilter(filter, "names", string.sub(token, 3))
    elseif string.sub(lower, 1, 2) == "z-" then
      addWhoFieldFilter(filter, "zones", string.sub(token, 3))
    elseif string.sub(lower, 1, 2) == "c-" then
      local value = string.sub(token, 3)
      local alias = WHO_CLASS_ALIASES[compactWhoText(value)]
      if alias then
        filter.classes[alias] = true
      else
        addWhoFieldFilter(filter, "classesText", value)
      end
    elseif string.sub(lower, 1, 2) == "r-" then
      local value = string.sub(token, 3)
      local alias = WHO_RACE_ALIASES[compactWhoText(value)]
      if alias then
        filter.races[alias] = true
      else
        addWhoFieldFilter(filter, "racesText", value)
      end
    elseif string.sub(lower, 1, 2) == "g-" then
      addWhoFieldFilter(filter, "guilds", string.sub(token, 3))
    else
      addWhoPlainTerm(filter, token)
    end
  end

  return filter
end

local function matchesAnyText(value, needles)
  if not needles then
    return true
  end

  local text = normalizeWhoText(value)
  for _, needle in ipairs(needles) do
    if not string.find(text, needle, 1, true) then
      return false
    end
  end

  return true
end

local function tableHasKeys(tableValue)
  for _ in pairs(tableValue or {}) do
    return true
  end
  return false
end

local function gflWhoEntryMatches(entry, filter)
  if not hasWhoDetails(entry) then
    return false
  end

  local level = tonumber(entry.level)
  if filter.minLevel and (not level or level < filter.minLevel) then
    return false
  end
  if filter.maxLevel and (not level or level > filter.maxLevel) then
    return false
  end

  local name = normalizeWhoText(entry.name)
  local race = normalizeWhoText(entry.race)
  local class = normalizeWhoText(entry.class)
  local zone = normalizeWhoText(entry.zone)
  local guild = normalizeWhoText(entry.guild)
  local combined = table.concat({ name, race, class, zone, guild }, " ")

  if not matchesAnyText(name, filter.names) then
    return false
  end
  if not matchesAnyText(zone, filter.zones) then
    return false
  end
  if not matchesAnyText(guild, filter.guilds) then
    return false
  end

  if tableHasKeys(filter.classes) and not filter.classes[whoClassKey(entry.class)] then
    return false
  end
  if tableHasKeys(filter.races) and not filter.races[whoRaceKey(entry.race)] then
    return false
  end
  if not matchesAnyText(class, filter.classesText) then
    return false
  end
  if not matchesAnyText(race, filter.racesText) then
    return false
  end

  for _, term in ipairs(filter.terms) do
    if not string.find(combined, term, 1, true) then
      return false
    end
  end

  return true
end

local function collectGflWhoResults(query)
  local filter = parseGflWhoQuery(query)
  local seen = {}
  local results = {}
  local now = time()
  local timeout = addon:GetPresenceTimeoutSeconds()

  local function addEntry(entry)
    if not entry or not entry.key or seen[entry.key] then
      return
    end
    if entry.seenAt and (now - entry.seenAt) > timeout then
      return
    end
    if gflWhoEntryMatches(entry, filter) then
      seen[entry.key] = true
      table.insert(results, entry)
    end
  end

  for key, entry in pairs(addon.PresenceRosterByKey or {}) do
    entry.key = entry.key or key
    addEntry(entry)
  end

  if addon.DB and addon.DB.friends then
    for _, friend in ipairs(addon.DB.friends) do
      if friend.online then
        addEntry({
          key = friend.key,
          name = friend.name,
          level = friend.level,
          race = friend.race,
          class = friend.class,
          zone = friend.zone,
          seenAt = now,
        })
      end
    end
  end

  table.sort(results, function(left, right)
    local leftLevel = tonumber(left.level) or 0
    local rightLevel = tonumber(right.level) or 0
    if leftLevel ~= rightLevel then
      return leftLevel > rightLevel
    end
    return tostring(left.name or "") < tostring(right.name or "")
  end)

  return results
end

local function renderGflWhoResults()
  local displayCount = WHOS_TO_DISPLAY or 17
  local total = table.getn(gflWhoResults)

  for index = 1, displayCount do
    local button = _G["WhoFrameButton" .. index]
    local entry = gflWhoResults[index]
    if button then
      if entry then
        button:SetID(index)
        button.gflWhoIndex = index
        local nameText = _G["WhoFrameButton" .. index .. "Name"]
        local levelText = _G["WhoFrameButton" .. index .. "Level"]
        local classText = _G["WhoFrameButton" .. index .. "Class"]
        local zoneText = _G["WhoFrameButton" .. index .. "Variable"]
        if nameText then nameText:SetText(entry.name or "") end
        if levelText then levelText:SetText(entry.level and tostring(entry.level) or "") end
        if classText then classText:SetText(entry.class or "") end
        if zoneText then
          local variable = entry.zone or ""
          local dropdownId = WhoFrameDropDown and UIDropDownMenu_GetSelectedID and UIDropDownMenu_GetSelectedID(WhoFrameDropDown) or 1
          if dropdownId == 2 then
            variable = entry.guild or ""
          elseif dropdownId == 3 then
            variable = entry.race or ""
          end
          zoneText:SetText(variable)
        end
        button:Show()
      else
        button.gflWhoIndex = nil
        button:Hide()
      end
    end
  end

  if WhoFrameTotals then
    WhoFrameTotals:SetText(string.format(addon:T("WHO_PLAYERS_FOUND"), total))
  end
end

function addon:PrintGflWhoResults(query, results)
  local count = table.getn(results)
  if DEFAULT_CHAT_FRAME then
    if count == 0 then
      DEFAULT_CHAT_FRAME:AddMessage(string.format(addon:T("WHO_PLAYERS_FOUND"), 0), 1, 1, 0)
      return
    end

    for _, entry in ipairs(results) do
      DEFAULT_CHAT_FRAME:AddMessage(string.format(
        addon:T("WHO_RESULT_LINE"),
        tostring(entry.name or ""),
        tostring(entry.level or "?"),
        tostring(entry.class or "?"),
        tostring(entry.zone or "?")
      ), 1, 1, 0)
    end

    DEFAULT_CHAT_FRAME:AddMessage(string.format(addon:T("WHO_PLAYERS_FOUND"), count), 1, 1, 0)
  end
end

local function runGflWho(query, outputMode)
  if not addon:IsGflWhoEnabled() then
    return false
  end

  gflWhoQuery = query or (WhoFrameEditBox and WhoFrameEditBox:GetText()) or ""
  gflWhoResults = collectGflWhoResults(gflWhoQuery)
  gflWhoSelectedIndex = nil

  if outputMode == "chat" then
    addon:PrintGflWhoResults(gflWhoQuery, gflWhoResults)
    return true
  end

  if WhoFrameEditBox then
    WhoFrameEditBox:SetText(gflWhoQuery)
  end
  if type(ToggleFriendsFrame) == "function"
    and (not FriendsFrame or not FriendsFrame:IsShown() or (addon.GetSelectedMainFriendsTab and addon:GetSelectedMainFriendsTab() ~= 2)) then
    ToggleFriendsFrame(2)
  end
  renderGflWhoResults()
  return true
end

function addon:SetupGflWhoHooks()
  if not originalWhoSlash and SlashCmdList and SlashCmdList.WHO then
    originalWhoSlash = SlashCmdList.WHO
    SlashCmdList.WHO = function(message)
      if runGflWho(message or "", "chat") then
        return
      end
      return originalWhoSlash(message)
    end
  end

  if FriendsFrameTab2 and not FriendsFrameTab2.GlobalFriedlistWhoRenderHooked then
    FriendsFrameTab2:HookScript("OnClick", function()
      if addon:IsGflWhoEnabled() and gflWhoResults and table.getn(gflWhoResults) > 0 then
        if WhoFrameEditBox then
          WhoFrameEditBox:SetText(gflWhoQuery or "")
        end
        renderGflWhoResults()
      end
    end)
    FriendsFrameTab2.GlobalFriedlistWhoRenderHooked = true
  end

  if FriendsFrame and not FriendsFrame.GlobalFriedlistWhoRenderHooked then
    FriendsFrame:HookScript("OnShow", function()
      if addon:IsGflWhoEnabled()
        and addon.GetSelectedMainFriendsTab
        and addon:GetSelectedMainFriendsTab() == 2
        and gflWhoResults
        and table.getn(gflWhoResults) > 0 then
        if WhoFrameEditBox then
          WhoFrameEditBox:SetText(gflWhoQuery or "")
        end
        renderGflWhoResults()
      end
    end)
    FriendsFrame.GlobalFriedlistWhoRenderHooked = true
  end

  if WhoFrameWhoButton and not WhoFrameWhoButton.GlobalFriedlistWhoHooked then
    storeOriginalScript(WhoFrameWhoButton, "OnClick")
    WhoFrameWhoButton:SetScript("OnClick", function(self)
      if runGflWho(WhoFrameEditBox and WhoFrameEditBox:GetText() or "") then
        return
      end
      runOriginalScript(self, "OnClick")
    end)
    WhoFrameWhoButton.GlobalFriedlistWhoHooked = true
  end

  if WhoFrameEditBox and not WhoFrameEditBox.GlobalFriedlistWhoHooked then
    storeOriginalScript(WhoFrameEditBox, "OnEnterPressed")
    WhoFrameEditBox:SetScript("OnEnterPressed", function(self)
      if runGflWho(self:GetText() or "") then
        self:ClearFocus()
        return
      end
      runOriginalScript(self, "OnEnterPressed")
    end)
    WhoFrameEditBox.GlobalFriedlistWhoHooked = true
  end

  local displayCount = WHOS_TO_DISPLAY or 17
  for index = 1, displayCount do
    local button = _G["WhoFrameButton" .. index]
    if button and not button.GlobalFriedlistWhoHooked then
      storeOriginalScript(button, "OnClick")
      button:SetScript("OnClick", function(self)
        if addon:IsGflWhoEnabled() and self.gflWhoIndex then
          gflWhoSelectedIndex = self.gflWhoIndex
          return
        end
        runOriginalScript(self, "OnClick")
      end)
      button.GlobalFriedlistWhoHooked = true
    end
  end

  if WhoFrameAddFriendButton and not WhoFrameAddFriendButton.GlobalFriedlistWhoHooked then
    storeOriginalScript(WhoFrameAddFriendButton, "OnClick")
    WhoFrameAddFriendButton:SetScript("OnClick", function(self)
      local entry = addon:IsGflWhoEnabled() and gflWhoSelectedIndex and gflWhoResults[gflWhoSelectedIndex]
      if entry and entry.name and addon.AddFriendByName then
        addon:AddFriendByName(entry.name, "")
        return
      end
      runOriginalScript(self, "OnClick")
    end)
    WhoFrameAddFriendButton.GlobalFriedlistWhoHooked = true
  end

  if WhoFrameGroupInviteButton and not WhoFrameGroupInviteButton.GlobalFriedlistWhoHooked then
    storeOriginalScript(WhoFrameGroupInviteButton, "OnClick")
    WhoFrameGroupInviteButton:SetScript("OnClick", function(self)
      local entry = addon:IsGflWhoEnabled() and gflWhoSelectedIndex and gflWhoResults[gflWhoSelectedIndex]
      if entry and entry.name and type(InviteUnit) == "function" then
        InviteUnit(entry.name)
        return
      end
      runOriginalScript(self, "OnClick")
    end)
    WhoFrameGroupInviteButton.GlobalFriedlistWhoHooked = true
  end
end
