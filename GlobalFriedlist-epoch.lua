local addonName = ...
local addon = _G.GlobalFriedlistEpoch or CreateFrame("Frame", "GlobalFriedlistEpoch", UIParent)
_G.GlobalFriedlistEpoch = addon

local DB
local pendingWhoKey
local whoQueue = {}
local refreshTicker = 0
local ignoreRefreshTicker = 0
local ignoreRefreshRepeats = 0
local presenceTicker = 0
local presenceJoinTicker = 0
local presenceExpireTicker = 0
local ignoreFooterSuppressTicker = 0
local whoOptInDialog
local selectedKey
local dialog
local optionsPanel
local listContainer
local listRows = {}
local ignoreListContainer
local ignoreListRows = {}
local hiddenButtonSink
local addonFooter
local ignoreFooter
local settingsButton
local contextMenu
local contextMenuFriendKey
local selectedIgnoreName
local selectedSubTab = 1
local originalScripts = {}
local originalLayouts = {}
local skinWithPfUI
local ensureListContainer
local ensureIgnoreListContainer
local ensureCustomFooters
local getScrollBar
local getClassColor
local refreshList
local storeLayout
local restoreLayout
local hideOriginalFooterButtons
local showOriginalFooterButtons
local setFriendOffline
local forceHideOriginalIgnoreFooterButtons
local originalFriendsFrameOnEvent
if not addon.T then
  addon.fallbackLocale = {
    ADD_FRIEND = ADD_FRIEND or "Add Friend",
    REMOVE = REMOVE or "Remove",
    SEND_MESSAGE = SEND_MESSAGE or "Send Message",
    PARTY_INVITE = PARTY_INVITE or "Group Invite",
    OFFLINE = FRIENDS_LIST_OFFLINE or "Offline",
    SAVE = SAVE or ACCEPT or "Save",
    CANCEL = CANCEL or "Cancel",
    NAME = NAME or "Name",
    NOTE = "Note",
    FRIENDS = FRIENDS or "Friends",
    IGNORE = IGNORE or "Ignore",
    DUNGEON_IGNORE = "Dungeon Ignore",
    ADD_PLAYER = "Add Player",
    REMOVE_FRIEND = "Remove Friend",
    REMOVE_PLAYER = "Remove Player",
    IGNORE_PLAYER = IGNORE_PLAYER or "Ignore Player",
    DUNGEON_IGNORE_PLAYER = "Dungeon Ignore Player",
    MODE_ADDON = "Addon friend list",
    MODE_BLIZZARD = "Blizzard friend list",
    NO_GLOBAL_FRIENDS = "No global friends added.",
    NO_NOTE = "No note",
    ONLINE = "Online",
    OFFLINE_SINCE = "Offline since %s",
    OFFLINE_SINCE_NOTE = "Offline since %s - %s",
    LAST_SEEN = "Last seen: %s",
    LEFT_CLICK_HINT = "Left-click: select / whisper",
    RIGHT_CLICK_HINT = "Right-click: menu",
    EDIT_FRIEND = "Edit Friend",
    ENTER_NAME = "Please enter a name.",
    FRIEND_EXISTS = "This friend is already added.",
    ALREADY_ADDED = "Already added: %s",
    IMPORT_RESULT = "Import: %d new, %d read from Blizzard, %d in addon list.",
    STATUS_MODE = "Mode: %s",
    STATUS_COUNTS = "Blizzard friends: %d, addon friends: %d",
    STATUS_PRESENCE = "Presence: Channel %s, heartbeat %ds, offline after %d missed heartbeats.",
    STATUS_WHO = "GFL /who: %s",
    ACTIVE = "active",
    INACTIVE = "inactive",
    COMMANDS = "Commands:",
    WHO_CONFIRM_TITLE = "Enable Global Friend List /who",
    WHO_CONFIRM_TEXT = "The /who function via Global Friedlist does not show all players, only players who also use the addon and provide usable data through the GFL channel.",
    WHO_OPTION = "/who via Global Friedlist",
    ADDON_OPTION = "Enable addon friend list",
    IMPORT_BUTTON = "Import Blizzard friends",
    OPTIONS_SUBTITLE = "Switch between addon and Blizzard friend list here.",
    PRESENCE_TITLE = "GFL Presence Channel",
    HEARTBEAT_SECONDS = "Heartbeat seconds",
    MISSED_HEARTBEATS = "Missed heartbeats until offline",
    ACTIVE_MODE = "Active mode: %s",
    OPTIONS_TOOLTIP = "Global Friedlist options",
    DUNGEON_WARNING = "%s is on your Dungeon Ignore list%s",
    DUNGEON_WARNING_NOTE = ": %s",
    REPORT_UNAVAILABLE = "The report function is not available in this client.",
    WHO_PLAYERS_FOUND = "%d players found",
    WHO_RESULT_LINE = "%s: Level %s %s - %s",
  }

  function addon:T(key)
    local locale = GetLocale and GetLocale() or "enUS"
    local localeTable = self.L and (self.L[locale] or self.L.enUS)
    return (localeTable and localeTable[key]) or self.fallbackLocale[key] or _G[key] or key
  end
end

if not addon.Trim then
  function addon.Trim(text)
    if not text then
      return ""
    end

    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
  end
end

if not addon.NormalizeName then
  function addon.NormalizeName(name)
    name = addon.Trim(name or "")
    name = name:gsub("%-.+$", "")

    if name == "" then
      return ""
    end

    return name:sub(1, 1):upper() .. name:sub(2):lower()
  end
end

if not addon.KeyForName then
  function addon.KeyForName(name)
    return addon.NormalizeName(name):lower()
  end
end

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

local trim = addon.Trim
local normalizeName = addon.NormalizeName
local keyForName = addon.KeyForName

function addon:GetTargetPlayerName()
  if type(UnitExists) ~= "function"
    or type(UnitIsPlayer) ~= "function"
    or type(UnitName) ~= "function"
    or not UnitExists("target")
    or not UnitIsPlayer("target") then
    return ""
  end

  return normalizeName(UnitName("target") or "")
end

local function hideSocialFrame()
  if not FriendsFrame or not FriendsFrame.IsShown or not FriendsFrame:IsShown() then
    return
  end

  if type(HideUIPanel) == "function" then
    HideUIPanel(FriendsFrame)
  elseif FriendsFrame.Hide then
    FriendsFrame:Hide()
  end
end

local function suppressStartupSocialFrame()
  addon.startupSocialCloseRemaining = 3
  addon.startupSocialCloseTicker = 0
  hideSocialFrame()
end

function addon:FindDungeonIgnoreByKey(key)
  if not DB or not DB.dungeonIgnores then
    return nil
  end

  key = keyForName(key or "")
  for index, entry in ipairs(DB.dungeonIgnores) do
    if entry and entry.key == key then
      return entry, index
    end
  end

  return nil
end

function addon:AddDungeonIgnore(name, note)
  name = normalizeName(name or "")
  local key = keyForName(name)
  if name == "" or key == "" then
    return nil, false, "empty"
  end

  DB.dungeonIgnores = DB.dungeonIgnores or {}
  local entry = self:FindDungeonIgnoreByKey(key)
  if entry then
    entry.name = name
    entry.note = note or entry.note or ""
    return entry, false, "exists"
  end

  entry = {
    key = key,
    name = name,
    note = note or "",
  }
  table.insert(DB.dungeonIgnores, entry)
  return entry, true
end

function addon:RemoveSelectedDungeonIgnore()
  if not DB or not DB.dungeonIgnores or not self.selectedDungeonIgnoreKey then
    return
  end

  local _, index = self:FindDungeonIgnoreByKey(self.selectedDungeonIgnoreKey)
  if index then
    table.remove(DB.dungeonIgnores, index)
  end
  self.selectedDungeonIgnoreKey = nil
  refreshList()
end

local function nowText()
  return date("%d.%m.%Y %H:%M")
end

local function isAddonEnabled()
  return DB and DB.config and DB.config.useAddonList
end

local function currentModeText()
  return isAddonEnabled() and addon.Text.MODE_ADDON or addon.Text.MODE_BLIZZARD
end

local function isPfUIActive()
  return type(IsAddOnLoaded) == "function"
    and IsAddOnLoaded("pfUI")
    and pfUI
    and pfUI.api
end

local function skinCustomActionButton(button)
  if not button then
    return
  end

  if isPfUIActive() and pfUI.api and pfUI.api.CreateBackdrop then
    local regions = { button:GetRegions() }
    for _, region in ipairs(regions) do
      if region and type(region.GetObjectType) == "function" and region:GetObjectType() == "Texture" then
        region:SetAlpha(0)
      end
    end

    pfUI.api.CreateBackdrop(button, nil, true)
    button:SetNormalTexture("")
    button:SetPushedTexture("")
    button:SetDisabledTexture("")
    button:SetHighlightTexture("")
  else
    skinWithPfUI(button)
  end
end

local function setOriginalButtonRegionsHidden(button, hidden)
  if not button then
    return
  end

  local regions = { button:GetRegions() }
  for _, region in ipairs(regions) do
    if region and region.SetAlpha then
      region:SetAlpha(hidden and 0 or 1)
    end
  end

  local children = { button:GetChildren() }
  for _, child in ipairs(children) do
    if child and child.SetAlpha then
      child:SetAlpha(hidden and 0 or 1)
    end
  end
end

local function setScrollFrameRegionsHidden(frame, hidden)
  if not frame then
    return
  end

  local regions = { frame:GetRegions() }
  for _, region in ipairs(regions) do
    if region and region.SetAlpha then
      region:SetAlpha(hidden and 0 or 1)
    end
  end

  local child = frame.GetScrollChild and frame:GetScrollChild() or nil
  if child then
    if child.SetAlpha then
      child:SetAlpha(hidden and 0 or 1)
    end

    local childRegions = { child:GetRegions() }
    for _, region in ipairs(childRegions) do
      if region and region.SetAlpha then
        region:SetAlpha(hidden and 0 or 1)
      end
    end
  end
end

local function setBlizzardFriendsLayerHidden(hidden)
  setScrollFrameRegionsHidden(FriendsFrameFriendsScrollFrame, hidden)
  if addon and addon.emptyText then
    addon.emptyText:SetAlpha(hidden and 0 or 1)
  end
end

local function setBlizzardIgnoreLayerHidden(hidden)
  setScrollFrameRegionsHidden(FriendsFrameIgnoreScrollFrame, hidden)
end

local function setBlizzardFriendsMouseEnabled(enabled)
  if FriendsFrameFriendsScrollFrame then
    FriendsFrameFriendsScrollFrame:EnableMouse(enabled)
    if FriendsFrameFriendsScrollFrame.EnableMouseWheel then
      FriendsFrameFriendsScrollFrame:EnableMouseWheel(enabled)
    end
  end

  local scrollBar = getScrollBar(FriendsFrameFriendsScrollFrame)
  if scrollBar then
    scrollBar:EnableMouse(true)
    local upButton = _G[scrollBar:GetName() .. "ScrollUpButton"]
    local downButton = _G[scrollBar:GetName() .. "ScrollDownButton"]
    if upButton then
      upButton:EnableMouse(true)
    end
    if downButton then
      downButton:EnableMouse(true)
    end
  end
end

local function setBlizzardIgnoreMouseEnabled(enabled)
  if FriendsFrameIgnoreScrollFrame then
    FriendsFrameIgnoreScrollFrame:EnableMouse(enabled)
    if FriendsFrameIgnoreScrollFrame.EnableMouseWheel then
      FriendsFrameIgnoreScrollFrame:EnableMouseWheel(enabled)
    end
  end

  local scrollBar = getScrollBar(FriendsFrameIgnoreScrollFrame)
  if scrollBar then
    scrollBar:EnableMouse(true)
    local upButton = _G[scrollBar:GetName() .. "ScrollUpButton"]
    local downButton = _G[scrollBar:GetName() .. "ScrollDownButton"]
    if upButton then
      upButton:EnableMouse(true)
    end
    if downButton then
      downButton:EnableMouse(true)
    end
  end
end

local function restoreVisibleFriendButtons()
  if not hiddenButtonSink then
    hiddenButtonSink = CreateFrame("Frame", "GlobalFriedlistEpochHiddenSink", UIParent)
    hiddenButtonSink:Hide()
  end

  setBlizzardFriendsLayerHidden(false)
  setBlizzardFriendsMouseEnabled(true)

  local index = 1
  while true do
    local button = _G["FriendsFrameFriendButton" .. index]
    if not button then
      break
    end

    if button.gflOriginalParent then
      button:SetParent(button.gflOriginalParent)
    end
    setOriginalButtonRegionsHidden(button, false)
    button:Show()
    button:SetAlpha(1)
    button:EnableMouse(true)
    button:UnlockHighlight()
    button.friendKey = nil
    index = index + 1
  end
end

local function restoreVisibleIgnoreButtons()
  if not hiddenButtonSink then
    hiddenButtonSink = CreateFrame("Frame", "GlobalFriedlistEpochHiddenSink", UIParent)
    hiddenButtonSink:Hide()
  end

  setBlizzardIgnoreLayerHidden(false)
  setBlizzardIgnoreMouseEnabled(true)

  local index = 1
  while true do
    local button = _G["FriendsFrameIgnoreButton" .. index]
    if not button then
      break
    end

    if button.gflOriginalParent then
      button:SetParent(button.gflOriginalParent)
    end
    setOriginalButtonRegionsHidden(button, false)
    button:Show()
    button:SetAlpha(1)
    button:EnableMouse(true)
    button:UnlockHighlight()
    index = index + 1
  end

  local footerButtons = {
      _G.FriendsFrameIgnorePlayerButton,
      _G.FriendsFrameStopIgnoreButton,
      _G.FriendsFrameRemoveIgnoreButton,
      _G.FriendsFrameIgnoreButton,
      _G.FriendsFrameUnsquelchButton,
    }

  for _, button in ipairs(footerButtons) do
    if button then
      if button.gflOriginalParent then
        button:SetParent(button.gflOriginalParent)
      end
      button:SetAlpha(1)
      button:EnableMouse(true)
      button:Show()
    end
  end
end

local function hideOriginalFriendButtons()
  if not hiddenButtonSink then
    hiddenButtonSink = CreateFrame("Frame", "GlobalFriedlistEpochHiddenSink", UIParent)
    hiddenButtonSink:Hide()
  end

  setBlizzardFriendsLayerHidden(true)
  setBlizzardFriendsMouseEnabled(false)

  local index = 1
  while true do
    local button = _G["FriendsFrameFriendButton" .. index]
    if not button then
      break
    end

    if not button.gflOriginalParent then
      button.gflOriginalParent = button:GetParent()
    end
    setOriginalButtonRegionsHidden(button, true)
    button:SetParent(hiddenButtonSink)
    button:Hide()
    button:SetAlpha(0)
    button:EnableMouse(false)
    index = index + 1
  end
end

local function hideOriginalIgnoreButtons()
  if not hiddenButtonSink then
    hiddenButtonSink = CreateFrame("Frame", "GlobalFriedlistEpochHiddenSink", UIParent)
    hiddenButtonSink:Hide()
  end

  setBlizzardIgnoreLayerHidden(true)
  setBlizzardIgnoreMouseEnabled(false)

  local index = 1
  while true do
    local button = _G["FriendsFrameIgnoreButton" .. index]
    if not button then
      break
    end

    if not button.gflOriginalParent then
      button.gflOriginalParent = button:GetParent()
    end
    setOriginalButtonRegionsHidden(button, true)
    button:SetParent(hiddenButtonSink)
    button:Hide()
    button:SetAlpha(0)
    button:EnableMouse(false)
    index = index + 1
  end

    local footerButtons = {
    _G.FriendsFrameIgnorePlayerButton,
    _G.FriendsFrameStopIgnoreButton,
    _G.FriendsFrameRemoveIgnoreButton,
    _G.FriendsFrameIgnoreButton,
    _G.FriendsFrameUnsquelchButton,
    }

  for _, button in ipairs(footerButtons) do
    if button then
      if not button.gflOriginalParent then
        button.gflOriginalParent = button:GetParent()
      end
      button:SetParent(hiddenButtonSink)
      button:Hide()
      button:SetAlpha(0)
      button:EnableMouse(false)
    end
  end
end

local function ensureButtonWidgets(button)
  if button.gflNameText and button.gflInfoText then
    return
  end

  button.gflNameText = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  button.gflNameText:SetPoint("TOPLEFT", button, "TOPLEFT", 8, -4)
  button.gflNameText:SetJustifyH("LEFT")
  button.gflNameText:SetWidth(220)

  button.gflInfoText = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  button.gflInfoText:SetPoint("TOPLEFT", button.gflNameText, "BOTTOMLEFT", 0, -2)
  button.gflInfoText:SetJustifyH("LEFT")
  button.gflInfoText:SetWidth(240)
end

local function setButtonDisplayMode(button, addonMode)
  if not button then
    return
  end

  ensureButtonWidgets(button)
  setOriginalButtonRegionsHidden(button, addonMode)

  local nameText = _G[button:GetName() .. "ButtonTextName"]
  local infoText = _G[button:GetName() .. "ButtonTextInfo"]
  local locationText = _G[button:GetName() .. FRIENDS_NAME_LOCATION]

  if nameText then
    nameText:SetAlpha(addonMode and 0 or 1)
  end

  if infoText then
    infoText:SetAlpha(addonMode and 0 or 1)
  end

  if locationText then
    locationText:SetAlpha(addonMode and 0 or 1)
  end

  if addonMode then
    button.gflNameText:Show()
    button.gflInfoText:Show()
  else
    button.gflNameText:Hide()
    button.gflInfoText:Hide()
  end
end

local function forceFriendsMainTabSelection()
  addon.lastMainTabClick = 1

  if FriendsFrame then
    FriendsFrame.selectedTab = 1
    if PanelTemplates_SetTab then
      PanelTemplates_SetTab(FriendsFrame, 1)
    end
  end

  if addon.SyncMainFriendsTabVisual then
    addon:SyncMainFriendsTabVisual(1)
  end
end

local function setChildFrameLayer(frame, offset)
  if not frame or not FriendsFrame or not FriendsFrame.GetFrameLevel then
    return
  end

  if frame.SetFrameStrata and FriendsFrame.GetFrameStrata then
    frame:SetFrameStrata(FriendsFrame:GetFrameStrata())
  end
  if frame.SetFrameLevel then
    frame:SetFrameLevel((FriendsFrame:GetFrameLevel() or 1) + (offset or 1))
  end
