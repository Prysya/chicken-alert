--============================================================================
--  PrysyaChickenAlert
--  «Анонс петухов, которые начинают бить Орду»
--
--  Что делает:
--   * окно «кто бьёт / кого бьют» с HP (по боевому логу);
--   * список врагов-игроков рядом с HP (по неймплейтам);
--   * алерт + звук + вспышка по краям экрана, когда бьют вас или союзника;
--   * отдельная панель целей: клик по кнопке берёт врага в цель.
--
--  Клиент: World of Warcraft: Forever, Interface 16001.
--============================================================================

local addonName, ns = ...

local band   = (bit and bit.band) or (bit32 and bit32.band) or function() return 0 end
local format = string.format
local floor  = math.floor
local min    = math.min
local max    = math.max

--============================================================================
--  Флаги боевого лога
--============================================================================
local CL = {
	MINE           = COMBATLOG_OBJECT_AFFILIATION_MINE      or 0x00000001,
	PARTY          = COMBATLOG_OBJECT_AFFILIATION_PARTY     or 0x00000002,
	RAID           = COMBATLOG_OBJECT_AFFILIATION_RAID      or 0x00000004,
	FRIENDLY       = COMBATLOG_OBJECT_REACTION_FRIENDLY     or 0x00000010,
	HOSTILE        = COMBATLOG_OBJECT_REACTION_HOSTILE      or 0x00000040,
	CONTROL_PLAYER = COMBATLOG_OBJECT_CONTROL_PLAYER        or 0x00000100,
	TYPE_PLAYER    = COMBATLOG_OBJECT_TYPE_PLAYER           or 0x00000400,
	TYPE_PET       = COMBATLOG_OBJECT_TYPE_PET              or 0x00001000,
	TYPE_GUARDIAN  = COMBATLOG_OBJECT_TYPE_GUARDIAN         or 0x00002000,
}

local function has(flags, flag)
	return band(flags or 0, flag) ~= 0
end

--============================================================================
--  Мелкие утилиты
--============================================================================
local function IsSecret(value)
	if issecretvalue then
		local ok, secret = pcall(issecretvalue, value)
		if ok and secret then
			return true
		end
	end
	return false
end

local REALM = (GetRealmName and GetRealmName()) or ""

local function NameParts(unit)
	local name, second = UnitName(unit)
	if not name or IsSecret(name) then
		return nil
	end
	if second and (IsSecret(second) or second == "" or second == REALM) then
		second = nil
	end
	return name, second
end

local function ClassColor(classFile)
	if classFile then
		if C_ClassColor and C_ClassColor.GetClassColor then
			local c = C_ClassColor.GetClassColor(classFile)
			if c then
				return c.r, c.g, c.b
			end
		end
		local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
		if c then
			return c.r, c.g, c.b
		end
	end
	return 0.85, 0.85, 0.90
end

