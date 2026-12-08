-- The original addon's hero screen: the 3D portrait with health and power bars under it,
-- the experience bar with name and level, the four stat icons (damage,
-- block, spell or healing power, ammo, and armour) and the player's status
-- icons. All of these are our own frames: the original addon moved Blizzard's player
-- frame bars and icons, which on this client would taint the player frame.
--
-- Health and power can be "secret" values: they go straight into the status
-- bars, text is formatted under pcall and they are never compared (the low
-- health warning and the colour gradient only run when they are not secret).

local _, ns = ...
local Hero = ns:RegisterModule("hero", {})
-- The unit the hero screen shows: "player", or "target" while Target.lua's
-- swap mode shows the target (portrait, name and level, and its own bars in
-- place of the stat icons). The bars under the portrait stay the player's.
Hero.viewUnit = "player"

local floor, ceil = math.floor, math.ceil
local isSecret = ns.IsSecret

local GOLD = "|cffffd100"
local BAR_TEXTURE = "Interface\\TargetingFrame\\UI-StatusBar"
local FIST = "other\\fist"
local CAPE = "Interface\\Icons\\INV_Misc_Cape_10"
local EMPTY_SLOT = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local MENU_HINT = "\n|cff808080Right-click to choose what this icon shows.|r"

-- Stat icon choices (the original addon's ChangeWeaponIcon).
Hero.ICON_KINDS = {
	"main", "offhand", "ranged", "ammo", "ap", "crit", "spell", "heal",
	"armor", "dodge", "parry", "resist", "mainskill", "offskill", "rangedskill", "defense",
	"str", "agi", "sta", "int", "spi", "none",
}
local SLOT = { main = 16, offhand = 17, ranged = 18, ammo = 0 }
local SCHOOLS = { "holy", "fire", "nature", "frost", "shadow", "arcane" }
-- Primary stats: UnitStat index and Warcraft III's hero attribute art.
local PRIMARY = {
	str = { index = 1, name = "Strength", art = "other\\attribute_str" },
	agi = { index = 2, name = "Agility", art = "other\\attribute_agi" },
	sta = { index = 3, name = "Stamina", icon = "Interface\\Icons\\Spell_Holy_WordFortitude" },
	int = { index = 4, name = "Intellect", art = "other\\attribute_int" },
	spi = { index = 5, name = "Spirit", icon = "Interface\\Icons\\Spell_Holy_DivineSpirit" },
}
-- Icons of the other stats, from WoW's own spell and ability icons.
local STAT_ICONS = {
	ap = "Interface\\Icons\\Ability_Warrior_BattleShout",
	dodge = "Interface\\Icons\\Ability_Rogue_Feint",
	parry = "Interface\\Icons\\Ability_Parry",
	resist = "Interface\\Icons\\Spell_Shadow_AntiShadow",
	defense = "Interface\\Icons\\Ability_Defend",
}
-- Magic schools with a resistance: UnitResistance index, name and the
-- colour the character sheet gives it.
local RESISTANCES = {
	{ index = 2, name = "Fire", color = "|cffff6020" },
	{ index = 3, name = "Nature", color = "|cff40ff40" },
	{ index = 4, name = "Frost", color = "|cff60c0ff" },
	{ index = 5, name = "Shadow", color = "|cffb070ff" },
	{ index = 6, name = "Arcane", color = "|cffffffa0" },
}
-- Weapon skill choices: the slot whose weapon's skill they show.
local SKILL_SLOT = { mainskill = 16, offskill = 17, rangedskill = 18 }
-- Skill line of each weapon item subclass (Enum.ItemWeaponSubclass), as
-- the client's own character sheet maps them; fist weapons use Unarmed.
local WEAPON_SKILLS = {
	[0] = 44, [1] = 172, [2] = 45, [3] = 46, [4] = 54, [5] = 160, [6] = 229,
	[7] = 43, [8] = 55, [10] = 136, [13] = 162, [15] = 173, [16] = 176, [18] = 226, [19] = 228,
}
local UNARMED_SKILL, FERAL_SKILL, DEFENSE_SKILL = 162, 3014, 95

-- WoW ships the Blademaster's Critical Strike button as one of its own icons.
local CRIT_ICON = "Interface\\Icons\\Ability_CriticalStrike"

-- Shapeshift forms that replace the weapon and armour icons, by form ID.
local FORM_ICONS = {
	[5] = { "Interface\\Icons\\INV_Misc_MonsterClaw_04", "Interface\\Icons\\Ability_Racial_BearForm" },
	[8] = { "dire", "Interface\\Icons\\Ability_Racial_BearForm" },
	[1] = { "Interface\\Icons\\Ability_Druid_Rake", "Interface\\Icons\\Ability_Druid_CatForm" },
	[4] = { "Interface\\Icons\\ABILITY_SEAL", "Interface\\Icons\\Ability_Druid_AquaticForm" },
	[3] = { "Interface\\Icons\\Spell_Shadow_VampiricAura", "Interface\\Icons\\Ability_Druid_TravelForm" },
	[16] = { "Interface\\Icons\\Ability_Hunter_Pet_Wolf", "Interface\\Icons\\Spell_Nature_SpiritWolf" },
}

local function font(fs, size)
	if not ns:SetFont(fs, size) then
		fs:SetFontObject("GameFontHighlightSmall")
	end
end

local function place(region, r, anchor)
	ns.modules.console.Place(region, r, anchor)
end

----------------------------------------------------------------------------
-- Info box: the original addon's tooltip for the experience bar and the stat icons.

local function infoBox()
	local box = Hero.infoBox
	if not box then
		box = CreateFrame("Frame", "ReforgedUIInfoBox", UIParent, "BackdropTemplate")
		box:SetFrameStrata("TOOLTIP")
		box:SetBackdrop({
			bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 },
		})
		box:SetBackdropColor(0, 0, 0, 0.75)
		box.text = box:CreateFontString(nil, "OVERLAY")
		font(box.text, 12)
		box.text:SetPoint("TOPLEFT", 12, -12)
		box.text:SetWidth(276)
		box.text:SetJustifyH("LEFT")
		box.text:SetJustifyV("TOP")
		box:SetWidth(300)
		box:Hide()
		Hero.infoBox = box
	end
	return box
