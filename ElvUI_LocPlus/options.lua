local E, L, V, P, G = unpack(ElvUI)
local LP = E:GetModule('LocationPlus')
local ACH = E.Libs.ACH

local ipairs = ipairs
local format, gsub, tinsert = string.format, string.gsub, table.insert
local OTHER, LEVEL_RANGE, EMBLEM_SYMBOL, STATUS, CURRENCY, TRADE_SKILLS, FILTERS = OTHER, LEVEL_RANGE, EMBLEM_SYMBOL, STATUS, CURRENCY, TRADE_SKILLS, FILTERS
local PROFESSIONS_FISHING = GetSpellInfo(7620)
local COLOR, CLASS_COLORS, CUSTOM, COLOR_PICKER = COLOR, CLASS_COLORS, CUSTOM, COLOR_PICKER

-- Defaults
P['locplus'] = {
	-- Options
		['both'] = true,
		['combat'] = false,
		['timer'] = 0.5,
		['dig'] = true,
		['displayOther'] = "RLEVEL",
		['showicon'] = true,
		['hidecoords'] = false,
		['hidecoordsInInstance'] = true,
		['zonetext'] = true,
		['visibility'] = "",
	-- Tooltip
		['tt'] = true,
		['ttcombathide'] = true,
		['tthint'] = true,
		['ttst'] = true,
		['ttlvl'] = true,
		['fish'] = true,
		['ttinst'] = true,
		['ttreczones'] = true,
		['ttrecinst'] = true,
		['ttcoords'] = true,
		['curr'] = true,
		['prof'] = true,
		['profcap'] = false,
	-- Filters
		['tthideraid'] = true,
		['tthidepvp'] = true,
	-- Layout
		['dtshow'] = true,
		['shadow'] = false,
		['trans'] = true,
		['noback'] = true,
		['ht'] = false,
		['frameStrata'] = "LOW",
		['frameLevel'] = 2,
		['lpwidth'] = 200,
		['dtwidth'] = 100,
		['dtheight'] = 21,
		['lpauto'] = true,
		['userColor'] = { r = 1, g = 1, b = 1 },
		['customColor'] = 1,
		['userCoordsColor'] = { r = 1, g = 1, b = 1 },
		['customCoordsColor'] = 3,
		['trunc'] = false,
		['mouseover'] = false,
		['malpha'] = 1,
		['spacingAuto'] = true,
		['spacingManual'] = 20,
	-- Fonts
		['lpfont'] = E.db.general.font,
		['lpfontsize'] = 12,
		['lpfontflags'] = "NONE",
		['useDTfont'] = true,
	-- Init
		['LoginMsg'] = true,
	}
	P.datatexts.panels.LocPlusRightDT = {
		[1] = 'Time',
	}
	P.datatexts.panels.LocPlusLeftDT = {
		[1] = 'Primary Stat',
	}

local FISH_ICON = "|TInterface\\AddOns\\ElvUI_LocPlus\\media\\fish.tga:14:14|t"
local LEVEL_ICON = "|TInterface\\AddOns\\ElvUI_LocPlus\\media\\levelup.tga:14:14|t"

local displayOtherValues = {
	['NONE'] = L['None'],
	['RLEVEL'] = LEVEL_ICON.." "..LEVEL_RANGE,
	['PFISH'] = FISH_ICON.." "..PROFESSIONS_FISHING,
}

do -- the title on top, a label with big centered text
	local AceGUI = E.Libs.AceGUI
	local font = CreateFont("ElvUI_LocPlusTitleFont")

	AceGUI:RegisterWidgetType("LocPlus_Title", function()
		local widget = AceGUI.WidgetRegistry.Label()
		widget.type = "LocPlus_Title"

		local OnAcquire, SetFontObject = widget.OnAcquire, widget.SetFontObject
		widget.OnAcquire = function(self)
			E:SetFont(font, E.media.normFont, 40, "SHADOW")

			OnAcquire(self)
			self:SetJustifyH("CENTER")
		end
		widget.SetFontObject = function(self)
			SetFontObject(self, font)
		end

		return widget
	end, 1)
end

local strataValues = {
	BACKGROUND = 'BACKGROUND',
	LOW = 'LOW',
	MEDIUM = 'MEDIUM',
	HIGH = 'HIGH',
	DIALOG = 'DIALOG',
	TOOLTIP = 'TOOLTIP',
}

local function InlineGroup(name, order, get, set, disabled)
	local group = ACH:Group(name, nil, order, nil, get, set, disabled)
	group.inline = true

	return group
end