local function ClassHex(classFile)
	local r, g, b = ClassColor(classFile)
	return format("%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

local function Colorize(text, hex)
	return "|cff" .. hex .. tostring(text) .. "|r"
end

local S

local function FactionText(faction)
	if faction == "Alliance" then return S.alliance end
	if faction == "Horde" then return S.horde end
	return nil
end

--============================================================================
--  Локализация
--============================================================================
if GetLocale() == "ruRU" then
	S = {
		addon       = "PrysyaChickenAlert",
		title       = "CHICKEN ALERT",
		targets     = "ЦЕЛИ",
		attackYou   = "ПЕТУХ НАПАЛ НА ВАС",
		attackYouNeutral = "ВАС АТАКУЮТ",
		targeted    = "ВАС ВЗЯЛИ В ЦЕЛЬ",
		attackOtherHorde    = "ПЕТУХИ БЬЮТ ОРДУ",
		attackOtherAlliance = "ПЕТУХИ БЬЮТ АЛЬЯНС",
		attackOtherNeutral  = "РЯДОМ ИДЁТ PVP",
		quiet       = "Тишь да гладь",
		unknown     = "кто-то",
		you         = "Вы",
		levelShort  = "%d ур.",
		alliance    = "Альянс",
		horde       = "Орда",
		zoneFriendly  = "Своя территория",
		zoneContested = "Спорная территория",
		zoneHostile   = "Враждебная территория",
		zoneSanctuary = "Святилище",
		zoneArena     = "Арена",
		zoneCombat    = "Бой",
		zoneUnknown   = "Неизвестно",
		pvpOn       = "PvP: вкл",
		pvpOff      = "PvP: выкл",
		tipTarget   = "ЛКМ - взять в цель",
		tipNoTarget = "Целей нет",
		tipSeen     = "Замечен %d сек назад",
		hp          = "%d%% HP",
		guild       = "Гильдия",
		faction     = "Фракция",
		noNameplates = "Неймплейты врагов выключены. Включить: /chicken nameplates",
		locked      = "Рамки закреплены.",
		unlocked    = "Рамки разблокированы: перетащите мышью.",
		shown       = "Окно показано.",
		hidden      = "Окно скрыто.",
		barOn       = "Панель целей показана.",
		barOff      = "Панель целей скрыта.",
		sndAttack   = "Звук «вас атакуют»: %s",
		sndPvp      = "Звук «рядом PvP»: %s",
		on          = "вкл",
		off         = "выкл",
		resetDone   = "Позиции сброшены.",
		cleared     = "Список врагов очищен.",
		scanDone    = "Просканировано неймплейтов: %d, врагов: %d.",
		cvarDone    = "Дальность неймплейтов: %d.",
		cvarFail    = "Не удалось изменить дальность неймплейтов.",
		seriousOn   = "Заголовки без шуток.",
		funnyOn     = "Заголовки с шутками.",
		nameplatesOn   = "Неймплейты врагов включены.",
		nameplatesFail = "Не получилось: CVar нельзя менять в бою.",
		usageRange     = "Использование: /chicken range 60",
		commands       = "Команды:",
		resetCombat    = "Сброс позиции недоступен в бою.",
		welcome        = "Готово. /chicken - показать окно и подвинуть, /chicken options - настройки, /chicken help - команды.",
		optionsHint    = "Окно видно в открытом мире, в городах и инстансах скрыто. Позиция — перетаскиванием за шапку.",
		optShow        = "Показывать окно",
		optBar         = "Панель целей",
		optLock        = "Закрепить рамки",
		optMinimap     = "Иконка у миникарты",
		optMBB         = "Отдавать иконку в MinimapButtonButton (нужен /reload)",
		optSoundAttack = "Звук: вас атакуют",
		optSoundPvp    = "Звук: рядом идёт PvP",
		optSoundEnemy  = "Звук: рядом новый враг",
		optWarnTargeted  = "Предупреждать, когда вас берут в цель",
		optSoundTargeted = "Звук: вас взяли в цель",
		soundPick        = "Звук события",
		soundPickHint    = "Выберите звук из списка — он сразу проиграется.",
		soundPlay        = "Прослушать выбранный звук",
		soundSave        = "Сохранить выбранный звук",
		soundPlayShort   = "Плей",
		soundSaveShort   = "Сохранить",
		soundSaved       = "Звук сохранён.",
		secWindow        = "Окно",
		secWhere         = "Где показывать",
		secMinimap       = "Миникарта",
		secSounds        = "Звуки событий",
		secWarnings      = "Предупреждения",
		secAlert         = "Алерт",
		secTiming        = "Тайминги",
		secActions       = "Действия",
		secStats         = "Учёт",
		secAbout         = "О дополнении",
		optFlash       = "Красная вспышка при атаке",
		optFunny       = "Шуточные заголовки",
		optShowEmpty   = "Показывать окно, когда пусто",
		optInstances   = "Отключать в подземельях и на БГ",
		optHideCities  = "Не показывать в городах и святилищах",
		optAlwaysOpen  = "Показывать окно всегда в открытом мире",
		optHideEmpty   = "Скрывать, если врагов рядом нет",
		optKeep        = "Держать врага в списке, сек",
		optEventKeep   = "Держать стычку, сек",
		optAlertTime   = "Длительность алерта, сек",
		optTest        = "Проверить алерт",
		optNameplates  = "Включить неймплейты",
		optReset       = "Сбросить позиции",
		minimapOn      = "Иконка у миникарты показана.",
		minimapOff     = "Иконка у миникарты скрыта.",
		mmLeft         = "ЛКМ - показать/скрыть окно",
		mmRight        = "ПКМ - настройки",
		mmDrag         = "Перетащите, чтобы подвинуть",
		optionsMissing = "Не удалось открыть настройки. Используйте /chicken help.",
		pageGeneral    = "Общие",
		pageAlerts     = "Оповещения",
		pageBehavior   = "Поведение",
		fieldAuthor    = "Автор",
		fieldVersion   = "Версия",
		fieldInterface = "Интерфейс",
		addonNotes     = "Анонс петухов, которые начинают бить Орду: кто кого бьёт, HP, враги рядом и кнопки целей.",
		aboutHint      = "Настройки — в категориях слева: «Общие», «Оповещения», «Поведение».",
		optShowWindow  = "Показать окно",
		optClear       = "Очистить список",
		optMaxRows     = "Максимум строк в списке",
		pageStats      = "Статистика",
		optStats       = "Считать убийства и смерти",
		optStatsTooltip = "Показывать счёт в тултипе",
		optStatsReset  = "Сбросить статистику",
		statsPlayers   = "Известных игроков: %d",
		statsResetDone = "Статистика сброшена.",
		tipKills       = "Вы убили: %d",
		tipDeaths      = "Вас убивали: %d",
		tipTargeting   = "Взял вас в цель: %d сек назад",
		help = {
			"|cff8fd3ff/chicken|r - показать/скрыть окно",
			"|cff8fd3ff/chicken bar|r - показать/скрыть панель целей",
			"|cff8fd3ff/chicken lock|unlock|r - закрепить/разблокировать рамки",
			"|cff8fd3ff/chicken sound attack|pvp|r - звук атаки по вам / PvP рядом",
			"|cff8fd3ff/chicken test|r - проверить алерт на себе",
			"|cff8fd3ff/chicken nameplates|r - включить неймплейты врагов",
			"|cff8fd3ff/chicken range 60|r - дальность неймплейтов",
			"|cff8fd3ff/chicken scan|r - принудительное сканирование",
			"|cff8fd3ff/chicken debug|r - диагностика",
			"|cff8fd3ff/chicken reset|r - сбросить позиции",
			"|cff8fd3ff/chicken options|r - настройки аддона",
			"|cff8fd3ff/chicken minimap|r - иконка у миникарты",
			"|cff8fd3ff/chicken stats|r - счёт по цели/мышке",
			"|cff8fd3ff/chicken serious|funny|r - стиль заголовков",
		},
	}
else
	S = {
		addon       = "PrysyaChickenAlert",
		title       = "CHICKEN ALERT",
		targets     = "TARGETS",
		attackYou   = "A ROOSTER IS ATTACKING YOU",
		attackYouNeutral = "YOU ARE UNDER ATTACK",
		targeted    = "SOMEONE TARGETED YOU",
		attackOtherHorde    = "ROOSTERS ARE ATTACKING THE HORDE",
		attackOtherAlliance = "ROOSTERS ARE ATTACKING THE ALLIANCE",
		attackOtherNeutral  = "PVP IS HAPPENING NEARBY",
		quiet       = "All quiet",
		unknown     = "someone",
		you         = "You",
		levelShort  = "%d",
		alliance    = "Alliance",
		horde       = "Horde",
		zoneFriendly  = "Friendly territory",
		zoneContested = "Contested territory",
		zoneHostile   = "Hostile territory",
		zoneSanctuary = "Sanctuary",
		zoneArena     = "Arena",
		zoneCombat    = "Combat",
		zoneUnknown   = "Unknown",
		pvpOn       = "PvP: on",
		pvpOff      = "PvP: off",
		tipTarget   = "Click to target",
		tipNoTarget = "No targets",
		tipSeen     = "Seen %ds ago",
		hp          = "%d%% HP",
		guild       = "Guild",
		faction     = "Faction",
		noNameplates = "Enemy nameplates are off. Enable: /chicken nameplates",
		locked      = "Frames locked.",
		unlocked    = "Frames unlocked: drag with the mouse.",
		shown       = "Window shown.",
		hidden      = "Window hidden.",
		barOn       = "Target bar shown.",
		barOff      = "Target bar hidden.",
		sndAttack   = "Attack sound: %s",
		sndPvp      = "Nearby PvP sound: %s",
		on          = "on",
		off         = "off",
		resetDone   = "Positions reset.",
		cleared     = "Enemy list cleared.",
		scanDone    = "Nameplates scanned: %d, enemies: %d.",
		cvarDone    = "Nameplate distance: %d.",
		cvarFail    = "Could not change the nameplate distance.",
		seriousOn   = "Serious titles.",
		funnyOn   = "Funny titles.",
		nameplatesOn   = "Enemy nameplates enabled.",
		nameplatesFail = "Failed: CVars cannot be changed in combat.",
		usageRange     = "Usage: /chicken range 60",
		commands       = "Commands:",
		resetCombat    = "Cannot reset positions in combat.",
		welcome        = "Ready. /chicken shows the window so you can move it, /chicken options for settings, /chicken help for commands.",
		optionsHint    = "The window is shown in the open world and hidden in cities and instances. Drag it by the header.",
		optShow        = "Show the window",
		optBar         = "Target bar",
		optLock        = "Lock frames",
		optMinimap     = "Minimap icon",
		optMBB         = "Hand the icon to MinimapButtonButton (needs /reload)",
		optSoundAttack = "Sound: you are attacked",
		optSoundPvp    = "Sound: nearby PvP",
		optSoundEnemy  = "Sound: new enemy nearby",
		optWarnTargeted  = "Warn when someone targets you",
		optSoundTargeted = "Sound: someone targeted you",
		soundPick        = "Event sound",
		soundPickHint    = "Pick a sound from the list; it plays immediately.",
		soundPlay        = "Play the selected sound",
		soundSave        = "Save the selected sound",
		soundPlayShort   = "Play",
		soundSaveShort   = "Save",
		soundSaved       = "Sound saved.",
		secWindow        = "Window",
		secWhere         = "Where to show",
		secMinimap       = "Minimap",
		secSounds        = "Event sounds",
		secWarnings      = "Warnings",
		secAlert         = "Alert",
		secTiming        = "Timings",
		secActions       = "Actions",
		secStats         = "Tracking",
		secAbout         = "About",
		optFlash       = "Red screen flash on attack",
		optFunny       = "Funny titles",
		optShowEmpty   = "Show the window when empty",
		optInstances   = "Disable in dungeons and battlegrounds",
		optHideCities  = "Hide in cities and sanctuaries",
		optAlwaysOpen  = "Always show the window in the open world",
		optHideEmpty   = "Hide when no enemies are nearby",
		optKeep        = "Keep enemies in the list, sec",
		optEventKeep   = "Keep the fight shown, sec",
		optAlertTime   = "Alert duration, sec",
		optTest        = "Test the alert",
		optNameplates  = "Enable nameplates",
		optReset       = "Reset positions",
		minimapOn      = "Minimap icon shown.",
		minimapOff     = "Minimap icon hidden.",
		mmLeft         = "Left click - show/hide the window",
		mmRight        = "Right click - settings",
		mmDrag         = "Drag to move it",
		optionsMissing = "Could not open the settings. Use /chicken help.",
		pageGeneral    = "General",
		pageAlerts     = "Alerts",
		pageBehavior   = "Behavior",
		fieldAuthor    = "Author",
		fieldVersion   = "Version",
		fieldInterface = "Interface",
		addonNotes     = "Announces the roosters that start hitting the Horde: who fights whom, HP, nearby enemies and target buttons.",
		aboutHint      = "Settings are grouped into the categories on the left: General, Alerts, Behavior.",
		optShowWindow  = "Show the window",
		optClear       = "Clear the list",
		optMaxRows     = "Max rows in the list",
		pageStats      = "Statistics",
		optStats       = "Count kills and deaths",
		optStatsTooltip = "Show the score in tooltips",
		optStatsReset  = "Reset statistics",
		statsPlayers   = "Known players: %d",
		statsResetDone = "Statistics reset.",
		tipKills       = "You killed: %d",
		tipDeaths      = "They killed you: %d",
		tipTargeting   = "Targeted you %ds ago",
		help = {
			"|cff8fd3ff/chicken|r - show/hide the window",
			"|cff8fd3ff/chicken bar|r - show/hide the target bar",
			"|cff8fd3ff/chicken lock|unlock|r - lock/unlock the frames",
			"|cff8fd3ff/chicken sound attack|pvp|r - attack / nearby PvP sound",
			"|cff8fd3ff/chicken test|r - test the alert on yourself",
			"|cff8fd3ff/chicken nameplates|r - enable enemy nameplates",
			"|cff8fd3ff/chicken range 60|r - nameplate distance",
			"|cff8fd3ff/chicken scan|r - force a scan",
			"|cff8fd3ff/chicken debug|r - diagnostics",
			"|cff8fd3ff/chicken reset|r - reset positions",
			"|cff8fd3ff/chicken options|r - addon settings",
			"|cff8fd3ff/chicken minimap|r - minimap icon",
			"|cff8fd3ff/chicken stats|r - score for the target/mouseover",
			"|cff8fd3ff/chicken serious|funny|r - title style",
		},
	}
end

--============================================================================
--  Настройки
--============================================================================
local defaults = {
	locked          = false,
	shown           = true,
	targetBar       = true,
	showEmpty       = false,
	hideInInstances = true,
	hideInCities    = true,
	hideWhenEmpty   = true,
	alwaysOpen      = true,
	alertAllies     = true,
	warnTargeted    = true,
	keep            = 12,   -- сколько секунд держать врага без неймплейта
	eventKeep       = 20,   -- сколько секунд держать последнюю стычку
	maxRows         = 5,
	alertDuration   = 4,
	flash           = true,
	funny           = true,
	welcomed        = false,
	debug           = false,
	stats           = true,
	statsTooltip    = true,
	players         = {},
	minimap         = true,
	minimapAngle    = 0.45,
	sounds          = { attack = true, pvp = false, enemy = false, targeted = true },
	soundChoices    = {
		attack   = "RAID_WARNING",
		pvp      = "MAP_PING",
		enemy    = "MAP_PING",
		targeted = "RAID_WARNING",
	},
}

local db
local MY_GUID
local myName, mySurname

local function FillDefaults(src, dst)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			FillDefaults(v, dst[k])
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
end

local function InitDB()
	PrysyaChickenAlertDB = PrysyaChickenAlertDB or {}
	db = PrysyaChickenAlertDB
	FillDefaults(defaults, db)
	if type(db.pos) ~= "table" then db.pos = nil end
	if type(db.barPos) ~= "table" then db.barPos = nil end
	-- старые записи статистики по GUID (до перехода на имена) больше не нужны
	for key in pairs(db.players) do
		if type(key) == "string" and key:find("^Player%-") then
			db.players[key] = nil
		end
	end
end

local function Print(msg)
	if DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage("|cff8fd3ffPrysya|r |cffffd200ChickenAlert|r: " .. tostring(msg))
	end
end

--============================================================================
--  Зона / контент
--============================================================================
local zoneType = "unknown"
local ZONE_INFO = {
	friendly  = { S.zoneFriendly,  0.35, 0.85, 0.35 },
	contested = { S.zoneContested, 1.00, 0.65, 0.20 },
	hostile   = { S.zoneHostile,   1.00, 0.30, 0.25 },
	sanctuary = { S.zoneSanctuary, 0.40, 0.65, 1.00 },
	arena     = { S.zoneArena,     1.00, 0.30, 0.25 },
	combat    = { S.zoneCombat,    1.00, 0.30, 0.25 },
	pvp       = { S.zoneHostile,   1.00, 0.30, 0.25 },
	worldpvp  = { S.zoneHostile,   1.00, 0.30, 0.25 },
	unknown   = { S.zoneUnknown,   0.60, 0.60, 0.60 },
}

local function ReadZonePvP()
	local t
	if C_PvP and C_PvP.GetZonePVPInfo then
		local ok, value = pcall(C_PvP.GetZonePVPInfo)
		if ok then t = value end
	elseif GetZonePVPInfo then
		local ok, value = pcall(GetZonePVPInfo)
		if ok then t = value end
	end
	if type(t) ~= "string" or t == "" then
		t = "unknown"
	end
	return t
end

local function IsPvPZone(t)
	return t == "hostile" or t == "contested" or t == "combat" or t == "arena" or t == "pvp" or t == "worldpvp"
end

local function InInstance()
	local inInstance, instanceType = IsInInstance()
	return inInstance and instanceType or nil
end

local function DisabledContent()
	if not db or not db.hideInInstances then return false end
	local t = InInstance()
	return t == "pvp" or t == "arena" or t == "party" or t == "raid" or t == "scenario"
end

local function UpdateZone()
	zoneType = ReadZonePvP()
end

-- Город/святилище: там окно не нужно (как Spy, который выключается в санктуариях).
local function InCity()
	if IsResting then
		return IsResting() and true or false
	end
	return false
end

--============================================================================
--  Звук / вспышка
--============================================================================

-- Список выбираемых звуков для событий.
local SOUND_CHOICES = {
	{ key = "RAID_WARNING", label = "Тревога", file = "Sound\\Interface\\AlarmClockWarning3.ogg" },
	{ key = "MAP_PING", label = "Пинг", file = "Sound\\Interface\\MapPing.ogg" },
	{ key = "IG_MAINMENU_OPTION_CHECKBOX_ON", label = "Щелчок", file = "Sound\\Interface\\MapPing.ogg" },
	{ key = "IG_MAINMENU_OPTION_CHECKBOX_OFF", label = "Щелчок 2", file = "Sound\\Interface\\MapPing.ogg" },
	{ key = "IG_QUEST_LIST_COMPLETE", label = "Квест готов", file = "Sound\\Interface\\MapPing.ogg" },
	{ key = "IG_PLAYER_INVITE", label = "Приглашение", file = "Sound\\Interface\\MapPing.ogg" },
	{ key = "LFG_REWARDS", label = "LFG", file = "Sound\\Interface\\MapPing.ogg" },
	{ key = "RAID_BOSS_EMOTE_WARNING", label = "Босс", file = "Sound\\Interface\\MapPing.ogg" },
	{ key = "IG_CHARACTER_INFO_OPEN", label = "Окно", file = "Sound\\Interface\\MapPing.ogg" },
}

local function SoundChoiceIndex(key)
	for i = 1, #SOUND_CHOICES do
		if SOUND_CHOICES[i].key == key then
			return i
		end
	end
	return 1
end

local function PlaySoundKey(key)
	local choice = SOUND_CHOICES[SoundChoiceIndex(key)]
	if not choice then return end
	if SOUNDKIT and SOUNDKIT[choice.key] then
		if pcall(PlaySound, SOUNDKIT[choice.key]) then
			return
		end
	end
	if PlaySoundFile and choice.file then
		pcall(PlaySoundFile, choice.file, "SFX")
	end
end

local function PlaySoundChoice(which)
	local key = db and db.soundChoices and db.soundChoices[which]
	PlaySoundKey(key)
end

local flashFrame
local flashAlpha = 0

local function BuildFlash()
	flashFrame = CreateFrame("Frame", nil, UIParent)
	flashFrame:SetAllPoints(UIParent)
	flashFrame:SetFrameStrata("FULLSCREEN_DIALOG")
	flashFrame:EnableMouse(false)
	flashFrame:SetAlpha(0)
	flashFrame:Hide()

	local tex = {}
	for i = 1, 4 do
		local t = flashFrame:CreateTexture(nil, "OVERLAY")
		t:SetColorTexture(0.85, 0.08, 0.06, 1)
		tex[i] = t
	end
	tex[1]:SetPoint("TOPLEFT", 0, 0)
	tex[1]:SetPoint("TOPRIGHT", 0, 0)
	tex[2]:SetPoint("BOTTOMLEFT", 0, 0)
	tex[2]:SetPoint("BOTTOMRIGHT", 0, 0)
	tex[3]:SetPoint("TOPLEFT", 0, 0)
	tex[3]:SetPoint("BOTTOMLEFT", 0, 0)
	tex[4]:SetPoint("TOPRIGHT", 0, 0)
	tex[4]:SetPoint("BOTTOMRIGHT", 0, 0)
	flashFrame.edges = tex

	flashFrame:SetScript("OnUpdate", function(self, elapsed)
		flashAlpha = flashAlpha - elapsed * 1.15
		if flashAlpha <= 0 then
			flashAlpha = 0
			self:SetAlpha(0)
			self:Hide()
		else
			self:SetAlpha(flashAlpha)
		end
	end)
end

local function ResizeFlash()
	if not flashFrame then return end
	local h = UIParent:GetHeight()
	local w = UIParent:GetWidth()
	local edgeH = max(60, h * 0.16)
	local edgeW = max(50, w * 0.10)
	local t = flashFrame.edges
	t[1]:SetHeight(edgeH)
	t[2]:SetHeight(edgeH)
	t[3]:SetWidth(edgeW)
	t[4]:SetWidth(edgeW)
end

local function StartFlash()
	if not db.flash or not flashFrame then return end
	ResizeFlash()
	flashAlpha = 0.40
	flashFrame:SetAlpha(flashAlpha)
	flashFrame:Show()
end

--============================================================================
--  Состояние
--============================================================================
local enemies = {}          -- [guid] = запись о враге
local currentEvent          -- последняя стычка из боевого лога
local state = { lastSignal = 0 }

local function NewEnemy(at)
	return {
		first  = at,
		seen   = at,
		infoAt = 0,
	}
end

-- GUID → юнит и GUID → имя: на Forever GUID неймплейта может быть «секретным»,
-- поэтому учёт врагов идёт по юниту/имени, как в Spy.
local guidToUnit = {}
local knownNames = {}

local function RefreshEnemyInfo(entry, unit, now, force)
	if not force and now - (entry.infoAt or 0) < 2 then return end
	entry.infoAt = now

	local name, surname = NameParts(unit)
	if name then
		entry.name = name
		if surname then entry.surname = surname end
		entry.displayName = entry.name .. (entry.surname and (" " .. entry.surname) or "")
	end

	local localizedClass, classFile = UnitClass(unit)
	if classFile and not IsSecret(classFile) then
		entry.className = localizedClass
		entry.classFile = classFile
	end

	local level = (UnitEffectiveLevel and UnitEffectiveLevel(unit)) or UnitLevel(unit)
	if level and not IsSecret(level) and type(level) == "number" and level > 0 then
		entry.level = level
	end

	local ok, guild = pcall(GetGuildInfo, unit)
	if ok and guild and not IsSecret(guild) then
		entry.guild = guild
	end

	local faction = UnitFactionGroup(unit)
	if faction and not IsSecret(faction) then
		entry.faction = faction
	end
end

local plateUnits = {}

-- объявлено заранее: используется из скана неймплейтов
local ShowBanner

local function NameKeyFor(name, surname)
	if not name or name == "" then return nil end
	return "n:" .. (surname and (name .. "-" .. surname) or name)
end

local function ScanUnit(unit, now)
	if not unit then return end
	if not (UnitIsPlayer(unit) and UnitIsEnemy("player", unit)) then return end

	local name, surname = NameParts(unit)
	if not name then return end

	local key = NameKeyFor(name, surname)
	if not key then return end

	local dead = UnitIsDeadOrGhost(unit)
	local entry = enemies[key]

	if not entry and not dead then
		entry = NewEnemy(now)
		entry.name = name
		entry.surname = surname
		entry.displayName = name .. (surname and (" " .. surname) or "")
		enemies[key] = entry
		RefreshEnemyInfo(entry, unit, now, true)
		if db.sounds.enemy and IsPvPZone(zoneType) then
			PlaySoundChoice("enemy")
		end
		if db.debug then
			Print(format("нашёл: %s | юнит %s | класс %s | ур. %s",
				entry.displayName, unit, tostring(entry.className or "?"), tostring(entry.level or "?")))
		end

		-- если была запись из лога по одному имени — убираем дубль
		for k, e in pairs(enemies) do
			if k ~= key and e.name == name and not e.surname then
				enemies[k] = nil
			end
		end
	end

	if entry then
		local isPlate = unit:find("^nameplate%d+$") ~= nil
		if isPlate or not entry.unit or not UnitExists(entry.unit) then
			entry.unit = unit
		end
		entry.seen = now
		if not entry.name then
			entry.name = name
			entry.surname = surname
			entry.displayName = name .. (surname and (" " .. surname) or "")
		end
		if dead then
			entry.deadAt = entry.deadAt or now
		else
			entry.deadAt = nil
			entry.killCounted = nil
		end
		RefreshEnemyInfo(entry, unit, now, false)

		local guid = UnitGUID(unit)
		if guid and not IsSecret(guid) then
			guidToUnit[guid] = unit
			knownNames[guid] = { name, surname }
		end

		-- враг взял нас в цель?
		local targetUnit = unit .. "target"
		local okTarget, targetingMe = pcall(UnitIsUnit, targetUnit, "player")
		if okTarget and not IsSecret(targetingMe) and targetingMe then
			entry.targetingMe = now

			-- для окна «кто бьёт / кого бьют»: враг, который взял вас в цель
			if not currentEvent or currentEvent.srcKey ~= key or (now - currentEvent.at) > 3 then
				currentEvent = {
					srcGUID    = nil,
					srcUnit    = unit,
					srcKey     = key,
					srcDisplay = entry.displayName,
					srcClass   = entry.classFile,
					srcLevel   = entry.level,
					srcFaction = entry.faction,
					dstGUID    = MY_GUID,
					dstDisplay = S.you,
					mine       = true,
					at         = now,
				}
				state.lastSignal = now
			end

			if db.warnTargeted ~= false and now - (entry.warnedAt or 0) > 12 then
				entry.warnedAt = now
				local sub = (entry.level and entry.level > 0) and format(S.levelShort, entry.level) or ""
				ShowBanner("targeted", entry.displayName, sub, entry.classFile)
				if db.sounds.targeted ~= false then
					PlaySoundChoice("targeted")
				end
			end
		elseif okTarget then
			-- враг целится в другого игрока нашей фракции -> рядом идёт PvP
			local okP, targetIsPlayer = pcall(UnitIsPlayer, targetUnit)
			if okP and not IsSecret(targetIsPlayer) and targetIsPlayer then
				local okF, targetFriendly = pcall(UnitIsFriend, "player", targetUnit)
				if okF and not IsSecret(targetFriendly) and targetFriendly then
					-- оба должны быть в бою, иначе это просто «смотрят друг на друга»
					local okE, enemyFighting = pcall(UnitAffectingCombat, unit)
					local okA, allyFighting = pcall(UnitAffectingCombat, targetUnit)
					if okE and okA and enemyFighting and allyFighting then
						local allyName = UnitName(targetUnit)
						if allyName and not IsSecret(allyName) and allyName ~= "" then
							if not currentEvent or currentEvent.srcKey ~= key or (now - currentEvent.at) > 5 then
								currentEvent = {
									srcGUID    = nil,
									srcUnit    = unit,
									srcKey     = key,
									srcDisplay = entry.displayName,
									srcClass   = entry.classFile,
									srcLevel   = entry.level,
									srcFaction = entry.faction,
									dstGUID    = nil,
									dstUnit    = targetUnit,
									dstDisplay = allyName,
									mine       = false,
									at         = now,
								}
								state.lastSignal = now
							end

							if now - (entry.pvpWarnedAt or 0) > 15 then
								entry.pvpWarnedAt = now
								ShowBanner("ally", entry.displayName,
									entry.displayName .. " -> " .. allyName, entry.classFile)
								if db.sounds.pvp then
									PlaySoundChoice("pvp")
								end
							end
						end
					end
				end
			end
		end

		-- килл по неймплейту: враг умер, когда был нашей целью
		if dead and not entry.killCounted then
			entry.killCounted = now
			local okT, same = pcall(UnitIsUnit, "target", unit)
			if okT and not IsSecret(same) and same and UnitAffectingCombat("player") then
				local statsKey = entry.surname and (entry.name .. "-" .. entry.surname) or entry.name
				local rec = db.players[statsKey]
				if not rec then
					rec = { kills = 0, deaths = 0, last = 0 }
					db.players[statsKey] = rec
				end
				rec.kills = (rec.kills or 0) + 1
				rec.last = now
			end
		end

		-- запись статистики 0/0, чтобы тултип работал сразу
		if db.players and entry.name then
			local statsKey = entry.surname and (entry.name .. "-" .. entry.surname) or entry.name
			local rec = db.players[statsKey]
			if not rec then
				rec = { kills = 0, deaths = 0, last = 0 }
				db.players[statsKey] = rec
			end
			rec.name = entry.name
			rec.surname = entry.surname
			rec.classFile = entry.classFile or rec.classFile
			rec.className = entry.className or rec.className
			rec.lastSeen = now
		end
	end
end

local function ScanNameplates(now)
	local done = {}

	local plates = C_NamePlate and C_NamePlate.GetNamePlates and C_NamePlate.GetNamePlates()
	if plates then
		for i = 1, #plates do
			local unit = plates[i] and plates[i].namePlateUnitToken
			if unit and not done[unit] then
				done[unit] = true
				ScanUnit(unit, now)
			end
		end
	end

	-- плашки, полученные из NAME_PLATE_UNIT_ADDED (как в Spy)
	for unit in pairs(plateUnits) do
		if not done[unit] then
			done[unit] = true
			if UnitExists(unit) then
				ScanUnit(unit, now)
			else
				plateUnits[unit] = nil
			end
		end
	end

	-- запасной путь: напрямую по токенам
	for i = 1, 40 do
		local unit = "nameplate" .. i
		if not done[unit] and UnitExists(unit) then
			done[unit] = true
			ScanUnit(unit, now)
		end
	end

	-- и текущая цель/фокус/мышь
	for _, unit in ipairs({ "target", "focus", "mouseover" }) do
		if not done[unit] and UnitExists(unit) then
			done[unit] = true
			ScanUnit(unit, now)
		end
	end
end

local function Prune(now)
	if not db then return end
	for key, entry in pairs(enemies) do
		local gone = now - (entry.seen or now)
		if entry.deadAt and now - entry.deadAt > 2 then
			enemies[key] = nil
		elseif gone > db.keep then
			enemies[key] = nil
		end
	end
	if currentEvent and now - currentEvent.at > (db.eventKeep + 30) then
		currentEvent = nil
	end
end

--============================================================================
--  Поиск юнита по GUID
--============================================================================
local function UnitForGUID(guid)
	if not guid or IsSecret(guid) then return nil end
	local function same(unit)
		local g = UnitGUID(unit)
		return g and not IsSecret(g) and g == guid
	end
	if same("player") then return "player" end
	local quick = { "target", "focus", "mouseover" }
	for i = 1, #quick do
		if same(quick[i]) then return quick[i] end
	end
	for i = 1, 4 do
		local unit = "party" .. i
		if same(unit) then return unit end
		if same(unit .. "pet") then return unit .. "pet" end
	end
	for i = 1, 40 do
		local unit = "raid" .. i
		if same(unit) then return unit end
		if same(unit .. "pet") then return unit .. "pet" end
	end
	local plates = C_NamePlate and C_NamePlate.GetNamePlates and C_NamePlate.GetNamePlates()
	if plates then
		for i = 1, #plates do
			local unit = plates[i].namePlateUnitToken
			if unit and same(unit) then return unit end
		end
	end
	return nil
end

local function ValidUnit(unit, guid)
	if not unit or not guid or IsSecret(guid) then return nil end
	local g = UnitGUID(unit)
	if g and not IsSecret(g) and g == guid then
		return unit
	end
	return nil
end

local function HealthPercent(unit)
	if not unit or not UnitExists(unit) then return nil end
	local hp, maxhp = UnitHealth(unit), UnitHealthMax(unit)
	if IsSecret(hp) or IsSecret(maxhp) then return nil end
	if type(hp) ~= "number" or type(maxhp) ~= "number" or maxhp <= 0 then return nil end
	return hp / maxhp
end

--============================================================================
--  Статистика: убийства / смерти по игрокам (подход как в Spy)
--============================================================================
local lastAttackerGUID, lastAttackerAt = nil, 0
local lastKillGUID, lastKillAt = nil, 0
local lastHitByMe = {}

local function NameKeyOf(name, surname)
	if not name or name == "" then return nil end
	if surname and surname ~= "" then return name .. "-" .. surname end
	return name
end

local function PlayerRecord(name, surname)
	if not db then return nil end
	local key = NameKeyOf(name, surname)
	if not key then return nil end
	local rec = db.players[key]
	if not rec then
		rec = { kills = 0, deaths = 0, last = 0, name = name, surname = surname }
		db.players[key] = rec
	end
	return rec
end

local function FillPlayerRecord(entry)
	if not entry or not entry.name then return nil end
	local rec = PlayerRecord(entry.name, entry.surname)
	if rec then
		rec.classFile = entry.classFile or rec.classFile
		rec.className = entry.className or rec.className
	end
	return rec
end

-- Запись по GUID: GUID может быть «секретным», тогда ищем по известному имени.
local function RecordForGUID(guid)
	if not guid or IsSecret(guid) then return nil end
	local unit = guidToUnit[guid]
	if unit and enemies[unit] then
		return FillPlayerRecord(enemies[unit])
	end
	local known = knownNames[guid]
	if known then
		return PlayerRecord(known[1], known[2])
	end
	if GetPlayerInfoByGUID then
		local ok, _, _, _, _, _, name, realm = pcall(GetPlayerInfoByGUID, guid)
		if ok and name and not IsSecret(name) and name ~= "" then
			if realm == "" or realm == REALM then realm = nil end
			return PlayerRecord(name, realm)
		end
	end
	return nil
end

local function PrunePlayers()
	if not db or not db.players then return end
	local count = 0
	for _ in pairs(db.players) do count = count + 1 end
	if count <= 800 then return end

	local list = {}
	for key, rec in pairs(db.players) do
		list[#list + 1] = { key = key, last = rec.last or 0 }
	end
	table.sort(list, function(a, b) return a.last < b.last end)
	for i = 1, min(200, #list) do
		db.players[list[i].key] = nil
	end
end

-- Кто нанёс последний удар по нам (из C_DeathRecap).
-- Возвращает guid и признак того, что recap вообще был доступен.
local function RecapKillerGUID()
	if not (C_DeathRecap and C_DeathRecap.GetRecapEvents) then return nil, false end
	local ok, events = pcall(C_DeathRecap.GetRecapEvents)
	if not ok or type(events) ~= "table" then return nil, false end
	local first = events[1]
	if type(first) ~= "table" then return nil, false end

	local guid = first.sourceGUID
	if IsSecret(guid) or type(guid) ~= "string" or not guid:find("^Player%-") then
		return nil, true
	end
	local stamp = first.timestamp
	if type(stamp) == "number" and stamp > 1000000000 and time and math.abs(time() - stamp) > 60 then
		return nil, false
	end
	return guid, true
end

local function OnPlayerDead()
	if not db or db.stats == false then return end
	if DisabledContent() then return end

	local attempt = 0
	local function resolve()
		attempt = attempt + 1
		local guid, hadRecap = RecapKillerGUID()
		if not guid and not hadRecap and attempt < 3 then
			if C_Timer and C_Timer.After then
				C_Timer.After(1.2, resolve)
			end
			return
		end
		if not guid and not hadRecap and lastAttackerGUID and (GetTime() - lastAttackerAt) < 20 then
			guid = lastAttackerGUID
		end
		if not guid then return end

		local rec = RecordForGUID(guid)
		if not rec then return end
		rec.deaths = (rec.deaths or 0) + 1
		rec.last = GetTime()
	end
	resolve()
end

-- Событие PARTY_KILL на Forever: (attackerGUID, targetGUID).
local function OnPartyKill(attackerGUID, targetGUID)
	if not db or db.stats == false then return end
	if DisabledContent() then return end
	if not attackerGUID or not targetGUID then return end
	if IsSecret(attackerGUID) or IsSecret(targetGUID) then return end

	attackerGUID, targetGUID = tostring(attackerGUID), tostring(targetGUID)
	local mine = attackerGUID == UnitGUID("player") or attackerGUID == UnitGUID("pet")
	if not mine then return end
	if not targetGUID:find("^Player%-") then return end

	local now = GetTime()
	if lastKillGUID == targetGUID and now - lastKillAt < 2 then return end
	lastKillGUID, lastKillAt = targetGUID, now

	local rec = RecordForGUID(targetGUID)
	if not rec then return end
	rec.kills = (rec.kills or 0) + 1
	rec.last = now
end

local statsTooltipHooked = false

local function AddStatsToTooltip(tooltip, data)
	if not db or db.statsTooltip == false then return end
	if not tooltip then return end

	local unit
	if data and data.unitToken then
		unit = data.unitToken
	end
	if not unit and tooltip.GetUnit then
		local _, u = tooltip:GetUnit()
		unit = u
	end
	if not unit or unit == "player" then return end
	local name, surname = NameParts(unit)
	local key = NameKeyOf(name, surname)
	local rec = key and db.players[key]
	if not rec then return end
	local kills, deaths = rec.kills or 0, rec.deaths or 0

	tooltip:AddLine(" ")
	tooltip:AddLine("Prysya Chicken Alert", 0.56, 0.83, 1.00)
	tooltip:AddLine(format(S.tipKills, kills), 0.45, 1.00, 0.45)
	tooltip:AddLine(format(S.tipDeaths, deaths), 1.00, 0.55, 0.55)
end

-- ставим хук сразу здесь, не из обработчика ADDON_LOADED
statsTooltipHooked = false

local function HookStatsTooltip()
	if statsTooltipHooked then return end

	-- современный путь (клиент 11.x/12.x): TooltipDataProcessor
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
		and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip, data)
			AddStatsToTooltip(tooltip, data)
		end)
		statsTooltipHooked = true
		return
	end

	-- запасной путь для старых клиентов
	if GameTooltip and GameTooltip.HookScript then
		pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", function(tooltip)
			AddStatsToTooltip(tooltip)
		end)
		statsTooltipHooked = true
	end