end

local function showInfo(owner, build, dy)
	local ok, text = pcall(build)
	if not ok or not text or text == "" then
		return
	end
	local box = infoBox()
	box.text:SetText(text)
	box:SetHeight(box.text:GetStringHeight() + 24)
	box:ClearAllPoints()
	box:SetPoint("BOTTOM", owner, "TOP", 0, dy or 20)
	box:Show()
end

local function hideInfo()
	if Hero.infoBox then
		Hero.infoBox:Hide()
	end
end

----------------------------------------------------------------------------
-- Portrait

function Hero:CreatePortrait()
	local root = ns.root
	-- Black (or pulsing red) background behind the model, between the
	-- console's background and the portrait block (levels 2 and 3).
	local bgFrame = CreateFrame("Frame", nil, root)
	bgFrame:SetFrameStrata("BACKGROUND")
	bgFrame:SetFrameLevel(2)
	bgFrame:SetAllPoints(root)
	self.portraitBg = bgFrame:CreateTexture(nil, "BACKGROUND")
	self.portraitBg:SetTexture(ns:ArtPath("other\\black_background"))
	self.pulse = bgFrame
	self.flatPortrait = bgFrame:CreateTexture(nil, "ARTWORK")
	self.flatPortrait:Hide()

	local model = CreateFrame("PlayerModel", "ReforgedUIPortrait", root)
	model:SetFrameStrata("BACKGROUND")
	model:SetFrameLevel(3)
	self.model = model
	local function refresh()
		ns:SetUnitModel(model, Hero.flatPortrait, Hero.viewUnit)
		if ns.db.consoleOpts.stopAnimation and model.FreezeAnimation then
			pcall(model.FreezeAnimation, model, 0, 0, 0)
		end
	end
	model:SetScript("OnShow", refresh)
	ns:On("UNIT_MODEL_CHANGED", function(_, unit)
		if unit == Hero.viewUnit then refresh() end
	end)
	ns:On("PLAYER_ENTERING_WORLD", refresh)
	self.RefreshModel = refresh

	-- Left click targets yourself, right click opens your unit menu.
	local click = CreateFrame("Button", "ReforgedUIPortraitButton", root, "SecureUnitButtonTemplate")
	click:SetFrameStrata("LOW")
	click:SetAttribute("unit", "player")
	click:SetAttribute("*type1", "target")
	click:SetAttribute("*type2", "togglemenu")
	click:RegisterForClicks("AnyUp")
	self.click = click
end

-- The original addon's low health warning: the background pulses black to red.
function Hero:SetWarning(on)
	if on == self.warning then
		return
	end
	self.warning = on
	local bg = self.portraitBg
	if on then
		bg:SetTexture(ns:ArtPath("other\\white_background"))
		local value, rising = 0, true
		self.pulse:SetScript("OnUpdate", function(_, elapsed)
			value = value + (rising and elapsed or -elapsed)
			if value >= 1 then
				value, rising = 1, false
			elseif value <= 0 then
				value, rising = 0, true
			end
			bg:SetVertexColor(value, 0, 0, 1)
		end)
	else
		self.pulse:SetScript("OnUpdate", nil)
		bg:SetTexture(ns:ArtPath("other\\black_background"))
		bg:SetVertexColor(1, 1, 1, 1)
	end
end

----------------------------------------------------------------------------
-- Health and power

local function makeBar(parent, level, size)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetFrameStrata("LOW")
	bar:SetFrameLevel(level)
	bar:SetStatusBarTexture(BAR_TEXTURE)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(1)
	local back = bar:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0, 0, 0, 0.5)
	bar.back = back
	bar.text = bar:CreateFontString(nil, "OVERLAY")
	font(bar.text, size)
	bar.text:SetPoint("CENTER")
	bar.text:SetTextColor(1, 1, 1)
	return bar
end
-- Shared with Target.lua's wall plate, a miniature hero screen.
Hero.MakeBar = makeBar

-- `percentFn` is the client's own percentage function (UnitHealthPercent,
-- UnitPowerPercent), which works on secret values; plain division otherwise.
local function setText(fs, cur, max, percent, percentFn)
	local ok = pcall(function()
		if percent then
			local p
			if percentFn and CurveConstants and CurveConstants.ScaleTo100 then
				p = percentFn("player", false, CurveConstants.ScaleTo100)
			else
				p = cur / max * 100
			end
			fs:SetFormattedText("%.0f%%", p)
		else
			fs:SetFormattedText("%s / %s", cur, max)
		end
	end)
	if not ok then
		fs:SetText("")
	end
end

function Hero:UpdateHealth()
	local cur, max = UnitHealth("player"), UnitHealthMax("player")
	local bar = self.health
	bar:SetMinMaxValues(0, max)
	bar:SetValue(cur)
	setText(bar.text, cur, max, ns.db.consoleOpts.healthPercent, UnitHealthPercent)
	ns:UpdateHealPrediction(bar, "player", max)
	if isSecret(cur) or isSecret(max) then
		bar:SetStatusBarColor(0, 1, 0, 1)
		self:SetWarning(false)
		return
	end
	-- The original addon's gradient: green to yellow to red.
	local p = max > 0 and cur / max or 0
	if p < 0.5 then
		bar:SetStatusBarColor(1, 2 * p, 0, 1)
	else
		bar:SetStatusBarColor(2 * (1 - p), 1, 0, 1)
	end
	self:SetWarning(cur > 0 and p <= (tonumber(ns.db.consoleOpts.hpWarning) or 25) / 100)
end

local POWER_COLORS = { [0] = { 0, 0, 1 }, [1] = { 1, 0, 0 }, [3] = { 1, 1, 0 } }

function Hero:UpdatePower()
	local ptype, token = UnitPowerType("player")
	local cur, max = UnitPower("player", ptype), UnitPowerMax("player", ptype)
	local bar = self.power
	bar:SetMinMaxValues(0, max)
	bar:SetValue(cur)
	setText(bar.text, cur, max, ns.db.consoleOpts.powerPercent, UnitPowerPercent and function(unit, ...)
		return UnitPowerPercent(unit, ptype, ...)
	end)
	local c = POWER_COLORS[ptype]
	if c then
		bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	else
		local pc = PowerBarColor and (PowerBarColor[token] or PowerBarColor[ptype])
		if pc then
			bar:SetStatusBarColor(pc.r, pc.g, pc.b, 1)
		end
	end