end

local function syncGflChildFrameLayers()
  if not FriendsFrame then
    return
  end

  if addon.gflSubTabs then
    for index = 1, 3 do
      setChildFrameLayer(addon.gflSubTabs[index], 8)
    end
  end

  setChildFrameLayer(listContainer, 6)
  setChildFrameLayer(ignoreListContainer, 6)
  setChildFrameLayer(addon.dungeonIgnoreContainer, 6)
  setChildFrameLayer(addonFooter, 7)
  setChildFrameLayer(ignoreFooter, 7)
  setChildFrameLayer(addon.dungeonIgnoreFooter, 7)
  setChildFrameLayer(settingsButton, 8)
end

local function syncGflContainerPoints()
  if not FriendsFrame then
    return
  end

  if listContainer then
    listContainer:ClearAllPoints()
    listContainer:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", 18, -104)
    listContainer:SetPoint("BOTTOMRIGHT", FriendsFrame, "BOTTOMRIGHT", -72, 150)
  end

  if addon.dungeonIgnoreContainer then
    addon.dungeonIgnoreContainer:ClearAllPoints()
    addon.dungeonIgnoreContainer:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", 18, -104)
    addon.dungeonIgnoreContainer:SetPoint("BOTTOMRIGHT", FriendsFrame, "BOTTOMRIGHT", -72, 150)
  end

  if ignoreListContainer then
    ignoreListContainer:ClearAllPoints()
    ignoreListContainer:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", 18, -104)
    ignoreListContainer:SetPoint("BOTTOMRIGHT", FriendsFrame, "BOTTOMRIGHT", -72, 150)
  end
end

local function hookSubTabs()
  local function hookTab(tab, tabIndex)
    if not tab or tab.GlobalFriedlistTabHooked then
      return
    end

    tab:HookScript("OnClick", function()
      forceFriendsMainTabSelection()
      selectedSubTab = tabIndex
      if addon.dungeonIgnoreTab and addon.dungeonIgnoreTab.UnlockHighlight then
        addon.dungeonIgnoreTab:UnlockHighlight()
      end
      refreshList()
    end)
    tab.GlobalFriedlistTabHooked = true
  end

  hookTab(FriendsFrameToggleTab1, 1)
  hookTab(FriendsFrameToggleTab2, 2)
  addon:EnsureDungeonIgnoreTab()
  if addon.gflSubTabs then
    hookTab(addon.gflSubTabs[1], 1)
    hookTab(addon.gflSubTabs[2], 2)
    hookTab(addon.gflSubTabs[3], 3)
  end
  hookTab(IgnoreFrameToggleTab1, 1)
  hookTab(IgnoreFrameToggleTab2, 2)
  hookTab(IgnoreFrameToggleTab3, 3)
  hookTab(DungeonIgnoreFrameToggleTab1, 1)
  hookTab(DungeonIgnoreFrameToggleTab2, 2)
  hookTab(DungeonIgnoreFrameToggleTab3, 3)
end

function addon:SuppressOriginalSubTab(tab)
  if not tab then
    return
  end

  if not hiddenButtonSink then
    hiddenButtonSink = CreateFrame("Frame", "GlobalFriedlistEpochHiddenSink", UIParent)
    hiddenButtonSink:Hide()
  end

  if not tab.gflOriginalParent then
    tab.gflOriginalParent = tab:GetParent()
  end
  tab:SetParent(hiddenButtonSink)
  tab:ClearAllPoints()
  tab:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -2000, 2000)
  tab:SetWidth(1)
  tab:SetHeight(1)
  if tab.SetText then
    tab:SetText("")
  end
  tab:Hide()
  tab:SetAlpha(0)
  tab:EnableMouse(false)
  setOriginalButtonRegionsHidden(tab, true)

  if tab.GetName then
    local name = tab:GetName()
    local pieces = {
      _G[name .. "Left"],
      _G[name .. "Middle"],
      _G[name .. "Right"],
      _G[name .. "Text"],
      _G[name .. "HighlightTexture"],
    }
    for _, piece in ipairs(pieces) do
      if piece then
        if piece.SetText then
          piece:SetText("")
        end
        if piece.Hide then
          piece:Hide()
        end
        if piece.SetAlpha then
          piece:SetAlpha(0)
        end
      end
    end
  end

  if not tab.GlobalFriedlistSuppressOnShow then
    tab:SetScript("OnShow", function()
      this:ClearAllPoints()
      this:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -2000, 2000)
      this:SetWidth(1)
      this:SetHeight(1)
      if this.SetText then
        this:SetText("")
      end
      this:Hide()
      this:SetAlpha(0)
    end)
    tab.GlobalFriedlistSuppressOnShow = true
  end

  if tab.backdrop then
    if not tab.backdrop.gflOriginalParent then
      tab.backdrop.gflOriginalParent = tab.backdrop:GetParent()
    end
    tab.backdrop:SetParent(hiddenButtonSink)
    tab.backdrop:ClearAllPoints()
    tab.backdrop:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -2000, 2000)
    tab.backdrop:SetWidth(1)
    tab.backdrop:SetHeight(1)
    tab.backdrop:Hide()
    tab.backdrop:SetAlpha(0)
  end
  if tab.backdrop_border then
    if not tab.backdrop_border.gflOriginalParent then
      tab.backdrop_border.gflOriginalParent = tab.backdrop_border:GetParent()
    end
    tab.backdrop_border:SetParent(hiddenButtonSink)
    tab.backdrop_border:ClearAllPoints()
    tab.backdrop_border:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -2000, 2000)
    tab.backdrop_border:SetWidth(1)
    tab.backdrop_border:SetHeight(1)
    tab.backdrop_border:Hide()
    tab.backdrop_border:SetAlpha(0)
  end
end

function addon:EnsureDungeonIgnoreTab()
  if not FriendsFrame then
    return
  end

  if not hiddenButtonSink then
    hiddenButtonSink = CreateFrame("Frame", "GlobalFriedlistEpochHiddenSink", UIParent)
    hiddenButtonSink:Hide()
  end

  self:SuppressOriginalSubTab(_G.FriendsFrameToggleTab1)
  self:SuppressOriginalSubTab(_G.FriendsFrameToggleTab2)
  self:SuppressOriginalSubTab(_G.IgnoreFrameToggleTab1)
  self:SuppressOriginalSubTab(_G.IgnoreFrameToggleTab2)
  self:SuppressOriginalSubTab(_G.FriendsTabHeader)
  for index = 1, 10 do
    self:SuppressOriginalSubTab(_G["FriendsTabHeaderTab" .. index])
  end

  if self.gflSubTabMask then
    self.gflSubTabMask:Hide()
    self.gflSubTabMask:SetAlpha(0)
  end

  self.gflSubTabs = self.gflSubTabs or {}
  for index = 1, 3 do
    if not self.gflSubTabs[index] then
      local tab = CreateFrame("Button", "GlobalFriedlistEpochSubTab" .. index, FriendsFrame)
      tab:SetHeight(18)
      tab:SetWidth(index == 3 and 118 or 82)
      if isPfUIActive() and pfUI.api and pfUI.api.SkinTab then
        pfUI.api.SkinTab(tab, true)
      else
        skinCustomActionButton(tab)
      end
      tab:SetHeight(18)
      tab:SetWidth(index == 3 and 118 or 82)
      tab.text = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      tab.text:SetPoint("CENTER", 0, 0)
      if index == 1 then
        tab.text:SetText(addon:T("FRIENDS"))
      elseif index == 2 then
        tab.text:SetText(addon:T("IGNORE"))
      else
        tab.text:SetText(addon:T("DUNGEON_IGNORE"))
      end
      tab:SetScript("OnClick", function()
        forceFriendsMainTabSelection()
        selectedSubTab = this.GlobalFriedlistSubTabIndex
        refreshList()
      end)
      tab.GlobalFriedlistSubTabIndex = index
      self.gflSubTabs[index] = tab
    end
  end

  if FriendsFrameFriendsScrollFrame then
    self.gflSubTabs[1]:ClearAllPoints()
    self.gflSubTabs[1]:SetPoint("BOTTOMLEFT", FriendsFrameFriendsScrollFrame, "TOPLEFT", 0, 3)
  end
  self.gflSubTabs[2]:ClearAllPoints()
  self.gflSubTabs[2]:SetPoint("LEFT", self.gflSubTabs[1], "RIGHT", 6, 0)
  self.gflSubTabs[3]:ClearAllPoints()
  self.gflSubTabs[3]:SetPoint("LEFT", self.gflSubTabs[2], "RIGHT", 6, 0)

  for index = 1, 3 do
    self.gflSubTabs[index]:SetHeight(18)
    self.gflSubTabs[index]:SetWidth(index == 3 and 118 or 82)
    setChildFrameLayer(self.gflSubTabs[index], 8)
    if self.gflSubTabs[index].text then
      if selectedSubTab == index then
        self.gflSubTabs[index].text:SetTextColor(1, 1, 1)
      else
        self.gflSubTabs[index].text:SetTextColor(1, 0.82, 0)
      end
    end
    if self.gflSubTabs[index].backdrop then
      if selectedSubTab == index then
        self.gflSubTabs[index].backdrop:SetBackdropColor(0, 0, 0, 1)
        self.gflSubTabs[index].backdrop:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
      else
        self.gflSubTabs[index].backdrop:SetBackdropColor(0, 0, 0, 0.75)
        self.gflSubTabs[index].backdrop:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)
      end
    end
  end

  FriendsFrameToggleTab3 = self.gflSubTabs[3]
  IgnoreFrameToggleTab3 = self.gflSubTabs[3]
  DungeonIgnoreFrameToggleTab1 = self.gflSubTabs[1]
  DungeonIgnoreFrameToggleTab2 = self.gflSubTabs[2]
  DungeonIgnoreFrameToggleTab3 = self.gflSubTabs[3]
  self.dungeonIgnoreTab = self.gflSubTabs[3]
end

local function getSelectedMainFriendsTab()
  if not FriendsFrame or not FriendsFrame:IsShown() then
    return nil
  end

  if addon.lastMainTabClick and addon.lastMainTabClick > 1 then
    local clickedTab = addon.lastMainTabClick
    if (clickedTab == 2 and WhoFrame and WhoFrame.IsShown and WhoFrame:IsShown())
      or (clickedTab == 3 and ((GuildFrame and GuildFrame.IsShown and GuildFrame:IsShown()) or (GuildListScrollFrame and GuildListScrollFrame.IsShown and GuildListScrollFrame:IsShown())))
      or (clickedTab == 4 and ChannelFrame and ChannelFrame.IsShown and ChannelFrame:IsShown())
      or (clickedTab == 5 and RaidFrame and RaidFrame.IsShown and RaidFrame:IsShown()) then
      return clickedTab
    end
  end

  if FriendsFrame.selectedTab and FriendsFrame.selectedTab > 0 then
    return FriendsFrame.selectedTab
  end

  if PanelTemplates_GetSelectedTab then
    local selected = PanelTemplates_GetSelectedTab(FriendsFrame)
    if selected and selected > 0 then
      return selected
    end
  end

  for index = 1, 5 do
    local tab = _G["FriendsFrameTab" .. index]
    if tab and tab.GetButtonState and tab:GetButtonState() == "PUSHED" then
      return index
    end
  end

  if GuildFrame and GuildFrame.IsShown and GuildFrame:IsShown() then
    return 3
  end
  if GuildListScrollFrame and GuildListScrollFrame.IsShown and GuildListScrollFrame:IsShown() then
    return 3
  end
  if WhoFrame and WhoFrame.IsShown and WhoFrame:IsShown() then
    return 2
  end
  if WhoListScrollFrame and WhoListScrollFrame.IsShown and WhoListScrollFrame:IsShown() then
    return 2
  end
  if ChannelFrame and ChannelFrame.IsShown and ChannelFrame:IsShown() then
    return 4
  end
  if RaidFrame and RaidFrame.IsShown and RaidFrame:IsShown() then
    return 5
  end

  if FriendsFrameTitleText and FriendsFrameTitleText.GetText then
    local title = FriendsFrameTitleText:GetText() or ""
    if string.find(title, "Friends", 1, true) or string.find(title, "Ignore", 1, true) then
      return 1
    elseif string.find(title, "Who", 1, true) then
      return 2
    elseif string.find(title, "Guild", 1, true) then
      return 3
    elseif string.find(title, "Chat", 1, true) then
      return 4
    elseif string.find(title, "Raid", 1, true) then
      return 5
    end
  end

  return nil
end

function addon:GetSelectedMainFriendsTab()
  return getSelectedMainFriendsTab()
end

local function hookMainTabs()
  local function hookTab(tab, tabIndex)
    if not tab or tab.GlobalFriedlistMainTabHooked then
      return
    end

    tab:HookScript("OnClick", function()
      addon.lastMainTabClick = tabIndex
      if FriendsFrame and tabIndex and tabIndex > 0 then
        FriendsFrame.selectedTab = tabIndex
        if PanelTemplates_SetTab then
          PanelTemplates_SetTab(FriendsFrame, tabIndex)
        end
      end
      refreshList()
    end)
    tab.GlobalFriedlistMainTabHooked = true
  end

  for index = 1, 5 do
    hookTab(_G["FriendsFrameTab" .. index], index)
  end
end

function addon:SyncMainFriendsTabVisual(tabIndex)
  if not FriendsFrame or not tabIndex then
    return
  end

  FriendsFrame.selectedTab = tabIndex
  if PanelTemplates_SetTab then
    PanelTemplates_SetTab(FriendsFrame, tabIndex)
  end

  for index = 1, 5 do
    local tab = _G["FriendsFrameTab" .. index]
    if tab and tab.SetButtonState then
      if index == tabIndex then
        tab:SetButtonState("PUSHED", true)
      else
        tab:SetButtonState("NORMAL")
      end
    end
  end
end

local function getSelectedFriendsTab()
  if not FriendsFrame or not FriendsFrame:IsShown() then
    return nil
  end

  if getSelectedMainFriendsTab() ~= 1 then
    return nil
  end

  if selectedSubTab == 1 or selectedSubTab == 2 or selectedSubTab == 3 then
    return selectedSubTab
  end

  local ignoreTab = FriendsFrameToggleTab2 or IgnoreFrameToggleTab2
  if ignoreTab and ignoreTab.GetButtonState then
    local state = ignoreTab:GetButtonState()
    if state == "PUSHED" then
      selectedSubTab = 2
      return 2
    end
  end

  local friendsTab = FriendsFrameToggleTab1 or IgnoreFrameToggleTab1
  if friendsTab and friendsTab.GetButtonState then
    local state = friendsTab:GetButtonState()
    if state == "PUSHED" then
      selectedSubTab = 1
      return 1
    end
  end

  if FriendsFrameTitleText and FriendsFrameTitleText.GetText then
    local title = FriendsFrameTitleText:GetText()
    if title and string.find(title, "Ignore", 1, true) then
      selectedSubTab = 2
      return 2
    elseif title and string.find(title, "Friends", 1, true) then
      selectedSubTab = 1
      return 1
    end
  end

  if FriendsFrameIgnoreScrollFrame and FriendsFrameIgnoreScrollFrame:IsShown() then
    selectedSubTab = 2
    return 2
  end

  if FriendsFrameFriendsScrollFrame and FriendsFrameFriendsScrollFrame:IsShown() then
    selectedSubTab = 1
    return 1
  end

  if selectedSubTab == 1 or selectedSubTab == 2 then
    return selectedSubTab
  end

  return 1
end

local function isFriendsTabSelected()
  return getSelectedFriendsTab() == 1
end

local function isIgnoreTabSelected()
  return getSelectedFriendsTab() == 2
end

function addon:IsDungeonIgnoreTabSelected()
  return getSelectedFriendsTab() == 3
end

local function getIgnoreCount()
  if type(GetNumIgnores) == "function" then
    return GetNumIgnores()
  end

  if type(C_FriendList) == "table" and type(C_FriendList.GetNumIgnores) == "function" then
    return C_FriendList.GetNumIgnores()
  end

  return 0
end

local function getIgnoreName(index)
  if type(GetIgnoreName) == "function" then
    return GetIgnoreName(index)
  end

  if type(C_FriendList) == "table" and type(C_FriendList.GetIgnoreName) == "function" then
    return C_FriendList.GetIgnoreName(index)
  end
end

local function getIgnoreNamesList()
  local names = {}
  local total = getIgnoreCount()

  for index = 1, total do
    local name = getIgnoreName(index)
    name = name and trim(name) or ""
    if name ~= "" and name ~= UNKNOWN then
      table.insert(names, name)
    end
  end

  return names
end

local function scheduleIgnoreRefresh()
  if type(refreshList) == "function" then
    refreshList()
  end

  if type(forceHideOriginalIgnoreFooterButtons) == "function" and isAddonEnabled() and isIgnoreTabSelected() then
    forceHideOriginalIgnoreFooterButtons()
  end

  ignoreRefreshTicker = 0.05
  ignoreRefreshRepeats = 4
end

local function buttonHeight()
  local button = _G["FriendsFrameFriendButton1"]
  return button and button:GetHeight() or 32
end

local function visibleRowCount(container, rowHeight, fallback)
  if not container or not rowHeight or rowHeight <= 0 then
    return fallback
  end

  local available = math.floor(container:GetHeight() / rowHeight)
  if available < 1 then
    return 1
  end

  return available
end

getScrollBar = function(frame)
  if not frame then
    return nil
  end

  return _G[frame:GetName() .. "ScrollBar"] or frame.ScrollBar or frame.scrollBar
end

local function styleScrollBar(frame)
  local scrollBar = getScrollBar(frame)
  if not scrollBar or scrollBar.gflStyled then
    return
  end

  scrollBar:SetWidth(14)

  local upButton = _G[scrollBar:GetName() .. "ScrollUpButton"]
  local downButton = _G[scrollBar:GetName() .. "ScrollDownButton"]
  if upButton then
    upButton:ClearAllPoints()
    upButton:SetPoint("TOPLEFT", scrollBar, "TOPLEFT", 0, 0)
    upButton:SetPoint("TOPRIGHT", scrollBar, "TOPRIGHT", 0, 0)
    upButton:SetWidth(14)
    upButton:SetHeight(14)
  end

  if downButton then
    downButton:ClearAllPoints()
    downButton:SetPoint("BOTTOMLEFT", scrollBar, "BOTTOMLEFT", 0, 0)
    downButton:SetPoint("BOTTOMRIGHT", scrollBar, "BOTTOMRIGHT", 0, 0)
    downButton:SetWidth(14)
    downButton:SetHeight(14)
  end

  scrollBar.gflStyled = true
