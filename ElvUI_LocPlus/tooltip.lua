local E, L, V, P, G = unpack(ElvUI)
local LP = E:GetModule('LocationPlus')

local Tourist = LibStub('LibTourist-3.0')

local format, tonumber = string.format, tonumber

local GetBindLocation = GetBindLocation
local GetCurrencyListInfo = GetCurrencyListInfo
local GetCurrencyListSize = GetCurrencyListSize
local GetZonePVPInfo = GetZonePVPInfo
local GetNumSkillLines = GetNumSkillLines
local GetSkillLineInfo = GetSkillLineInfo
local IsInInstance = IsInInstance
local UnitLevel = UnitLevel

local GameTooltip = GameTooltip
local selectioncolor = selectioncolor

local PLAYER, UNKNOWN, TRADE_SKILLS, TOKENS, DUNGEONS = PLAYER, UNKNOWN, TRADE_SKILLS, TOKENS, BUG_CATEGORY3
local PROFESSIONS_FISHING, LEVEL_RANGE, STATUS, HOME, CONTINENT, PVP, RAID = GetSpellInfo(7620), LEVEL_RANGE, STATUS, HOME, CONTINENT, PVP, RAID
local SANCTUARY_TERRITORY, ARENA, FRIENDLY, HOSTILE, CONTESTED_TERRITORY, COMBAT, AGGRO_WARNING_IN_INSTANCE = SANCTUARY_TERRITORY, ARENA, FRIENDLY, HOSTILE, CONTESTED_TERRITORY, COMBAT, AGGRO_WARNING_IN_INSTANCE
local SECONDARY_SKILLS = SECONDARY_SKILLS

-- Icons on Location Panel
local FISH_ICON = '|TInterface\\AddOns\\ElvUI_LocPlus\\media\\fish.tga:14:14|t'
local LEVEL_ICON = '|TInterface\\AddOns\\ElvUI_LocPlus\\media\\levelup.tga:14:14|t'

-----------------------
-- Tooltip functions --
-----------------------

-- Colors
local C = {
	white	= '|cffffffff',
	green	= '|cff1eff00',
	blue	= '|cff0070dd',
	orange	= '|cffff8000',
	red		= '|cffff0000',
	yellow	= '|cffffff00',
	gold	= '|cffffd700',
	purple	= '|cff9999ff',
}

-- PvP/Raid filter
local pvpLabel = C.red .. PVP .. '|r'
local raidLabel = C.green .. RAID .. '|r'

local function PvPorRaidFilter(zone)
	if Tourist:IsArena(zone) or Tourist:IsBattleground(zone) then
		if E.db.locplus.tthidepvp then return nil end
		return pvpLabel
	end

	if Tourist:GetInstanceGroupSize(zone) >= 10 then
		if E.db.locplus.tthideraid then return nil end
		return raidLabel
	end

	return ''
end

-- Dungeon coords
local function GetDungeonCoords(zone)
	local z, x, y = '', 0, 0
	local dungeonCoords

	if Tourist:IsInstance(zone) then
		z, x, y = Tourist:GetEntrancePortalLocation(zone)
	end

	if z == nil then
		dungeonCoords = ''
	elseif E.db.locplus.ttcoords then
		x = tonumber(E:Round(x*100, 0))
		y = tonumber(E:Round(y*100, 0))
		dungeonCoords = format('%s(%d, %d)|r', C.white, x, y)
	else
		dungeonCoords = ''
	end

	return dungeonCoords
end

-- Recommended zones
local function GetRecommendedZones(zone)
	local pvpRaidFilter = PvPorRaidFilter(zone)
	if pvpRaidFilter == nil then return end

	local low, high = Tourist:GetLevel(zone)
	local r, g, b = Tourist:GetLevelColor(zone)
	local continent = Tourist:GetContinent(zone)

	local levelColor = E:RGBToHex(r, g, b)
	local levelRange = (low == high) and low or (low .. '-' .. high)

	local leftSide = C.white .. zone .. ' ' .. pvpRaidFilter
	local rightSide = C.orange .. continent .. '|r ' .. levelColor .. levelRange .. '|r'

	GameTooltip:AddDoubleLine(leftSide, rightSide)
end

-- Dungeons in the zone
local function GetZoneDungeons(dungeon)
	local low, high = Tourist:GetLevel(dungeon)
	local r, g, b = Tourist:GetLevelColor(dungeon)
	local groupSize = Tourist:GetInstanceGroupSize(dungeon)
	local altGroupSize = Tourist:GetInstanceAltGroupSize(dungeon)
	local groupSizeStyle = (groupSize > 0 and format('|cFFFFFF00|r (%d', groupSize) or '')
	local altGroupSizeStyle = (altGroupSize > 0 and format('|cFFFFFF00|r/%d', altGroupSize) or '')
	local dungeonCoords = GetDungeonCoords(dungeon)
	local pvpRaidFilter = PvPorRaidFilter(dungeon)

	if pvpRaidFilter == nil then return end

	local levelColor = E:RGBToHex(r, g, b)
	local levelRange = (low == high) and low or (low .. '-' .. high)

	local leftSide = C.white .. dungeon .. (groupSizeStyle or '') .. (altGroupSizeStyle or '') .. '-' .. PLAYER .. ') ' .. dungeonCoords .. ' ' .. pvpRaidFilter
	local rightSide = levelColor .. levelRange .. '|r'

	GameTooltip:AddDoubleLine(leftSide, rightSide)
