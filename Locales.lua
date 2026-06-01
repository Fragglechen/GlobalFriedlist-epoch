local addonName = ...
local addon = _G.GlobalFriedlistEpoch or CreateFrame("Frame", "GlobalFriedlistEpoch", UIParent)
_G.GlobalFriedlistEpoch = addon

addon.L = {
  enUS = {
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
  },
}

addon.L.enGB = addon.L.enUS
addon.L.deDE = {
  ADD_FRIEND = ADD_FRIEND or "Freund hinzufuegen",
  REMOVE = REMOVE or "Entfernen",
  SEND_MESSAGE = SEND_MESSAGE or "Nachricht senden",
  PARTY_INVITE = PARTY_INVITE or "Gruppe einladen",
  OFFLINE = FRIENDS_LIST_OFFLINE or "Offline",
  SAVE = SAVE or ACCEPT or "Speichern",
  CANCEL = CANCEL or "Abbrechen",
  NAME = NAME or "Name",
  NOTE = "Notiz",
  FRIENDS = FRIENDS or "Freunde",
  IGNORE = IGNORE or "Ignorieren",
  DUNGEON_IGNORE = "Dungeon Ignore",
  ADD_PLAYER = "Spieler hinzufuegen",
  REMOVE_FRIEND = "Freund entfernen",
  REMOVE_PLAYER = "Spieler entfernen",
  IGNORE_PLAYER = IGNORE_PLAYER or "Spieler ignorieren",
  DUNGEON_IGNORE_PLAYER = "Dungeon Ignore Player",
  MODE_ADDON = "Addon-Freundesliste",
  MODE_BLIZZARD = "Blizzard-Freundesliste",
  NO_GLOBAL_FRIENDS = "Keine globalen Freunde hinterlegt.",
  NO_NOTE = "Keine Notiz",
  ONLINE = "Online",
  OFFLINE_SINCE = "Offline seit %s",
  OFFLINE_SINCE_NOTE = "Offline seit %s - %s",
  LAST_SEEN = "Zuletzt gesehen: %s",
  LEFT_CLICK_HINT = "Linksklick: auswaehlen / fluestern",
  RIGHT_CLICK_HINT = "Rechtsklick: Menue",
  EDIT_FRIEND = "Freund bearbeiten",
  ENTER_NAME = "Bitte einen Namen eingeben.",
  FRIEND_EXISTS = "Dieser Freund ist bereits eingetragen.",
  ALREADY_ADDED = "Bereits eingetragen: %s",
  IMPORT_RESULT = "Import: %d neu, %d aus Blizzard gelesen, %d in Addon-Liste.",
  STATUS_MODE = "Modus: %s",
  STATUS_COUNTS = "Blizzard-Freunde: %d, Addon-Freunde: %d",
  STATUS_PRESENCE = "Presence: Channel %s, Heartbeat %ds, Offline nach %d verpassten Heartbeats.",
  STATUS_WHO = "GFL /who: %s",
  ACTIVE = "aktiv",
  INACTIVE = "inaktiv",
  COMMANDS = "Befehle:",
  WHO_CONFIRM_TITLE = "Global Friend List /who aktivieren",
  WHO_CONFIRM_TEXT = "Die /who Funktion ueber Global Friedlist zeigt nicht alle Spieler an, sondern nur Spieler, die ebenfalls das Addon nutzen und verwertbare Daten ueber den GFL Channel liefern.",
  WHO_OPTION = "/who ueber Global Friedlist ausfuehren",
  ADDON_OPTION = "Addon-Freundesliste aktivieren",
  IMPORT_BUTTON = "Blizzard-Freunde uebernehmen",
  OPTIONS_SUBTITLE = "Hier schaltest du zwischen Addon- und Blizzard-Freundesliste um.",
  PRESENCE_TITLE = "GFL Presence Channel",
  HEARTBEAT_SECONDS = "Heartbeat Sekunden",
  MISSED_HEARTBEATS = "Verpasste Heartbeats bis offline",
  ACTIVE_MODE = "Aktiver Modus: %s",
  OPTIONS_TOOLTIP = "Global Friedlist Optionen",
  DUNGEON_WARNING = "%s steht auf deiner Dungeon Ignore Liste%s",
  DUNGEON_WARNING_NOTE = ": %s",
  REPORT_UNAVAILABLE = "Report-Funktion ist in diesem Client nicht verfuegbar.",
  WHO_PLAYERS_FOUND = "%d Spieler gefunden",
  WHO_RESULT_LINE = "%s: Level %s %s - %s",
}