end

local function safeGetScrollOffset(frame, rowHeight)
  if not frame or not rowHeight or rowHeight <= 0 then
    return 0
  end

  if type(frame.offset) == "number" then
    return math.max(0, math.floor(frame.offset))
  end

  local scrollbar = getScrollBar(frame)
  if scrollbar and scrollbar.GetValue then
    local value = scrollbar:GetValue() or 0
    return math.max(0, math.floor(value / rowHeight + 0.5))
  end

  return 0
end

local function safeUpdateScrollFrame(frame, total, displayed, rowHeight)
  if not frame or not rowHeight or rowHeight <= 0 then
    return 0
  end

  local maxOffset = math.max(0, total - displayed)
  local offset = safeGetScrollOffset(frame, rowHeight)
  if offset > maxOffset then
    offset = maxOffset
  end

  frame.offset = offset

  local scrollbar = getScrollBar(frame)
  if scrollbar then
    styleScrollBar(frame)
    if scrollbar.SetMinMaxValues then
      scrollbar:SetMinMaxValues(0, maxOffset * rowHeight)
    end
    if scrollbar.SetValueStep then
      scrollbar:SetValueStep(rowHeight)
    end
    if scrollbar.SetValue then
      scrollbar:SetValue(offset * rowHeight)
    end
    if maxOffset > 0 then
      scrollbar:Show()
    else
      scrollbar:Hide()
    end
  end

  return offset
end

local function scrollCustomFrame(frame, rowHeight, delta)
  if not frame or not rowHeight or rowHeight <= 0 or not delta then
    return
  end

  local scrollBar = getScrollBar(frame)
  if not scrollBar or not scrollBar.GetMinMaxValues or not scrollBar.SetValue then
    return
  end

  local _, maxValue = scrollBar:GetMinMaxValues()
  local maxOffset = math.max(0, math.floor((maxValue or 0) / rowHeight + 0.5))
  local currentOffset = safeGetScrollOffset(frame, rowHeight)
  local newOffset = math.max(0, math.min(maxOffset, currentOffset - delta))

  if newOffset == currentOffset then
    return
  end

  frame.offset = newOffset
  scrollBar:SetValue(newOffset * rowHeight)
  refreshList()
end

local function applyCustomScrollFrameLayout(frame, container)
  if not frame or not container then
    return
  end

  storeLayout(frame)
  frame:SetHeight(container:GetHeight())
end

local function restoreCustomScrollFrameLayout(frame)
  restoreLayout(frame)
end

local function sortFriends()
  table.sort(DB.friends, function(left, right)
    if left.online ~= right.online then
      return left.online
    end

    if left.pending ~= right.pending then
      return left.pending
    end

    return left.key < right.key
  end)
end

local function findFriendIndexByKey(key)
  if not key or not DB or not DB.friends then
    return nil
  end

  for index, entry in ipairs(DB.friends) do
    if entry.key == key then
      return index
    end
  end
end

local function findFriendByKey(key)
  local index = findFriendIndexByKey(key)
  return index and DB.friends[index], index
end

function addon:GetFriendByKey(key)
  return findFriendByKey(key)
end

local function addFriendEntry(name, note)
  local normalizedName = normalizeName(name)
  local key = keyForName(normalizedName)
  if key == "" then
    return nil, false
  end

  local friend = findFriendByKey(key)
  if friend then
    if note and note ~= "" and (not friend.note or friend.note == "") then
      friend.note = note
    end
    return friend, false
  end

  friend = {
    key = key,
    name = normalizedName,
    note = note or "",
    online = false,
    pending = false
  }

  table.insert(DB.friends, friend)
  return friend, true
end

local function ensureBlizzardFriend(name)
  local normalizedName = normalizeName(name)
  if normalizedName == "" then
    return
  end

  for index = 1, GetNumFriends() do
    local friendName = GetFriendInfo(index)
    if keyForName(friendName or "") == keyForName(normalizedName) then
      return
    end
  end

  if type(AddFriend) == "function" then
    AddFriend(normalizedName)
  end
end

local function addFriendByName(name, note)
  local normalizedName = normalizeName(name)
  local key = keyForName(normalizedName)
  if normalizedName == "" or key == "" then
    return nil, false, "empty"
  end

  if findFriendByKey(key) then
    selectedKey = key
    refreshList()
    return findFriendByKey(key), false, "exists"
  end

  local newFriend = addFriendEntry(normalizedName, note or "")
  ensureBlizzardFriend(normalizedName)
  selectedKey = key
  beginFriendStatusCheck(newFriend)
  queueWho(key, true)
  requestNextWho()
  refreshList()
  return newFriend, true
end

function addon:AddFriendByName(name, note)
  return addFriendByName(name, note)
end

local function removeBlizzardFriend(name)
  local normalizedName = normalizeName(name)
  if normalizedName == "" then
    return
  end

  for index = 1, GetNumFriends() do
    local friendName = GetFriendInfo(index)
    if keyForName(friendName or "") == keyForName(normalizedName) then
      if type(RemoveFriend) == "function" then
        RemoveFriend(normalizedName)
      end
      return
    end
  end
end

storeLayout = function(frame)
  if not frame or originalLayouts[frame] then
    return
  end

  originalLayouts[frame] = {
    width = frame:GetWidth(),
    height = frame:GetHeight(),
    points = {}
  }

  for index = 1, frame:GetNumPoints() do
    local point, relativeTo, relativePoint, xOffset, yOffset = frame:GetPoint(index)
    table.insert(originalLayouts[frame].points, {
      point = point,
      relativeTo = relativeTo,
      relativePoint = relativePoint,
      xOffset = xOffset,
      yOffset = yOffset
    })
  end
end

restoreLayout = function(frame)
  local layout = frame and originalLayouts[frame]
  if not frame or not layout then
    return
  end

  frame:ClearAllPoints()
  for _, point in ipairs(layout.points) do
    frame:SetPoint(point.point, point.relativeTo, point.relativePoint, point.xOffset, point.yOffset)
  end
  frame:SetWidth(layout.width)
  frame:SetHeight(layout.height)
end

local function applyAddonButtonLayout()
  if not FriendsFrame then
    return
  end

  local buttons = {
    FriendsFrameAddFriendButton,
    FriendsFrameSendMessageButton,
    FriendsFrameRemoveFriendButton,
    FriendsFrameGroupInviteButton,
    _G.FriendsFrameUnsquelchButton
  }

  for _, button in ipairs(buttons) do
    if button then
      storeLayout(button)
      skinWithPfUI(button)
      button:SetWidth(152)
      button:SetHeight(26)
    end
  end

  if FriendsFrameAddFriendButton then
    FriendsFrameAddFriendButton:ClearAllPoints()
    FriendsFrameAddFriendButton:SetPoint("BOTTOMLEFT", FriendsFrame, "BOTTOMLEFT", 20, 88)
  end

  if FriendsFrameSendMessageButton then
    FriendsFrameSendMessageButton:ClearAllPoints()
    FriendsFrameSendMessageButton:SetPoint("LEFT", FriendsFrameAddFriendButton, "RIGHT", 6, 0)
  end

  if FriendsFrameRemoveFriendButton then
    FriendsFrameRemoveFriendButton:ClearAllPoints()
    FriendsFrameRemoveFriendButton:SetPoint("TOPLEFT", FriendsFrameAddFriendButton, "BOTTOMLEFT", 0, -4)
  end

  if FriendsFrameGroupInviteButton then
    FriendsFrameGroupInviteButton:ClearAllPoints()
    FriendsFrameGroupInviteButton:SetPoint("LEFT", FriendsFrameRemoveFriendButton, "RIGHT", 6, 0)
  end
end

local function restoreDefaultButtonLayout()
  restoreLayout(FriendsFrameAddFriendButton)
  restoreLayout(FriendsFrameSendMessageButton)
  restoreLayout(FriendsFrameRemoveFriendButton)
  restoreLayout(FriendsFrameGroupInviteButton)
end

local function applyIgnoreButtonLayout()
  local ignoreButtons = {
    _G.FriendsFrameIgnorePlayerButton,
    _G.FriendsFrameStopIgnoreButton,
    _G.FriendsFrameRemoveIgnoreButton,
    _G.FriendsFrameIgnoreButton,
    _G.FriendsFrameUnsquelchButton
  }

  for _, button in ipairs(ignoreButtons) do
    if button then
      storeLayout(button)
      skinWithPfUI(button)
      button:SetWidth(152)
      button:SetHeight(26)
    end
  end

  if _G.FriendsFrameIgnorePlayerButton then
    _G.FriendsFrameIgnorePlayerButton:ClearAllPoints()
    _G.FriendsFrameIgnorePlayerButton:SetPoint("BOTTOMLEFT", FriendsFrame, "BOTTOMLEFT", 20, 48)
    _G.FriendsFrameIgnorePlayerButton:SetText(addon:T("IGNORE_PLAYER"))
  end

  if _G.FriendsFrameStopIgnoreButton then
    _G.FriendsFrameStopIgnoreButton:ClearAllPoints()
    _G.FriendsFrameStopIgnoreButton:SetPoint("LEFT", _G.FriendsFrameIgnorePlayerButton or FriendsFrame, (_G.FriendsFrameIgnorePlayerButton and "RIGHT") or "BOTTOMLEFT", (_G.FriendsFrameIgnorePlayerButton and 6) or 190, (_G.FriendsFrameIgnorePlayerButton and 0) or 48)
    _G.FriendsFrameStopIgnoreButton:SetText(addon:T("REMOVE_PLAYER"))
  elseif _G.FriendsFrameRemoveIgnoreButton then
    _G.FriendsFrameRemoveIgnoreButton:ClearAllPoints()
    _G.FriendsFrameRemoveIgnoreButton:SetPoint("LEFT", _G.FriendsFrameIgnorePlayerButton or FriendsFrame, (_G.FriendsFrameIgnorePlayerButton and "RIGHT") or "BOTTOMLEFT", (_G.FriendsFrameIgnorePlayerButton and 6) or 190, (_G.FriendsFrameIgnorePlayerButton and 0) or 48)
    _G.FriendsFrameRemoveIgnoreButton:SetText(addon:T("REMOVE_PLAYER"))
  elseif _G.FriendsFrameIgnoreButton then
    _G.FriendsFrameIgnoreButton:ClearAllPoints()
    _G.FriendsFrameIgnoreButton:SetPoint("BOTTOMLEFT", FriendsFrame, "BOTTOMLEFT", 20, 48)
    _G.FriendsFrameIgnoreButton:SetText(addon:T("IGNORE_PLAYER"))
  end
end

local function collectOriginalIgnoreFooterButtons()
  local buttons = {}
  local function addButton(button)
    if not button then
      return
    end

    for _, existingButton in pairs(buttons) do
      if existingButton == button then
        return
      end
    end

    table.insert(buttons, button)
  end

  addButton(_G.FriendsFrameIgnorePlayerButton)
  addButton(_G.FriendsFrameStopIgnoreButton)
  addButton(_G.FriendsFrameRemoveIgnoreButton)
  addButton(_G.FriendsFrameIgnoreButton)
  addButton(_G.FriendsFrameUnsquelchButton)

  for name, value in pairs(_G) do
    local objectTypeGetter = (type(value) == "table" or type(value) == "userdata") and rawget(value, "GetObjectType") or nil
    if type(name) == "string"
      and (type(value) == "table" or type(value) == "userdata")
      and type(objectTypeGetter) == "function"
      and value:GetObjectType() == "Button"
      and string.find(name, "^FriendsFrame.*Ignore.*Button$")
      and not string.find(name, "ToggleTab", 1, true)
      and not string.find(name, "Scroll", 1, true)
      and not string.match(name, "^FriendsFrameIgnoreButton%d+$") then
      addButton(value)
    end
  end

  return buttons
end

forceHideOriginalIgnoreFooterButtons = function()
  if not hiddenButtonSink then
    hiddenButtonSink = CreateFrame("Frame", "GlobalFriedlistEpochHiddenSink", UIParent)
    hiddenButtonSink:Hide()
  end

  for _, button in ipairs(collectOriginalIgnoreFooterButtons()) do
    if button then
      if not button.gflOriginalParent then
        button.gflOriginalParent = button:GetParent()
      end
      button:ClearAllPoints()
      button:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", -500, -500)
      button:SetParent(hiddenButtonSink)
      button:Hide()
      button:SetAlpha(0)
      button:EnableMouse(false)
    end
  end
end

local function setupIgnoreFooterSuppression()
  local buttons = {
    _G.FriendsFrameIgnorePlayerButton,
    _G.FriendsFrameStopIgnoreButton,
    _G.FriendsFrameRemoveIgnoreButton,
    _G.FriendsFrameIgnoreButton,
    _G.FriendsFrameUnsquelchButton,
  }

  for _, button in ipairs(collectOriginalIgnoreFooterButtons()) do
    table.insert(buttons, button)
  end

  for _, button in ipairs(buttons) do
    if button and not button.GlobalFriedlistSuppressHooked then
      button:HookScript("OnShow", function(self)
        if isAddonEnabled() and isIgnoreTabSelected() then
          forceHideOriginalIgnoreFooterButtons()
        end
      end)
      button.GlobalFriedlistSuppressHooked = true
    end
  end
end

local function setupIgnoreMutationHooks()
  if addon.ignoreMutationHooks then
    return
  end

  local function hookIgnoreFunction(name)
    local fn = _G[name]
    if type(fn) ~= "function" then
      return
    end

    if type(hooksecurefunc) == "function" and pcall(hooksecurefunc, name, scheduleIgnoreRefresh) then
      return
    end

    _G[name] = function(...)
      local result = { fn(...) }
      scheduleIgnoreRefresh()
      return unpack(result)
    end
  end

  hookIgnoreFunction("AddIgnore")
  hookIgnoreFunction("DelIgnore")
  hookIgnoreFunction("RemDelIgnore")
  hookIgnoreFunction("DeleteIgnore")
  addon.ignoreMutationHooks = true
end

hideOriginalFooterButtons = function()
  if not hiddenButtonSink then
    hiddenButtonSink = CreateFrame("Frame", "GlobalFriedlistEpochHiddenSink", UIParent)
    hiddenButtonSink:Hide()
  end

  local buttons = {
    FriendsFrameAddFriendButton,
    FriendsFrameSendMessageButton,
    FriendsFrameRemoveFriendButton,
    FriendsFrameGroupInviteButton,
    _G.FriendsFrameUnsquelchButton
  }

  for _, button in ipairs(collectOriginalIgnoreFooterButtons()) do
    table.insert(buttons, button)
  end

  for _, button in ipairs(buttons) do
      if button then
        if not button.gflOriginalParent then
          button.gflOriginalParent = button:GetParent()
        end
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", -500, -500)
        button:SetParent(hiddenButtonSink)
        button:Hide()
        button:SetAlpha(0)
        button:EnableMouse(false)
      end
  end
end

showOriginalFooterButtons = function()
  local buttons = {
    FriendsFrameAddFriendButton,
    FriendsFrameSendMessageButton,
    FriendsFrameRemoveFriendButton,
    FriendsFrameGroupInviteButton
  }

  for _, button in ipairs(collectOriginalIgnoreFooterButtons()) do
    table.insert(buttons, button)
  end

  for _, button in ipairs(buttons) do
    if button then
      if button.gflOriginalParent then
        button:SetParent(button.gflOriginalParent)
      end
      button:Show()
      button:SetAlpha(1)
      button:EnableMouse(true)
    end
  end
end

local function formatLastSeenForList(lastSeen)
  if not lastSeen or lastSeen == "" then
    return nil
  end

  local day, month, year = string.match(lastSeen, "^(%d%d)%.(%d%d)%.(%d%d%d%d)")
  if day and month and year then
    return string.format("%s.%s.%s", day, month, year)
  end

  return lastSeen
end

local function formatColoredName(friend)
  local name = friend and friend.name or ""
  local color = getClassColor(friend)
  if not color or name == "" then
    return name
  end

  return string.format("|cff%02x%02x%02x%s|r",
    math.floor(color.r * 255),
    math.floor(color.g * 255),
    math.floor(color.b * 255),
    name
  )
end

local function formatPrimaryLine(friend)
  local nameText = formatColoredName(friend)
  if friend.online then
    if friend.zone and friend.zone ~= "" then
      return string.format("%s - %s", nameText, friend.zone)
    end

    return nameText
  end

  return string.format("%s - %s", nameText, addon.Text.OFFLINE)
end

local function formatSecondaryLine(friend)
  if friend.online then
    if friend.level or friend.class then
      local raceText = friend.race and (friend.race .. " ") or ""
      local classText = friend.class or UNKNOWN
      local levelText = friend.level and tostring(friend.level) or "?"
      return string.format("Level %s %s%s", levelText, raceText, classText)
    end

    if friend.note and friend.note ~= "" then
      return friend.note
    end

    return "Online"
  end

  local classLine
  if friend.level then
    local levelText = friend.level and tostring(friend.level) or "?"
    classLine = string.format("Level %s", levelText)
  else
    classLine = UNKNOWN
  end

  local lastSeenText = formatLastSeenForList(friend.lastSeen)
  if lastSeenText then
    if classLine == UNKNOWN then
      return classLine
    end

    return string.format("%s %s", classLine, lastSeenText)
  end

  return classLine
end

local function removeSelectedIgnore()
  if not selectedIgnoreName or selectedIgnoreName == "" then
    return
  end

  if type(DelIgnore) == "function" then
    DelIgnore(selectedIgnoreName)
  elseif type(RemDelIgnore) == "function" then
    RemDelIgnore(selectedIgnoreName)
  elseif type(DeleteIgnore) == "function" then
    DeleteIgnore(selectedIgnoreName)
  end

  selectedIgnoreName = nil
  scheduleIgnoreRefresh()
end