end

HookStatsTooltip()

--============================================================================
--  UI: рамка, шрифт
--============================================================================
local FONT_PATH = "Fonts\\FRIZQT__.TTF"
do
	local ok, path = pcall(function() return select(1, GameFontNormal:GetFont()) end)
	if ok and type(path) == "string" and path ~= "" then
		FONT_PATH = path
	end
end

local function SetFont(fontString, size, flags)
	if fontString:SetFont(FONT_PATH, size, flags or "") == false then
		fontString:SetFont("Fonts\\FRIZQT__.TTF", size, flags or "")
	end
end

local BT = _G.BackdropTemplateMixin and "BackdropTemplate" or nil
local SECURE_TEMPLATE = BT and "SecureActionButtonTemplate,BackdropTemplate" or "SecureActionButtonTemplate"

local function StyleBox(f, bgAlpha)
	if not f.SetBackdrop then return end
	f:SetBackdrop({
		bgFile   = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 1,
		insets   = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	f:SetBackdropColor(0.05, 0.05, 0.06, bgAlpha or 0.92)
	f:SetBackdropBorderColor(0.16, 0.16, 0.18, 1)
end

--============================================================================
--  UI: окно
--============================================================================
local frame
local SyncBarToFrame
local ROW_H   = 15
local MAX_ROWS = 5

local function UpdateHp(widget, unit)
	local pct = HealthPercent(unit)
	widget:SetValue(pct or 0)
	return pct
end

local function MakeChip(parent)
	local chip = CreateFrame("StatusBar", nil, parent, BT)
	chip:SetMinMaxValues(0, 1)
	chip:SetValue(0)
	chip:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	if chip.SetBackdrop then
		chip:SetBackdrop({
			bgFile   = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Buttons\\WHITE8X8",
			edgeSize = 1,
			insets   = { left = 1, right = 1, top = 1, bottom = 1 },
		})
		chip:SetBackdropColor(0.08, 0.08, 0.09, 1)
		chip:SetBackdropBorderColor(0.16, 0.16, 0.18, 1)
	end

	chip.name = chip:CreateFontString(nil, "OVERLAY")
	SetFont(chip.name, 11)
	chip.name:SetPoint("TOPLEFT", 5, -4)
	chip.name:SetPoint("TOPRIGHT", -5, -4)
	chip.name:SetJustifyH("LEFT")
	chip.name:SetWordWrap(false)

	chip.sub = chip:CreateFontString(nil, "OVERLAY")
	SetFont(chip.sub, 9)
	chip.sub:SetPoint("BOTTOMLEFT", 5, 3)
	chip.sub:SetPoint("BOTTOMRIGHT", -5, 3)
	chip.sub:SetJustifyH("LEFT")
	chip.sub:SetWordWrap(false)
	chip.sub:SetTextColor(0.72, 0.72, 0.78)

	-- без EnableMouse: плашки не должны перехватывать перетаскивание окна
	return chip
end

local function SetChip(chip, name, sub, classFile, unit, dim)
	local r, g, b = ClassColor(classFile)
	if dim then
		r, g, b = 0.45, 0.45, 0.50
	end
	chip:SetStatusBarColor(r, g, b, dim and 0.10 or 0.35)
	if chip.SetBackdropBorderColor then
		chip:SetBackdropBorderColor(r, g, b, dim and 0.35 or 0.9)
	end
	chip.name:SetText(name or "\226\128\148")
	chip.name:SetTextColor(r, g, b)
	chip.sub:SetText(sub or "")
	chip.entryName = tostring(name or "")
	chip.entryClass = classFile
	chip.unit = unit
	chip:SetValue(0)
	if unit then UpdateHp(chip, unit) end
end

local function ChipSub(level, faction)
	local parts = {}
	if level and level > 0 then parts[#parts + 1] = format(S.levelShort, level) end
	local f = FactionText(faction)
	if f then parts[#parts + 1] = f end
	return table.concat(parts, "  ")
end

local REL_CORNERS = {
	BOTTOMLEFT = { 0, 0 },
	BOTTOMRIGHT = { 1, 0 },
	TOPLEFT = { 0, 1 },
	TOPRIGHT = { 1, 1 },
	LEFT = { 0, 0.5 },
	RIGHT = { 1, 0.5 },
	TOP = { 0.5, 1 },
	BOTTOM = { 0.5, 0 },
	CENTER = { 0.5, 0.5 },
}

-- Нижний левый угол окна в координатах UIParent, без смешивания единиц масштаба.
local function FrameBottomLeft()
	local point, _, relPoint, x, y = frame:GetPoint(1)
	if not point then return nil, nil end

	local w, h = frame:GetWidth(), frame:GetHeight()
	local W, H = UIParent:GetWidth(), UIParent:GetHeight()
	local rel = REL_CORNERS[relPoint or point]
	if not rel then return nil, nil end

	local ax = rel[1] * W + (x or 0)
	local ay = rel[2] * H + (y or 0)

	if point == "BOTTOMLEFT" then return ax, ay end
	if point == "BOTTOMRIGHT" then return ax - w, ay end
	if point == "TOPLEFT" then return ax, ay - h end
	if point == "TOPRIGHT" then return ax - w, ay - h end
	if point == "LEFT" then return ax, ay - h / 2 end
	if point == "RIGHT" then return ax - w, ay - h / 2 end
	if point == "TOP" then return ax - w / 2, ay - h end
	if point == "BOTTOM" then return ax - w / 2, ay end
	return ax - w / 2, ay - h / 2
end

-- Верхний левый угол окна в координатах UIParent.
local function FrameTopLeft()
	local point, _, relPoint, x, y = frame:GetPoint(1)
	if not point then return nil, nil end

	local W, H = UIParent:GetWidth(), UIParent:GetHeight()
	if point == "TOPLEFT" then return x, H + y end
	if point == "TOPRIGHT" then return W + x - frame:GetWidth(), H + y end

	local left, bottom = FrameBottomLeft()
	if not left then return nil, nil end
	return left, bottom + (frame:GetHeight() or 0)
end

local function ApplyMainPos()
	if not frame then return end
	frame:ClearAllPoints()

	local p = db.pos
	if p and p.point == "TOPLEFT" then
		frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", p.x or 0, p.y or 0)
		return
	end

	-- старые сохранения не годятся: верхний край окна неподвижен, окно растёт вниз
	db.pos = nil
	local x = max(0, UIParent:GetWidth() / 2 + 100)
	local y = -300
	frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
	db.pos = { point = "TOPLEFT", relPoint = "TOPLEFT", x = x, y = y }
end

local function BuildFrame()
	frame = CreateFrame("Frame", "PrysyaChickenAlertFrame", UIParent, BT)
	frame:SetSize(238, 92)
	frame:SetFrameStrata("MEDIUM")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	-- клиент не должен сам сохранять и восстанавливать позицию (layout-local.txt)
	if frame.SetDontSavePosition then pcall(frame.SetDontSavePosition, frame, true) end
	if frame.SetUserPlaced then pcall(frame.SetUserPlaced, frame, false) end
	StyleBox(frame, 0.92)
	frame:SetScript("OnDragStart", function(self)
		if InCombatLockdown() then return end
		if db.locked then return end
		self.moving = true
		self:StartMoving()
	end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self.moving = false
		-- верхний край фиксируется, окно растёт вниз со списком
		local left, top = FrameTopLeft()
		if left then
			self:ClearAllPoints()
			self:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, top - UIParent:GetHeight())
			db.pos = { point = "TOPLEFT", relPoint = "TOPLEFT", x = left, y = top - UIParent:GetHeight() }
		end
		if SyncBarToFrame then SyncBarToFrame() end
	end)

	-- шапка
	local header = CreateFrame("Frame", nil, frame)
	header:SetPoint("TOPLEFT", 1, -1)
	header:SetPoint("TOPRIGHT", -1, -1)
	header:SetHeight(20)
	header.bg = header:CreateTexture(nil, "BACKGROUND")
	header.bg:SetAllPoints()
	header.bg:SetColorTexture(0.09, 0.09, 0.10, 0.95)

	frame.title = header:CreateFontString(nil, "ARTWORK")
	SetFont(frame.title, 10, "")
	frame.title:SetPoint("LEFT", 8, 0)
	frame.title:SetTextColor(0.85, 0.85, 0.88)
	frame.title:SetText(S.title)

	frame.count = header:CreateFontString(nil, "ARTWORK")
	SetFont(frame.count, 10, "")
	frame.count:SetPoint("RIGHT", -8, 0)
	frame.count:SetTextColor(0.35, 0.75, 1.00)

	-- пара
	local pair = CreateFrame("Frame", nil, frame)
	pair:SetPoint("TOPLEFT", 6, -26)
	pair:SetPoint("TOPRIGHT", -6, -26)
	pair:SetHeight(38)

	frame.src = MakeChip(pair)
	frame.src:SetSize(102, 38)
	frame.src:SetPoint("LEFT", 0, 0)

	frame.dst = MakeChip(pair)
	frame.dst:SetSize(102, 38)
	frame.dst:SetPoint("RIGHT", 0, 0)

	frame.vs = pair:CreateFontString(nil, "ARTWORK")
	SetFont(frame.vs, 9)
	frame.vs:SetPoint("CENTER", 0, 0)
	frame.vs:SetText("VS")
	frame.vs:SetTextColor(0.45, 0.45, 0.50)

	-- подвал
	frame.footer = frame:CreateFontString(nil, "ARTWORK")
	SetFont(frame.footer, 9)
	frame.footer:SetPoint("BOTTOMLEFT", 7, 6)
	frame.footer:SetPoint("BOTTOMRIGHT", -7, 6)
	frame.footer:SetJustifyH("LEFT")
	frame.footer:SetTextColor(0.55, 0.55, 0.60)
	frame.footer:SetWordWrap(false)

	-- пульс рамки
	local pulse = 0
	local wasPulsing = false
	frame.pulse = function(r, g, b)
		pulse = 1
		frame.pulseColor = { r, g, b }
	end
	frame:SetScript("OnUpdate", function(self, elapsed)
		if self.moving and SyncBarToFrame then
			SyncBarToFrame()
		end
		if pulse > 0 then
			wasPulsing = true
			pulse = max(0, pulse - elapsed * 1.4)
			local c = self.pulseColor or { 0.9, 0.5, 0.2 }
			if self.SetBackdropBorderColor then
				self:SetBackdropBorderColor(c[1], c[2], c[3], 0.25 + 0.75 * pulse)
			end
		elseif wasPulsing then
			wasPulsing = false
			if self.SetBackdropBorderColor then
				self:SetBackdropBorderColor(0.16, 0.16, 0.18, 1)
			end
		end
	end)

	ApplyMainPos()
	frame:SetShown(db.shown)
end

--============================================================================
--  UI: алерт
--============================================================================
local banner
local bannerHoldUntil = 0

local function BuildBanner()
	banner = CreateFrame("Frame", "PrysyaChickenAlertBanner", UIParent, BT)
	banner:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	banner:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
	banner:SetHeight(46)
	banner:SetFrameStrata("HIGH")
	banner:SetAlpha(0)
	banner:Hide()
	StyleBox(banner, 0.97)
	if banner.SetBackdropBorderColor then
		banner:SetBackdropBorderColor(0.70, 0.10, 0.08, 1)
	end

	banner.accent = banner:CreateTexture(nil, "ARTWORK")
	banner.accent:SetPoint("TOPLEFT", 1, -1)
	banner.accent:SetPoint("TOPRIGHT", -1, -1)
	banner.accent:SetHeight(2)
	banner.accent:SetColorTexture(0.85, 0.15, 0.10, 1)

	banner.title = banner:CreateFontString(nil, "OVERLAY")
	SetFont(banner.title, 10, "")
	banner.title:SetPoint("TOPLEFT", 9, -6)
	banner.title:SetTextColor(1.0, 0.35, 0.28)

	banner.main = banner:CreateFontString(nil, "OVERLAY")
	SetFont(banner.main, 13)
	banner.main:SetPoint("TOPLEFT", 9, -19)
	banner.main:SetPoint("TOPRIGHT", -9, -19)
	banner.main:SetJustifyH("LEFT")
	banner.main:SetWordWrap(false)

	banner.sub = banner:CreateFontString(nil, "OVERLAY")
	SetFont(banner.sub, 9)
	banner.sub:SetPoint("BOTTOMLEFT", 9, 4)
	banner.sub:SetPoint("BOTTOMRIGHT", -9, 4)
	banner.sub:SetJustifyH("LEFT")
	banner.sub:SetTextColor(0.75, 0.75, 0.80)
	banner.sub:SetWordWrap(false)

	banner:SetScript("OnUpdate", function(self, elapsed)
		local now = GetTime()
		if now < bannerHoldUntil then
			self:SetAlpha(min(1, self:GetAlpha() + elapsed * 8))
		else
			local a = self:GetAlpha() - elapsed * 2.5
			if a <= 0 then
				self:SetAlpha(0)
				self:Hide()
			else
				self:SetAlpha(a)
			end
		end
	end)
end

function ShowBanner(kind, main, sub, classFile)
	if not banner then return end
	if DisabledContent() then return end
	if kind == "targeted" then
		banner.title:SetText(S.targeted)
		banner.title:SetTextColor(1.0, 0.55, 0.15)
		if banner.SetBackdropBorderColor then
			banner:SetBackdropBorderColor(0.90, 0.45, 0.10, 1)
		end
		banner.accent:SetColorTexture(1.0, 0.55, 0.15, 1)
	elseif kind == "you" then
		banner.title:SetText(db.funny and S.attackYou or S.attackYouNeutral)
		banner.title:SetTextColor(1.0, 0.30, 0.22)
		if banner.SetBackdropBorderColor then
			banner:SetBackdropBorderColor(0.85, 0.12, 0.08, 1)
		end
		banner.accent:SetColorTexture(0.95, 0.15, 0.10, 1)
	else
		local faction = UnitFactionGroup("player")
		local title
		if not db.funny then
			title = S.attackOtherNeutral
		elseif faction == "Alliance" then
			title = S.attackOtherAlliance
		elseif faction == "Horde" then
			title = S.attackOtherHorde
		else
			title = S.attackOtherNeutral
		end
		banner.title:SetText(title)
		banner.title:SetTextColor(1.0, 0.65, 0.20)
		if banner.SetBackdropBorderColor then
			banner:SetBackdropBorderColor(0.75, 0.50, 0.10, 1)
		end
		banner.accent:SetColorTexture(0.95, 0.60, 0.15, 1)
	end

	local r, g, b = ClassColor(classFile)
	banner.main:SetText(main or "")
	banner.main:SetTextColor(r, g, b)
	banner.sub:SetText(sub or "")

	bannerHoldUntil = GetTime() + (db.alertDuration or 4)
	banner:SetAlpha(0)
	banner:Show()
end

--============================================================================
--  UI: панель целей
--============================================================================
local bar
local BAR_SLOTS = 8
local barDirty = false

local function TargetMacro(entry)
	if not entry then return "" end
	local first = entry.name
	local second = entry.surname
	if not first or first == "" then return "" end
	if not second or second == "" then
		return table.concat({
			"/cleartarget",
			"/targetexact " .. first,
			"/target [noexists] " .. first,
		}, "\n")
	end
	local full = first .. " " .. second
	return table.concat({
		"/cleartarget",
		"/targetexact " .. full,
		"/targetexact [noexists] " .. first .. "-" .. second,
		"/targetexact [noexists] " .. first,
		"/target [noexists] " .. full,
	}, "\n")
end

local function BuildTargetBar()
	bar = CreateFrame("Frame", "PrysyaChickenAlertTargetBar", UIParent, BT)
	bar:SetSize(226, BAR_SLOTS * ROW_H)
	bar:SetFrameStrata("MEDIUM")
	bar:SetFrameLevel((frame and frame:GetFrameLevel() or 1) + 5)
	bar:EnableMouse(false)

	bar.buttons = {}
	for i = 1, BAR_SLOTS do
		local btn = CreateFrame("Button", "PrysyaChickenAlertTarget" .. i, bar, SECURE_TEMPLATE)
		btn:SetSize(226, ROW_H)
		btn:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
		btn:EnableMouse(true)
		btn:RegisterForClicks("AnyDown", "AnyUp")
		btn:SetAttribute("type", "macro")
		btn:SetAttribute("type1", "macro")
		btn:SetAttribute("macrotext", "")
		btn.macro = ""

		btn.bg = btn:CreateTexture(nil, "BACKGROUND")
		btn.bg:SetAllPoints()
		btn.bg:SetColorTexture(0.10, 0.10, 0.11, 0.85)

		local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
		highlight:SetAllPoints()
		highlight:SetColorTexture(1, 1, 1, 0.10)

		btn.label = btn:CreateFontString(nil, "OVERLAY")
		SetFont(btn.label, 10)
		btn.label:SetPoint("LEFT", 4, 0)
		btn.label:SetWidth(146)
		btn.label:SetJustifyH("LEFT")
		btn.label:SetWordWrap(false)
		btn.label:SetTextColor(0.45, 0.45, 0.50)
		btn.label:SetText("\226\128\148")

		btn.right = btn:CreateFontString(nil, "OVERLAY")
		SetFont(btn.right, 9)
		btn.right:SetPoint("RIGHT", -4, 0)
		btn.right:SetTextColor(0.62, 0.62, 0.68)

		btn:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			local e = self.entry
			if e then
				GameTooltip:AddLine(e.displayName or e.name or "?", 1, 1, 1)
				GameTooltip:AddLine(S.tipTarget, 0.60, 0.85, 1.00)
				if e.className then
					local r, g, b = ClassColor(e.classFile)
					GameTooltip:AddLine(e.className, r, g, b)
				end
				if e.level then GameTooltip:AddLine(format(S.levelShort, e.level), 0.8, 0.8, 0.8) end
				if e.guild then GameTooltip:AddLine(e.guild, 0.5, 1.0, 0.5) end
				local f = FactionText(e.faction)
				if f then GameTooltip:AddLine(S.faction .. ": " .. f, 0.8, 0.8, 0.8) end

				local key = NameKeyOf(e.name, e.surname)
				local rec = key and db.players[key]
				if rec then
					GameTooltip:AddLine(" ")
					GameTooltip:AddLine(format(S.tipKills, rec.kills or 0), 0.45, 1.00, 0.45)
					GameTooltip:AddLine(format(S.tipDeaths, rec.deaths or 0), 1.00, 0.55, 0.55)
				end
				if e.targetingMe then
					GameTooltip:AddLine(format(S.tipTargeting, floor(GetTime() - e.targetingMe)), 1.00, 0.60, 0.20)
				end
			else
				GameTooltip:AddLine(S.tipNoTarget, 0.7, 0.7, 0.7)
			end
			GameTooltip:Show()
		end)
		btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
		btn:SetScript("PostClick", function(self)
			if db and db.debug then
				Print(format("клик по цели %s | макрос: %s",
					tostring(self.entry and self.entry.displayName or "-"),
					tostring(self.macro or ""):gsub("\n", " / ")))
			end
		end)

		bar.buttons[i] = btn
	end
end

-- Панель целей — отдельная (secure) рамка, стоит на месте списка.
function SyncBarToFrame()
	if not bar or not frame then return end
	if InCombatLockdown() then
		barDirty = true
		return
	end
	local left, top = FrameTopLeft()
	if not left then return end
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left + 6, (top - UIParent:GetHeight()) - 68)
end

local function CollectTargets()
	local out, seen = {}, {}
	local now = GetTime()
	if currentEvent and now - currentEvent.at < 30 then
		local entry = currentEvent.srcKey and enemies[currentEvent.srcKey]
		if entry and not entry.deadAt then
			out[#out + 1] = entry
			seen[entry] = true
		end
	end
	local list = {}
	for _, entry in pairs(enemies) do
		if not entry.deadAt then list[#list + 1] = entry end
	end
	table.sort(list, function(a, b)
		if a.first ~= b.first then return a.first > b.first end
		return (a.name or "") < (b.name or "")
	end)
	for i = 1, #list do
		if #out >= BAR_SLOTS then break end
		local entry = list[i]
		if not seen[entry] then
			out[#out + 1] = entry
			seen[entry] = true
		end
	end
	return out
end

local function UpdateTargetBar()
	if not bar then return end
	local inCombat = InCombatLockdown()
	if not inCombat then barDirty = false end
	local list = CollectTargets()
	for i = 1, BAR_SLOTS do
		local btn = bar.buttons[i]
		local entry = list[i]
		if not inCombat then
			local macro = TargetMacro(entry)
			if btn.macro ~= macro then
				btn:SetAttribute("macrotext", macro)
				btn.macro = macro
			end
		end
		if entry then
			btn:SetAlpha(1)
			if not inCombat then btn:EnableMouse(true) end
			btn.label:SetText(entry.name or "?")
			btn.label:SetTextColor(ClassColor(entry.classFile))

			local statsKey = entry.surname and (entry.name .. "-" .. entry.surname) or entry.name
			local rec = db.players[statsKey]
			local wins = (rec and rec.kills) or 0
			local losses = (rec and rec.deaths) or 0
			local level = (entry.level and entry.level > 0) and tostring(entry.level) or "?"

			btn.right:SetText(format("%s   |cff40ff40%d|r  |cff808080/|r  |cffff4040%d|r",
				level, wins, losses))
			btn.entry = entry
		else
			btn:SetAlpha(0)
			if not inCombat then btn:EnableMouse(false) end
			btn.label:SetText("")
			btn.right:SetText("")
			btn.entry = nil
		end
	end
	if inCombat then barDirty = true end
end

local function ApplyBarVisibility()
	if not bar then return end
	if InCombatLockdown() then
		barDirty = true
		return
	end
	local show = (db.targetBar and db.shown and not DisabledContent() and not InCity()) and true or false
	bar:SetShown(show)
end

--============================================================================
--  Отрисовка окна
--============================================================================
local function Render(now)
	now = now or GetTime()
	if not frame then return end

	UpdateZone()

	local list = {}
	for _, entry in pairs(enemies) do
		if not entry.deadAt then list[#list + 1] = entry end
	end
	table.sort(list, function(a, b)
		if a.first ~= b.first then return a.first > b.first end
		return (a.name or "") < (b.name or "")
	end)

	-- показывать ли окно: только в открытом мире, не в городе
	local disabled = DisabledContent()
	local city = (db.hideInCities ~= false) and InCity()
	local active = (#list > 0) or (now - state.lastSignal) < db.eventKeep
	local show
	if db.hideWhenEmpty ~= false then
		show = db.shown and not disabled and not city and (#list > 0)
	else
		show = db.shown and not disabled and not city and (db.alwaysOpen ~= false or active)
	end

	-- в бою не скрываем окно: secure-панель всё равно не скрыть, иначе она «отвяжется»
	if InCombatLockdown() and db.shown then
		show = true
	end
	frame:SetShown(show)

	-- панель целей обновляем всегда, даже если окно скрыто
	UpdateTargetBar()
	ApplyBarVisibility()

	if not show then
		return
	end

	frame.count:SetText(#list > 0 and tostring(#list) or "")

	-- пара «кто бьёт / кого бьют»
	local ev = currentEvent
	local fresh = ev and (now - ev.at) < db.eventKeep
	if fresh then
		local srcEntry = ev.srcKey and enemies[ev.srcKey]
		local srcUnit = (srcEntry and srcEntry.unit) or ev.srcUnit or UnitForGUID(ev.srcGUID)
		local dstUnit
		if ev.dstUnit and UnitExists(ev.dstUnit) then
			dstUnit = ev.dstUnit
		elseif ev.dstGUID == MY_GUID then
			dstUnit = "player"
		else
			dstUnit = UnitForGUID(ev.dstGUID)
		end

		local srcName = (srcEntry and srcEntry.displayName) or ev.srcDisplay or S.unknown
		local srcLevel = (srcEntry and srcEntry.level) or ev.srcLevel
		local srcFaction = (srcEntry and srcEntry.faction) or ev.srcFaction
		local srcClass = (srcEntry and srcEntry.classFile) or ev.srcClass

		SetChip(frame.src, srcName, ChipSub(srcLevel, srcFaction), srcClass, srcUnit, false)

		local dstName, dstClass, dstLevel
		if ev.dstGUID == MY_GUID then
			dstName = S.you
			dstClass = select(2, UnitClass("player"))
			dstLevel = UnitLevel("player")
		else
			dstName = ev.dstDisplay or S.unknown
			if dstUnit then
				dstClass = select(2, UnitClass(dstUnit))
				dstLevel = UnitLevel(dstUnit)
			end
		end
		SetChip(frame.dst, dstName, ChipSub(dstLevel, nil), dstClass, dstUnit, false)
	else
		SetChip(frame.src, S.quiet, "", nil, nil, true)
		SetChip(frame.dst, "\226\128\148", "", nil, nil, true)
	end

	-- подвал
	local info = ZONE_INFO[zoneType]
	local zoneText, zr, zg, zb
	if info then
		zoneText, zr, zg, zb = info[1], info[2], info[3], info[4]
	else
		zoneText, zr, zg, zb = S.zoneUnknown, 0.6, 0.6, 0.6
	end
	local hex = format("%02x%02x%02x", floor(zr * 255 + 0.5), floor(zg * 255 + 0.5), floor(zb * 255 + 0.5))
	local pvp = UnitIsPVP("player")
	local pvpText = pvp and S.pvpOn or S.pvpOff
	local pvpHex = pvp and "ff5050" or "808080"
	local footerText = Colorize(zoneText, hex) .. "  |  " .. Colorize(pvpText, pvpHex)
	frame.footer:SetText(footerText)

	-- высота (нижний край окна неподвижен, поэтому растущий список уходит вверх)
	frame:SetHeight(92 + min(#list, BAR_SLOTS) * ROW_H)
end

--============================================================================
--  Боевой лог
--============================================================================
local lastAttack = { guid = nil, at = 0 }
local lastAllyAlert = 0
local lastPair = { key = nil, at = 0 }

local function LogName(guid, name)
	local unit = guid and guidToUnit[guid]
	local entry
	if unit then
		local n, s = NameParts(unit)
		entry = n and enemies[NameKeyFor(n, s)]
	end
	if entry and entry.displayName then
		return entry.displayName, entry.name, entry.surname
	end
	if name and name ~= "" and not IsSecret(name) then
		return name, name, nil
	end
	return S.unknown, nil, nil
end

local function OnCombatLog()
	if not db then return end
	if DisabledContent() then return end

	local _, subevent, _, srcGUID, srcName, srcFlags, _, dstGUID, dstName, dstFlags = CombatLogGetCurrentEventInfo()
	if not subevent then return end
	if IsSecret(srcGUID) or IsSecret(dstGUID) then return end

	local now = GetTime()

	-- мои удары по игрокам: по ним засчитываем килл, когда цель умирает
	local myPet = UnitGUID("pet")
	if dstGUID and (srcGUID == MY_GUID or (myPet and srcGUID == myPet))
		and has(dstFlags or 0, CL.TYPE_PLAYER) then
		lastHitByMe[dstGUID] = now
	end

	if subevent == "UNIT_DIED" then
		if dstGUID and lastHitByMe[dstGUID] and (now - lastHitByMe[dstGUID]) < 10 then
			OnPartyKill(MY_GUID, dstGUID)
			lastHitByMe[dstGUID] = nil
		end
		return
	end
	if subevent == "PARTY_KILL" then
		OnPartyKill(srcGUID, dstGUID)
		return
	end

	if not (subevent:find("DAMAGE", 1, true) or subevent:find("MISSED", 1, true)) then
		return
	end
	if not srcGUID or not dstGUID or srcGUID == dstGUID then return end

	srcFlags = srcFlags or 0
	dstFlags = dstFlags or 0

	-- источник: игрок или пет/страж игрока
	local srcIsPlayer = has(srcFlags, CL.TYPE_PLAYER)
	local srcIsPet = has(srcFlags, CL.CONTROL_PLAYER)
		and (has(srcFlags, CL.TYPE_PET) or has(srcFlags, CL.TYPE_GUARDIAN))
	if not (srcIsPlayer or srcIsPet) then return end

	-- цель: игрок (или его пет), либо что-то наше
	local dstIsPlayer = has(dstFlags, CL.TYPE_PLAYER) or has(dstFlags, CL.TYPE_PET)
	local dstMine = has(dstFlags, CL.MINE)
	if not (dstIsPlayer or dstMine) then return end

	-- друг по нам не бьёт
	if has(srcFlags, CL.FRIENDLY) then return end
	local srcGroup = has(srcFlags, CL.MINE) or has(srcFlags, CL.PARTY) or has(srcFlags, CL.RAID)
	if srcGroup then return end

	local mine = dstMine or dstGUID == MY_GUID

	-- запоминаем, кто нас бьёт (пригодится, если смерть не попадёт в death recap)
	if mine and srcIsPlayer and srcGUID ~= MY_GUID then
		lastAttackerGUID = srcGUID
		lastAttackerAt = now
	end

	local srcDisplay = LogName(srcGUID, srcName)
	local srcUnit = guidToUnit[srcGUID]
	local srcEntry

	if srcUnit then
		local n, s = NameParts(srcUnit)
		srcEntry = n and enemies[NameKeyFor(n, s)]
	end

	if srcEntry then
		srcEntry.seen = now
		srcEntry.deadAt = nil
	end

	-- если плашки нет, но игрок светится в логе — показываем его по имени
	if not srcEntry and srcIsPlayer then
		local name, surname
		local known = knownNames[srcGUID]
		if known then
			name, surname = known[1], known[2]
		elseif srcName and not IsSecret(srcName) and srcName ~= "" then
			name, surname = srcName:match("^([^%s]+)%s+(.+)$")
			if not name then
				name, surname = srcName, nil
			end
		end

		local key = name and NameKeyFor(name, surname)
		if key then
			local logged = enemies[key]
			if not logged then
				logged = NewEnemy(now)
				logged.name = name
				logged.surname = surname
				logged.displayName = name .. (surname and (" " .. surname) or "")
				logged.fromLog = true
				enemies[key] = logged
				if db.debug then
					Print("нашёл (лог): " .. logged.displayName)
				end
			end
			logged.seen = now
			logged.deadAt = nil
			srcEntry = logged
			srcDisplay = logged.displayName
		end
	end

	local srcKey = srcEntry and NameKeyFor(srcEntry.name, srcEntry.surname) or nil

	-- имя жертвы
	local dstDisplay
	if dstGUID == MY_GUID then
		dstDisplay = S.you
	elseif dstName and not IsSecret(dstName) and dstName ~= "" then
		dstDisplay = dstName
	else
		dstDisplay = S.unknown
	end

	currentEvent = {
		srcGUID    = srcGUID,
		srcUnit    = srcUnit,
		srcKey     = srcKey,
		srcDisplay = srcDisplay,
		srcClass   = srcEntry and srcEntry.classFile,
		srcLevel   = srcEntry and srcEntry.level,
		srcFaction = srcEntry and srcEntry.faction,
		dstGUID    = dstGUID,
		dstDisplay = dstDisplay,
		mine       = mine,
		at         = now,
	}
	state.lastSignal = now

	-- алерты
	if mine then
		if lastAttack.guid ~= srcGUID or now - lastAttack.at > 4 then
			lastAttack.guid = srcGUID
			lastAttack.at = now
			local sub = ChipSub(srcEntry and srcEntry.level, srcEntry and srcEntry.faction)
			ShowBanner("you", srcDisplay, sub, srcEntry and srcEntry.classFile)
			if db.sounds.attack then
				PlaySoundChoice("attack")
			end
			StartFlash()
			if frame and frame.pulse then
				frame.pulse(0.95, 0.20, 0.15)
			end
		end
	else
		local key = srcGUID .. ":" .. dstGUID
		if lastPair.key ~= key or now - lastPair.at > 12 then
			lastPair.key = key
			lastPair.at = now
			if db.alertAllies ~= false and now - lastAllyAlert > 12 then
				lastAllyAlert = now
				ShowBanner("ally", srcDisplay, srcDisplay .. " -> " .. dstDisplay, srcEntry and srcEntry.classFile)
				if db.sounds.pvp then
					PlaySoundChoice("pvp")
				end
			end
			if frame and frame.pulse then
				frame.pulse(0.95, 0.60, 0.15)
			end
		end
	end
end

--============================================================================
--  Тикер
--============================================================================
local ticker = CreateFrame("Frame")
local accumulated = 0
ticker:SetScript("OnUpdate", function(_, elapsed)
	if not db or not frame then return end
	accumulated = accumulated + elapsed
	if accumulated < 0.3 then return end
	accumulated = 0

	local now = GetTime()
	if not DisabledContent() then
		ScanNameplates(now)
	end
	Prune(now)
	Render(now)

	if barDirty and not InCombatLockdown() then
		ApplyBarVisibility()
		UpdateTargetBar()
	end
end)

--============================================================================
--  UI: кнопка у миникарты
--  Имя содержит "MinimapButton", чтобы аддон MinimapButtonButton её подхватил.
--============================================================================
local minimapButton
local MINIMAP_RADIUS = 80
local optionsPanel, optionsCategoryID
local optionsBuilt = false
local UpdateMinimapButton, OpenOptions

local function PlaceMinimapButton(angle)
	if not minimapButton or not Minimap then return end
	minimapButton:ClearAllPoints()
	minimapButton:SetPoint("CENTER", Minimap, "CENTER",
		math.cos(angle) * MINIMAP_RADIUS, math.sin(angle) * MINIMAP_RADIUS)
end

local function AngleFromCursor()
	local scale = UIParent:GetEffectiveScale()
	if not scale or scale <= 0 then scale = 1 end
	local x, y = GetCursorPosition()
	x, y = x / scale, y / scale
	local cx, cy = Minimap:GetCenter()
	local dx, dy = x - (cx or 0), y - (cy or 0)
	if math.atan2 then
		return math.atan2(dy, dx)
	end
	return math.atan(dy, dx)
end

function UpdateMinimapButton()
	if not minimapButton then return end
	PlaceMinimapButton(db.minimapAngle or 0.45)
	minimapButton:SetShown(db.minimap ~= false)
end

local function BuildMinimapButton()
	if minimapButton or not Minimap then return end

	minimapButton = CreateFrame("Button", "PrysyaChickenAlertMinimapButton", Minimap)
	minimapButton:SetSize(31, 31)
	minimapButton:SetFrameStrata("MEDIUM")
	minimapButton:SetFrameLevel(8)
	minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	minimapButton:RegisterForDrag("LeftButton")
	minimapButton:SetMovable(true)
	minimapButton:EnableMouse(true)

	local icon = minimapButton:CreateTexture(nil, "BACKGROUND")
	icon:SetSize(20, 20)
	icon:SetPoint("CENTER")
	icon:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_03")
	icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	minimapButton.icon = icon

	local border = minimapButton:CreateTexture(nil, "OVERLAY")
	border:SetSize(53, 53)
	border:SetPoint("TOPLEFT")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

	minimapButton:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	minimapButton:SetScript("OnClick", function(_, button)
		if button == "RightButton" then
			OpenOptions()
		else
			db.shown = not db.shown
			Print(db.shown and S.shown or S.hidden)
			Render()
		end
	end)
	minimapButton:SetScript("OnDragStart", function(self)
		if InCombatLockdown() then return end
		self:SetScript("OnUpdate", function()
			local angle = AngleFromCursor()
			db.minimapAngle = angle
			PlaceMinimapButton(angle)
		end)
	end)
	minimapButton:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
	end)
	minimapButton:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("Prysya Chicken Alert", 1, 1, 1)
		GameTooltip:AddLine(S.mmLeft, 0.8, 0.8, 0.8)
		GameTooltip:AddLine(S.mmRight, 0.8, 0.8, 0.8)
		GameTooltip:AddLine(S.mmDrag, 0.55, 0.55, 0.60)
		GameTooltip:Show()
	end)
	minimapButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

	UpdateMinimapButton()
end

--============================================================================
--  UI: настройки (Параметры -> Prysya Chicken Alert)
--============================================================================
local function BuildOptionsPanel()
	if optionsBuilt then return end
	optionsBuilt = true

	local getMeta
	do
		local getter = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
		if getter then
			getMeta = function(field)
				local ok, value = pcall(getter, addonName, field)
				if ok then return value end
			end
		end
	end

	--------------------------------------------------------------------------
	-- Страницы в стиле нативных настроек (как в Shortest Path Forever):
	-- крупный заголовок, секции, галочки на InterfaceOptionsCheckButtonTemplate.
	--------------------------------------------------------------------------
	local PANEL_W = 560
	local TITLE_Y = 16
	local HEADER_H = 45
	local CHECK_H = 28
	local STEP_H = 34
	local BUTTON_H = 36
	local ROW_H = 32

	local uid = 0
	local function FrameName(prefix)
		uid = uid + 1
		return "PrysyaChickenAlert" .. prefix .. uid
	end

	local function SetTooltip(frame, text)
		if not text or text == "" then return end
		frame:HookScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(text, 1, 1, 1, nil, true)
			GameTooltip:Show()
		end)
		frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
	end

	local function NewPage(name, height)
		local page = CreateFrame("Frame", nil, UIParent, BT)
		page.name = name
		page.refreshers = {}
		page.rowY = -(TITLE_Y + 32)
		page:SetSize(PANEL_W, height or 520)

		local title = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
		title:SetPoint("TOPLEFT", TITLE_Y, -TITLE_Y)
		title:SetText(name)

		page:SetScript("OnShow", function(self)
			for i = 1, #self.refreshers do
				pcall(self.refreshers[i])
			end
		end)
		return page
	end

	local function Next(page, height)
		local y = page.rowY
		page.rowY = y - height
		return y
	end

	local function Header(page, text)
		local y = Next(page, HEADER_H)
		if CreateSettingsListSectionHeaderInitializer then
			local okFrame, header = pcall(CreateFrame, "Frame", FrameName("Header"), page, "SettingsListSectionHeaderTemplate")
			if okFrame and header then
				header:SetPoint("TOPLEFT", 9, y)
				header:SetPoint("TOPRIGHT", page, "TOPRIGHT", -16, y)
				header:SetHeight(HEADER_H)
				local ok = pcall(function()
					header:Init(CreateSettingsListSectionHeaderInitializer(text))
				end)
				if ok then return header end
				header:Hide()
			end
		end

		local label = page:CreateFontString(FrameName("HeaderText"), "ARTWORK", "GameFontNormal")
		label:SetPoint("TOPLEFT", 16, y - 16)
		label:SetText(text)
		return label
	end

	local function Check(page, label, get, set, tooltip)
		local cb = CreateFrame("CheckButton", FrameName("Check"), page, "InterfaceOptionsCheckButtonTemplate")
		cb:SetPoint("TOPLEFT", 14, Next(page, CHECK_H))
		cb:SetSize(26, 26)

		local text = cb:CreateFontString(FrameName("CheckText"), "ARTWORK", "GameFontNormal")
		text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
		text:SetText(label)
		SetTooltip(cb, tooltip)

		cb:SetScript("OnClick", function(self)
			set(self:GetChecked() and true or false)
			Render()
			ApplyBarVisibility()
			UpdateMinimapButton()
		end)

		local function refresh()
			cb:SetChecked(get() and true or false)
		end
		page.refreshers[#page.refreshers + 1] = refresh
		refresh()
		return cb
	end

	local function Stepper(page, label, minValue, maxValue, step, get, set)
		local y = Next(page, STEP_H)

		local text = page:CreateFontString(FrameName("StepText"), "ARTWORK", "GameFontNormal")
		text:SetPoint("TOPLEFT", 16, y - 6)
		text:SetText(label)

		local minus = CreateFrame("Button", FrameName("StepMinus"), page, "UIPanelButtonTemplate")
		minus:SetSize(22, 20)
		minus:SetPoint("TOPLEFT", 320, y - 5)
		minus:SetText("-")

		local value = page:CreateFontString(FrameName("StepValue"), "ARTWORK", "GameFontHighlight")
		value:SetPoint("LEFT", minus, "RIGHT", 6, 0)
		value:SetWidth(40)
		value:SetJustifyH("CENTER")

		local plus = CreateFrame("Button", FrameName("StepPlus"), page, "UIPanelButtonTemplate")
		plus:SetSize(22, 20)
		plus:SetPoint("LEFT", value, "RIGHT", 6, 0)
		plus:SetText("+")

		local function refresh()
			value:SetText(tostring(get()))
		end

		local function bump(delta)
			local v = get() + delta
			if v < minValue then v = minValue elseif v > maxValue then v = maxValue end
			set(v)
			refresh()
		end

		minus:SetScript("OnClick", function() bump(-step) end)
		plus:SetScript("OnClick", function() bump(step) end)

		page.refreshers[#page.refreshers + 1] = refresh
		refresh()
		return value
	end

	local function Button(page, label, onClick, tooltip, width)
		local button = CreateFrame("Button", FrameName("Button"), page, "UIPanelButtonTemplate")
		button:SetSize(width or 190, 24)
		button:SetPoint("TOPLEFT", 16, Next(page, BUTTON_H))
		button:SetText(label)
		button:SetScript("OnClick", onClick)
		SetTooltip(button, tooltip)
		return button
	end

	-- Выбранный звук ещё не сохранён: Save переносит его в db.soundChoices.
	local soundDraft = {}

	local function DraftFromDB()
		for _, key in ipairs({ "attack", "pvp", "enemy", "targeted" }) do
			soundDraft[key] = db.soundChoices[key]
		end
	end

	local function SoundRow(page, label, enableKey, eventKey)
		local y = Next(page, ROW_H)

		local cb = CreateFrame("CheckButton", FrameName("SoundCheck"), page, "InterfaceOptionsCheckButtonTemplate")
		cb:SetPoint("TOPLEFT", 14, y - 2)
		cb:SetSize(26, 26)

		local text = cb:CreateFontString(FrameName("SoundCheckText"), "ARTWORK", "GameFontNormal")
		text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
		text:SetText(label)

		cb:SetScript("OnClick", function(self)
			db.sounds[enableKey] = self:GetChecked() and true or false
			Render()
		end)

		local function CurrentLabel()
			local key = soundDraft[eventKey] or db.soundChoices[eventKey]
			return SOUND_CHOICES[SoundChoiceIndex(key)].label
		end

		-- Выпадающий список: WowStyle1DropdownTemplate — нативный вид (как в Clique).
		local ddName = FrameName("SoundDD")
		local dropdown
		local created = pcall(function()
			dropdown = CreateFrame("DropdownButton", ddName, page, "WowStyle1DropdownTemplate")
		end)

		if created and dropdown then
			dropdown:SetSize(120, 24)
			dropdown:SetPoint("TOPLEFT", 276, y + 1)
			dropdown:SetText(CurrentLabel())
			SetTooltip(dropdown, S.soundPick .. "\n" .. S.soundPickHint)
			pcall(function()
				dropdown:SetupMenu(function(_, root)
					for _, choice in ipairs(SOUND_CHOICES) do
						root:CreateRadio(choice.label,
							function() return soundDraft[eventKey] == choice.key end,
							function()
								soundDraft[eventKey] = choice.key
								dropdown:SetText(choice.label)
								PlaySoundKey(choice.key)
							end)
					end
				end)
			end)
		else
			-- Фолбэк: кнопка-переключатель, если DropdownButton недоступен.
			dropdown = CreateFrame("Button", ddName, page, "UIPanelButtonTemplate")
			dropdown:SetSize(120, 24)
			dropdown:SetPoint("TOPLEFT", 276, y + 1)
			dropdown:SetText(CurrentLabel())
			SetTooltip(dropdown, S.soundPick .. "\n" .. S.soundPickHint)
			dropdown:SetScript("OnClick", function()
				local idx = (SoundChoiceIndex(soundDraft[eventKey]) % #SOUND_CHOICES) + 1
				soundDraft[eventKey] = SOUND_CHOICES[idx].key
				dropdown:SetText(SOUND_CHOICES[idx].label)
				PlaySoundKey(SOUND_CHOICES[idx].key)
			end)
		end

		local play = CreateFrame("Button", FrameName("SoundPlay"), page, "UIPanelButtonTemplate")
		play:SetSize(56, 24)
		play:SetPoint("TOPLEFT", 402, y + 1)
		play:SetText(S.soundPlayShort)
		SetTooltip(play, S.soundPlay)
		play:SetScript("OnClick", function()
			PlaySoundKey(soundDraft[eventKey] or db.soundChoices[eventKey])
		end)

		local save = CreateFrame("Button", FrameName("SoundSave"), page, "UIPanelButtonTemplate")
		save:SetSize(80, 24)
		save:SetPoint("TOPLEFT", 464, y + 1)
		save:SetText(S.soundSaveShort)
		SetTooltip(save, S.soundSave)
		save:SetScript("OnClick", function()
			local key = soundDraft[eventKey]
			if key then
				db.soundChoices[eventKey] = key
				PlaySoundKey(key)
				Print(S.soundSaved)
			end
		end)

		local function refresh()
			cb:SetChecked(db.sounds[enableKey] and true or false)
			dropdown:SetText(CurrentLabel())
		end
		page.refreshers[#page.refreshers + 1] = refresh
		refresh()
	end

	local function TestAlert()
		db.alwaysOpen = true
		db.shown = true
		ShowBanner("you", myName or UnitName("player") or "Test",
			ChipSub(UnitLevel("player"), UnitFactionGroup("player")),
			select(2, UnitClass("player")))
		if db.sounds.attack then
			PlaySoundChoice("attack")
		end
		StartFlash()
		Render()
	end

	--------------------------------------------------------------------------
	-- Главная категория: About (автор, версия, заметки) — как в Clique
	--------------------------------------------------------------------------
	local about = NewPage("Prysya Chicken Alert", 420)

	local header = Header(about, S.secAbout)

	local notes = about:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	notes:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 20, -6)
	notes:SetPoint("RIGHT", -24, 0)
	notes:SetJustifyH("LEFT")
	notes:SetText(S.addonNotes)

	local fields = {
		{ S.fieldAuthor, (getMeta and getMeta("Author")) or "Prysya" },
		{ S.fieldVersion, (getMeta and getMeta("Version")) or "1.0.0" },
		{ S.fieldInterface, tostring(select(4, GetBuildInfo())) },
	}

	local anchor = notes
	for i = 1, #fields do
		local label = about:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		label:SetWidth(96)
		label:SetJustifyH("RIGHT")
		label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 4, -12)
		label:SetText(fields[i][1])

		local value = about:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		value:SetPoint("LEFT", label, "RIGHT", 8, 0)
		value:SetPoint("RIGHT", -24, 0)
		value:SetJustifyH("LEFT")
		value:SetText(tostring(fields[i][2] or "?"))

		anchor = label
	end

	local showWindow = CreateFrame("Button", FrameName("AboutShow"), about, "UIPanelButtonTemplate")
	showWindow:SetSize(190, 24)
	showWindow:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -20)
	showWindow:SetText(S.optShowWindow)
	showWindow:SetScript("OnClick", function()
		db.alwaysOpen = true
		db.shown = true
		Render()
	end)

	--------------------------------------------------------------------------
	-- Общие
	--------------------------------------------------------------------------
	local general = NewPage(S.pageGeneral, 560)

	Header(general, S.secWindow)
	Check(general, S.optShow, function() return db.shown end, function(v) db.shown = v end)
	Check(general, S.optBar, function() return db.targetBar end, function(v) db.targetBar = v end)
	Check(general, S.optLock, function() return db.locked end, function(v) db.locked = v end)
	Check(general, S.optAlwaysOpen, function() return db.alwaysOpen ~= false end, function(v) db.alwaysOpen = v end)
	Check(general, S.optHideEmpty, function() return db.hideWhenEmpty ~= false end, function(v) db.hideWhenEmpty = v end)

	Header(general, S.secWhere)
	Check(general, S.optHideCities, function() return db.hideInCities ~= false end, function(v) db.hideInCities = v end)
	Check(general, S.optInstances, function() return db.hideInInstances end, function(v) db.hideInInstances = v end)

	Header(general, S.secMinimap)
	Check(general, S.optMinimap, function() return db.minimap ~= false end, function(v) db.minimap = v end)

	Button(general, S.optReset, function()
		if InCombatLockdown() then
			Print(S.resetCombat)
			return
		end
		db.pos = nil
		db.barPos = nil
		ApplyMainPos()
		SyncBarToFrame()
		Render()
	end)

	--------------------------------------------------------------------------
	-- Оповещения
	--------------------------------------------------------------------------
	local alerts = NewPage(S.pageAlerts, 560)
	DraftFromDB()
	alerts.refreshers[#alerts.refreshers + 1] = DraftFromDB

	Header(alerts, S.secSounds)
	SoundRow(alerts, S.optSoundAttack, "attack", "attack")
	SoundRow(alerts, S.optSoundPvp, "pvp", "pvp")
	SoundRow(alerts, S.optSoundEnemy, "enemy", "enemy")
	SoundRow(alerts, S.optSoundTargeted, "targeted", "targeted")

	Header(alerts, S.secWarnings)
	Check(alerts, S.optWarnTargeted, function() return db.warnTargeted ~= false end, function(v) db.warnTargeted = v end)
	Check(alerts, S.optFlash, function() return db.flash end, function(v) db.flash = v end)
	Check(alerts, S.optFunny, function() return db.funny end, function(v) db.funny = v end)

	Header(alerts, S.secAlert)
	Stepper(alerts, S.optAlertTime, 2, 10, 1, function() return db.alertDuration end, function(v) db.alertDuration = v end)
	Button(alerts, S.optTest, TestAlert)

	--------------------------------------------------------------------------
	-- Поведение
	--------------------------------------------------------------------------
	local behavior = NewPage(S.pageBehavior, 420)

	Header(behavior, S.secTiming)
	Stepper(behavior, S.optKeep, 3, 30, 1, function() return db.keep end, function(v) db.keep = v end)
	Stepper(behavior, S.optEventKeep, 5, 60, 5, function() return db.eventKeep end, function(v) db.eventKeep = v end)

	Header(behavior, S.secActions)
	Button(behavior, S.optNameplates, function()
		SetCvar("nameplateShowEnemies", "1")
		SetCvar("nameplateShowAll", "1")
		Print(S.nameplatesOn)
	end)
	Button(behavior, S.optClear, function()
		wipe(enemies)
		currentEvent = nil
		Print(S.cleared)
		Render()
	end, nil, 150)

	--------------------------------------------------------------------------
	-- Статистика
	--------------------------------------------------------------------------
	local statsPage = NewPage(S.pageStats, 420)

	Header(statsPage, S.secStats)
	Check(statsPage, S.optStats, function() return db.stats ~= false end, function(v) db.stats = v end)
	Check(statsPage, S.optStatsTooltip, function() return db.statsTooltip ~= false end, function(v) db.statsTooltip = v end)

	local statsInfo = statsPage:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	statsInfo:SetPoint("TOPLEFT", 20, statsPage.rowY - 6)
	statsPage.refreshers[#statsPage.refreshers + 1] = function()
		local count = 0
		for _ in pairs(db.players or {}) do count = count + 1 end
		statsInfo:SetText(format(S.statsPlayers, count))
	end
	statsPage.rowY = statsPage.rowY - 26

	Button(statsPage, S.optStatsReset, function()
		wipe(db.players)
		Print(S.statsResetDone)
		for i = 1, #statsPage.refreshers do
			statsPage.refreshers[i]()
		end
	end)

	optionsPanel = about

	--------------------------------------------------------------------------
	-- Регистрация: главная категория + подкатегории
	--------------------------------------------------------------------------
	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
		local ok = pcall(function()
			local category = Settings.RegisterCanvasLayoutCategory(about, "Prysya Chicken Alert")
			Settings.RegisterAddOnCategory(category)
			optionsCategoryID = category and category.GetID and category:GetID() or nil
			if Settings.RegisterCanvasLayoutSubcategory then
				pcall(Settings.RegisterCanvasLayoutSubcategory, category, general, general.name)
				pcall(Settings.RegisterCanvasLayoutSubcategory, category, alerts, alerts.name)
				pcall(Settings.RegisterCanvasLayoutSubcategory, category, behavior, behavior.name)
				pcall(Settings.RegisterCanvasLayoutSubcategory, category, statsPage, statsPage.name)
			end
		end)
		if not ok then optionsCategoryID = nil end
	elseif InterfaceOptions_AddCategory then
		pcall(InterfaceOptions_AddCategory, about)
		pcall(InterfaceOptions_AddCategory, general)
		pcall(InterfaceOptions_AddCategory, alerts)
		pcall(InterfaceOptions_AddCategory, behavior)
	end
end

function OpenOptions()
	if not optionsPanel then return end
	if Settings and Settings.OpenToCategory and optionsCategoryID then
		Settings.OpenToCategory(optionsCategoryID)
	elseif InterfaceOptionsFrame_OpenToCategory then
		InterfaceOptionsFrame_OpenToCategory(optionsPanel)
		InterfaceOptionsFrame_OpenToCategory(optionsPanel)
	else
		Print(S.optionsMissing)
	end
end

--============================================================================
--  Слэш-команды
--============================================================================
local function ToggleSound(which)
	if which == "pvp" then
		db.sounds.pvp = not db.sounds.pvp
		Print(format(S.sndPvp, db.sounds.pvp and S.on or S.off))
	else
		db.sounds.attack = not db.sounds.attack
		Print(format(S.sndAttack, db.sounds.attack and S.on or S.off))
	end
end

local function SetCvar(name, value)
	if C_CVar and C_CVar.SetCVar then
		return pcall(C_CVar.SetCVar, name, value)
	end
	if SetCVar then
		return pcall(SetCVar, name, value)
	end
	return false
end

local function GetCvarBool(name)
	if C_CVar and C_CVar.GetCVarBool then
		local ok, value = pcall(C_CVar.GetCVarBool, name)
		if ok then return value end
	end
	if GetCVarBool then
		local ok, value = pcall(GetCVarBool, name)
		if ok then return value end
	end
	return nil
end

local function GetCvarValue(name)
	if C_CVar and C_CVar.GetCVar then
		local ok, value = pcall(C_CVar.GetCVar, name)
		if ok then return value end
	end
	if GetCVar then
		local ok, value = pcall(GetCVar, name)
		if ok then return value end
	end
	return nil
end

local function countTable(t)
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	return n
end

local function DebugPrint()
	UpdateZone()
	local inInstance, instanceType = IsInInstance()
	Print(format("зона: %s | отдых: %s | город: %s | инстанс: %s | PvP-флаг: %s",
		tostring(zoneType), tostring(IsResting and IsResting()), tostring(InCity()),
		inInstance and tostring(instanceType) or "нет",
		tostring(UnitIsPVP("player"))))
	Print(format("неймплейты: enemies=%s enemyPlayers=%s all=%s friendlyPlayers=%s | дистанция=%s/%s",
		tostring(GetCvarBool("nameplateShowEnemies")),
		tostring(GetCvarBool("nameplateShowEnemyPlayers")),
		tostring(GetCvarBool("nameplateShowAll")),
		tostring(GetCvarBool("nameplateShowFriendlyPlayers")),
		tostring(GetCvarValue("nameplateDistance")),
		tostring(GetCvarValue("nameplateMaxDistance"))))
	Print(format("окно: %s | alwaysOpen: %s | hideInCities: %s",
		tostring(frame and frame:IsShown()),
		tostring(db.alwaysOpen ~= false),
		tostring(db.hideInCities ~= false)))

	local total = 0
	local plates = C_NamePlate and C_NamePlate.GetNamePlates and C_NamePlate.GetNamePlates()
	if plates then total = #plates end

	local tokens, enemyPlayers = 0, 0
	local seen = {}
	for i = 1, 40 do
		local unit = "nameplate" .. i
		if UnitExists(unit) then
			tokens = tokens + 1
			seen[unit] = true
			local player = UnitIsPlayer(unit)
			local enemy = UnitIsEnemy("player", unit)
			local name, surname = NameParts(unit)
			local guid = UnitGUID(unit)
			local pct = HealthPercent(unit)
			if player and enemy then enemyPlayers = enemyPlayers + 1 end
			Print(format("  %s player=%s enemy=%s name=%s guidSecret=%s HP=%s", unit,
				tostring(player), tostring(enemy),
				tostring(name) .. (surname and (" " .. surname) or ""),
				tostring(guid ~= nil and IsSecret(guid)),
				pct and format("%d%%", floor(pct * 100 + 0.5)) or "?"))
		end
	end
	if plates then
		for i = 1, #plates do
			local unit = plates[i].namePlateUnitToken
			if unit and not seen[unit] then
				Print(format("  %s (только в GetNamePlates)", tostring(unit)))
			end
		end
	end
	Print(format("GetNamePlates: %d | токенов nameplate1..40: %d | в plateUnits: %d | врагов-игроков: %d",
		total, tokens, countTable(plateUnits), enemyPlayers))

	local count = 0
	for _, entry in pairs(enemies) do
		count = count + 1
		Print(format("  враг: %s | ур. %s | %s", tostring(entry.displayName or entry.name),
			tostring(entry.level or "?"), tostring(entry.className or "?")))
	end
	Print("в списке врагов: " .. count)

	for i = 1, BAR_SLOTS do
		local btn = bar and bar.buttons[i]
		if btn then
			Print(format("цель %d: %s | макрос: %s", i,
				tostring(btn.entry and btn.entry.displayName or "—"),
				tostring(btn.macro or ""):gsub("\n", " / ")))
		end
	end
	Print(format("окно: %s | всегда: %s | сигнал: %s",
		tostring(frame and frame:IsShown()), tostring(db.alwaysOpen ~= false),
		state.lastSignal > 0 and format("%.1f сек назад", GetTime() - state.lastSignal) or "нет"))

	if currentEvent then
		Print(format("последняя стычка: %s -> %s (%.1f сек назад)",
			tostring(currentEvent.srcDisplay), tostring(currentEvent.dstDisplay),
			GetTime() - currentEvent.at))
	end
	Print("в бою: " .. tostring(InCombatLockdown()) .. " | бар обновится после боя: " .. tostring(barDirty))
end

local function HandleCommand(msg)
	msg = tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, rest = msg:match("^(%S*)%s*(.*)$")
	cmd = (cmd or ""):lower()
	rest = rest or ""

	if cmd == "" or cmd == "toggle" then
		db.alwaysOpen = (db.alwaysOpen == false)
		db.shown = true
		Print(db.alwaysOpen and S.shown or S.hidden)
		Render()
	elseif cmd == "bar" then
		db.targetBar = not db.targetBar
		ApplyBarVisibility()
		Print(db.targetBar and S.barOn or S.barOff)
	elseif cmd == "lock" then
		db.locked = true
		Print(S.locked)
	elseif cmd == "unlock" then
		db.locked = false
		Print(S.unlocked)
	elseif cmd == "sound" then
		local which = rest:lower()
		if which == "attack" or which == "pvp" then
			ToggleSound(which)
		else
			Print(format(S.sndAttack, db.sounds.attack and S.on or S.off))
			Print(format(S.sndPvp, db.sounds.pvp and S.on or S.off))
		end
	elseif cmd == "test" then
		local name = myName or UnitName("player") or "Test"
		ShowBanner("you", name, ChipSub(UnitLevel("player"), UnitFactionGroup("player")),
			select(2, UnitClass("player")))
		if db.sounds.attack then PlaySoundChoice("attack") end
		StartFlash()
	elseif cmd == "nameplates" then
		SetCvar("nameplateShowEnemies", "1")
		SetCvar("nameplateShowEnemyPlayers", "1")
		SetCvar("nameplateShowAll", "1")
		SetCvar("nameplateDistance", "60")
		SetCvar("nameplateMaxDistance", "60")
		local okEnemies = GetCvarBool("nameplateShowEnemies") ~= false
		local okAll = GetCvarBool("nameplateShowAll") ~= false
		if okEnemies and okAll then
			Print(S.nameplatesOn)
		else
			Print(S.nameplatesFail)
		end
	elseif cmd == "range" then
		local value = tonumber(rest)
		if value then
			value = max(20, min(60, floor(value)))
			SetCvar("nameplateDistance", tostring(value))
			SetCvar("nameplateMaxDistance", tostring(value))
			Print(format(S.cvarDone, value))
		else
			Print(S.usageRange)
		end
	elseif cmd == "scan" then
		local plates = C_NamePlate and C_NamePlate.GetNamePlates and C_NamePlate.GetNamePlates()
		ScanNameplates(GetTime())
		local enemiesCount = 0
		for _ in pairs(enemies) do enemiesCount = enemiesCount + 1 end
		Print(format(S.scanDone, plates and #plates or 0, enemiesCount))
		Render()
	elseif cmd == "debug" then
		local arg = rest:lower()
		if arg == "on" then
			db.debug = true
			Print("Отладка включена: показываю каждое обнаружение врага.")
		elseif arg == "off" then
			db.debug = false
			Print("Отладка выключена.")
		else
			DebugPrint()
		end
	elseif cmd == "clear" then
		wipe(enemies)
		currentEvent = nil
		Print(S.cleared)
		Render()
	elseif cmd == "reset" then
		if InCombatLockdown() then
			Print(S.resetCombat)
		else
			db.pos = nil
			db.barPos = nil
			ApplyMainPos()
			SyncBarToFrame()
			Render()
			Print(S.resetDone)
		end
	elseif cmd == "serious" then
		db.funny = false
		Print(S.seriousOn)
	elseif cmd == "funny" then
		db.funny = true
		Print(S.funnyOn)
	elseif cmd == "options" or cmd == "config" then
		OpenOptions()
	elseif cmd == "stats" then
		local unit = UnitExists("mouseover") and "mouseover" or "target"
		local name, surname = NameParts(unit)
		local key = NameKeyOf(name, surname)
		local rec = key and db.players[key]
		Print(format("юнит: %s | ключ: %s", unit, tostring(key or "?")))
		if rec then
			Print(format("запись: %s | вы убили: %d | вас убивали: %d",
				tostring(rec.name or "?"), rec.kills or 0, rec.deaths or 0))
		else
			Print("записи по этому игроку нет")
		end
		local count = 0
		for _ in pairs(db.players) do count = count + 1 end
		Print("известных игроков: " .. count)
	elseif cmd == "minimap" then
		db.minimap = db.minimap == false
		UpdateMinimapButton()
		Print(db.minimap and S.minimapOn or S.minimapOff)
	else
		Print(S.commands)
		for _, line in ipairs(S.help) do
			Print(line)
		end
	end
end

SLASH_PRYSYACHICKENALERT1 = "/chicken"
SLASH_PRYSYACHICKENALERT2 = "/pca"
SlashCmdList["PRYSYACHICKENALERT"] = HandleCommand

--============================================================================
--  События
--============================================================================
local events = CreateFrame("Frame")

local function AddEvent(name)
	if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(name) then
		if db and db.debug then
			Print("событие недоступно: " .. tostring(name))
		end
		return
	end
	pcall(events.RegisterEvent, events, name)
end

local function OnNamePlateAdded(_, unit)
	if not db or not unit then return end
	plateUnits[unit] = true
	if db.debug and UnitIsPlayer(unit) then
		local dn, ds = NameParts(unit)
		Print(format("плашка-игрок %s: enemy=%s name=%s", unit,
			tostring(UnitIsEnemy("player", unit)),
			tostring(dn) .. (ds and (" " .. ds) or "")))
	end
	ScanUnit(unit, GetTime())
	Render()
end

local function OnNamePlateRemoved(_, unit)
	if not db or not unit then return end
	plateUnits[unit] = nil
end

local function OnWorld()
	MY_GUID = UnitGUID("player")
	myName, mySurname = NameParts("player")
	UpdateZone()
	state.lastSignal = 0
	wipe(lastHitByMe)

	-- максимальная дальность неймплейтов
	if not InCombatLockdown() then
		SetCvar("nameplateDistance", "60")
		SetCvar("nameplateMaxDistance", "60")
	end
	if DisabledContent() then
		wipe(enemies)
		currentEvent = nil
	end
	if db and not db.nameplatesChecked then
		db.nameplatesChecked = true
		if GetCvarBool("nameplateShowEnemies") == false or GetCvarBool("nameplateShowAll") == false then
			Print(S.noNameplates)
		end
	end
	if db and not db.welcomed then
		db.welcomed = true
		Print(S.welcome)
	end
	PrunePlayers()
end

events:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		local name = ...
		if name == addonName then
			InitDB()
			BuildFlash()
			BuildFrame()
			BuildBanner()
			BuildTargetBar()
			SyncBarToFrame()
			BuildMinimapButton()
			BuildOptionsPanel()
			HookStatsTooltip()
			MY_GUID = UnitGUID("player")
			myName, mySurname = NameParts("player")
			UpdateZone()
			Render()
		end
	elseif event == "PLAYER_LOGIN" then
		OnWorld()
	elseif event == "PLAYER_ENTERING_WORLD" then
		OnWorld()
		if not InCombatLockdown() then
			ApplyMainPos()
			SyncBarToFrame()
			-- клиент может применить свою раскладку чуть позже — ставим позицию ещё раз
			if C_Timer and C_Timer.After then
				C_Timer.After(1, function()
					if not InCombatLockdown() then
						ApplyMainPos()
						SyncBarToFrame()
					end
				end)
			end
		end
		Render()
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		OnNamePlateAdded(_, ...)
	elseif event == "NAME_PLATE_UNIT_REMOVED" then
		OnNamePlateRemoved(_, ...)
	elseif event == "PLAYER_TARGET_CHANGED" then
		ScanUnit("target", GetTime())
		Render()
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		ScanUnit("mouseover", GetTime())
		Render()
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		-- боевой лог в Midnight недоступен аддонам; событие не регистрируем
	elseif event == "PLAYER_DEAD" then
		OnPlayerDead()
	elseif event == "ZONE_CHANGED" or event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED_INDOORS" then
		UpdateZone()
		Render()
	elseif event == "PLAYER_REGEN_ENABLED" then
		SyncBarToFrame()
		if barDirty then
			ApplyBarVisibility()
			UpdateTargetBar()
		end
	end
end)

AddEvent("ADDON_LOADED")
AddEvent("PLAYER_LOGIN")
AddEvent("PLAYER_ENTERING_WORLD")
AddEvent("NAME_PLATE_UNIT_ADDED")
AddEvent("NAME_PLATE_UNIT_REMOVED")
AddEvent("PLAYER_TARGET_CHANGED")
AddEvent("UPDATE_MOUSEOVER_UNIT")
AddEvent("PLAYER_DEAD")
AddEvent("ZONE_CHANGED")
AddEvent("ZONE_CHANGED_NEW_AREA")
AddEvent("ZONE_CHANGED_INDOORS")
AddEvent("PLAYER_REGEN_ENABLED")