-- saves the setting and calls the functions of the module that apply it
local function Setter(...)
	local funcs = {...}

	return function(info, value)
		E.db.locplus[info[#info]] = value

		for _, func in ipairs(funcs) do
			LP[func](LP)
		end
	end
end

local function GetColor(info)
	local t = E.db.locplus[info[#info]]
	return t.r, t.g, t.b, t.a
end

local function ColorSetter(func)
	return function(info, r, g, b)
		local t = E.db.locplus[info[#info]]
		t.r, t.g, t.b = r, g, b
		LP[func](LP)
	end
end

local function TooltipDisabled() return not E.db.locplus.tt end
local function BackdropDisabled() return not E.db.locplus.noback end
local function AutoWidth() return E.db.locplus.lpauto end
local function DataTextFont() return E.db.locplus.useDTfont end

local function Options()
	local title = '|cff1784d1E|cff3399d1l|cff4daed1v|cff66c3d1U|cff80d8d1I|r |cffffffffLocation Plus|r'

	local LocPlus = ACH:Group(title, nil, 9000, 'tab', function(info) return E.db.locplus[info[#info]] end, Setter())
	E.Options.args.locplus = LocPlus

	LocPlus.args.title = ACH:Description(title, 1, nil, nil, nil, nil, nil, 'full')
	LocPlus.args.title.dialogControl = 'LocPlus_Title'
	LocPlus.args.version = ACH:Header(format('%s %s', L["Version"], LP.version or ''), 2)
	LocPlus.args.desc = ACH:Description(L["LocationPlus adds a movable player location panel, 2 datatext panels and more"]..'\n'..LP.Title..L[" by Benik (EU-Emerald Dream)"]..'\n', 3)

	-- General
	local General = InlineGroup(L["General"], 4)
	LocPlus.args.toptop = General
	General.args.LoginMsg = ACH:Toggle(L["Login Message"], L["Enable/Disable the Login Message"], 1, nil, nil, 'full')
	General.args.timer = ACH:Range(L["Update Timer"], L["Adjust coords updates (in seconds) to avoid cpu load. Bigger number = less cpu load. Requires reloadUI."], 2, { min = 0.05, max = 1, step = 0.05 }, nil, nil, function(info, value) E.db.locplus[info[#info]] = value E:StaticPopup_Show('PRIVATE_RL') end)
	General.args.zonetext = ACH:Toggle(L["Hide Blizzard Zone Text"], nil, 3, nil, nil, nil, nil, Setter('ToggleBlizZoneText'))

	-- Show
	local Show = ACH:Group(L["Show"], nil, 5)
	LocPlus.args.general = Show
	Show.args.both = ACH:Toggle(L["Zone and Subzone"], L["Displays the main zone and the subzone in the location panel"], 1, nil, nil, 'full')
	Show.args.hidecoords = ACH:Toggle(L["Hide Coords"], L["Show/Hide the coord frames"], 2, nil, nil, nil, nil, Setter('HideCoords'))
	Show.args.hidecoordsInInstance = ACH:Toggle(L["Hide Coords in Instance"], nil, 3, nil, nil, nil, nil, Setter('HideCoords'), function() return E.db.locplus.hidecoords end)
	Show.args.dig = ACH:Toggle(L["Detailed Coords"], L["Adds 2 digits in the coords"], 4, nil, nil, nil, nil, Setter('CoordsDigit'))
	Show.args.displayOther = ACH:Select(OTHER, L["Show additional info in the Location Panel."], 5, displayOtherValues)
	Show.args.showicon = ACH:Toggle(EMBLEM_SYMBOL, nil, 6, nil, nil, nil, nil, nil, function() return E.db.locplus.displayOther == 'NONE' end)
	Show.args.spacer = ACH:Header(nil, 7)

	local Visibility = InlineGroup(L["Visibility"], 20)
	Show.args.visibilityGroup = Visibility
	Visibility.args.combat = ACH:Toggle(L["Combat Hide"], L["Show/Hide all panels when in combat"], 1)
	Visibility.args.mouseover = ACH:Toggle(L["Mouse Over"], L["The frame is not shown unless you mouse over the frame."], 2, nil, nil, nil, nil, Setter('MouseOver'))
	Visibility.args.malpha = ACH:Range(L["Alpha"], L["Change the alpha level of the frame."], 3, { min = 0, max = 1, step = 0.1 }, nil, nil, Setter('MouseOver'), function() return not E.db.locplus.mouseover end)
	Visibility.args.visibility = ACH:Input(L["Visibility State"], L["This works like a macro, you can run different situations to get the panel to show/hide differently.\n Example: '[combat] show;hide'"], 10, true, 'full', nil, function(_, value) E.db.locplus.visibility = value and gsub(value, '[\n\r]', '') LP:UpdateVisibility() end)

	-- Tooltip
	local Tooltip = ACH:Group(L["Tooltip"], nil, 6)
	LocPlus.args.gen_tt = Tooltip

	local TooltipGeneral = InlineGroup(L["Tooltip"], 1)
	Tooltip.args.tt_grp = TooltipGeneral
	TooltipGeneral.args.tt = ACH:Toggle(L["Show/Hide tooltip"], nil, 1)
	TooltipGeneral.args.ttcombathide = ACH:Toggle(L["Combat Hide"], L["Hide tooltip while in combat."], 2, nil, nil, nil, nil, nil, TooltipDisabled)
	TooltipGeneral.args.tthint = ACH:Toggle(L["Show Hints"], L["Enable/Disable hints on Tooltip."], 3, nil, nil, nil, nil, nil, TooltipDisabled)

	local TooltipShow = InlineGroup(L["Show"], 2, nil, nil, TooltipDisabled)
	Tooltip.args.tt_options = TooltipShow
	TooltipShow.args.ttst = ACH:Toggle(STATUS, L["Enable/Disable status on Tooltip."], 1, nil, nil, 'full')
	TooltipShow.args.ttlvl = ACH:Toggle(LEVEL_RANGE, L["Enable/Disable level range on Tooltip."], 2)
	TooltipShow.args.fish = ACH:Toggle(L["Area Fishing level"], L["Enable/Disable fishing level on the area."], 3)
	TooltipShow.args.spacer2 = ACH:Spacer(4, 'full')
	TooltipShow.args.ttreczones = ACH:Toggle(L["Recommended Zones"], L["Enable/Disable recommended zones on Tooltip."], 5, nil, nil, 'full')
	TooltipShow.args.ttinst = ACH:Toggle(L["Zone Dungeons"], L["Enable/Disable dungeons in the zone, on Tooltip."], 6)
	TooltipShow.args.ttrecinst = ACH:Toggle(L["Recommended Dungeons"], L["Enable/Disable recommended dungeons on Tooltip."], 7)
	TooltipShow.args.ttcoords = ACH:Toggle(L["with Entrance Coords"], L["Enable/Disable the coords for area dungeons and recommended dungeon entrances, on Tooltip."], 8)
	TooltipShow.args.spacer3 = ACH:Spacer(9, 'full')
	TooltipShow.args.curr = ACH:Toggle(CURRENCY, L["Enable/Disable the currencies, on Tooltip."], 10, nil, nil, 'full')
	TooltipShow.args.prof = ACH:Toggle(TRADE_SKILLS, L["Enable/Disable the professions, on Tooltip."], 11)
	TooltipShow.args.profcap = ACH:Toggle(L["Hide capped"], L["Hides a profession when the player reaches its highest level."], 12, nil, nil, nil, nil, nil, function() return TooltipDisabled() or not E.db.locplus.prof end)

	local TooltipFilters = InlineGroup(FILTERS, 3, nil, nil, TooltipDisabled)
	Tooltip.args.tt_filters = TooltipFilters
	TooltipFilters.args.tthideraid = ACH:Toggle(L["Hide Raid"], L["Show/Hide raids on recommended dungeons."], 1)
	TooltipFilters.args.tthidepvp = ACH:Toggle(L["Hide PvP"], L["Show/Hide PvP zones, Arenas and BGs on recommended dungeons and zones."], 2)

	-- Layout
	local Layout = ACH:Group(L["Layout"], nil, 7, 'tab')
	LocPlus.args.layout = Layout

	local LayoutGeneral = InlineGroup(L["Layout"], 1)
	Layout.args.lp_lo = LayoutGeneral
	LayoutGeneral.args.shadow = ACH:Toggle(L["Shadows"], L["Enable/Disable layout with shadows."], 1, nil, nil, nil, nil, Setter('ShadowPanels'), BackdropDisabled)
	LayoutGeneral.args.trans = ACH:Toggle(L["Transparent"], L["Enable/Disable transparent layout."], 2, nil, nil, nil, nil, Setter('UpdateTemplate'), BackdropDisabled)
	LayoutGeneral.args.noback = ACH:Toggle(L["Backdrop"], L["Hides all panels background so you can place them on ElvUI's top or bottom panel."], 3, nil, nil, nil, nil, Setter('UpdateTemplate', 'ShadowPanels'))

	local LocPanel = ACH:Group(L["Location Panel"], nil, 2)
	Layout.args.locpanel = LocPanel
	LocPanel.args.ht = ACH:Toggle(L["Larger Location Panel"], L["Adds 6 pixels at the Main Location Panel height."], 1, nil, nil, nil, nil, Setter('ResizePanels'), BackdropDisabled)
	LocPanel.args.frameStrata = ACH:Select(L["Frame Strata"], nil, 2, strataValues, nil, nil, nil, Setter('StrataAndLevel'))
	LocPanel.args.frameLevel = ACH:Range(L["Frame Level"], nil, 3, { min = 2, max = 128, step = 1 }, nil, nil, Setter('StrataAndLevel'))
	LocPanel.args.spacer1 = ACH:Header(nil, 4)
	LocPanel.args.lpauto = ACH:Toggle(L["Auto width"], L["Auto resized Location Panel."], 5, nil, nil, nil, nil, function(info, value) E.db.locplus[info[#info]] = value E.db.locplus.trunc = false end)
	LocPanel.args.lpwidth = ACH:Range(L["Width"], L["Adjust the Location Panel Width."], 6, { min = 100, max = 300, step = 1 }, nil, nil, nil, AutoWidth)
	LocPanel.args.trunc = ACH:Toggle(L["Truncate text"], L["Truncates the text rather than auto enlarge the location panel when the text is bigger than the panel."], 7, nil, nil, nil, nil, nil, AutoWidth)
	LocPanel.args.spacer2 = ACH:Header(nil, 8)
	LocPanel.args.customColor = ACH:Select(COLOR, nil, 9, { L["Auto Colorize"], CLASS_COLORS, CUSTOM }, nil, nil, nil, Setter('UpdateTextColor'))
	LocPanel.args.userColor = ACH:Color(COLOR_PICKER, nil, 10, nil, nil, GetColor, ColorSetter('UpdateTextColor'), function() return E.db.locplus.customColor ~= 3 end)

	local Coords = ACH:Group(L["Coordinates"], nil, 3)
	Layout.args.coords = Coords
	Coords.args.customCoordsColor = ACH:Select(COLOR, nil, 1, { L["Use Custom Location Color"], CLASS_COLORS, CUSTOM }, nil, nil, nil, Setter('CoordsColor'))
	Coords.args.userCoordsColor = ACH:Color(COLOR_PICKER, nil, 2, nil, nil, GetColor, ColorSetter('CoordsColor'), function() return E.db.locplus.customCoordsColor ~= 3 end)
	Coords.args.dig = ACH:Toggle(L["Detailed Coords"], L["Adds 2 digits in the coords"], 3, nil, nil, nil, nil, Setter('CoordsDigit'))

	local Size = ACH:Group(L["Size"], nil, 4, nil, nil, Setter('ResizePanels'))
	Layout.args.panels = Size
	Size.args.dtwidth = ACH:Range(L["DataTexts Width"], L["Adjust the DataTexts Width."], 1, { min = 70, max = 200, step = 1 })
	Size.args.dtheight = ACH:Range(L["All Panels Height"], L["Adjust All Panels Height."], 2, { min = 10, max = 32, step = 1 })

	local Spacing = ACH:Group(L["Spacing"], nil, 5, nil, nil, Setter('UpdateSpacing'))
	Layout.args.spacingGroup = Spacing
	Spacing.args.spacingAuto = ACH:Toggle(L["Auto"], nil, 1)
	Spacing.args.spacingManual = ACH:Range(L["Manual"], nil, 2, { min = 0, max = 200, step = 1 }, nil, nil, nil, function() return E.db.locplus.spacingAuto end)

	local Fonts = ACH:Group(L["Fonts"], nil, 6, nil, nil, Setter('ChangeFont', 'ChangeDTFont'))
	Layout.args.font = Fonts
	Fonts.args.useDTfont = ACH:Toggle(L["Use DataTexts font"], nil, 1, nil, nil, 'full')
	Fonts.args.lpfont = ACH:SharedMediaFont(L["Font"], L["Choose font for the Location and Coords panels."], 2, nil, nil, nil, DataTextFont)
	Fonts.args.lpfontsize = ACH:Range(L["Font Size"], L["Set the font size."], 3, { min = 6, max = 22, step = 1 }, nil, nil, nil, DataTextFont)
	Fonts.args.lpfontflags = ACH:FontFlags(L["Font Outline"], nil, 4, nil, nil, nil, DataTextFont)
end
tinsert(LP.Config, Options)