local function updateActionButtons()
  ensureCustomFooters()

  if not isAddonEnabled() then
    restoreDefaultButtonLayout()
    showOriginalFooterButtons()
    if addonFooter then addonFooter:Hide() end
    if ignoreFooter then ignoreFooter:Hide() end
    if addon.dungeonIgnoreFooter then addon.dungeonIgnoreFooter:Hide() end
    return
  end

  if isIgnoreTabSelected() then
    restoreDefaultButtonLayout()
    hideOriginalFooterButtons()
    if addonFooter then addonFooter:Hide() end
      if addon.dungeonIgnoreFooter then addon.dungeonIgnoreFooter:Hide() end
      if ignoreFooter then
        ignoreFooter:Show()
        ignoreFooter.add:Enable()
        if selectedIgnoreName and selectedIgnoreName ~= "" then
          ignoreFooter.remove:Enable()
      else
        ignoreFooter.remove:Disable()
      end
      end
      forceHideOriginalIgnoreFooterButtons()
      return
    end

  if addon:IsDungeonIgnoreTabSelected() then
    restoreDefaultButtonLayout()
    hideOriginalFooterButtons()
    if addonFooter then addonFooter:Hide() end
    if ignoreFooter then ignoreFooter:Hide() end
    if addon.dungeonIgnoreFooter then
      addon.dungeonIgnoreFooter:Show()
      addon.dungeonIgnoreFooter.add:Enable()
      if addon.selectedDungeonIgnoreKey and addon:FindDungeonIgnoreByKey(addon.selectedDungeonIgnoreKey) then
        addon.dungeonIgnoreFooter.remove:Enable()
      else
        addon.dungeonIgnoreFooter.remove:Disable()
      end
    end
    forceHideOriginalIgnoreFooterButtons()
    return
  end

  if not isFriendsTabSelected() then
    restoreDefaultButtonLayout()
    showOriginalFooterButtons()
    if addonFooter then addonFooter:Hide() end
    if ignoreFooter then ignoreFooter:Hide() end
    if addon.dungeonIgnoreFooter then addon.dungeonIgnoreFooter:Hide() end
    return
  end

  hideOriginalFooterButtons()
  if ignoreFooter then ignoreFooter:Hide() end
  if addon.dungeonIgnoreFooter then addon.dungeonIgnoreFooter:Hide() end
  if addonFooter then addonFooter:Show() end

  local hasSelection = selectedKey and findFriendByKey(selectedKey)
  if addonFooter then
    addonFooter.add:Enable()
    if hasSelection then
      addonFooter.remove:Enable()
      addonFooter.send:Enable()
      addonFooter.invite:Enable()
    else
      addonFooter.remove:Disable()
      addonFooter.send:Disable()
      addonFooter.invite:Disable()
    end
  end
end

local function importBlizzardFriends()
  if not DB then
    return 0, 0
  end

  local imported = 0
  local totalSeen = 0

  for index = 1, GetNumFriends() do
    local name, level, class, zone, connected, status, note = GetFriendInfo(index)
    local friend, created = addFriendEntry(name, note)

    if friend then
      totalSeen = totalSeen + 1

      if connected then
        friend.online = true
        friend.pending = false
        friend.level = level
        friend.class = class
        friend.zone = zone
      end

      if created then
        imported = imported + 1
      end
    end
  end

  DB.lastBlizzardImport = nowText()
  DB.hasImportedBlizzardFriends = true
  return imported, totalSeen
end

local function syncBlizzardFriendState()
  if not DB or not DB.friends then
    return
  end

  local seen = {}

  for index = 1, GetNumFriends() do
    local name, level, class, zone, connected, status, note = GetFriendInfo(index)
    local key = keyForName(name or "")
    if key ~= "" then
      seen[key] = true
      local friend = findFriendByKey(key)
      if friend then
        if note and note ~= "" and (not friend.note or friend.note == "") then
          friend.note = note
        end

        if connected then
          friend.online = true
          friend.pending = false
          friend.pendingSince = nil
          friend.level = level or friend.level
          friend.class = class or friend.class
          friend.zone = zone or friend.zone
          friend.lastSeen = nil
        else
          setFriendOffline(friend)
        end
      end
    end
  end

  for _, friend in ipairs(DB.friends) do
    friend.inBlizzardList = seen[friend.key] and true or false
  end
end

local function ensureEmptyText()
  if addon.emptyText or not FriendsFrameFriendsScrollFrame then
    return
  end

  addon.emptyText = FriendsFrameFriendsScrollFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  addon.emptyText:SetPoint("CENTER", FriendsFrameFriendsScrollFrame, "CENTER", 0, 0)
  addon.emptyText:SetText(addon:T("NO_GLOBAL_FRIENDS"))
  addon.emptyText:SetTextColor(0.8, 0.8, 0.8)
end

local function formatInfo(friend)
  if friend.online then
    if not friend.level and not friend.class and not friend.zone then
      if friend.note and friend.note ~= "" then
        return "Online - " .. friend.note
      end

      return "Online"
    end

    local raceText = friend.race and (friend.race .. " ") or ""
    local classText = friend.class or UNKNOWN
    local levelText = friend.level and tostring(friend.level) or "?"
    local zoneText = friend.zone or UNKNOWN
    local noteText = trim(friend.note or "")

    if noteText ~= "" then
      return string.format("Lvl %s %s%s - %s - %s", levelText, raceText, classText, zoneText, noteText)
    end

    return string.format("Lvl %s %s%s - %s", levelText, raceText, classText, zoneText)
  end

  if friend.lastSeen and friend.lastSeen ~= "" then
    if friend.note and friend.note ~= "" then
      return string.format(addon:T("OFFLINE_SINCE_NOTE"), friend.lastSeen, friend.note)
    end

    return string.format(addon:T("OFFLINE_SINCE"), friend.lastSeen)
  end

  if friend.note and friend.note ~= "" then
    return friend.note
  end

  return addon.Text.OFFLINE
end

getClassColor = function(friend)
  if not friend or not friend.class or not RAID_CLASS_COLORS then
    return nil
  end

  local className = trim(friend.class)
  if className == "" then
    return nil
  end

  local upper = string.upper(className)
  if RAID_CLASS_COLORS[upper] then
    return RAID_CLASS_COLORS[upper]
  end

  if LOCALIZED_CLASS_NAMES_MALE then
    for token, localizedName in pairs(LOCALIZED_CLASS_NAMES_MALE) do
      if localizedName == className and RAID_CLASS_COLORS[token] then
        return RAID_CLASS_COLORS[token]
      end
    end
  end

  if LOCALIZED_CLASS_NAMES_FEMALE then
    for token, localizedName in pairs(LOCALIZED_CLASS_NAMES_FEMALE) do
      if localizedName == className and RAID_CLASS_COLORS[token] then
        return RAID_CLASS_COLORS[token]
      end
    end
  end

  local englishToToken = {
    Warrior = "WARRIOR",
    Paladin = "PALADIN",
    Hunter = "HUNTER",
    Rogue = "ROGUE",
    Priest = "PRIEST",
    DeathKnight = "DEATHKNIGHT",
    Shaman = "SHAMAN",
    Mage = "MAGE",
    Warlock = "WARLOCK",
    Druid = "DRUID",
  }

  local token = englishToToken[className]
  if token and RAID_CLASS_COLORS[token] then
    return RAID_CLASS_COLORS[token]
  end

  return nil
end

local function colorizeName(fontString, friend)
  if not fontString then
    return
  end

  local color = getClassColor(friend)
  if friend.online and color then
    fontString:SetTextColor(color.r, color.g, color.b)
  elseif friend.online then
    fontString:SetTextColor(1, 1, 1)
  else
    fontString:SetTextColor(0.38, 0.38, 0.38)
  end
end

local function colorizePrimaryLine(fontString, friend)
  if not fontString then
    return
  end

  if friend.online then
    fontString:SetTextColor(1, 1, 1)
  else
    fontString:SetTextColor(0.42, 0.42, 0.42)
  end
end

local function renderFriendButton(button, friend, index)
  ensureButtonWidgets(button)
  local nameText = _G[button:GetName() .. "ButtonTextName"]
  local infoText = _G[button:GetName() .. "ButtonTextInfo"]
  local locationText = _G[button:GetName() .. FRIENDS_NAME_LOCATION]

  button.friendKey = friend.key
  button:SetID(index)
  button:Show()
  button:SetAlpha(friend.online and 1 or 0.55)
  setButtonDisplayMode(button, true)

  button.gflNameText:SetText(formatPrimaryLine(friend))
  button.gflInfoText:SetText(formatSecondaryLine(friend))
  colorizePrimaryLine(button.gflNameText, friend)
  if friend.online then
    button.gflInfoText:SetTextColor(0.95, 0.95, 0.95)
  else
    button.gflInfoText:SetTextColor(0.45, 0.45, 0.45)
  end

  if nameText then
    nameText:SetText(friend.name)
    colorizeName(nameText, friend)
  elseif locationText then
    locationText:SetText(friend.name)
    colorizeName(locationText, friend)
  end

  if locationText and nameText then
    if friend.online then
      locationText:SetText(friend.zone or UNKNOWN)
      locationText:SetTextColor(0.85, 0.85, 0.85)
    else
      locationText:SetText(addon.Text.OFFLINE)
      locationText:SetTextColor(0.38, 0.38, 0.38)
    end
  end

  if infoText then
    infoText:SetText(formatInfo(friend))
    if friend.online then
      infoText:SetTextColor(0.95, 0.95, 0.95)
    else
      infoText:SetTextColor(0.45, 0.45, 0.45)
    end
  end

  if selectedKey == friend.key then
    button:LockHighlight()
  else
    button:UnlockHighlight()
  end
end

local function clearFriendButton(button)
  ensureButtonWidgets(button)
  button.friendKey = nil
  button:UnlockHighlight()
  button.gflNameText:SetText("")
  button.gflInfoText:SetText("")

  local nameText = _G[button:GetName() .. "ButtonTextName"]
  local infoText = _G[button:GetName() .. "ButtonTextInfo"]
  local locationText = _G[button:GetName() .. FRIENDS_NAME_LOCATION]

  if nameText then
    nameText:SetText("")
  end

  if infoText then
    infoText:SetText("")
  end

  if locationText then
    locationText:SetText("")
  end
end

refreshList = function()
  if not DB or not FriendsFrameFriendsScrollFrame then
    return
  end

  addon:EnsureDungeonIgnoreTab()
  syncGflChildFrameLayers()
  syncGflContainerPoints()
  if getSelectedMainFriendsTab() == 1 then
    addon:SyncMainFriendsTabVisual(1)
  end
  if addon.gflSubTabs then
    for index = 1, 3 do
      if addon.gflSubTabs[index] then
        if isAddonEnabled() and getSelectedMainFriendsTab() == 1 then
          addon.gflSubTabs[index]:Show()
        else
          addon.gflSubTabs[index]:Hide()
        end
      end
    end
    if addon.gflSubTabMask then
      addon.gflSubTabMask:Hide()
      addon.gflSubTabMask:SetAlpha(0)
    end
  elseif addon.dungeonIgnoreTab then
    if isAddonEnabled() and getSelectedMainFriendsTab() == 1 then
      addon.dungeonIgnoreTab:Show()
    else
      addon.dungeonIgnoreTab:Hide()
      if addon.dungeonIgnoreTab.UnlockHighlight then
        addon.dungeonIgnoreTab:UnlockHighlight()
      end
    end
  end

  if not isAddonEnabled() then
    restoreCustomScrollFrameLayout(FriendsFrameFriendsScrollFrame)
    restoreCustomScrollFrameLayout(FriendsFrameIgnoreScrollFrame)
    if addon.emptyText then
      addon.emptyText:Hide()
    end
    if listContainer then
      listContainer:Hide()
    end
    if ignoreListContainer then
      ignoreListContainer:Hide()
    end
    if addon.dungeonIgnoreContainer then
      addon.dungeonIgnoreContainer:Hide()
    end
    if addon.dungeonIgnoreFooter then
      addon.dungeonIgnoreFooter:Hide()
    end
    restoreVisibleFriendButtons()
    restoreVisibleIgnoreButtons()
    local index = 1
    while true do
      local button = _G["FriendsFrameFriendButton" .. index]
      if not button then
        break
      end
      setButtonDisplayMode(button, false)
      index = index + 1
    end
    updateActionButtons()
    return
  end

  if getSelectedMainFriendsTab() ~= 1 then
    restoreCustomScrollFrameLayout(FriendsFrameFriendsScrollFrame)
    restoreCustomScrollFrameLayout(FriendsFrameIgnoreScrollFrame)
    if addon.emptyText then
      addon.emptyText:Hide()
    end
    if listContainer then
      listContainer:Hide()
    end
    if ignoreListContainer then
      ignoreListContainer:Hide()
    end
    if addonFooter then
      addonFooter:Hide()
    end
    if ignoreFooter then
      ignoreFooter:Hide()
    end
    if addon.dungeonIgnoreFooter then
      addon.dungeonIgnoreFooter:Hide()
    end
    if addon.dungeonIgnoreContainer then
      addon.dungeonIgnoreContainer:Hide()
    end
    restoreVisibleFriendButtons()
    restoreVisibleIgnoreButtons()
    return
  end

  if addon:IsDungeonIgnoreTabSelected() then
    addon:EnsureDungeonIgnoreListContainer()
    applyCustomScrollFrameLayout(FriendsFrameFriendsScrollFrame, addon.dungeonIgnoreContainer)
    restoreCustomScrollFrameLayout(FriendsFrameIgnoreScrollFrame)
    if addon.emptyText then addon.emptyText:Hide() end
    if listContainer then listContainer:Hide() end
    if ignoreListContainer then ignoreListContainer:Hide() end
    if addonFooter then addonFooter:Hide() end
    if ignoreFooter then ignoreFooter:Hide() end
    hideOriginalFriendButtons()
    hideOriginalIgnoreButtons()
    forceHideOriginalIgnoreFooterButtons()
    addon.dungeonIgnoreContainer:Show()

    local total = table.getn(DB.dungeonIgnores or {})
    local rowsToDisplay = visibleRowCount(addon.dungeonIgnoreContainer, 36, FRIENDS_TO_DISPLAY)
    local offset = safeUpdateScrollFrame(FriendsFrameFriendsScrollFrame, total, rowsToDisplay, 36)

    for index = 1, table.getn(addon.dungeonIgnoreRows or {}) do
      local row = addon.dungeonIgnoreRows[index]
      local entry = index <= rowsToDisplay and DB.dungeonIgnores[offset + index] or nil
      if row then
        if entry then
          row.dungeonIgnoreKey = entry.key
          row.nameText:SetText(entry.name or "")
          row.noteText:SetText(entry.note and entry.note ~= "" and entry.note or addon:T("NO_NOTE"))
          if addon.selectedDungeonIgnoreKey == entry.key then
            row.selectedTexture:Show()
          else
            row.selectedTexture:Hide()
          end
          row:Show()
        else
          row.dungeonIgnoreKey = nil
          row.nameText:SetText("")
          row.noteText:SetText("")
          row.selectedTexture:Hide()
          row:Hide()
        end
      end
    end

    updateActionButtons()
    return
  end

  if isIgnoreTabSelected() then
    ensureIgnoreListContainer()
    applyCustomScrollFrameLayout(FriendsFrameIgnoreScrollFrame, ignoreListContainer)
    FriendsFrameIgnoreScrollFrame:ClearAllPoints()
    FriendsFrameIgnoreScrollFrame:SetPoint("TOPLEFT", ignoreListContainer, "TOPLEFT", 0, 0)
    FriendsFrameIgnoreScrollFrame:SetPoint("BOTTOMRIGHT", ignoreListContainer, "BOTTOMRIGHT", 0, 0)
    restoreCustomScrollFrameLayout(FriendsFrameFriendsScrollFrame)
    if addon.emptyText then
      addon.emptyText:Hide()
    end
    if listContainer then
      listContainer:Hide()
    end
    if addon.dungeonIgnoreContainer then
      addon.dungeonIgnoreContainer:Hide()
    end
    if addonFooter then
      addonFooter:Hide()
    end
      hideOriginalFriendButtons()
      hideOriginalIgnoreButtons()
      forceHideOriginalIgnoreFooterButtons()
      if ignoreListContainer then
        ignoreListContainer:Show()
      end

    local ignoreNames = getIgnoreNamesList()
    local total = table.getn(ignoreNames)
    local rowsToDisplay = visibleRowCount(ignoreListContainer, 26, IGNORES_TO_DISPLAY or FRIENDS_TO_DISPLAY)
    local offset = safeUpdateScrollFrame(FriendsFrameIgnoreScrollFrame, total, rowsToDisplay, 26)

    for index = 1, table.getn(ignoreListRows) do
      local row = ignoreListRows[index]
      local name = index <= rowsToDisplay and ignoreNames[offset + index] or nil

      if row then
        if name and name ~= "" then
          row.ignoreName = name
          row.nameText:SetText(name)
          if selectedIgnoreName == name then
            row.selectedTexture:Show()
          else
            row.selectedTexture:Hide()
          end
          row:Show()
        else
          row.ignoreName = nil
          row.nameText:SetText("")
          row.selectedTexture:Hide()
          row:Hide()
        end
      end
    end

    updateActionButtons()
    return
  end

  ensureEmptyText()
  ensureListContainer()
  sortFriends()

  local total = #DB.friends
  local rowsToDisplay = visibleRowCount(listContainer, 36, FRIENDS_TO_DISPLAY)
  local offset = safeUpdateScrollFrame(FriendsFrameFriendsScrollFrame, total, rowsToDisplay, 36)
  applyCustomScrollFrameLayout(FriendsFrameFriendsScrollFrame, listContainer)
  restoreCustomScrollFrameLayout(FriendsFrameIgnoreScrollFrame)
  hideOriginalFriendButtons()
  restoreVisibleIgnoreButtons()
  if ignoreListContainer then
    ignoreListContainer:Hide()
  end
  if addon.dungeonIgnoreContainer then
    addon.dungeonIgnoreContainer:Hide()
  end
  if listContainer then
    listContainer:Show()
  end

  for index = 1, table.getn(listRows) do
    local row = listRows[index]
    local friend = index <= rowsToDisplay and DB.friends[offset + index] or nil

    if row then
      if friend and isFriendsTabSelected() then
        row.friendKey = friend.key
        row:SetID(offset + index)
        row:SetAlpha(friend.online and 1 or 0.55)
        row.nameText:SetText(formatPrimaryLine(friend))
        row.infoText:SetText(formatSecondaryLine(friend))
        colorizePrimaryLine(row.nameText, friend)
        if friend.online then
          row.infoText:SetTextColor(0.95, 0.95, 0.95)
        else
          row.infoText:SetTextColor(0.45, 0.45, 0.45)
        end
        if selectedKey == friend.key then
          row.selectedTexture:Show()
        else
          row.selectedTexture:Hide()
        end
        row:Show()
      else
        row.friendKey = nil
        row:SetAlpha(1)
        row.selectedTexture:Hide()
        row.nameText:SetText("")
        row.infoText:SetText("")
        row:Hide()
      end
    end
  end

  if addon.emptyText then
    if total == 0 and isFriendsTabSelected() then
      addon.emptyText:Show()
    else
      addon.emptyText:Hide()
    end
  end

  updateActionButtons()