addon.L.frFR = {
  ADD_FRIEND = "Ajouter ami", REMOVE = "Retirer", SEND_MESSAGE = "Envoyer message", PARTY_INVITE = "Inviter groupe", OFFLINE = "Hors ligne", SAVE = "Enregistrer", CANCEL = "Annuler", NAME = "Nom", NOTE = "Note", FRIENDS = "Amis", IGNORE = "Ignore", DUNGEON_IGNORE = "Ignore donjon", ADD_PLAYER = "Ajouter joueur", REMOVE_PLAYER = "Retirer joueur", IGNORE_PLAYER = "Ignorer joueur", DUNGEON_IGNORE_PLAYER = "Ignorer joueur en donjon", MODE_ADDON = "Liste d'amis addon", MODE_BLIZZARD = "Liste d'amis Blizzard", NO_GLOBAL_FRIENDS = "Aucun ami global ajoute.", NO_NOTE = "Aucune note", ONLINE = "En ligne", OFFLINE_SINCE = "Hors ligne depuis %s", OFFLINE_SINCE_NOTE = "Hors ligne depuis %s - %s", LAST_SEEN = "Vu pour la derniere fois : %s", LEFT_CLICK_HINT = "Clic gauche : selectionner / chuchoter", RIGHT_CLICK_HINT = "Clic droit : menu", EDIT_FRIEND = "Modifier ami", ENTER_NAME = "Veuillez entrer un nom.", FRIEND_EXISTS = "Cet ami est deja ajoute.", ALREADY_ADDED = "Deja ajoute : %s", IMPORT_RESULT = "Import : %d nouveau(x), %d lus depuis Blizzard, %d dans la liste addon.", STATUS_MODE = "Mode : %s", STATUS_COUNTS = "Amis Blizzard : %d, amis addon : %d", STATUS_PRESENCE = "Presence : canal %s, heartbeat %ds, hors ligne apres %d heartbeats manques.", STATUS_WHO = "GFL /who : %s", ACTIVE = "actif", INACTIVE = "inactif", COMMANDS = "Commandes :", WHO_CONFIRM_TITLE = "Activer Global Friend List /who", WHO_CONFIRM_TEXT = "La fonction /who via Global Friedlist n'affiche pas tous les joueurs, seulement ceux qui utilisent aussi l'addon et fournissent des donnees via le canal GFL.", WHO_OPTION = "/who via Global Friedlist", ADDON_OPTION = "Activer la liste d'amis addon", IMPORT_BUTTON = "Importer amis Blizzard", OPTIONS_SUBTITLE = "Permet de basculer entre la liste d'amis addon et Blizzard.", PRESENCE_TITLE = "Canal de presence GFL", HEARTBEAT_SECONDS = "Secondes heartbeat", MISSED_HEARTBEATS = "Heartbeats manques avant hors ligne", ACTIVE_MODE = "Mode actif : %s", OPTIONS_TOOLTIP = "Options Global Friedlist", DUNGEON_WARNING = "%s est sur votre liste Ignore donjon%s", DUNGEON_WARNING_NOTE = " : %s",
}
addon.L.esES = {
  ADD_FRIEND = "Anadir amigo", REMOVE = "Eliminar", SEND_MESSAGE = "Enviar mensaje", PARTY_INVITE = "Invitar grupo", OFFLINE = "Desconectado", SAVE = "Guardar", CANCEL = "Cancelar", NAME = "Nombre", NOTE = "Nota", FRIENDS = "Amigos", IGNORE = "Ignorar", DUNGEON_IGNORE = "Ignorar mazmorra", ADD_PLAYER = "Anadir jugador", REMOVE_PLAYER = "Eliminar jugador", IGNORE_PLAYER = "Ignorar jugador", DUNGEON_IGNORE_PLAYER = "Ignorar jugador en mazmorra", MODE_ADDON = "Lista de amigos del addon", MODE_BLIZZARD = "Lista de amigos de Blizzard", NO_GLOBAL_FRIENDS = "No hay amigos globales anadidos.", NO_NOTE = "Sin nota", ONLINE = "Conectado", OFFLINE_SINCE = "Desconectado desde %s", OFFLINE_SINCE_NOTE = "Desconectado desde %s - %s", LAST_SEEN = "Visto por ultima vez: %s", LEFT_CLICK_HINT = "Clic izquierdo: seleccionar / susurrar", RIGHT_CLICK_HINT = "Clic derecho: menu", EDIT_FRIEND = "Editar amigo", ENTER_NAME = "Introduce un nombre.", FRIEND_EXISTS = "Este amigo ya esta anadido.", ALREADY_ADDED = "Ya anadido: %s", IMPORT_RESULT = "Importar: %d nuevos, %d leidos de Blizzard, %d en la lista del addon.", STATUS_MODE = "Modo: %s", STATUS_COUNTS = "Amigos Blizzard: %d, amigos addon: %d", STATUS_PRESENCE = "Presence: canal %s, heartbeat %ds, desconectado tras %d heartbeats perdidos.", STATUS_WHO = "GFL /who: %s", ACTIVE = "activo", INACTIVE = "inactivo", COMMANDS = "Comandos:", WHO_CONFIRM_TITLE = "Activar Global Friend List /who", WHO_CONFIRM_TEXT = "La funcion /who via Global Friedlist no muestra todos los jugadores, solo los que tambien usan el addon y entregan datos por el canal GFL.", WHO_OPTION = "/who via Global Friedlist", ADDON_OPTION = "Activar lista de amigos del addon", IMPORT_BUTTON = "Importar amigos de Blizzard", OPTIONS_SUBTITLE = "Cambia entre la lista de amigos del addon y la de Blizzard.", PRESENCE_TITLE = "Canal Presence GFL", HEARTBEAT_SECONDS = "Segundos heartbeat", MISSED_HEARTBEATS = "Heartbeats perdidos hasta desconectar", ACTIVE_MODE = "Modo activo: %s", OPTIONS_TOOLTIP = "Opciones Global Friedlist", DUNGEON_WARNING = "%s esta en tu lista de Ignorar mazmorra%s", DUNGEON_WARNING_NOTE = ": %s",
}
addon.L.esMX = addon.L.esES
addon.L.ruRU = {
  ADD_FRIEND = "Добавить друга", REMOVE = "Удалить", SEND_MESSAGE = "Отправить сообщение", PARTY_INVITE = "Пригласить в группу", OFFLINE = "Не в сети", SAVE = "Сохранить", CANCEL = "Отмена", NAME = "Имя", NOTE = "Заметка", FRIENDS = "Друзья", IGNORE = "Игнор", DUNGEON_IGNORE = "Игнор подземелий", ADD_PLAYER = "Добавить игрока", REMOVE_PLAYER = "Удалить игрока", IGNORE_PLAYER = "Игнорировать игрока", DUNGEON_IGNORE_PLAYER = "Игнорировать в подземельях", MODE_ADDON = "Список друзей аддона", MODE_BLIZZARD = "Список друзей Blizzard", NO_GLOBAL_FRIENDS = "Глобальные друзья не добавлены.", NO_NOTE = "Нет заметки", ONLINE = "В сети", OFFLINE_SINCE = "Не в сети с %s", OFFLINE_SINCE_NOTE = "Не в сети с %s - %s", LAST_SEEN = "Последний раз: %s", LEFT_CLICK_HINT = "ЛКМ: выбрать / шепнуть", RIGHT_CLICK_HINT = "ПКМ: меню", EDIT_FRIEND = "Изменить друга", ENTER_NAME = "Введите имя.", FRIEND_EXISTS = "Этот друг уже добавлен.", ALREADY_ADDED = "Уже добавлен: %s", IMPORT_RESULT = "Импорт: %d новых, %d прочитано из Blizzard, %d в списке аддона.", STATUS_MODE = "Режим: %s", STATUS_COUNTS = "Друзья Blizzard: %d, друзья аддона: %d", STATUS_PRESENCE = "Presence: канал %s, heartbeat %dс, офлайн после %d пропущенных heartbeat.", STATUS_WHO = "GFL /who: %s", ACTIVE = "активен", INACTIVE = "неактивен", COMMANDS = "Команды:", WHO_CONFIRM_TITLE = "Включить Global Friend List /who", WHO_CONFIRM_TEXT = "Функция /who через Global Friedlist показывает не всех игроков, а только тех, кто тоже использует аддон и передает данные через канал GFL.", WHO_OPTION = "/who через Global Friedlist", ADDON_OPTION = "Включить список друзей аддона", IMPORT_BUTTON = "Импорт друзей Blizzard", OPTIONS_SUBTITLE = "Переключение между списком друзей аддона и Blizzard.", PRESENCE_TITLE = "Канал GFL Presence", HEARTBEAT_SECONDS = "Heartbeat, секунд", MISSED_HEARTBEATS = "Пропущено heartbeat до офлайна", ACTIVE_MODE = "Активный режим: %s", OPTIONS_TOOLTIP = "Настройки Global Friedlist", DUNGEON_WARNING = "%s находится в вашем списке игнора подземелий%s", DUNGEON_WARNING_NOTE = ": %s",
}
addon.L.zhCN = { ADD_FRIEND = "添加好友", REMOVE = "移除", SEND_MESSAGE = "发送消息", PARTY_INVITE = "邀请入队", OFFLINE = "离线", SAVE = "保存", CANCEL = "取消", NAME = "名字", NOTE = "备注", FRIENDS = "好友", IGNORE = "屏蔽", DUNGEON_IGNORE = "地下城屏蔽", ADD_PLAYER = "添加玩家", REMOVE_PLAYER = "移除玩家", IGNORE_PLAYER = "屏蔽玩家", DUNGEON_IGNORE_PLAYER = "地下城屏蔽玩家", MODE_ADDON = "插件好友列表", MODE_BLIZZARD = "暴雪好友列表", NO_GLOBAL_FRIENDS = "没有添加全局好友。", NO_NOTE = "无备注", ONLINE = "在线", OFFLINE_SINCE = "离线自 %s", OFFLINE_SINCE_NOTE = "离线自 %s - %s", LAST_SEEN = "最后在线：%s", LEFT_CLICK_HINT = "左键：选择 / 密语", RIGHT_CLICK_HINT = "右键：菜单", EDIT_FRIEND = "编辑好友", ENTER_NAME = "请输入名字。", FRIEND_EXISTS = "该好友已添加。", ALREADY_ADDED = "已添加：%s", IMPORT_RESULT = "导入：%d 个新增，读取 %d 个暴雪好友，插件列表共 %d 个。", STATUS_MODE = "模式：%s", STATUS_COUNTS = "暴雪好友：%d，插件好友：%d", STATUS_PRESENCE = "Presence：频道 %s，心跳 %d 秒，错过 %d 次后离线。", STATUS_WHO = "GFL /who：%s", ACTIVE = "启用", INACTIVE = "停用", COMMANDS = "命令：", WHO_CONFIRM_TITLE = "启用 Global Friend List /who", WHO_CONFIRM_TEXT = "Global Friedlist 的 /who 功能不会显示所有玩家，只显示同样使用插件并通过 GFL 频道提供可用数据的玩家。", WHO_OPTION = "通过 Global Friedlist 使用 /who", ADDON_OPTION = "启用插件好友列表", IMPORT_BUTTON = "导入暴雪好友", OPTIONS_SUBTITLE = "在插件好友列表和暴雪好友列表之间切换。", PRESENCE_TITLE = "GFL Presence 频道", HEARTBEAT_SECONDS = "心跳秒数", MISSED_HEARTBEATS = "错过心跳后离线", ACTIVE_MODE = "当前模式：%s", OPTIONS_TOOLTIP = "Global Friedlist 选项", DUNGEON_WARNING = "%s 在你的地下城屏蔽列表中%s", DUNGEON_WARNING_NOTE = "：%s" }
addon.L.zhTW = addon.L.zhCN
addon.L.koKR = { ADD_FRIEND = "친구 추가", REMOVE = "삭제", SEND_MESSAGE = "메시지 보내기", PARTY_INVITE = "파티 초대", OFFLINE = "오프라인", SAVE = "저장", CANCEL = "취소", NAME = "이름", NOTE = "메모", FRIENDS = "친구", IGNORE = "차단", DUNGEON_IGNORE = "던전 차단", ADD_PLAYER = "플레이어 추가", REMOVE_PLAYER = "플레이어 삭제", IGNORE_PLAYER = "플레이어 차단", DUNGEON_IGNORE_PLAYER = "던전 차단 플레이어", MODE_ADDON = "애드온 친구 목록", MODE_BLIZZARD = "Blizzard 친구 목록", NO_GLOBAL_FRIENDS = "전역 친구가 없습니다.", NO_NOTE = "메모 없음", ONLINE = "온라인", OFFLINE_SINCE = "%s부터 오프라인", OFFLINE_SINCE_NOTE = "%s부터 오프라인 - %s", LAST_SEEN = "마지막 접속: %s", LEFT_CLICK_HINT = "좌클릭: 선택 / 귓속말", RIGHT_CLICK_HINT = "우클릭: 메뉴", EDIT_FRIEND = "친구 편집", ENTER_NAME = "이름을 입력하세요.", FRIEND_EXISTS = "이미 추가된 친구입니다.", ALREADY_ADDED = "이미 추가됨: %s", IMPORT_RESULT = "가져오기: 새로 %d명, Blizzard에서 %d명 읽음, 애드온 목록 %d명.", STATUS_MODE = "모드: %s", STATUS_COUNTS = "Blizzard 친구: %d, 애드온 친구: %d", STATUS_PRESENCE = "Presence: 채널 %s, heartbeat %d초, %d회 누락 시 오프라인.", STATUS_WHO = "GFL /who: %s", ACTIVE = "활성", INACTIVE = "비활성", COMMANDS = "명령어:", WHO_CONFIRM_TITLE = "Global Friend List /who 활성화", WHO_CONFIRM_TEXT = "Global Friedlist의 /who 기능은 모든 플레이어가 아니라 애드온을 사용하고 GFL 채널로 데이터를 제공하는 플레이어만 표시합니다.", WHO_OPTION = "Global Friedlist로 /who 사용", ADDON_OPTION = "애드온 친구 목록 활성화", IMPORT_BUTTON = "Blizzard 친구 가져오기", OPTIONS_SUBTITLE = "애드온과 Blizzard 친구 목록을 전환합니다.", PRESENCE_TITLE = "GFL Presence 채널", HEARTBEAT_SECONDS = "Heartbeat 초", MISSED_HEARTBEATS = "오프라인까지 누락 heartbeat", ACTIVE_MODE = "현재 모드: %s", OPTIONS_TOOLTIP = "Global Friedlist 옵션", DUNGEON_WARNING = "%s|1은;는; 던전 차단 목록에 있습니다%s", DUNGEON_WARNING_NOTE = ": %s" }