end

----------------------------------------------------------------------------
-- Experience bar

-- The original addon's experience bar art: three caps, the fill, the name over it and
-- the level line on it. Also the target plate's (Target.lua), smaller.
function Hero.CreateLevelPlate(holder, nameSize, levelSize)
	local xp = {}
	for i, key in ipairs({ "left", "middle", "right" }) do
		local t = holder:CreateTexture(nil, "OVERLAY")
		t:SetTexture(ns:ArtPath("other\\xp" .. i))
		xp[key] = t
	end
	xp.bar = holder:CreateTexture(nil, "ARTWORK")
	xp.bar:SetTexture(ns:ArtPath("other\\xpProgressBar"))
	xp.bar:SetVertexColor(0.5, 0, 0.5, 1)
	xp.name = holder:CreateFontString(nil, "OVERLAY")
	font(xp.name, nameSize)
	xp.name:SetTextColor(1, 1, 1)
	xp.level = holder:CreateFontString(nil, "OVERLAY")
	font(xp.level, levelSize)
	xp.level:SetTextColor(1, 1, 1)
	return xp
end

local LETTER_LIFT = 0.065

-- Place a level plate made by CreateLevelPlate at X (Layout.LevelPlate).
function Hero.PlaceLevelPlate(xp, X, anchor)
	place(xp.left, X.left, anchor)
	place(xp.middle, X.middle, anchor)
	place(xp.right, X.right, anchor)
	place(xp.bar, X.bar, anchor)
	for _, fs in ipairs({ xp.name, xp.level }) do
		fs:ClearAllPoints()
		fs:SetWidth(X.width)
	end
	xp.name:SetPoint("CENTER", anchor or ns.root, "BOTTOMLEFT", X.cx, X.nameY)
	-- The game draws the letters a little above the middle of their line:
	-- lower them by that much (measured in game: about 1.5 px of a 12 point
	-- line at 1440p), so they sit in the middle of the plate's window.
	local _, size = xp.level:GetFont()
	size = xp.level.fitSize or size or 12
	xp.level:SetPoint("CENTER", anchor or ns.root, "BOTTOMLEFT", X.cx, X.levelY - LETTER_LIFT * size)
end

local LEVEL_SIZE = 12

function Hero:CreateXP(holder)
	local xp = Hero.CreateLevelPlate(holder, 16, LEVEL_SIZE)
	xp.rested = holder:CreateTexture(nil, "BORDER")
	xp.rested:SetTexture(ns:ArtPath("other\\xpProgressBar"))

	local hover = CreateFrame("Frame", nil, holder)
	hover:EnableMouse(true)
	hover:SetScript("OnEnter", function(f)
		if self.viewUnit ~= "player" then
			return
		end
		self.hovering = true
		self:UpdateXP()
		showInfo(f, function()
			local cur, max = UnitXP("player"), UnitXPMax("player")
			if max <= 0 then return nil end
			local pct = cur / max * 100
			return ("%sExperience required to level up:|r %d\n%sExperience until next level:|r %d (%.2f %%)\n"
				.. "%sCurrent Experience:|r %d (%.2f %%)\n%sRested Experience:|r %d"):format(
				GOLD, max, GOLD, max - cur, 100 - pct, GOLD, cur, pct, GOLD, GetXPExhaustion() or 0)
		end, 30)
	end)
	hover:SetScript("OnLeave", function()
		self.hovering = false
		self:UpdateXP()
		hideInfo()
	end)
	hover:SetScript("OnMouseUp", function(_, button)
		if button == "RightButton" then
			self:OpenRestedMenu()
		end
	end)
	xp.hover = hover
	self.xp = xp
end

-- The watched faction's strip under the experience bar (Reputation.lua
-- reads the faction): a dark trough with the fill in the standing's colour.
-- Hovering it shows the details and puts the faction's progress on the
-- level line; a click opens the reputation panel.
function Hero:CreateRep(holder)
	local rep = {}
	-- A thin rim in the plate's gold, so the empty part shows on the black.
	rep.border = holder:CreateTexture(nil, "BACKGROUND")
	rep.border:SetTexture(ns:ArtPath("other\\white_background"))
	rep.border:SetVertexColor(0.55, 0.43, 0.12, 1)
	rep.bg = holder:CreateTexture(nil, "BORDER")
	rep.bg:SetTexture(ns:ArtPath("other\\white_background"))
	rep.bg:SetVertexColor(0.06, 0.06, 0.06, 1)
	rep.fill = holder:CreateTexture(nil, "ARTWORK")
	rep.fill:SetTexture(ns:ArtPath("other\\xpProgressBar"))
	local hover = CreateFrame("Button", nil, holder)
	hover:RegisterForClicks("AnyUp")
	hover:SetScript("OnEnter", function(f)
		self.repHovering = true
		self:UpdateXP()
		showInfo(f, function()
			local mod = ns.modules.reputation
			return mod and mod:InfoText()
		end, 30)
	end)
	hover:SetScript("OnLeave", function()
		self.repHovering = false
		self:UpdateXP()
		hideInfo()
	end)
	hover:SetScript("OnClick", function()
		local mod = ns.modules.reputation
		if mod then
			mod:Open()
		end
	end)
	rep.hover = hover
	self.rep = rep
end

-- The watched faction, or nil when there is none or the strip is hidden.
function Hero:Watched()
	local mod = ns.modules.reputation
	if self.viewUnit ~= "player" or not (mod and mod.enabled) then
		return nil
	end
	return mod:Watched()
end

function Hero:UpdateRep()
	local rep, L = self.rep, ns.layout
	if not rep then
		return
	end
	local w = L and L.rep and self:Watched() or nil
	local shown = w ~= nil
	rep.border:SetShown(shown)
	rep.bg:SetShown(shown)
	rep.fill:SetShown(shown)
	rep.hover:SetShown(shown)
	if not w then
		if self.repHovering then
			self.repHovering = false
			hideInfo()
		end
		return
	end
	local mod = ns.modules.reputation
	local c = mod.Color(w.reaction)
	rep.fill:SetVertexColor(c.r, c.g, c.b, 1)
	rep.fill:SetWidth(math.max(1, L.rep.w * mod.Fraction(w)))