end

function addon:RefreshList()
  if type(refreshList) == "function" then
    refreshList()
  end
end

local function closeDialog()
  if dialog then
    dialog:Hide()
  end
end

local function queueWho(key, force)
  if not isAddonEnabled() then
    return
  end

  local friend = findFriendByKey(key)
  if not friend then
    return
  end

  if not force and friend.lastQuery and (time() - friend.lastQuery) < 30 then
    return
  end

  for _, queuedKey in ipairs(whoQueue) do
    if queuedKey == key then
      return
    end
  end

  table.insert(whoQueue, key)
end

local function beginFriendStatusCheck(friend)
  if not friend then
    return
  end

  friend.pending = true
  friend.pendingSince = time()
end

local function queueAllWho(force)
  if not isAddonEnabled() then
    return
  end

  for _, friend in ipairs(DB.friends) do
    queueWho(friend.key, force)
  end
end

local function requestNextWho()
  if not isAddonEnabled() or pendingWhoKey or not isFriendsTabSelected() then
    return
  end

  local nextKey = table.remove(whoQueue, 1)
  if not nextKey then
    return
  end

  local friend = findFriendByKey(nextKey)
  if not friend then
    return
  end

  pendingWhoKey = nextKey
  friend.lastQuery = time()
  friend.pending = true
  friend.pendingSince = friend.lastQuery

  if not originalFriendsFrameOnEvent and type(_G.FriendsFrame_OnEvent) == "function" then
    originalFriendsFrameOnEvent = _G.FriendsFrame_OnEvent
  end

  if type(_G.FriendsFrame_OnEvent) == "function" then
    _G.FriendsFrame_OnEvent = function() return end
  end

  if SetWhoToUI then
    SetWhoToUI(0)
  end

  SendWho("n-" .. friend.name)
end

function setFriendOffline(friend)
  if friend.online then
    friend.lastSeen = nowText()
  elseif not friend.lastSeen or friend.lastSeen == "" then
    friend.lastSeen = nowText()
  end

  friend.online = false
  friend.pending = false
  friend.pendingSince = nil
  friend.needsDetails = nil
  friend.lastOnlineSignal = nil
  friend.presenceOnline = nil
  friend.presenceSeenAt = nil
end

function addon:SetFriendOffline(friend)
  setFriendOffline(friend)
end

local function clearFriendPending(friend)
  if not friend then
    return
  end

  friend.pending = false
  friend.pendingSince = nil
end

local function markFriendOnline(name)
  local friend = findFriendByKey(keyForName(name or ""))
  if not friend then
    return
  end

  friend.online = true
  friend.pending = false
  friend.pendingSince = nil
  friend.lastSeen = nil
  friend.lastOnlineSignal = time()
  if not friend.level or not friend.class or not friend.zone then
    friend.needsDetails = true
  end

  if (not friend.level or not friend.class or not friend.zone) and isAddonEnabled() then
    queueWho(friend.key, true)
    requestNextWho()
  end
end

local function shouldIgnoreWhoOffline(name)
  local friend = findFriendByKey(keyForName(name or ""))
  if not friend then
    return false
  end

  if friend.inBlizzardList then
    return false
  end

  if friend.online then
    return true
  end

  if friend.lastOnlineSignal and (time() - friend.lastOnlineSignal) <= 120 then
    return true
  end

  return false
end

local function markFriendOfflineByName(name)
  local friend = findFriendByKey(keyForName(name or ""))
  if not friend then
    return
  end

  setFriendOffline(friend)
end

local function handleWhoResults()
  if not pendingWhoKey then
    return
  end

  local friend = findFriendByKey(pendingWhoKey)
  pendingWhoKey = nil

  if originalFriendsFrameOnEvent then
    _G.FriendsFrame_OnEvent = originalFriendsFrameOnEvent
  end

  if SetWhoToUI then
    SetWhoToUI(0)
  end

  if not friend then
    return
  end

  local matched
  for index = 1, GetNumWhoResults() do
    local name, _, level, race, class, zone = GetWhoInfo(index)
    local resultKey = keyForName(name or "")

    if resultKey == friend.key then
      matched = true
      friend.online = true
      friend.pending = false
      friend.level = level
      friend.race = race
      friend.class = class
      friend.zone = zone
      friend.needsDetails = nil
      break
    end
  end

  if not matched then
    clearFriendPending(friend)
  end

  refreshList()
end

local function styleDialogEditBox(editBox)
  local regions = { editBox:GetRegions() }
  for _, region in ipairs(regions) do
    if region and type(region.GetObjectType) == "function" and region:GetObjectType() == "Texture" then
      region:Hide()
    end
  end

  editBox:SetFontObject(GameFontHighlight)
  editBox:SetTextInsets(6, 6, 4, 4)
  editBox:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 }
  })
  editBox:SetBackdropColor(0.02, 0.02, 0.02, 0.95)
  editBox:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
end

function addon:CloseDungeonIgnoreDialog()
  if self.dungeonIgnoreDialog then
    self.dungeonIgnoreDialog:Hide()
  end
end

function addon:OpenDungeonIgnoreDialog(name, note)
  if not isAddonEnabled() then
    return
  end

  name = normalizeName(name or "")
  if name == "" then
    name = self:GetTargetPlayerName()
  end

  if not self.dungeonIgnoreDialog then
    local frame = CreateFrame("Frame", "GlobalFriedlistEpochDungeonIgnoreDialog", UIParent)
    frame:SetWidth(420)
    frame:SetHeight(180)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("TOOLTIP")
    if FriendsFrame and FriendsFrame.GetFrameLevel then
      frame:SetFrameLevel(FriendsFrame:GetFrameLevel() + 400)
    end
    frame.bg = CreateFrame("Frame", nil, frame)
    frame.bg:SetAllPoints(frame)
    frame.bg:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true,
      tileSize = 16,
      edgeSize = 12,
      insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    frame.bg:SetBackdropColor(0, 0, 0, 0.92)
    frame.bg:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    frame:Hide()
    table.insert(UISpecialFrames, "GlobalFriedlistEpochDungeonIgnoreDialog")

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.title:SetPoint("TOP", 0, -14)
    frame.title:SetText(addon:T("DUNGEON_IGNORE_PLAYER"))

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    frame.close:SetScript("OnClick", function() addon:CloseDungeonIgnoreDialog() end)

    frame.nameLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.nameLabel:SetPoint("TOPLEFT", 20, -44)
    frame.nameLabel:SetText(addon:T("NAME"))

    frame.nameEdit = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    frame.nameEdit:SetAutoFocus(false)
    frame.nameEdit:SetWidth(250)
    frame.nameEdit:SetHeight(26)
    frame.nameEdit:SetPoint("LEFT", frame.nameLabel, "RIGHT", 16, 0)
    styleDialogEditBox(frame.nameEdit)
    frame.nameEdit:SetScript("OnEscapePressed", function() addon:CloseDungeonIgnoreDialog() end)

    frame.noteLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.noteLabel:SetPoint("TOPLEFT", frame.nameLabel, "BOTTOMLEFT", 0, -24)
    frame.noteLabel:SetText(addon:T("NOTE"))

    frame.noteEdit = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    frame.noteEdit:SetAutoFocus(false)
    frame.noteEdit:SetMultiLine(false)
    frame.noteEdit:SetWidth(250)
    frame.noteEdit:SetHeight(26)
    frame.noteEdit:SetPoint("LEFT", frame.noteLabel, "RIGHT", 16, 0)
    styleDialogEditBox(frame.noteEdit)
    frame.noteEdit:SetScript("OnEscapePressed", function() addon:CloseDungeonIgnoreDialog() end)

    frame.save = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.save:SetWidth(150)
    frame.save:SetHeight(24)
    frame.save:SetPoint("BOTTOMLEFT", 20, 18)
    frame.save:SetText(addon.Text.SAVE)
    skinCustomActionButton(frame.save)

    frame.cancel = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.cancel:SetWidth(150)
    frame.cancel:SetHeight(24)
    frame.cancel:SetPoint("BOTTOMRIGHT", -20, 18)
    frame.cancel:SetText(addon:T("CANCEL"))
    frame.cancel:SetScript("OnClick", function() addon:CloseDungeonIgnoreDialog() end)
    skinCustomActionButton(frame.cancel)

    self.dungeonIgnoreDialog = frame
  end

  local frame = self.dungeonIgnoreDialog
  frame.nameEdit:SetText(name)
  frame.nameEdit:SetCursorPosition(0)
  frame.noteEdit:SetText(note or "")
  frame.noteEdit:SetCursorPosition(0)
  frame.save:SetScript("OnClick", function()
    local playerName = normalizeName(frame.nameEdit:GetText())
    local playerNote = trim(frame.noteEdit:GetText())
    if playerName == "" then
      UIErrorsFrame:AddMessage(addon:T("ENTER_NAME"), 1, 0.1, 0.1)
      return
    end

    local entry = addon:AddDungeonIgnore(playerName, playerNote)
    if entry then
      addon.selectedDungeonIgnoreKey = entry.key
    end
    addon:CloseDungeonIgnoreDialog()
    refreshList()
    addon:CheckDungeonIgnoreGroup()
  end)

  if FriendsFrame and FriendsFrame.GetFrameLevel then
    frame:SetFrameLevel(FriendsFrame:GetFrameLevel() + 400)
  end
  local baseLevel = frame:GetFrameLevel()
  if frame.bg then
    frame.bg:SetFrameStrata(frame:GetFrameStrata())
    frame.bg:SetFrameLevel(math.max(baseLevel - 1, 0))
  end
  for _, control in ipairs({ frame.title, frame.close, frame.nameLabel, frame.nameEdit, frame.noteLabel, frame.noteEdit, frame.save, frame.cancel }) do
    if control and control.SetFrameLevel then
      control:SetFrameLevel(baseLevel + 20)
    end
  end
  frame:Raise()
  frame:Show()
  frame.nameEdit:SetFocus()
  frame.nameEdit:HighlightText()
end

local function updateDialogFrameLevels()
  if not dialog then
    return
  end

  local baseLevel = dialog:GetFrameLevel()
  if dialog.bg then
    dialog.bg:SetFrameStrata(dialog:GetFrameStrata())
    dialog.bg:SetFrameLevel(math.max(baseLevel - 1, 0))
  end

  local controls = {
    dialog.close,
    dialog.nameEdit,
    dialog.noteEdit,
    dialog.save,
    dialog.cancel,
  }

  for _, control in ipairs(controls) do
    if control then
      control:SetFrameLevel(baseLevel + 20)
    end
  end
end