end

-- Recommended Dungeons
local function GetRecommendedDungeons(dungeon)
	local low, high = Tourist:GetLevel(dungeon)
	local r, g, b = Tourist:GetLevelColor(dungeon)
	local instanceZone = Tourist:GetInstanceZone(dungeon)
	local dungeonCoords = GetDungeonCoords(dungeon)
	local pvpRaidFilter = PvPorRaidFilter(dungeon)

	if pvpRaidFilter == nil then return end

	if instanceZone == nil then
		instanceZone = ''
	else
		instanceZone = C.orange .. ' ('..instanceZone..')' .. '|r '
	end

	local levelColor = E:RGBToHex(r, g, b)
	local levelRange = (low == high) and low or (low .. '-' .. high)

	local leftSide = C.white .. dungeon .. instanceZone .. dungeonCoords .. ' ' .. pvpRaidFilter
	local rightSide = levelColor .. levelRange .. '|r'

	GameTooltip:AddDoubleLine(leftSide, rightSide)
end

-- Honor and arena points have no icon of their own in the currency list
local function GetTokenInfo(index)
	local name, isHeader, _, _, _, amount, currencyType, icon = GetCurrencyListInfo(index)
	if not name or isHeader then return end

	if currencyType == 1 then
		icon = [[|TInterface\PVPFrame\PVP-ArenaPoints-Icon:12:12:1:0|t]]
	elseif currencyType == 2 then
		icon = format([[|TInterface\TargetingFrame\UI-PVP-%s:12:12:1:0:64:64:2:38:2:38|t]], E.myfaction == 'Horde' and 'Horde' or 'Alliance')
	else
		icon = format('|T%s:12:12:1:0|t', icon or '')
	end

	return name, amount, icon
end

-- Status
function LP:GetStatus(color)
	local status = ''
	local r, g, b = 1, 1, 0
	local pvpType = GetZonePVPInfo()
	local inInstance = IsInInstance()

	if (pvpType == 'sanctuary') then
		status = SANCTUARY_TERRITORY
		r, g, b = 0.41, 0.8, 0.94
	elseif (pvpType == 'arena') then
		status = ARENA
		r, g, b = 1, 0.1, 0.1
	elseif (pvpType == 'friendly') then
		status = FRIENDLY
		r, g, b = 0.1, 1, 0.1
	elseif (pvpType == 'hostile') then
		status = HOSTILE
		r, g, b = 1, 0.1, 0.1
	elseif (pvpType == 'contested') then
		status = CONTESTED_TERRITORY
		r, g, b = 1, 0.7, 0.10
	elseif (pvpType == 'combat') then
		status = COMBAT
		r, g, b = 1, 0.1, 0.1
	elseif inInstance then
		status = AGGRO_WARNING_IN_INSTANCE
		r, g, b = 1, 0.1, 0.1
	else
		status = CONTESTED_TERRITORY
	end

	local statusColor = E:RGBToHex(r, g, b)
	local statusText = statusColor .. status .. '|r'

	if color then
		return r, g, b
	else
		return statusText
	end
end

-- Get Fishing Level
function LP:GetFishingLevel(onTooltip)
	local zoneText = GetRealZoneText() or UNKNOWN
	local minFish, maxFish = Tourist:GetFishingLevel(zoneText)

	if minFish and maxFish then
		if onTooltip then
			return minFish, maxFish
		else
			return format(' (%s-%s) ', minFish, maxFish) .. (E.db.locplus.showicon and FISH_ICON or '')
		end
	elseif not onTooltip then
		return ''
	end
end

-- Zone level range
function LP:GetLevelRange(zoneText, onTooltip)
	zoneText = zoneText or GetRealZoneText() or UNKNOWN
	local low, high = Tourist:GetLevel(zoneText)
	local zoneLevel

	if low > 0 and high > 0 then
		local r, g, b = Tourist:GetLevelColor(zoneText)
		local levelColor = E:RGBToHex(r, g, b)
		local levelRange = (low == high) and low or (low .. '-' .. high)

		zoneLevel = levelColor .. levelRange .. '|r'

		if onTooltip then
			return zoneLevel
		else
			zoneLevel = ' (' .. zoneLevel .. ') '
			if E.db.locplus.showicon then
				zoneLevel = zoneLevel .. LEVEL_ICON
			end
		end
	end

	return zoneLevel or ''
end