end

Hero.RESTED_COLORS = {
	{ "Purple", { 0.5, 0, 0.5, 0.5 } },
	{ "Blue", { 0, 0, 1, 0.5 } },
	{ "None", { 0, 0, 0, 0 } },
}

function Hero:SetRestedColor(color)
	ns.db.consoleOpts.restedColor = { unpack(color) }
	self:UpdateXP()
end

-- Right-click menu of the experience bar: the rested colour. Without the
-- menu API a right-click steps to the next colour.
function Hero:OpenRestedMenu()
	local c, current = ns.db.consoleOpts.restedColor, 0
	for i, spec in ipairs(Hero.RESTED_COLORS) do
		local same = true
		for k = 1, 4 do
			same = same and math.abs((c[k] or 0) - spec[2][k]) < 0.01
		end
		if same then
			current = i
		end
	end
	local items = {}
	for i, spec in ipairs(Hero.RESTED_COLORS) do
		items[i] = { text = spec[1], checked = i == current, func = function() self:SetRestedColor(spec[2]) end }
	end
	if not ns:ShowMenu(self.xp.hover, "Rested experience colour", items) then
		self:SetRestedColor(Hero.RESTED_COLORS[current % #Hero.RESTED_COLORS + 1][2])
	end
end

function Hero:UpdateXP()
	local xp, L = self.xp, ns.layout
	if not L then
		return
	end
	if self.viewUnit ~= "player" then
		-- The target's name and level are Target.lua's to write.
		xp.bar:Hide()
		xp.rested:Hide()
		return
	end
	xp.bar:Show()
	local full = L.xp.bar.w
	local cur, max = UnitXP("player"), UnitXPMax("player")
	local atMax = IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel()
	local w, rested = 1, 1
	if atMax then
		w = full
	elseif max and max > 0 then
		w = math.max(1, full * cur / max)
		local ex = GetXPExhaustion() or 0
		if ex > 0 then
			rested = math.min(full, full * (cur + ex) / max)
		end
	end
	xp.bar:SetWidth(w)
	xp.rested:SetWidth(rested)
	local c = ns.db.consoleOpts.restedColor
	xp.rested:SetVertexColor(c[1] or 0, c[2] or 0, c[3] or 1, c[4] or 0.5)
	xp.rested:SetShown(not atMax and (c[4] or 0) > 0)

	ns:FitText(xp.name, ns:FullName("player"))
	xp.name:SetTextColor(1, 1, 1)
	local watched = self.repHovering and self:Watched()
	if watched then
		ns:FitText(xp.level, ns.modules.reputation:LevelText(watched))
	elseif self.hovering and not atMax then
		ns:FitText(xp.level, ("XP %d / %d"):format(cur, max))
	else
		ns:FitText(xp.level, ("%s %d %s"):format(LEVEL or "Level", UnitLevel("player"), (UnitClass("player"))))
	end
end

----------------------------------------------------------------------------
-- Stat icons

local function rangedOrAmmo()
	local count = GetInventoryItemCount("player", 0) or 0
	local slot = 0
	if (GetInventoryItemCount("player", 18) or 0) > 1 then
		slot = 18 -- thrown weapons count themselves
		count = GetInventoryItemCount("player", 18)
	end
	return slot, count
end

local function spellPower()
	local best, by = 0, {}
	if GetSpellBonusDamage then
		for i, school in ipairs(SCHOOLS) do
			local v = GetSpellBonusDamage(i + 1) or 0
			by[school] = v
			best = math.max(best, v)
		end
	end
	return best, by
end

local function healing()
	return GetSpellBonusHealing and GetSpellBonusHealing() or 0
end

local function dmgText(lo, hi)
	local text = floor(lo) .. " - " .. ceil(hi)
	if #text >= 10 then
		text = floor(lo) .. " -\n " .. ceil(hi)
	end
	return text
end

local function armourText()
	local _, effective = UnitArmor("player")
	local level = UnitLevel("player")
	local dr
	if PaperDollFrame_GetArmorReduction then
		dr = PaperDollFrame_GetArmorReduction(effective, level)
	else
		dr = effective / (effective + 400 + 85 * level) * 100
	end
	return ("%.1f%%"):format(dr)
end

-- Current value and the parts of it from buffs and debuffs of primary stat
-- `kind`.
local function primaryStat(kind)
	local _, stat, posBuff, negBuff = UnitStat("player", PRIMARY[kind].index)
	return stat, posBuff or 0, negBuff or 0
end

-- The player's attack power: melee and ranged, each with the parts from
-- buffs and debuffs.
local function attackPower(ranged)
	local fn = ranged and UnitRangedAttackPower or UnitAttackPower
	if not fn then
		return 0, 0, 0
	end
	local base, pos, neg = fn("player")
	pos, neg = pos or 0, neg or 0
	return (base or 0) + pos + neg, pos, neg
end

-- The attack power a stat icon shows: ranged for hunters, melee for the rest.
local function shownAttackPower()
	local _, class = UnitClass("player")
	return (attackPower(class == "HUNTER"))
end

-- The player's total resistance to each magic school, in RESISTANCES order.
local function resistances()
	local list = {}
	for i, r in ipairs(RESISTANCES) do
		local total
		if UnitResistance then
			total = select(2, UnitResistance("player", r.index))
		end
		list[i] = total or 0
	end
	return list
end

-- The five resistances as coloured numbers, wrapped like damage ranges.
local function resistText()
	local parts = {}
	for i, v in ipairs(resistances()) do
		parts[i] = RESISTANCES[i].color .. v .. "|r"
	end
	return table.concat(parts, " ", 1, 3) .. "\n " .. table.concat(parts, " ", 4, 5)
end

-- The player's chance to critically hit, in percent: melee, ranged and the
-- best spell school.
local function critChances()
	local melee = GetCritChance and GetCritChance() or 0
	local ranged = GetRangedCritChance and GetRangedCritChance() or 0
	local spell = 0
	if GetSpellCritChance then
		for i = 2, 7 do
			spell = math.max(spell, GetSpellCritChance(i) or 0)
		end
	end
	return melee, ranged, spell
end

-- A skill line the player has: name, rank with bonuses, bonus and maximum.
local function skillInfo(id)
	local info = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID and C_SkillInfo.GetSkillLineInfoByID(id)
	if not (info and info.name and info.rank) then
		return nil
	end
	local bonus = info.modifier or 0
	return { name = info.name, rank = info.rank + bonus, bonus = bonus, max = info.maxRank or info.rank }
end

-- The skill line of the weapon in `slot` (the feral skill in a druid
-- form, Unarmed for an empty main hand); nil for an empty off hand or
-- ranged slot and for a shield or anything else that has no weapon skill.
local function slotSkill(slot)
	local _, class = UnitClass("player")
	if slot == 16 and class == "DRUID" and GetShapeshiftForm and GetShapeshiftForm() ~= 0 then
		return FERAL_SKILL
	end
	local id = GetInventoryItemID("player", slot)
	if not id then
		return slot == 16 and UNARMED_SKILL or nil
	end
	local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	local _, _, _, _, _, classID, subClassID = instant(id)
	if classID ~= 2 then
		return nil
	end
	return WEAPON_SKILLS[subClassID]
end

-- "45/50", with the part from bonuses green.
local function skillText(skill)
	local rank = skill.bonus > 0 and ("|cff40ff40%d|r"):format(skill.rank) or tostring(skill.rank)
	return rank .. "/" .. skill.max
end

-- The player's defense skill, from UnitDefenseSkill (base and bonus) and
-- its skill line's maximum.
local function defenseSkill()
	local base, bonus = UnitDefenseSkill("player")
	bonus = bonus or 0
	local line = skillInfo(DEFENSE_SKILL)
	return {
		name = line and line.name or "Defense", rank = math.max(0, base + bonus), bonus = bonus,
		max = line and line.max or UnitLevel("player") * 5,
	}
end

-- The picture of a stat icon of kind `kind` (nil for an empty slot).
local function statIcon(kind)
	if kind == "ammo" then
		return GetInventoryItemTexture("player", (rangedOrAmmo()))
	elseif SLOT[kind] then
		return GetInventoryItemTexture("player", SLOT[kind])
	elseif kind == "spell" then
		return "Interface\\Icons\\INV_Staff_07"
	elseif kind == "heal" then
		return "Interface\\Icons\\Spell_Holy_Heal"
	elseif kind == "armor" then
		return GetInventoryItemTexture("player", 5) or CAPE
	elseif PRIMARY[kind] then
		return PRIMARY[kind].icon or ns:ArtPath(PRIMARY[kind].art)
	elseif kind == "crit" then
		return CRIT_ICON
	elseif SKILL_SLOT[kind] then
		return GetInventoryItemTexture("player", SKILL_SLOT[kind])
	end
	return STAT_ICONS[kind]
end

-- The label a stat icon shows before its value has ever been read.
local STAT_LABELS = {
	main = "Damage:", offhand = "Damage:", ranged = "Damage:", ammo = "Ammo:",
	spell = "Spell:", heal = "Healing:", armor = "Armor:",
	str = "Strength:", agi = "Agility:", sta = "Stamina:", int = "Intellect:", spi = "Spirit:",
	crit = "Crit:", ap = "Attack:", dodge = "Dodge:", parry = "Parry:", resist = "Resist:",
	mainskill = "Skill:", offskill = "Skill:", rangedskill = "Skill:", defense = "Defense:",
}

-- Label and value for a stat icon of kind `kind`. In combat the client can
-- hand out the player's own damage, armour and spell power as secret
-- values; the arithmetic here then errors, and UpdateStats keeps the last
-- value it could read.
local function statValues(kind)
	if kind == "main" then
		local lo, hi = UnitDamage("player")
		return "Damage:", dmgText(lo, hi)
	elseif kind == "offhand" then
		local isShield = C_PaperDollInfo and C_PaperDollInfo.OffhandHasShield and C_PaperDollInfo.OffhandHasShield()
		if isShield and GetBlockChance then
			local block = GetShieldBlock and GetShieldBlock()
			return "Block:", ("%.1f%%"):format(GetBlockChance()) .. (block and ("\n (" .. block .. ")") or "")
		end
		if not GetInventoryItemTexture("player", 17) then
			return "Damage:", "N/A"
		end
		local _, _, lo, hi = UnitDamage("player")
		return "Damage:", lo and dmgText(lo, hi) or "N/A"
	elseif kind == "ranged" then
		if not GetInventoryItemTexture("player", 18) then
			return "Damage:", "N/A"
		end
		local _, lo, hi = UnitRangedDamage("player")
		return "Damage:", dmgText(lo, hi)
	elseif kind == "ammo" then
		local slot, count = rangedOrAmmo()
		if not GetInventoryItemTexture("player", slot) then
			return "Ammo:", "|cffff0000No ammo|r"
		end
		local color = count < 200 and "|cffff0000" or count < 400 and "|cffffff00" or "|cffffffff"
		return "Ammo:", color .. count .. "|r"
	elseif kind == "spell" then
		return "Spell:", tostring((spellPower()))
	elseif kind == "heal" then
		return "Healing:", tostring(healing())
	elseif kind == "armor" then
		return "Armor:", armourText()
	elseif PRIMARY[kind] then
		return STAT_LABELS[kind], tostring(primaryStat(kind))
	elseif kind == "crit" then
		-- The highest of the three, so casters and hunters see theirs.
		return "Crit:", ("%.2f%%"):format(math.max(critChances()))
	elseif kind == "ap" then
		return "Attack:", tostring(shownAttackPower())
	elseif kind == "dodge" then
		return "Dodge:", ("%.2f%%"):format(GetDodgeChance and GetDodgeChance() or 0)
	elseif kind == "parry" then
		return "Parry:", ("%.2f%%"):format(GetParryChance and GetParryChance() or 0)
	elseif kind == "resist" then
		return "Resist:", resistText()
	elseif SKILL_SLOT[kind] then
		local id = slotSkill(SKILL_SLOT[kind])
		local skill = id and skillInfo(id)
		if not skill then
			return "Skill:", "N/A"
		end
		-- "Two-Handed Swords:" is wider than the room beside the icon.
		return (skill.name:gsub("^Two%-Handed ", "2H ")) .. ":", skillText(skill)
	elseif kind == "defense" then
		return "Defense:", skillText(defenseSkill())
	end
end

-- The last label and value each kind of stat icon could read.
local lastStat = {}

-- Damage, speed and DPS lines for one weapon.
local function weaponLines(title, lo, hi, speed)
	if not (lo and speed and speed > 0) then
		return GOLD .. title .. ":|r N/A"
	end
	return ("%s%s:|r %d - %d\n%sAttack Speed:|r %.2f\n%sDamage per second:|r %.2f"):format(
		GOLD, title, floor(lo), ceil(hi), GOLD, speed, GOLD, (floor(lo) + ceil(hi)) / 2 / speed)
end

-- The tooltip of a main hand, off hand, ranged or ammo icon: about that
-- slot only.
local function attackInfo(kind)
	if kind == "offhand" then
		local isShield = C_PaperDollInfo and C_PaperDollInfo.OffhandHasShield and C_PaperDollInfo.OffhandHasShield()
		if isShield and GetBlockChance then
			local text = ("%sBlock chance:|r %.1f%%"):format(GOLD, GetBlockChance())
			local block = GetShieldBlock and GetShieldBlock()
			if block then
				text = text .. ("\n%sBlock value:|r %d"):format(GOLD, block)
			end
			return text
		end
		local _, offSpeed = UnitAttackSpeed("player")
		local _, _, offLo, offHi = UnitDamage("player")
		return weaponLines("Off Hand Damage", offLo, offHi, offSpeed)
	elseif kind == "ranged" or kind == "ammo" then
		local text = ""
		if GetInventoryItemTexture("player", 18) then
			local rSpeed, rLo, rHi = UnitRangedDamage("player")
			text = weaponLines("Ranged Damage", rLo, rHi, rSpeed)
		end
		if kind == "ammo" then
			local _, count = rangedOrAmmo()
			text = text .. (text ~= "" and "\n" or "") .. GOLD .. "Ammo left:|r " .. count
		end
		return text ~= "" and text or (GOLD .. "Ranged Damage:|r N/A")
	end
	local lo, hi = UnitDamage("player")
	local speed = UnitAttackSpeed("player")
	return weaponLines("Main Hand Damage", lo, hi, speed)
end

-- The tooltip of a weapon skill icon: its slot's skill, then every weapon
-- skill the character has and Defense.
local function weaponSkillInfo(kind)
	local slotName = ({ mainskill = "Main hand", offskill = "Off hand", rangedskill = "Ranged" })[kind]
	local id = slotSkill(SKILL_SLOT[kind])
	local skill = id and skillInfo(id)
	local text = ("%s%s skill:|r %s"):format(GOLD, slotName,
		skill and (skill.name .. " " .. skillText(skill)) or "N/A")
	local lines, seen = {}, {}
	for _, lineID in pairs(WEAPON_SKILLS) do
		local line = not seen[lineID] and skillInfo(lineID)
		seen[lineID] = true
		if line then
			lines[#lines + 1] = ("%s%s:|r %s"):format(GOLD, line.name, skillText(line))
		end
	end
	table.sort(lines)
	local defense = defenseSkill()
	lines[#lines + 1] = ("%s%s:|r %s"):format(GOLD, defense.name, skillText(defense))
	return text .. "\n\n" .. table.concat(lines, "\n")
end

local function statInfo(kind)
	if kind == "armor" then
		local base, effective = UnitArmor("player")
		return ("%sArmor:|r %d (%d base)\n%sDamage reduction:|r %s"):format(GOLD, effective, base, GOLD, armourText())
	elseif kind == "heal" then
		local sp, hp = spellPower(), healing()
		return ("%sHealing power:|r %d\n%sSpell power:|r %d\n"):format(GOLD, hp, GOLD, sp)
	elseif kind == "spell" then
		local sp, by = spellPower()
		local text = GOLD .. "Spell power:|r " .. sp .. "\n\n"
		for _, school in ipairs({ "arcane", "fire", "frost", "holy", "nature", "shadow" }) do
			text = text .. GOLD .. school:gsub("^%l", string.upper) .. ":|r " .. (by[school] or 0) .. "\n"
		end
		return text
	elseif PRIMARY[kind] then
		local stat, pos, neg = primaryStat(kind)
		local text = ("%s%s:|r %d"):format(GOLD, PRIMARY[kind].name, stat)
		if pos > 0 or neg < 0 then
			text = text .. (" (%d base"):format(stat - pos - neg)
				.. (pos > 0 and ("|cff40ff40 +%d|r"):format(pos) or "")
				.. (neg < 0 and ("|cffff4040 %d|r"):format(neg) or "") .. ")"
		end
		return text
	elseif kind == "crit" then
		local melee, ranged, spell = critChances()
		return ("%sMelee crit:|r %.2f%%\n%sRanged crit:|r %.2f%%\n%sSpell crit:|r %.2f%%"):format(
			GOLD, melee, GOLD, ranged, GOLD, spell)
	elseif kind == "ap" then
		local lines = {}
		for _, which in ipairs({ { "Melee", false }, { "Ranged", true } }) do
			local ap, pos, neg = attackPower(which[2])
			local line = ("%s%s attack power:|r %d"):format(GOLD, which[1], ap)
			if pos > 0 or neg < 0 then
				line = line .. (" (%d base"):format(ap - pos - neg)
					.. (pos > 0 and ("|cff40ff40 +%d|r"):format(pos) or "")
					.. (neg < 0 and ("|cffff4040 %d|r"):format(neg) or "") .. ")"
			end
			lines[#lines + 1] = line
		end
		return table.concat(lines, "\n")
	elseif kind == "dodge" or kind == "parry" then
		local text = ("%sDodge:|r %.2f%%\n%sParry:|r %.2f%%"):format(
			GOLD, GetDodgeChance and GetDodgeChance() or 0, GOLD, GetParryChance and GetParryChance() or 0)
		if GetBlockChance then
			text = text .. ("\n%sBlock:|r %.2f%%"):format(GOLD, GetBlockChance())
		end
		return text
	elseif kind == "resist" then
		local lines = {}
		for i, v in ipairs(resistances()) do
			local r = RESISTANCES[i]
			lines[i] = ("%s%s resistance:|r %d"):format(r.color, r.name, v)
		end
		return table.concat(lines, "\n")
	elseif SKILL_SLOT[kind] then
		return weaponSkillInfo(kind)
	elseif kind == "defense" then
		local d = defenseSkill()
		local text = ("%s%s:|r %s"):format(GOLD, d.name, skillText(d))
		if d.bonus ~= 0 then
			text = text .. (" (%d base%s)"):format(d.rank - d.bonus,
				d.bonus > 0 and ("|cff40ff40 +%d|r"):format(d.bonus) or ("|cffff4040 %d|r"):format(d.bonus))
		end
		return text
	end
	return attackInfo(kind)
end

function Hero:CreateStatIcon(holder, index)
	local f = CreateFrame("Frame", nil, holder)
	f.index = index
	f:EnableMouse(true)
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetAllPoints()
	f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	f.frame = f:CreateTexture(nil, "OVERLAY")
	f.frame:SetAllPoints()
	f.frame:SetTexture(ns:ArtPath("other\\golden_frame"))
	f.label = holder:CreateFontString(nil, "OVERLAY")
	font(f.label, 10)
	f.label:SetJustifyH("LEFT")
	f.label:SetJustifyV("TOP")
	f.value = holder:CreateFontString(nil, "OVERLAY")
	font(f.value, 10)
	f.value:SetTextColor(1, 1, 1)
	f.value:SetJustifyH("LEFT")
	f.value:SetJustifyV("TOP")
	f:SetScript("OnEnter", function(frame)
		if frame.kind == "none" then
			showInfo(self.xp.hover, function() return GOLD .. "Empty icon|r" .. MENU_HINT end, 50)
		elseif frame.kind then
			showInfo(self.xp.hover, function() return statInfo(frame.kind):gsub("\n+$", "") .. MENU_HINT end, 50)
		end
	end)
	f:SetScript("OnLeave", hideInfo)
	f:SetScript("OnMouseUp", function(frame, button)
		if button == "RightButton" then
			self:OpenIconMenu(frame.index)
		end
	end)
	return f
end

local ICON_NAMES = {
	main = "Main hand", offhand = "Off hand", ranged = "Ranged", ammo = "Ammo",
	ap = "Attack power", crit = "Crit chance", spell = "Spell power", heal = "Healing",
	armor = "Armor", dodge = "Dodge chance", parry = "Parry chance", resist = "Resistances",
	mainskill = "Main hand skill", offskill = "Off hand skill", rangedskill = "Ranged skill", defense = "Defense",
	str = "Strength", agi = "Agility", sta = "Stamina", int = "Intellect", spi = "Spirit", none = "None",
}
local ICON_TITLES = { "Top left stat icon", "Top right stat icon", "Bottom right stat icon", "Bottom left stat icon" }

Hero.ICON_NAMES, Hero.ICON_TITLES = ICON_NAMES, ICON_TITLES

-- Right-click menu of a stat icon (or one opened for it elsewhere,
-- `owner`): what it shows. Without the menu API a click steps to the next
-- choice.
function Hero:OpenIconMenu(index, owner)
	local current = self:IconChoices()[index]
	local items = {}
	for _, kind in ipairs(Hero.ICON_KINDS) do
		items[#items + 1] = {
			text = ICON_NAMES[kind], checked = current == kind,
			func = function() self:SetIconChoice(index, kind) end,
		}
	end
	if not ns:ShowMenu(owner or self.stats[index], ICON_TITLES[index], items) then
		local kinds = Hero.ICON_KINDS
		for i, kind in ipairs(kinds) do
			if kind == current then
				self:SetIconChoice(index, kinds[i % #kinds + 1])
				break
			end
		end
	end
end

-- The stat icon choices of this character's class.
function Hero:IconChoices()
	local _, class = UnitClass("player")
	local icons = ns.db.consoleOpts.icons
	class = class or "UNKNOWN"
	icons[class] = icons[class] or { "main", "none", "none" }
	-- The fourth icon was always armour before it could be changed.
	icons[class][4] = icons[class][4] or "armor"
	return icons[class]
end

local function formIcons()
	local id = GetShapeshiftFormID and GetShapeshiftFormID()
	local icons = id and FORM_ICONS[id]
	if icons and icons[1] == "dire" then
		return { ns:ArtPath("other\\direbear_claw"), icons[2] }
	end
	return icons
end

function Hero:UpdateStats()
	local mine = self.viewUnit == "player"
	if not mine then
		hideInfo()
	end
	for _, f in ipairs(self.stats) do
		f:SetShown(mine)
		f.label:SetShown(mine)
		f.value:SetShown(mine)
	end
	if not mine then
		return
	end
	local choices = self:IconChoices()
	local form = formIcons()
	for i, f in ipairs(self.stats) do
		f.kind = choices[i] or "none"
		-- An empty icon stays as a bare socket, so it can still be right-clicked.
		local shown = f.kind ~= "none"
		f.label:SetShown(shown)
		f.value:SetShown(shown)
		f.icon:SetAlpha(shown and 1 or 0.6)
		if not shown then
			f.icon:SetTexture(EMPTY_SLOT)
		else
			local ok, label, value = pcall(statValues, f.kind)
			if ok and type(value) == "string" and not isSecret(value) then
				lastStat[f.kind] = { label, value }
			else
				local last = lastStat[f.kind]
				label, value = last and last[1] or STAT_LABELS[f.kind], last and last[2] or ""
			end
			local iconOk, icon = pcall(statIcon, f.kind)
			if not iconOk then
				icon = nil
			end
			if form and SLOT[f.kind] == 16 then
				icon = form[1]
			elseif form and f.kind == "armor" then
				icon = form[2] or icon
			end
			-- Shrunk to fit its width; past the smallest size the game
			-- cuts it with "..." (it never wraps).
			ns:FitText(f.label, GOLD .. (label or "") .. "|r")
			f.value:SetText(value or "")
			f.icon:SetTexture(icon or ns:ArtPath(FIST))
		end
	end
end

-- Show `unit` ("player" or "target") on the hero screen. Touches no secure
-- frame, so it is safe in combat.
function Hero:SetView(unit)
	self.viewUnit = unit
	if self.model then
		self.model:ClearModel()
		self.RefreshModel()
	end
	self.hovering = false
	self:UpdateXP()
	self:UpdateRep()
	self:UpdateStats()
end

function Hero:SetIconChoice(index, kind)
	self:IconChoices()[index] = kind
	self:UpdateStats()
	ns.modules.config:Refresh()
end

----------------------------------------------------------------------------
-- Status icons: resting / in combat, group leader and PvP.

function Hero:CreateStatusIcons(holder)
	local rest = holder:CreateTexture(nil, "OVERLAY")
	rest:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
	local leader = holder:CreateTexture(nil, "OVERLAY")
	leader:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
	local pvp = holder:CreateTexture(nil, "OVERLAY")
	self.icons = { rest = rest, leader = leader, pvp = pvp }
end

function Hero:UpdateStatusIcons()
	local icons = self.icons
	if UnitAffectingCombat("player") then
		icons.rest:SetTexCoord(0.5, 1, 0, 0.484375)
		icons.rest:Show()
	elseif IsResting() then
		icons.rest:SetTexCoord(0, 0.5, 0, 0.421875)
		icons.rest:Show()
	else
		icons.rest:Hide()
	end
	icons.leader:SetShown(UnitIsGroupLeader and UnitIsGroupLeader("player") or false)
	local faction = UnitFactionGroup("player")
	if UnitIsPVPFreeForAll("player") then
		icons.pvp:SetTexture("Interface\\TargetingFrame\\UI-PVP-FFA")
		icons.pvp:Show()
	elseif faction and faction ~= "Neutral" and UnitIsPVP("player") then
		icons.pvp:SetTexture("Interface\\TargetingFrame\\UI-PVP-" .. faction)
		icons.pvp:Show()
	else
		icons.pvp:Hide()
	end
end

----------------------------------------------------------------------------

function Hero:OnEnable()
	self:CreatePortrait()
	local holder = CreateFrame("Frame", "ReforgedUIHero", ns.root)
	holder:SetFrameStrata("LOW")
	holder:SetAllPoints(ns.root)
	self.holder = holder
	self.health = makeBar(holder, 2, 10)
	ns:AddHealPrediction(self.health)
	self.power = makeBar(holder, 4, 9)
	self:CreateXP(holder)
	self:CreateRep(holder)
	self.stats = {}
	for i = 1, 4 do
		self.stats[i] = self:CreateStatIcon(holder, i)
	end
	self:CreateStatusIcons(holder)

	local function unitEvent(fn)
		return function(_, unit)
			if unit == "player" then fn() end
		end
	end
	local health = unitEvent(function() self:UpdateHealth() end)
	local power = unitEvent(function() self:UpdatePower() end)
	for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_HEAL_PREDICTION" }) do
		ns:On(e, health)
	end
	for _, e in ipairs({ "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }) do
		ns:On(e, power)
	end
	ns:On("PLAYER_DEAD", function() self:SetWarning(false) end)
	local xp = function() self:UpdateXP() end
	for _, e in ipairs({ "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "PLAYER_UPDATE_RESTING" }) do
		ns:On(e, xp)
	end
	local stats = ns:Throttle(function() self:UpdateStats() end, 0.2)
	for _, e in ipairs({ "UNIT_ATTACK_POWER", "UNIT_RANGED_ATTACK_POWER", "UNIT_INVENTORY_CHANGED", "UNIT_AURA",
		"UNIT_RESISTANCES", "UNIT_STATS", "UNIT_DAMAGE", "UNIT_ATTACK_SPEED", "UNIT_RANGEDDAMAGE", "UNIT_DEFENSE" }) do
		ns:On(e, unitEvent(stats))
	end
	for _, e in ipairs({ "UPDATE_SHAPESHIFT_FORM", "SPELLS_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED",
		"COMBAT_RATING_UPDATE", "SKILL_LINES_CHANGED" }) do
		ns:On(e, stats)
	end
	local status = function() self:UpdateStatusIcons() end
	for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_UPDATE_RESTING",
		"GROUP_ROSTER_UPDATE", "PARTY_LEADER_CHANGED", "UNIT_FACTION", "PLAYER_FLAGS_CHANGED" }) do
		ns:On(e, status)
	end
	ns:On("PLAYER_ENTERING_WORLD", function() self:Update() end)
end

function Hero:Update()
	self:UpdateHealth()
	self:UpdatePower()
	self:UpdateXP()
	self:UpdateRep()
	self:UpdateStats()
	self:UpdateStatusIcons()
end

function Hero:OnLayout(L)
	place(self.portraitBg, L.portraitBg)
	place(self.model, L.portrait)
	place(self.flatPortrait, L.portrait)
	place(self.click, L.portrait)
	self.RefreshModel()
	place(self.health, L.health)
	place(self.power, L.power)

	local xp, X = self.xp, L.xp
	-- The level line a point smaller on the flatter bar, to fit its window.
	xp.level.fitSize = L.rep and LEVEL_SIZE - 1 or LEVEL_SIZE
	Hero.PlaceLevelPlate(xp, X)
	place(xp.rested, X.bar)
	place(xp.hover, X.hover)
	if L.rep then
		place(self.rep.border, L.rep.border)
		place(self.rep.bg, L.rep)
		place(self.rep.fill, L.rep)
		place(self.rep.hover, L.rep.hover)
	end

	for i, f in ipairs(self.stats) do
		local r = L.statIcons[i]
		place(f, r)
		place(f.label, r.label)
		place(f.value, r.value)
	end

	place(self.icons.rest, L.restIcon)
	place(self.icons.leader, L.leaderIcon)
	place(self.icons.pvp, L.pvpIcon)
	self:Update()
end