local function openDialog(friend)
  if not isAddonEnabled() then
    return
  end

    if not dialog then
        dialog = CreateFrame("Frame", "GlobalFriedlistEpochDialog", UIParent)
        dialog:SetWidth(420)
        dialog:SetHeight(180)
        dialog:SetPoint("CENTER")
        dialog:SetFrameStrata("TOOLTIP")
        if FriendsFrame and FriendsFrame.GetFrameLevel then
          dialog:SetFrameLevel(FriendsFrame:GetFrameLevel() + 400)
        end
        dialog.bg = CreateFrame("Frame", nil, dialog)
        dialog.bg:SetAllPoints(dialog)
        dialog.bg:SetBackdrop({
          bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
          edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
          tile = true,
          tileSize = 16,
          edgeSize = 12,
          insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
      dialog.bg:SetBackdropColor(0, 0, 0, 0.92)
      dialog.bg:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
      dialog:EnableMouse(true)
      dialog:SetMovable(true)
      dialog:RegisterForDrag("LeftButton")
      dialog:SetScript("OnDragStart", function(self) self:StartMoving() end)
      dialog:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    dialog:Hide()
    if not dialog.escRegistered then
      table.insert(UISpecialFrames, "GlobalFriedlistEpochDialog")
      dialog.escRegistered = true
    end

      dialog.title = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      dialog.title:SetPoint("TOP", 0, -14)

      dialog.close = CreateFrame("Button", nil, dialog, "UIPanelCloseButton")
      dialog.close:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -4, -4)
      dialog.close:SetScript("OnClick", closeDialog)

      dialog.nameLabel = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      dialog.nameLabel:SetPoint("TOPLEFT", 20, -44)
    dialog.nameLabel:SetText(addon:T("NAME"))

      dialog.nameEdit = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
      dialog.nameEdit:SetAutoFocus(false)
      dialog.nameEdit:SetWidth(250)
      dialog.nameEdit:SetHeight(26)
      dialog.nameEdit:SetPoint("LEFT", dialog.nameLabel, "RIGHT", 16, 0)
      styleDialogEditBox(dialog.nameEdit)
    dialog.nameEdit:SetScript("OnEscapePressed", closeDialog)

    dialog.noteLabel = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dialog.noteLabel:SetPoint("TOPLEFT", dialog.nameLabel, "BOTTOMLEFT", 0, -24)
    dialog.noteLabel:SetText(addon:T("NOTE"))

      dialog.noteEdit = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
      dialog.noteEdit:SetAutoFocus(false)
      dialog.noteEdit:SetMultiLine(false)
      dialog.noteEdit:SetWidth(250)
      dialog.noteEdit:SetHeight(26)
      dialog.noteEdit:SetPoint("LEFT", dialog.noteLabel, "RIGHT", 16, 0)
    styleDialogEditBox(dialog.noteEdit)
    dialog.noteEdit:SetScript("OnEscapePressed", closeDialog)

      dialog.save = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
      dialog.save:SetWidth(150)
      dialog.save:SetHeight(24)
      dialog.save:SetPoint("BOTTOMLEFT", 20, 18)
      dialog.save:SetText(addon.Text.SAVE)
      skinCustomActionButton(dialog.save)

      dialog.cancel = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
      dialog.cancel:SetWidth(150)
      dialog.cancel:SetHeight(24)
      dialog.cancel:SetPoint("BOTTOMRIGHT", -20, 18)
      dialog.cancel:SetText(addon:T("CANCEL"))
    dialog.cancel:SetScript("OnClick", closeDialog)
    skinCustomActionButton(dialog.cancel)
  end

  dialog.friendKey = friend and friend.key or nil
  dialog.title:SetText(friend and addon:T("EDIT_FRIEND") or addon.Text.ADD_FRIEND)
  local initialName = friend and friend.name or addon:GetTargetPlayerName()
  dialog.nameEdit:SetText(initialName)
  dialog.nameEdit:SetCursorPosition(0)
  dialog.noteEdit:SetText(friend and (friend.note or "") or "")
  dialog.noteEdit:SetCursorPosition(0)
  dialog.nameEdit:SetEnabled(not friend)
  dialog.save:SetScript("OnClick", function()
    local name = normalizeName(dialog.nameEdit:GetText())
    local note = trim(dialog.noteEdit:GetText())

    if name == "" then
      UIErrorsFrame:AddMessage(addon:T("ENTER_NAME"), 1, 0.1, 0.1)
      return
    end

    local existingFriend = findFriendByKey(keyForName(name))
    if existingFriend and existingFriend.key ~= dialog.friendKey then
      UIErrorsFrame:AddMessage(addon:T("FRIEND_EXISTS"), 1, 0.1, 0.1)
      return
    end

    if dialog.friendKey then
      local currentFriend = findFriendByKey(dialog.friendKey)
      if currentFriend then
        currentFriend.note = note
      end
    else
      local newFriend = addFriendEntry(name, note)
      ensureBlizzardFriend(name)
      selectedKey = keyForName(name)
      beginFriendStatusCheck(newFriend)
      queueWho(selectedKey, true)
      requestNextWho()
    end

    closeDialog()
    refreshList()
  end)

    dialog:SetFrameStrata("TOOLTIP")
    if FriendsFrame and FriendsFrame.GetFrameLevel then
      dialog:SetFrameLevel(FriendsFrame:GetFrameLevel() + 400)
    end
    updateDialogFrameLevels()
    dialog:Raise()
    dialog:Show()
    dialog.nameEdit:SetFocus()
    dialog.nameEdit:HighlightText()
  end

local function removeSelectedFriend()
  if not isAddonEnabled() then
    return
  end

  if not selectedKey then
    return
  end

  local _, index = findFriendByKey(selectedKey)
  if not index then
    return
  end

  local friend = DB.friends[index]
  if friend then
    removeBlizzardFriend(friend.name)
  end

  table.remove(DB.friends, index)
  selectedKey = nil
  refreshList()
end

local function removeFriendByKey(key)
  if not key then
    return
  end

  local friend, index = findFriendByKey(key)
  if not friend or not index then
    return
  end

  removeBlizzardFriend(friend.name)
  table.remove(DB.friends, index)
  if selectedKey == key then
    selectedKey = nil
  end
  refreshList()
end

local function getSelectedFriend()
  return selectedKey and findFriendByKey(selectedKey)
end

local function whisperSelectedFriend()
  local friend = getSelectedFriend()
  if friend and ChatFrame_SendTell then
    ChatFrame_SendTell(friend.name)
  end
end

local function inviteSelectedFriend()
  local friend = getSelectedFriend()
  if friend then
    InviteUnit(friend.name)
  end
end

local function targetSelectedFriend()
  local friend = getSelectedFriend()
  if friend and type(TargetByName) == "function" then
    TargetByName(friend.name, true)
  end
end

local function reportSelectedFriend()
  local friend = getSelectedFriend()
  if not friend then
    return
  end

  if type(ReportPlayer) == "function" then
    ReportPlayer(friend.name)
  elseif type(ReportFrame_ShowReportPlayerDialog) == "function" then
    ReportFrame_ShowReportPlayerDialog(friend.name)
  elseif UIErrorsFrame then
    UIErrorsFrame:AddMessage(addon:T("REPORT_UNAVAILABLE"), 1, 0.1, 0.1)
  end
end

local function ignoreSelectedFriend()
  local friend = getSelectedFriend()
  if not friend then
    return
  end

  if type(AddIgnore) == "function" then
    AddIgnore(friend.name)
  end
end

ensureCustomFooters = function()
  if not FriendsFrame then
    return
  end

  if not addonFooter then
    addonFooter = CreateFrame("Frame", "GlobalFriedlistEpochFooter", FriendsFrame)
    addonFooter:SetPoint("BOTTOMLEFT", FriendsFrame, "BOTTOMLEFT", 20, 84)
    addonFooter:SetWidth(300)
    addonFooter:SetHeight(58)
    setChildFrameLayer(addonFooter, 7)
    addonFooter:Hide()

    addonFooter.add = CreateFrame("Button", nil, addonFooter, "UIPanelButtonTemplate")
    addonFooter.add:SetWidth(146)
    addonFooter.add:SetHeight(26)
    addonFooter.add:SetPoint("TOPLEFT", addonFooter, "TOPLEFT", 0, 0)
    addonFooter.add:SetText(addon:T("ADD_FRIEND"))
    addonFooter.add:SetScript("OnClick", function() openDialog() end)
    skinCustomActionButton(addonFooter.add)

    addonFooter.send = CreateFrame("Button", nil, addonFooter, "UIPanelButtonTemplate")
    addonFooter.send:SetWidth(146)
    addonFooter.send:SetHeight(26)
    addonFooter.send:SetPoint("LEFT", addonFooter.add, "RIGHT", 8, 0)
    addonFooter.send:SetText(addon:T("SEND_MESSAGE"))
    addonFooter.send:SetScript("OnClick", whisperSelectedFriend)
    skinCustomActionButton(addonFooter.send)

    addonFooter.remove = CreateFrame("Button", nil, addonFooter, "UIPanelButtonTemplate")
    addonFooter.remove:SetWidth(146)
    addonFooter.remove:SetHeight(26)
    addonFooter.remove:SetPoint("TOPLEFT", addonFooter.add, "BOTTOMLEFT", 0, -6)
    addonFooter.remove:SetText(addon:T("REMOVE_FRIEND"))
    addonFooter.remove:SetScript("OnClick", removeSelectedFriend)
    skinCustomActionButton(addonFooter.remove)

    addonFooter.invite = CreateFrame("Button", nil, addonFooter, "UIPanelButtonTemplate")
    addonFooter.invite:SetWidth(146)
    addonFooter.invite:SetHeight(26)
    addonFooter.invite:SetPoint("LEFT", addonFooter.remove, "RIGHT", 8, 0)
    addonFooter.invite:SetText(addon:T("PARTY_INVITE"))
    addonFooter.invite:SetScript("OnClick", inviteSelectedFriend)
    skinCustomActionButton(addonFooter.invite)
  end

  if not ignoreFooter then
    ignoreFooter = CreateFrame("Frame", "GlobalFriedlistEpochIgnoreFooter", FriendsFrame)
    ignoreFooter:SetPoint("BOTTOMLEFT", FriendsFrame, "BOTTOMLEFT", 20, 84)
    ignoreFooter:SetWidth(300)
    ignoreFooter:SetHeight(30)
    setChildFrameLayer(ignoreFooter, 7)
    ignoreFooter:Hide()

    ignoreFooter.add = CreateFrame("Button", nil, ignoreFooter, "UIPanelButtonTemplate")
    ignoreFooter.add:SetWidth(146)
    ignoreFooter.add:SetHeight(26)
    ignoreFooter.add:SetPoint("TOPLEFT", ignoreFooter, "TOPLEFT", 0, 0)
    ignoreFooter.add:SetText(addon:T("IGNORE_PLAYER"))
    ignoreFooter.add:SetScript("OnClick", function()
      if type(AddIgnore) == "function" then
        if type(UnitExists) == "function"
          and type(UnitIsPlayer) == "function"
          and UnitExists("target")
          and UnitIsPlayer("target")
          and type(UnitName) == "function" then
          local targetName = UnitName("target")
          if targetName and targetName ~= "" then
            AddIgnore(targetName)
            scheduleIgnoreRefresh()
            return
          end
        end

        StaticPopup_Show("ADD_IGNORE")
      end
    end)
    skinCustomActionButton(ignoreFooter.add)

    ignoreFooter.remove = CreateFrame("Button", nil, ignoreFooter, "UIPanelButtonTemplate")
    ignoreFooter.remove:SetWidth(146)
    ignoreFooter.remove:SetHeight(26)
    ignoreFooter.remove:SetPoint("LEFT", ignoreFooter.add, "RIGHT", 8, 0)
    ignoreFooter.remove:SetText(addon:T("REMOVE_PLAYER"))
    ignoreFooter.remove:SetScript("OnClick", removeSelectedIgnore)
    skinCustomActionButton(ignoreFooter.remove)
  end

  if not addon.dungeonIgnoreFooter then
    addon.dungeonIgnoreFooter = CreateFrame("Frame", "GlobalFriedlistEpochDungeonIgnoreFooter", FriendsFrame)
    addon.dungeonIgnoreFooter:SetPoint("BOTTOMLEFT", FriendsFrame, "BOTTOMLEFT", 20, 84)
    addon.dungeonIgnoreFooter:SetWidth(300)
    addon.dungeonIgnoreFooter:SetHeight(30)
    setChildFrameLayer(addon.dungeonIgnoreFooter, 7)
    addon.dungeonIgnoreFooter:Hide()

    addon.dungeonIgnoreFooter.add = CreateFrame("Button", nil, addon.dungeonIgnoreFooter, "UIPanelButtonTemplate")
    addon.dungeonIgnoreFooter.add:SetWidth(146)
    addon.dungeonIgnoreFooter.add:SetHeight(26)
    addon.dungeonIgnoreFooter.add:SetPoint("TOPLEFT", addon.dungeonIgnoreFooter, "TOPLEFT", 0, 0)
    addon.dungeonIgnoreFooter.add:SetText(addon:T("ADD_PLAYER"))
    addon.dungeonIgnoreFooter.add:SetScript("OnClick", function() addon:OpenDungeonIgnoreDialog() end)
    skinCustomActionButton(addon.dungeonIgnoreFooter.add)

    addon.dungeonIgnoreFooter.remove = CreateFrame("Button", nil, addon.dungeonIgnoreFooter, "UIPanelButtonTemplate")
    addon.dungeonIgnoreFooter.remove:SetWidth(146)
    addon.dungeonIgnoreFooter.remove:SetHeight(26)
    addon.dungeonIgnoreFooter.remove:SetPoint("LEFT", addon.dungeonIgnoreFooter.add, "RIGHT", 8, 0)
    addon.dungeonIgnoreFooter.remove:SetText(addon:T("REMOVE_PLAYER"))
    addon.dungeonIgnoreFooter.remove:SetScript("OnClick", function() addon:RemoveSelectedDungeonIgnore() end)
    skinCustomActionButton(addon.dungeonIgnoreFooter.remove)
  end
end

local function whoSelectedFriend()
  local friend = getSelectedFriend()
  if not friend then
    return
  end

  if type(ToggleFriendsFrame) == "function" then
    ToggleFriendsFrame(2)
  end

  if WhoFrameEditBox then
    WhoFrameEditBox:SetText(friend.name)
  end

  if SetWhoToUI then
    SetWhoToUI(1)
  end

  SendWho("n-" .. friend.name)
end

local function ensureContextMenu()
  if contextMenu then
    return
  end

  contextMenu = CreateFrame("Frame", "GlobalFriedlistEpochContextMenu", UIParent, "UIDropDownMenuTemplate")
  UIDropDownMenu_Initialize(contextMenu, function()
    local friend = contextMenuFriendKey and findFriendByKey(contextMenuFriendKey)
    if not friend then
      return
    end

    local entries = {
      { text = friend.name, isTitle = 1, notCheckable = 1 },
      { text = WHISPER or "Fluestern", func = function() whisperSelectedFriend() end },
      { text = addon.Text.PARTY_INVITE, func = function() inviteSelectedFriend() end },
      { text = TARGET or "Target", func = function() targetSelectedFriend() end },
      { text = REPORT_PLAYER or "Report", func = function() reportSelectedFriend() end },
      { text = addon:T("IGNORE_PLAYER"), func = function() ignoreSelectedFriend() end },
      { text = addon:T("DUNGEON_IGNORE_PLAYER"), func = function() addon:OpenDungeonIgnoreDialog(friend.name, "") end },
      { text = addon:T("CANCEL"), func = function() CloseDropDownMenus() end },
    }

    for _, entry in ipairs(entries) do
      UIDropDownMenu_AddButton({
        text = entry.text,
        isTitle = entry.isTitle,
        notCheckable = entry.notCheckable ~= nil and entry.notCheckable or 1,
        func = entry.func,
      })
    end
  end, "MENU")
end

function addon:GetPopupPlayerName()
  local menu = UIDROPDOWNMENU_INIT_MENU
  if menu then
    if menu.unit and UnitExists(menu.unit) and UnitIsPlayer(menu.unit) then
      return UnitName(menu.unit)
    end
    if menu.name and menu.name ~= "" then
      return menu.name
    end
  end

  if this and this.owner then
    if this.owner.unit and UnitExists(this.owner.unit) and UnitIsPlayer(this.owner.unit) then
      return UnitName(this.owner.unit)
    end
    if this.owner.name and this.owner.name ~= "" then
      return this.owner.name
    end
  end

  if UnitExists("target") and UnitIsPlayer("target") then
    return UnitName("target")
  end

  return nil
end

function addon:SetupDungeonIgnoreUnitPopup()
  if self.dungeonIgnorePopupReady or not UnitPopupButtons or not UnitPopupMenus then
    return
  end

  UnitPopupButtons["GFL_DUNGEON_IGNORE"] = {
    text = addon:T("DUNGEON_IGNORE_PLAYER"),
    dist = 0,
  }

  local function addPopup(menuName)
    local menu = UnitPopupMenus[menuName]
    if not menu then
      return
    end
    for _, value in ipairs(menu) do
      if value == "GFL_DUNGEON_IGNORE" then
        return
      end
    end
    local insertAt
    for index, value in ipairs(menu) do
      if value == "IGNORE" or value == "IGNORE_PLAYER" then
        insertAt = index + 1
        break
      end
    end
    table.insert(menu, insertAt or table.getn(menu) + 1, "GFL_DUNGEON_IGNORE")
  end

  addPopup("PLAYER")
  addPopup("PARTY")
  addPopup("RAID")
  addPopup("RAID_PLAYER")
  addPopup("FRIEND")
  addPopup("FRIENDS")
  addPopup("CHAT_ROSTER")
  addPopup("GUILD")
  addPopup("GUILD_OFFLINE")
  addPopup("COMMUNITIES_GUILD_MEMBER")
  addPopup("BN_FRIEND")

  for menuName, menu in pairs(UnitPopupMenus) do
    if type(menu) == "table" then
      for _, value in ipairs(menu) do
        if value == "IGNORE" or value == "IGNORE_PLAYER" then
          addPopup(menuName)
          break
        end
      end
    end
  end

  if type(UnitPopup_OnClick) == "function" and not self.originalUnitPopupOnClick then
    self.originalUnitPopupOnClick = UnitPopup_OnClick
    UnitPopup_OnClick = function(...)
      if this and this.value == "GFL_DUNGEON_IGNORE" then
        local name = addon:GetPopupPlayerName()
        if name and name ~= "" then
          addon:OpenDungeonIgnoreDialog(name, "")
        end
        return
      end
      return addon.originalUnitPopupOnClick(...)
    end
  end

  self.dungeonIgnorePopupReady = true
end

local function openFriendContextMenu(button)
  ensureContextMenu()
  forceFriendsMainTabSelection()
  contextMenuFriendKey = button.friendKey
  selectedKey = button.friendKey
  refreshList()
  ToggleDropDownMenu(1, nil, contextMenu, "cursor", 0, 0)
  addon.forceSocialRefreshTicks = math.max(addon.forceSocialRefreshTicks or 0, 2)
end

local function handleFriendButtonClick(button, mouseButton)
  if not isAddonEnabled() then
    return
  end

  if not button.friendKey then
    return
  end

  forceFriendsMainTabSelection()

  if mouseButton == "RightButton" then
    openFriendContextMenu(button)
    return
  end

  if selectedKey == button.friendKey then
    whisperSelectedFriend()
    return
  end

  selectedKey = button.friendKey
  queueWho(selectedKey, true)
  refreshList()
end

local function showTooltip(button)
  if not isAddonEnabled() then
    return
  end

  if not button.friendKey then
    return
  end

  local friend = findFriendByKey(button.friendKey)
  if not friend then
    return
  end

  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  GameTooltip:SetText(friend.name)

  if friend.note and friend.note ~= "" then
    GameTooltip:AddLine(friend.note, 0.85, 0.85, 0.85, true)
  end

  if friend.online then
    GameTooltip:AddLine(addon:T("ONLINE"), 0.2, 1, 0.2)
    if friend.level or friend.class then
      GameTooltip:AddLine(string.format("Lvl %s %s", friend.level or "?", friend.class or UNKNOWN), 1, 1, 1)
    end
    if friend.zone then
      GameTooltip:AddLine(friend.zone, 0.8, 0.8, 0.8)
    end
  else
    GameTooltip:AddLine(addon:T("OFFLINE"), 0.75, 0.75, 0.75)
    if friend.lastSeen then
      GameTooltip:AddLine(string.format(addon:T("LAST_SEEN"), friend.lastSeen), 0.8, 0.8, 0.8)
    end
  end

  GameTooltip:AddLine(addon:T("LEFT_CLICK_HINT"), 0.5, 0.9, 1)
  GameTooltip:AddLine(addon:T("RIGHT_CLICK_HINT"), 0.5, 0.9, 1)
  GameTooltip:Show()
end

function ensureListContainer()
  if listContainer or not FriendsFrameFriendsScrollFrame then
    return
  end

  listContainer = CreateFrame("Frame", "GlobalFriedlistEpochListContainer", FriendsFrame)
  listContainer:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", 18, -104)
  listContainer:SetPoint("BOTTOMRIGHT", FriendsFrame, "BOTTOMRIGHT", -72, 150)
  setChildFrameLayer(listContainer, 6)
  listContainer:EnableMouse(true)
  listContainer:EnableMouseWheel(true)
  listContainer:SetScript("OnMouseWheel", function(_, delta)
    scrollCustomFrame(FriendsFrameFriendsScrollFrame, 36, delta or 0)
  end)
  listContainer:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 }
  })
  listContainer:SetBackdropColor(0, 0, 0, 0.95)
  listContainer:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)
  listContainer:Hide()
  styleScrollBar(FriendsFrameFriendsScrollFrame)

  for index = 1, FRIENDS_TO_DISPLAY do
    local row = CreateFrame("Button", "GlobalFriedlistEpochRow" .. index, listContainer)
    row:SetHeight(34)
    row:SetPoint("LEFT", listContainer, "LEFT", 0, 0)
    row:SetPoint("RIGHT", listContainer, "RIGHT", 0, 0)
    if index == 1 then
      row:SetPoint("TOP", listContainer, "TOP", 0, -2)
    else
      row:SetPoint("TOP", listRows[index - 1], "BOTTOM", 0, -2)
    end

    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", function(_, delta)
      scrollCustomFrame(FriendsFrameFriendsScrollFrame, 36, delta or 0)
    end)
    row:SetFrameStrata(listContainer:GetFrameStrata())
    row:SetFrameLevel(listContainer:GetFrameLevel() + 1)
    row.selectedTexture = row:CreateTexture(nil, "BACKGROUND")
    row.selectedTexture:SetTexture("Interface\\Buttons\\WHITE8X8")
    row.selectedTexture:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -1)
    row.selectedTexture:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -2, 1)
    row.selectedTexture:SetVertexColor(0.85, 0.68, 0.05, 0.38)
    row.selectedTexture:Hide()

    row:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    row:GetHighlightTexture():SetVertexColor(0.85, 0.68, 0.05, 0.14)

    row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.nameText:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -4)
    row.nameText:SetWidth(280)
    row.nameText:SetJustifyH("LEFT")

    row.infoText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.infoText:SetPoint("TOPLEFT", row.nameText, "BOTTOMLEFT", 0, -2)
    row.infoText:SetWidth(280)
    row.infoText:SetJustifyH("LEFT")

    row:SetScript("OnClick", function(self, mouseButton)
      handleFriendButtonClick(self, mouseButton)
    end)
    row:SetScript("OnEnter", function(self)
      showTooltip(self)
    end)
    row:SetScript("OnLeave", function()
      GameTooltip:Hide()
    end)

    listRows[index] = row
  end
end

ensureIgnoreListContainer = function()
  if ignoreListContainer or not FriendsFrameIgnoreScrollFrame then
    return
  end

  ignoreListContainer = CreateFrame("Frame", "GlobalFriedlistEpochIgnoreListContainer", FriendsFrame)
  ignoreListContainer:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", 18, -104)
  ignoreListContainer:SetPoint("BOTTOMRIGHT", FriendsFrame, "BOTTOMRIGHT", -72, 150)
  setChildFrameLayer(ignoreListContainer, 6)
  ignoreListContainer:EnableMouse(true)
  ignoreListContainer:EnableMouseWheel(true)
  ignoreListContainer:SetScript("OnMouseWheel", function(_, delta)
    scrollCustomFrame(FriendsFrameIgnoreScrollFrame, 26, delta or 0)
  end)
  ignoreListContainer:Hide()
  styleScrollBar(FriendsFrameIgnoreScrollFrame)

  for index = 1, IGNORES_TO_DISPLAY or FRIENDS_TO_DISPLAY do
    local row = CreateFrame("Button", "GlobalFriedlistEpochIgnoreRow" .. index, ignoreListContainer)
    row:SetHeight(24)
    row:SetPoint("LEFT", ignoreListContainer, "LEFT", 0, 0)
    row:SetPoint("RIGHT", ignoreListContainer, "RIGHT", 0, 0)
    if index == 1 then
      row:SetPoint("TOP", ignoreListContainer, "TOP", 0, -2)
    else
      row:SetPoint("TOP", ignoreListRows[index - 1], "BOTTOM", 0, -2)
    end

    row:RegisterForClicks("LeftButtonUp")
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", function(_, delta)
      scrollCustomFrame(FriendsFrameIgnoreScrollFrame, 26, delta or 0)
    end)
    row:SetFrameStrata(ignoreListContainer:GetFrameStrata())
    row:SetFrameLevel(ignoreListContainer:GetFrameLevel() + 1)
    row.selectedTexture = row:CreateTexture(nil, "BACKGROUND")
    row.selectedTexture:SetTexture("Interface\\Buttons\\WHITE8X8")
    row.selectedTexture:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -1)
    row.selectedTexture:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -2, 1)
    row.selectedTexture:SetVertexColor(0.85, 0.68, 0.05, 0.38)
    row.selectedTexture:Hide()

    row:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    row:GetHighlightTexture():SetVertexColor(0.85, 0.68, 0.05, 0.14)

    row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.nameText:SetPoint("LEFT", row, "LEFT", 12, 0)
    row.nameText:SetJustifyH("LEFT")
    row.nameText:SetWidth(240)
    row.nameText:SetTextColor(1, 0.85, 0.1)

    row:SetScript("OnClick", function(self)
      selectedIgnoreName = self.ignoreName
      refreshList()
    end)

    ignoreListRows[index] = row
  end