function LP:UpdateTooltip()
	local zoneText = GetRealZoneText() or UNKNOWN
	local currentPosition = (zoneText..' ') or ''

	GameTooltip:ClearLines()

	-- Zone
	GameTooltip:AddDoubleLine(L["Zone : "], zoneText, 1, 1, 1, selectioncolor)

	-- Continent
	local continent = Tourist:GetContinent(zoneText)
	if continent then
		GameTooltip:AddDoubleLine(CONTINENT..' : ', continent, 1, 1, 1, selectioncolor)
	end

	-- Home
	local bindLocation = GetBindLocation()
	if bindLocation and bindLocation ~= '' then
		GameTooltip:AddDoubleLine(HOME..' :', bindLocation, 1, 1, 1, 0.41, 0.8, 0.94)
	end

	-- Status
	if E.db.locplus.ttst then
		local status = LP:GetStatus(false)
		GameTooltip:AddDoubleLine(STATUS..' :', status, 1, 1, 1)
	end

    -- Zone level range
	if E.db.locplus.ttlvl then
		local zoneLevel = LP:GetLevelRange(zoneText, true)
		if zoneLevel ~= '' then
			GameTooltip:AddDoubleLine(LEVEL_RANGE..' : ', zoneLevel, 1, 1, 1)
		end
	end

	-- Fishing
	if E.db.locplus.fish then
		local minFish, maxFish = LP:GetFishingLevel(true)
		if minFish and maxFish then
			GameTooltip:AddDoubleLine(PROFESSIONS_FISHING..' : ', format('%s-%s', minFish, maxFish), 1, 1, 1)
		end
	end

	-- Recommended zones
	if E.db.locplus.ttreczones then
		GameTooltip:AddLine(' ')
		GameTooltip:AddLine(L["Recommended Zones :"], selectioncolor)

		for zone in Tourist:IterateRecommendedZones() do
			GetRecommendedZones(zone)
		end
	end

	-- Instances in the zone
	if E.db.locplus.ttinst and Tourist:DoesZoneHaveInstances(zoneText) then
		GameTooltip:AddLine(' ')
		GameTooltip:AddLine(currentPosition .. DUNGEONS .. ' :', selectioncolor)

		for dungeon in Tourist:IterateZoneInstances(zoneText) do
			GetZoneDungeons(dungeon)
		end
	end

	-- Recommended Instances
	local level = UnitLevel('player')
	if E.db.locplus.ttrecinst and Tourist:HasRecommendedInstances() and level >= 15 then
		GameTooltip:AddLine(' ')
		GameTooltip:AddLine(L["Recommended Dungeons :"], selectioncolor)

		for dungeon in Tourist:IterateRecommendedInstances() do
			GetRecommendedDungeons(dungeon)
		end
	end

	-- Currency
	if E.db.locplus.curr then
		local hasTitle
		for index = 1, GetCurrencyListSize() do
			local name, amount, icon = GetTokenInfo(index)
			if name and amount > 0 then
				if not hasTitle then
					GameTooltip:AddLine(' ')
					GameTooltip:AddLine(TOKENS..' :', selectioncolor)
					hasTitle = true
				end

				GameTooltip:AddDoubleLine(icon..format(' %s : ', name), amount, 1, 1, 1, selectioncolor)
			end
		end
	end

	-- Professions
	if E.db.locplus.prof then
		GameTooltip:AddLine(' ')
		GameTooltip:AddLine(TRADE_SKILLS..' :', selectioncolor)

		local SecondarySkill = SECONDARY_SKILLS:gsub(':', '')
		local hasSecondary = false
		for skillIndex = 1, GetNumSkillLines() do
			local skillName, isHeader, _, skillRank, _, skillModifier, skillMaxRank, isAbandonable = GetSkillLineInfo(skillIndex)

			if hasSecondary and isHeader then
				hasSecondary = false
			end

			if (skillName and isAbandonable) or hasSecondary then
				if skillName and (skillRank < skillMaxRank or (not E.db.locplus.profcap)) then
					if (skillModifier and skillModifier > 0) then
						GameTooltip:AddDoubleLine(format('%s :', skillName), (format('%s |cFF6b8df4+ %s|r / %s', skillRank, skillModifier, skillMaxRank)), 1, 1, 1, selectioncolor)
					else
						GameTooltip:AddDoubleLine(format('%s :', skillName), (format('%s / %s', skillRank, skillMaxRank)), 1, 1, 1, selectioncolor)
					end
				end
			end

			if isHeader then
				if skillName == SecondarySkill then
					hasSecondary = true
				end
			end
		end
	end

	-- Hints
	if E.db.locplus.tt then
		if E.db.locplus.tthint then
			GameTooltip:AddLine(' ')
			GameTooltip:AddDoubleLine(L["Click : "], L["Toggle WorldMap"], 0.7, 0.7, 1, 0.7, 0.7, 1)
			GameTooltip:AddDoubleLine(L["RightClick : "], L["Toggle Configuration"],0.7, 0.7, 1, 0.7, 0.7, 1)
			GameTooltip:AddDoubleLine(L["ShiftClick : "], L["Send position to chat"],0.7, 0.7, 1, 0.7, 0.7, 1)
			GameTooltip:AddDoubleLine(L["CtrlClick : "], L["Toggle Datatexts"],0.7, 0.7, 1, 0.7, 0.7, 1)
		end
		GameTooltip:Show()
	else
		GameTooltip:Hide()
	end
end