addon.L.frFR.REPORT_UNAVAILABLE = "La fonction de signalement n'est pas disponible dans ce client."
addon.L.frFR.WHO_PLAYERS_FOUND = "%d joueur(s) trouve(s)"
addon.L.frFR.WHO_RESULT_LINE = "%s : Niveau %s %s - %s"
addon.L.esES.REPORT_UNAVAILABLE = "La funcion de reportar no esta disponible en este cliente."
addon.L.esES.WHO_PLAYERS_FOUND = "%d jugadores encontrados"
addon.L.esES.WHO_RESULT_LINE = "%s: Nivel %s %s - %s"
addon.L.esMX = addon.L.esES
addon.L.ruRU.REPORT_UNAVAILABLE = "Функция жалобы недоступна в этом клиенте."
addon.L.ruRU.WHO_PLAYERS_FOUND = "Найдено игроков: %d"
addon.L.ruRU.WHO_RESULT_LINE = "%s: Уровень %s %s - %s"
addon.L.zhCN.REPORT_UNAVAILABLE = "此客户端不支持举报功能。"
addon.L.zhCN.WHO_PLAYERS_FOUND = "找到 %d 名玩家"
addon.L.zhCN.WHO_RESULT_LINE = "%s：等级 %s %s - %s"
addon.L.zhTW = addon.L.zhCN
addon.L.koKR.REPORT_UNAVAILABLE = "이 클라이언트에서는 신고 기능을 사용할 수 없습니다."
addon.L.koKR.WHO_PLAYERS_FOUND = "%d명의 플레이어를 찾았습니다"
addon.L.koKR.WHO_RESULT_LINE = "%s: 레벨 %s %s - %s"

function addon:T(key)
  local locale = GetLocale and GetLocale() or "enUS"
  local table = self.L[locale] or self.L.enUS
  return table[key] or self.L.enUS[key] or key
end