end

function addon:EnsureDungeonIgnoreListContainer()
  if self.dungeonIgnoreContainer or not FriendsFrameFriendsScrollFrame then
    return
  end

  self.dungeonIgnoreRows = {}
  self.dungeonIgnoreContainer = CreateFrame("Frame", "GlobalFriedlistEpochDungeonIgnoreListContainer", FriendsFrame)
  self.dungeonIgnoreContainer:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", 18, -104)
  self.dungeonIgnoreContainer:SetPoint("BOTTOMRIGHT", FriendsFrame, "BOTTOMRIGHT", -72, 150)
  setChildFrameLayer(self.dungeonIgnoreContainer, 6)
  self.dungeonIgnoreContainer:EnableMouse(true)
  self.dungeonIgnoreContainer:EnableMouseWheel(true)
  self.dungeonIgnoreContainer:SetScript("OnMouseWheel", function(_, delta)
    scrollCustomFrame(FriendsFrameFriendsScrollFrame, 36, delta or 0)
  end)
  self.dungeonIgnoreContainer:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 }
  })
  self.dungeonIgnoreContainer:SetBackdropColor(0, 0, 0, 0.95)
  self.dungeonIgnoreContainer:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)
  self.dungeonIgnoreContainer:Hide()
  styleScrollBar(FriendsFrameFriendsScrollFrame)

  for index = 1, FRIENDS_TO_DISPLAY do
    local row = CreateFrame("Button", "GlobalFriedlistEpochDungeonIgnoreRow" .. index, self.dungeonIgnoreContainer)
    row:SetHeight(34)
    row:SetPoint("LEFT", self.dungeonIgnoreContainer, "LEFT", 0, 0)
    row:SetPoint("RIGHT", self.dungeonIgnoreContainer, "RIGHT", 0, 0)
    if index == 1 then
      row:SetPoint("TOP", self.dungeonIgnoreContainer, "TOP", 0, -2)
    else
      row:SetPoint("TOP", self.dungeonIgnoreRows[index - 1], "BOTTOM", 0, -2)
    end

    row:RegisterForClicks("LeftButtonUp")
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", function(_, delta)
      scrollCustomFrame(FriendsFrameFriendsScrollFrame, 36, delta or 0)
    end)
    row:SetFrameStrata(self.dungeonIgnoreContainer:GetFrameStrata())
    row:SetFrameLevel(self.dungeonIgnoreContainer:GetFrameLevel() + 1)
    row.selectedTexture = row:CreateTexture(nil, "BACKGROUND")
    row.selectedTexture:SetTexture("Interface\\Buttons\\WHITE8X8")
    row.selectedTexture:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -1)
    row.selectedTexture:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -2, 1)
    row.selectedTexture:SetVertexColor(0.85, 0.68, 0.05, 0.38)
    row.selectedTexture:Hide()
    row:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    row:GetHighlightTexture():SetVertexColor(0.85, 0.68, 0.05, 0.14)

    row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.nameText:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -4)
    row.nameText:SetWidth(280)
    row.nameText:SetJustifyH("LEFT")
    row.nameText:SetTextColor(1, 0.85, 0.1)

    row.noteText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.noteText:SetPoint("TOPLEFT", row.nameText, "BOTTOMLEFT", 0, -2)
    row.noteText:SetWidth(280)
    row.noteText:SetJustifyH("LEFT")
    row.noteText:SetTextColor(0.75, 0.75, 0.75)

    row:SetScript("OnClick", function(self)
      addon.selectedDungeonIgnoreKey = self.dungeonIgnoreKey
      refreshList()
    end)

    self.dungeonIgnoreRows[index] = row
  end
end

local function storeOriginalScript(frame, scriptName)
  originalScripts[frame] = originalScripts[frame] or {}
  if originalScripts[frame][scriptName] == nil then
    originalScripts[frame][scriptName] = frame:GetScript(scriptName)
  end
end

local function runOriginalScript(frame, scriptName, ...)
  local scripts = originalScripts[frame]
  local handler = scripts and scripts[scriptName]
  if handler then
    handler(frame, ...)
  end
end

local function isGflWhoEnabled()
  return addon.IsGflWhoEnabled and addon:IsGflWhoEnabled() or false
end

local function setupGflWhoHooks()
  if addon.SetupGflWhoHooks then
    addon:SetupGflWhoHooks()
  end
end

function skinWithPfUI(button)
  if not button or not isPfUIActive() or not SkinButton then
    return
  end

  SkinButton(button)
end

local function hookFriendButtons()
  local index = 1
  while true do
    local button = _G["FriendsFrameFriendButton" .. index]
    if not button then
      break
    end

    if not button.GlobalFriedlistHooked then
      storeOriginalScript(button, "OnClick")
      storeOriginalScript(button, "OnEnter")
      storeOriginalScript(button, "OnLeave")
      button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      button:SetScript("OnClick", function(self, mouseButton)
        if not isAddonEnabled() then
          runOriginalScript(self, "OnClick", mouseButton)
          return
        end

        if isFriendsTabSelected() then
          handleFriendButtonClick(self, mouseButton)
        end
      end)
      button:SetScript("OnEnter", function(self)
        if not isAddonEnabled() then
          runOriginalScript(self, "OnEnter")
          return
        end

        if isFriendsTabSelected() then
          showTooltip(self)
        end
      end)
      button:SetScript("OnLeave", function(self)
        if not isAddonEnabled() then
          runOriginalScript(self, "OnLeave")
          return
        end

        GameTooltip:Hide()
      end)
      button.GlobalFriedlistHooked = true
    end

    index = index + 1
  end
end

local function hookButtons()
  if FriendsFrame and not FriendsFrame.GlobalFriedlistOnShowHooked then
    FriendsFrame:HookScript("OnShow", function()
      if type(refreshList) == "function" then
        refreshList()
      end
      addon.forceSocialRefreshTicks = 3
    end)
    FriendsFrame.GlobalFriedlistOnShowHooked = true
  end

  if FriendsFrameAddFriendButton and not FriendsFrameAddFriendButton.GlobalFriedlistHooked then
    storeOriginalScript(FriendsFrameAddFriendButton, "OnClick")
    FriendsFrameAddFriendButton:SetScript("OnClick", function(self)
    if not isAddonEnabled() then
      runOriginalScript(self, "OnClick")
      return
    end

    if type(UnitExists) == "function"
      and UnitExists("target")
      and type(UnitIsPlayer) == "function"
      and UnitIsPlayer("target")
      and type(UnitName) == "function" then
      local targetName = UnitName("target")
      if targetName and targetName ~= "" then
        addFriendByName(targetName, "")
        return
      end
    end

    openDialog()
  end)
  FriendsFrameAddFriendButton.GlobalFriedlistHooked = true
end

  if FriendsFrameRemoveFriendButton and not FriendsFrameRemoveFriendButton.GlobalFriedlistHooked then
    storeOriginalScript(FriendsFrameRemoveFriendButton, "OnClick")
    FriendsFrameRemoveFriendButton:SetScript("OnClick", function(self)
      if not isAddonEnabled() then
        runOriginalScript(self, "OnClick")
        return
      end

      removeSelectedFriend()
    end)
    FriendsFrameRemoveFriendButton.GlobalFriedlistHooked = true
  end

  if FriendsFrameSendMessageButton and not FriendsFrameSendMessageButton.GlobalFriedlistHooked then
    storeOriginalScript(FriendsFrameSendMessageButton, "OnClick")
    FriendsFrameSendMessageButton:SetScript("OnClick", function(self)
      if not isAddonEnabled() then
        runOriginalScript(self, "OnClick")
        return
      end

      whisperSelectedFriend()
    end)
    FriendsFrameSendMessageButton.GlobalFriedlistHooked = true
  end

  if FriendsFrameGroupInviteButton and not FriendsFrameGroupInviteButton.GlobalFriedlistHooked then
    storeOriginalScript(FriendsFrameGroupInviteButton, "OnClick")
    FriendsFrameGroupInviteButton:SetScript("OnClick", function(self)
      if not isAddonEnabled() then
        runOriginalScript(self, "OnClick")
        return
      end

      inviteSelectedFriend()
    end)
    FriendsFrameGroupInviteButton.GlobalFriedlistHooked = true
  end

  if FriendsFrameFriendsScrollFrame and not FriendsFrameFriendsScrollFrame.GlobalFriedlistHooked then
    storeOriginalScript(FriendsFrameFriendsScrollFrame, "OnVerticalScroll")
    FriendsFrameFriendsScrollFrame:SetScript("OnVerticalScroll", function(self, offset)
      if not isAddonEnabled() then
        runOriginalScript(self, "OnVerticalScroll", offset)
        return
      end

      self.offset = math.max(0, math.floor(offset / 36 + 0.5))
      refreshList()
    end)
    FriendsFrameFriendsScrollFrame.GlobalFriedlistHooked = true
  end

  if FriendsFrameIgnoreScrollFrame and not FriendsFrameIgnoreScrollFrame.GlobalFriedlistHooked then
    storeOriginalScript(FriendsFrameIgnoreScrollFrame, "OnVerticalScroll")
    FriendsFrameIgnoreScrollFrame:SetScript("OnVerticalScroll", function(self, offset)
      if not isAddonEnabled() then
        runOriginalScript(self, "OnVerticalScroll", offset)
        return
      end

      self.offset = math.max(0, math.floor(offset / 26 + 0.5))
      refreshList()
    end)
    FriendsFrameIgnoreScrollFrame.GlobalFriedlistHooked = true
  end

  hookFriendButtons()
  setupIgnoreFooterSuppression()
  setupIgnoreMutationHooks()
  refreshList()
end

local function applyMode()
  pendingWhoKey = nil
  whoQueue = {}

  if originalFriendsFrameOnEvent then
    _G.FriendsFrame_OnEvent = originalFriendsFrameOnEvent
  end

  if SetWhoToUI then
    SetWhoToUI(0)
  end

  if not FriendsFrameFriendsScrollFrame then
    return
  end

  if DB and DB.friends then
    for _, friend in ipairs(DB.friends) do
      friend.pending = false
      friend.pendingSince = nil
    end
  end

  if addon.emptyText and not isAddonEnabled() then
    addon.emptyText:Hide()
  end

  if not isAddonEnabled() then
    restoreCustomScrollFrameLayout(FriendsFrameFriendsScrollFrame)
    restoreCustomScrollFrameLayout(FriendsFrameIgnoreScrollFrame)
    restoreDefaultButtonLayout()
    showOriginalFooterButtons()
    restoreVisibleFriendButtons()
    restoreVisibleIgnoreButtons()

    if listContainer then
      listContainer:Hide()
    end
    if ignoreListContainer then
      ignoreListContainer:Hide()
    end
    if addonFooter then
      addonFooter:Hide()
    end
    if ignoreFooter then
      ignoreFooter:Hide()
    end
    if type(FriendsList_Update) == "function" then
      FriendsList_Update()
    end
    refreshList()
    return
  end

  local index = 1
  while true do
    local button = _G["FriendsFrameFriendButton" .. index]
    if not button then
      break
    end
    setButtonDisplayMode(button, isAddonEnabled())
    index = index + 1
  end
  if isAddonEnabled() and isFriendsTabSelected() then
    applyAddonButtonLayout()
    hideOriginalFriendButtons()
    restoreVisibleIgnoreButtons()
    ensureListContainer()
    if ignoreListContainer then
      ignoreListContainer:Hide()
    end
    if listContainer then
      listContainer:Show()
    end
    elseif isAddonEnabled() and isIgnoreTabSelected() then
      if listContainer then
        listContainer:Hide()
    end
    hideOriginalFriendButtons()
    hideOriginalIgnoreButtons()
    setupIgnoreFooterSuppression()
    forceHideOriginalIgnoreFooterButtons()
    ensureIgnoreListContainer()
      if ignoreListContainer then
        ignoreListContainer:Show()
      end
    else
      restoreCustomScrollFrameLayout(FriendsFrameFriendsScrollFrame)
      restoreCustomScrollFrameLayout(FriendsFrameIgnoreScrollFrame)
      restoreDefaultButtonLayout()
      showOriginalFooterButtons()
      restoreVisibleIgnoreButtons()
      if listContainer then
        listContainer:Hide()
      end
      if ignoreListContainer then
        ignoreListContainer:Hide()
      end
      if addonFooter then
        addonFooter:Hide()
      end
      if ignoreFooter then
        ignoreFooter:Hide()
      end
    end

  if isAddonEnabled() then
    queueAllWho(true)
  end

  refreshList()
  if isAddonEnabled() and isIgnoreTabSelected() then
    forceHideOriginalIgnoreFooterButtons()
    ignoreRefreshTicker = 0.05
    ignoreRefreshRepeats = 4
  end
end

local function showGflWhoOptInDialog(checkbox)
  if not whoOptInDialog then
    whoOptInDialog = CreateFrame("Frame", "GlobalFriedlistEpochWhoOptInDialog", UIParent)
    whoOptInDialog:SetWidth(420)
    whoOptInDialog:SetHeight(150)
    whoOptInDialog:SetPoint("CENTER")
    whoOptInDialog:SetFrameStrata("TOOLTIP")
    whoOptInDialog:EnableMouse(true)
    whoOptInDialog:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true,
      tileSize = 16,
      edgeSize = 12,
      insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    whoOptInDialog:SetBackdropColor(0, 0, 0, 0.94)
    whoOptInDialog:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)

    whoOptInDialog.title = whoOptInDialog:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    whoOptInDialog.title:SetPoint("TOP", 0, -16)
    whoOptInDialog.title:SetText(addon:T("WHO_CONFIRM_TITLE"))

    whoOptInDialog.text = whoOptInDialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    whoOptInDialog.text:SetPoint("TOPLEFT", 22, -44)
    whoOptInDialog.text:SetPoint("TOPRIGHT", -22, -44)
    whoOptInDialog.text:SetJustifyH("LEFT")
    whoOptInDialog.text:SetText(addon:T("WHO_CONFIRM_TEXT"))

    whoOptInDialog.accept = CreateFrame("Button", nil, whoOptInDialog, "UIPanelButtonTemplate")
    whoOptInDialog.accept:SetWidth(120)
    whoOptInDialog.accept:SetHeight(24)
    whoOptInDialog.accept:SetPoint("BOTTOMLEFT", 70, 18)
    whoOptInDialog.accept:SetText(ACCEPT or addon:T("SAVE"))
    skinWithPfUI(whoOptInDialog.accept)

    whoOptInDialog.decline = CreateFrame("Button", nil, whoOptInDialog, "UIPanelButtonTemplate")
    whoOptInDialog.decline:SetWidth(120)
    whoOptInDialog.decline:SetHeight(24)
    whoOptInDialog.decline:SetPoint("BOTTOMRIGHT", -70, 18)
    whoOptInDialog.decline:SetText(DECLINE or addon:T("CANCEL"))
    skinWithPfUI(whoOptInDialog.decline)
  end

  whoOptInDialog.accept:SetScript("OnClick", function()
    DB.config.useGflWho = true
    if checkbox then
      checkbox:SetChecked(true)
    end
    setupGflWhoHooks()
    whoOptInDialog:Hide()
  end)

  whoOptInDialog.decline:SetScript("OnClick", function()
    DB.config.useGflWho = false
    if checkbox then
      checkbox:SetChecked(false)
    end
    whoOptInDialog:Hide()
  end)

  whoOptInDialog:Show()
end

local function createOptionsPanel()
  if optionsPanel or not InterfaceOptions_AddCategory then
    return
  end

  optionsPanel = CreateFrame("Frame", "GlobalFriedlistEpochOptionsPanel")
  optionsPanel.name = "Global Friedlist Epoch"

  local title = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("Global Friedlist Epoch")

  local subtitle = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
  subtitle:SetText(addon:T("OPTIONS_SUBTITLE"))

  local whoCheckbox = CreateFrame("CheckButton", "GlobalFriedlistEpochUseGflWhoCheck", optionsPanel, "InterfaceOptionsCheckButtonTemplate")
  whoCheckbox:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -20)
  _G[whoCheckbox:GetName() .. "Text"]:SetText(addon:T("WHO_OPTION"))
  whoCheckbox:SetScript("OnClick", function(self)
    if self:GetChecked() then
      self:SetChecked(false)
      showGflWhoOptInDialog(self)
    else
      DB.config.useGflWho = false
    end
  end)
  optionsPanel.whoCheckbox = whoCheckbox

  local checkbox = CreateFrame("CheckButton", "GlobalFriedlistEpochUseAddonCheck", optionsPanel, "InterfaceOptionsCheckButtonTemplate")
  checkbox:SetPoint("TOPLEFT", whoCheckbox, "BOTTOMLEFT", 0, -8)
  _G[checkbox:GetName() .. "Text"]:SetText(addon:T("ADDON_OPTION"))
  checkbox:SetScript("OnClick", function(self)
    DB.config.useAddonList = self:GetChecked() and true or false
    applyMode()
  end)
  optionsPanel.checkbox = checkbox

  local modeText = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  modeText:SetPoint("TOPLEFT", checkbox, "BOTTOMLEFT", 4, -12)
  optionsPanel.modeText = modeText

  local importButton = CreateFrame("Button", nil, optionsPanel, "UIPanelButtonTemplate")
  importButton:SetWidth(200)
  importButton:SetHeight(24)
  importButton:SetPoint("TOPLEFT", modeText, "BOTTOMLEFT", -4, -16)
  importButton:SetText(addon:T("IMPORT_BUTTON"))
  importButton:SetScript("OnClick", function()
    local imported, totalSeen = importBlizzardFriends()
    queueAllWho(true)
    applyMode()
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ffccGlobal Friedlist|r " .. string.format(addon:T("IMPORT_RESULT"), imported, totalSeen, #DB.friends))
  end)
  skinWithPfUI(importButton)

  local presenceTitle = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  presenceTitle:SetPoint("TOPLEFT", importButton, "BOTTOMLEFT", 0, -18)
  presenceTitle:SetText(addon:T("PRESENCE_TITLE"))

  local heartbeatLabel = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  heartbeatLabel:SetPoint("TOPLEFT", presenceTitle, "BOTTOMLEFT", 0, -12)
  heartbeatLabel:SetText(addon:T("HEARTBEAT_SECONDS"))

  local heartbeatEdit = CreateFrame("EditBox", "GlobalFriedlistEpochPresenceHeartbeatEdit", optionsPanel, "InputBoxTemplate")
  heartbeatEdit:SetWidth(60)
  heartbeatEdit:SetHeight(20)
  heartbeatEdit:SetPoint("LEFT", heartbeatLabel, "RIGHT", 18, 0)
  heartbeatEdit:SetAutoFocus(false)
  heartbeatEdit:SetNumeric(true)
  heartbeatEdit:SetScript("OnEnterPressed", function(self)
    local value = tonumber(self:GetText())
    if value and value >= 5 then
      DB.config.presenceHeartbeatSeconds = value
      presenceTicker = 0
    end
    self:ClearFocus()
    optionsPanel.refresh()
  end)
  heartbeatEdit:SetScript("OnEscapePressed", function(self)
    self:ClearFocus()
    optionsPanel.refresh()
  end)
  heartbeatEdit:SetScript("OnEditFocusLost", function(self)
    local value = tonumber(self:GetText())
    if value and value >= 5 then
      DB.config.presenceHeartbeatSeconds = value
      presenceTicker = 0
    end
    optionsPanel.refresh()
  end)
  optionsPanel.heartbeatEdit = heartbeatEdit

  local missedLabel = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  missedLabel:SetPoint("TOPLEFT", heartbeatLabel, "BOTTOMLEFT", 0, -14)
  missedLabel:SetText(addon:T("MISSED_HEARTBEATS"))

  local missedEdit = CreateFrame("EditBox", "GlobalFriedlistEpochPresenceMissedEdit", optionsPanel, "InputBoxTemplate")
  missedEdit:SetWidth(60)
  missedEdit:SetHeight(20)
  missedEdit:SetPoint("LEFT", missedLabel, "RIGHT", 18, 0)
  missedEdit:SetAutoFocus(false)
  missedEdit:SetNumeric(true)
  missedEdit:SetScript("OnEnterPressed", function(self)
    local value = tonumber(self:GetText())
    if value and value >= 1 then
      DB.config.presenceMissedHeartbeats = value
    end
    self:ClearFocus()
    optionsPanel.refresh()
  end)
  missedEdit:SetScript("OnEscapePressed", function(self)
    self:ClearFocus()
    optionsPanel.refresh()
  end)
  missedEdit:SetScript("OnEditFocusLost", function(self)
    local value = tonumber(self:GetText())
    if value and value >= 1 then
      DB.config.presenceMissedHeartbeats = value
    end
    optionsPanel.refresh()
  end)
  optionsPanel.missedEdit = missedEdit

  optionsPanel.refresh = function()
    checkbox:SetChecked(isAddonEnabled())
    modeText:SetText(string.format(addon:T("ACTIVE_MODE"), currentModeText()))
    heartbeatEdit:SetText(tostring(addon:GetPresenceHeartbeatSeconds()))
    missedEdit:SetText(tostring(addon:GetPresenceMissedHeartbeats()))
    whoCheckbox:SetChecked(isGflWhoEnabled())
  end

  optionsPanel:SetScript("OnShow", function()
    optionsPanel.refresh()
  end)

  InterfaceOptions_AddCategory(optionsPanel)
end

local function openOptionsPanel()
  if not optionsPanel or not InterfaceOptionsFrame_OpenToCategory then
    return
  end

  if FriendsFrame and FriendsFrame:IsShown() and type(HideUIPanel) == "function" then
    HideUIPanel(FriendsFrame)
  elseif FriendsFrame and FriendsFrame.Hide then
    FriendsFrame:Hide()
  end

  InterfaceOptionsFrame_OpenToCategory(optionsPanel)
  InterfaceOptionsFrame_OpenToCategory(optionsPanel)
end

local function ensureSettingsButton()
  if settingsButton or not FriendsFrame then
    return
  end

    settingsButton = CreateFrame("Button", "GlobalFriedlistEpochSettingsButton", FriendsFrame)
    settingsButton:SetWidth(22)
    settingsButton:SetHeight(22)
    if FriendsFrameCloseButton then
      settingsButton:SetPoint("RIGHT", FriendsFrameCloseButton, "LEFT", -8, 0)
    else
      settingsButton:SetPoint("TOPRIGHT", FriendsFrame, "TOPRIGHT", -64, -14)
    end
  setChildFrameLayer(settingsButton, 8)
  settingsButton:SetHitRectInsets(0, 0, 0, 0)
  settingsButton:SetScript("OnClick", openOptionsPanel)
  settingsButton:RegisterForClicks("LeftButtonUp")

  settingsButton.normal = settingsButton:CreateTexture(nil, "BACKGROUND")
  settingsButton.normal:SetAllPoints(settingsButton)
  settingsButton.normal:SetTexture("Interface\\Buttons\\UI-Quickslot2")

  settingsButton.pushed = settingsButton:CreateTexture(nil, "ARTWORK")
  settingsButton.pushed:SetAllPoints(settingsButton)
  settingsButton.pushed:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
  settingsButton.pushed:Hide()

  settingsButton.highlight = settingsButton:CreateTexture(nil, "HIGHLIGHT")
  settingsButton.highlight:SetAllPoints(settingsButton)
  settingsButton.highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
  settingsButton.highlight:SetBlendMode("ADD")

  settingsButton.icon = settingsButton:CreateTexture(nil, "OVERLAY")
  settingsButton.icon:SetPoint("TOPLEFT", settingsButton, "TOPLEFT", 4, -4)
  settingsButton.icon:SetPoint("BOTTOMRIGHT", settingsButton, "BOTTOMRIGHT", -4, 4)
  settingsButton.icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
  settingsButton.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

  settingsButton:SetScript("OnMouseDown", function(self)
    if self.pushed then
      self.pushed:Show()
    end
  end)
  settingsButton:SetScript("OnMouseUp", function(self)
    if self.pushed then
      self.pushed:Hide()
    end
  end)
  settingsButton:SetScript("OnLeave", function(self)
    if self.pushed then
      self.pushed:Hide()
    end
  end)
  settingsButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(addon:T("OPTIONS_TOOLTIP"))
  end)
  settingsButton:HookScript("OnLeave", function()
    GameTooltip:Hide()
  end)
end

local function printHelp()
  DEFAULT_CHAT_FRAME:AddMessage("|cff33ffccGlobal Friedlist|r " .. addon:T("COMMANDS"))
  DEFAULT_CHAT_FRAME:AddMessage("/gfl add Name")
  DEFAULT_CHAT_FRAME:AddMessage("/gfl remove Name")
  DEFAULT_CHAT_FRAME:AddMessage("/gfl refresh")
  DEFAULT_CHAT_FRAME:AddMessage("/gfl import")
  DEFAULT_CHAT_FRAME:AddMessage("/gfl status")
  DEFAULT_CHAT_FRAME:AddMessage("/gfl mode addon")
  DEFAULT_CHAT_FRAME:AddMessage("/gfl mode blizzard")
end

function addon:WarnDungeonIgnore(entry)
  if not entry then
    return
  end

  local message = string.format(
    addon:T("DUNGEON_WARNING"),
    entry.name or UNKNOWN,
    entry.note and entry.note ~= "" and string.format(addon:T("DUNGEON_WARNING_NOTE"), entry.note) or "."
  )

  if RaidNotice_AddMessage and RaidWarningFrame then
    RaidNotice_AddMessage(RaidWarningFrame, message, ChatTypeInfo and ChatTypeInfo["RAID_WARNING"])
  end
  if DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Global Friedlist|r " .. message)
  end
  if PlaySound then
    PlaySound("RaidWarning")
  end
end

function addon:CheckDungeonIgnoreUnit(unit, seen)
  if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then
    return
  end

  local name = UnitName(unit)
  local key = keyForName(name or "")
  if key == "" or seen[key] then
    return
  end

  seen[key] = true
  local entry = self:FindDungeonIgnoreByKey(key)
  if entry and not self.dungeonIgnoreWarned[key] then
    self.dungeonIgnoreWarned[key] = true
    self:WarnDungeonIgnore(entry)
  end
end

function addon:CheckDungeonIgnoreGroup()
  if not DB or not DB.dungeonIgnores then
    return
  end

  self.dungeonIgnoreWarned = self.dungeonIgnoreWarned or {}
  local seen = {}

  self:CheckDungeonIgnoreUnit("player", seen)

  local raidCount = type(GetNumRaidMembers) == "function" and GetNumRaidMembers() or 0
  if raidCount and raidCount > 0 then
    for index = 1, raidCount do
      self:CheckDungeonIgnoreUnit("raid" .. index, seen)
    end
  else
    local partyCount = type(GetNumPartyMembers) == "function" and GetNumPartyMembers() or 0
    for index = 1, partyCount do
      self:CheckDungeonIgnoreUnit("party" .. index, seen)
    end
  end

  for key in pairs(self.dungeonIgnoreWarned) do
    if not seen[key] then
      self.dungeonIgnoreWarned[key] = nil
    end
  end
end

SLASH_GLOBALFRIEDLISTEPOCH1 = "/gfl"
SlashCmdList.GLOBALFRIEDLISTEPOCH = function(message)
  local command, rest = message:match("^(%S*)%s*(.-)$")
  command = command and command:lower() or ""
  rest = trim(rest or "")

  if command == "add" and rest ~= "" then
    local name = normalizeName(rest)
    local _, added, reason = addFriendByName(name, "")
    if reason == "exists" then
      DEFAULT_CHAT_FRAME:AddMessage("|cffff5555" .. string.format(addon:T("ALREADY_ADDED"), name) .. "|r")
    end
    return
  end

  if command == "remove" and rest ~= "" then
    local key = keyForName(rest)
    local _, index = findFriendByKey(key)
    if index then
      table.remove(DB.friends, index)
      if selectedKey == key then
        selectedKey = nil
      end
      refreshList()
    end
    return
  end

  if command == "refresh" then
    queueAllWho(true)
    refreshList()
    return
  end

  if command == "import" then
    local imported, totalSeen = importBlizzardFriends()
    queueAllWho(true)
    applyMode()
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ffccGlobal Friedlist|r " .. string.format(addon:T("IMPORT_RESULT"), imported, totalSeen, #DB.friends))
    return
  end

  if command == "status" then
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ffccGlobal Friedlist|r " .. string.format(addon:T("STATUS_MODE"), currentModeText()))
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ffccGlobal Friedlist|r " .. string.format(addon:T("STATUS_COUNTS"), GetNumFriends(), #DB.friends))
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ffccGlobal Friedlist|r " .. string.format(addon:T("STATUS_PRESENCE"), addon.Config.PRESENCE_CHANNEL, addon:GetPresenceHeartbeatSeconds(), addon:GetPresenceMissedHeartbeats()))
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ffccGlobal Friedlist|r " .. string.format(addon:T("STATUS_WHO"), isGflWhoEnabled() and addon:T("ACTIVE") or addon:T("INACTIVE")))
    return
  end

  if command == "mode" then
    local mode = rest:lower()
    if mode == "addon" then
      DB.config.useAddonList = true
      applyMode()
      DEFAULT_CHAT_FRAME:AddMessage("|cff33ffccGlobal Friedlist|r " .. string.format(addon:T("STATUS_MODE"), addon.Text.MODE_ADDON))
      return
    end

    if mode == "blizzard" then
      DB.config.useAddonList = false
      applyMode()
      DEFAULT_CHAT_FRAME:AddMessage("|cff33ffccGlobal Friedlist|r " .. string.format(addon:T("STATUS_MODE"), addon.Text.MODE_BLIZZARD))
      return
    end
  end

  printHelp()
end

local function onLogin()
  DB = addon:InitializeDB()
  hookButtons()
  hookSubTabs()
  hookMainTabs()
  createOptionsPanel()
  ensureSettingsButton()
  addon:SetupDungeonIgnoreUnitPopup()
  setupGflWhoHooks()

  hooksecurefunc("FriendsList_Update", refreshList)
  if type(IgnoreList_Update) == "function" then
    hooksecurefunc("IgnoreList_Update", refreshList)
  end
  addon:EnsurePresenceChannel()
  applyMode()
  suppressStartupSocialFrame()
  addon:CheckDungeonIgnoreGroup()
end

addon:SetScript("OnEvent", function(self, eventName, ...)
  local currentEvent = eventName or event
  local message = select(1, ...) or arg1
  local sender = select(2, ...) or arg2

  if currentEvent == "PLAYER_LOGIN" then
    onLogin()
  elseif currentEvent == "PLAYER_LOGOUT" then
    addon:SendPresenceMessage("BYE")
  elseif currentEvent == "CHAT_MSG_CHANNEL" then
    addon:HandlePresenceChannelMessage(message, sender)
  elseif currentEvent == "PARTY_MEMBERS_CHANGED" or currentEvent == "RAID_ROSTER_UPDATE" or currentEvent == "GROUP_ROSTER_UPDATE" then
    addon:CheckDungeonIgnoreGroup()
  elseif currentEvent == "FRIENDLIST_UPDATE" then
    importBlizzardFriends()
    syncBlizzardFriendState()
    if isAddonEnabled() then
      queueAllWho(false)
      refreshList()
    elseif type(FriendsList_Update) == "function" then
      FriendsList_Update()
    end
  elseif currentEvent == "WHO_LIST_UPDATE" then
    handleWhoResults()
  elseif currentEvent == "CHAT_MSG_WHISPER" then
    markFriendOnline(sender)
    refreshList()
  elseif currentEvent == "CHAT_MSG_WHISPER_INFORM" then
    markFriendOnline(sender)
    refreshList()
  elseif currentEvent == "CHAT_MSG_SYSTEM" then
    local onlineName = string.match(message or "", "^([^%s]+) has come online%.$")
    if onlineName then
      markFriendOnline(onlineName)
      refreshList()
      return
    end

    local offlineName = string.match(message or "", "^([^%s]+) has gone offline%.$")
    if offlineName then
      markFriendOfflineByName(offlineName)
      refreshList()
      return
    end

    local missingName = string.match(message or "", "No player named ([^ ]+) is currently playing%.")
    if missingName then
      if not shouldIgnoreWhoOffline(missingName) then
        markFriendOfflineByName(missingName)
      end
      refreshList()
    end
  end
end)

addon:SetScript("OnUpdate", function(_, elapsed)
  if (addon.forceSocialRefreshTicks or 0) > 0 then
    addon.forceSocialRefreshTicks = addon.forceSocialRefreshTicks - 1
    if type(refreshList) == "function" then
      refreshList()
    end
  end

  if (addon.startupSocialCloseRemaining or 0) > 0 then
    addon.startupSocialCloseRemaining = addon.startupSocialCloseRemaining - elapsed
    addon.startupSocialCloseTicker = (addon.startupSocialCloseTicker or 0) - elapsed
    if addon.startupSocialCloseTicker <= 0 then
      addon.startupSocialCloseTicker = 0.25
      hideSocialFrame()
    end
  end

  presenceJoinTicker = presenceJoinTicker + elapsed
  if presenceJoinTicker >= 5 then
    presenceJoinTicker = 0
    addon:EnsurePresenceChannel()
  end

  presenceTicker = presenceTicker + elapsed
  if presenceTicker >= addon:GetPresenceHeartbeatSeconds() then
    presenceTicker = 0
    addon:EnsurePresenceChannel()
    addon:SendPresenceMessage("PING")
    if isAddonEnabled() and isFriendsTabSelected() then
      refreshList()
    end
  end

  presenceExpireTicker = presenceExpireTicker + elapsed
  if presenceExpireTicker >= 1 then
    presenceExpireTicker = 0
    addon:ExpirePresence()
  end

  ignoreFooterSuppressTicker = ignoreFooterSuppressTicker + elapsed
  if ignoreFooterSuppressTicker >= 0.25 then
    ignoreFooterSuppressTicker = 0
    if isAddonEnabled() and isIgnoreTabSelected() then
      setupIgnoreFooterSuppression()
      forceHideOriginalIgnoreFooterButtons()
    end
  end

  if ignoreRefreshRepeats > 0 then
    ignoreRefreshTicker = ignoreRefreshTicker - elapsed
    if ignoreRefreshTicker <= 0 then
      ignoreRefreshRepeats = ignoreRefreshRepeats - 1
      ignoreRefreshTicker = 0.15
      if isAddonEnabled() and isIgnoreTabSelected() then
        refreshList()
        forceHideOriginalIgnoreFooterButtons()
      end
    end
  end

  refreshTicker = refreshTicker + elapsed
  if refreshTicker < 2 then
    return
  end

  refreshTicker = 0

  if isAddonEnabled() and isFriendsTabSelected() then
    syncBlizzardFriendState()
    if pendingWhoKey then
      local friend = findFriendByKey(pendingWhoKey)
      if friend and friend.pendingSince and (time() - friend.pendingSince) >= addon.Config.WHO_TIMEOUT_SECONDS then
        pendingWhoKey = nil
        clearFriendPending(friend)
      end
    end
    if not pendingWhoKey then
      for _, friend in ipairs(DB.friends) do
        if friend.online and friend.needsDetails and not friend.pending then
          queueWho(friend.key, true)
          break
        end
      end
    end
    if #whoQueue == 0 then
      queueAllWho(false)
    end
    requestNextWho()
    refreshList()
  end
end)

addon:RegisterEvent("PLAYER_LOGIN")
addon:RegisterEvent("PLAYER_LOGOUT")
addon:RegisterEvent("FRIENDLIST_UPDATE")
addon:RegisterEvent("WHO_LIST_UPDATE")
addon:RegisterEvent("CHAT_MSG_WHISPER")
addon:RegisterEvent("CHAT_MSG_WHISPER_INFORM")
addon:RegisterEvent("CHAT_MSG_SYSTEM")
addon:RegisterEvent("CHAT_MSG_CHANNEL")
addon:RegisterEvent("PARTY_MEMBERS_CHANGED")
addon:RegisterEvent("RAID_ROSTER_UPDATE")
addon:RegisterEvent("GROUP_ROSTER_UPDATE")
