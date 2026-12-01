-- Our own target display, in one of two modes (db.consoleOpts.targetMode):
--
--  * "swap" (the default), as selecting a unit in Warcraft III: while you
--    have a target the hero screen shows it - its portrait in the arch, its
--    name and level line over the experience bar, and its health and power
--    bars, your combo points and its cast bar in place of the stat icons.
--    The small bars under the portrait stay yours.
--  * "plate": a miniature hero screen stands on the wall above the stats
--    panel: the target's portrait in an arch with its health and power bars
--    in the arch's foot, and an info window with its name over a small level
--    plate, combo points and cast bar. One texture per theme
--    (Layout.TARGET_ART); the level plate and bars are the hero screen's own
--    (Hero.CreateLevelPlate, Hero.MakeBar).
--
-- Optionally, in either mode, a small target bar (name, level, health and
-- power, and its cast bar under it while it casts) stands on its own where
-- the player drags it, and the same for the target's target (see "The
-- target bar").
--
-- In both, the target's target is a small unit icon in the theme's trim on
-- the wall above the portrait (your pet's, Pet.lua, stands beside it), and
-- the target's buffs and debuffs (Blizzard's own icons, see below) beside
-- it, above the plate in plate mode. Clicks go to our own secure unit
-- buttons: left-click targets the unit, right-click opens its menu. Their visibility follows the units
-- through RegisterUnitWatch, so nothing secure is shown, hidden or moved in
-- combat; the swap itself only changes non-secure visuals.
--
-- Health and power can be "secret" values: they go straight into status bars,
-- text is formatted under pcall and they are never compared. Blizzard's
-- target frame and its target-of-target frame are made invisible.

local _, ns = ...
local Target = ns:RegisterModule("target", {})

local BAR_TEXTURE = "Interface\\TargetingFrame\\UI-StatusBar"
local MAX_COMBO = 5
Target.MODES = { "swap", "plate" }

local REACTION = {
	hostile = { 1, 0.2, 0.15 },
	neutral = { 1, 0.9, 0 },
	friendly = { 0.2, 1, 0.2 },
	player = { 0.25, 0.55, 1 }, -- the target of target is you
}
local TAPPED = { 0.6, 0.6, 0.6 }
-- Rare, elite and boss targets, said three ways: the word in the level line,
-- a short mark after the level on the target bars ("+" as on Blizzard's own
-- frames), and a small tag over the portrait (on the bars' top edge) in the
-- colours of Blizzard's dragons: gold for elite, silver for rare, a gold
-- edge on a silver rare elite, red for a boss. Where the target has a
-- portrait (the hero screen, the wall plate) a dragon wraps around it instead
-- of the tag (consoleOpts.targetDragon): gold and winged for elite, silver
-- for rare, silver and winged for rare elite; a boss gets the gold one and
-- keeps its tag.
local GOLD, SILVER = { 1, 0.82, 0 }, { 0.8, 0.88, 1 }
local CLASSIFICATION = {
	elite = { text = ELITE or "Elite", short = "+", color = GOLD, dragon = "elite" },
	rareelite = { text = "Rare Elite", short = "R+", color = SILVER, edge = GOLD, dragon = "rareelite" },
	rare = { text = "Rare", short = "R", color = SILVER, dragon = "rare" },
	worldboss = { text = BOSS or "Boss", short = "", color = { 1, 0.35, 0.2 }, dragon = "elite", keepTag = true },
}

local isSecret = ns.IsSecret
local activeLayoutName -- below, with the aura spot checks (ns:ActiveEditLayout)

local function font(fs, size)
	if not ns:SetFont(fs, size) then
		fs:SetFontObject("GameFontHighlightSmall")
	end
end

local function place(region, r, anchor)
	ns.modules.console.Place(region, r, anchor)
end

----------------------------------------------------------------------------
-- Unit information (every call that may see a secret value is guarded)

-- "hostile", "neutral" or "friendly", as the unit stands to the player.
local function reactionKind(unit)
	local ok, kind = pcall(function()
		local r = UnitReaction(unit, "player")
		if r then
			return (r >= 5 and "friendly") or (r == 4 and "neutral") or "hostile"
		end
		if UnitCanAttack and UnitCanAttack("player", unit) then
			return "hostile"
		end
		return "friendly"
	end)
	return ok and kind or "neutral"
end
Target.ReactionKind = reactionKind

-- Name colour: class colour for players, grey when tapped by others, else
-- red, yellow or green by reaction.
local function nameColor(unit)
	local ok, r, g, b = pcall(function()
		if UnitIsPlayer(unit) then
			local _, classFile = UnitClass(unit)
			local c = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
			if c and c.r then
				return c.r, c.g, c.b
			end
		elseif UnitIsTapDenied and UnitIsTapDenied(unit) then
			return unpack(TAPPED)
		end
		return unpack(REACTION[reactionKind(unit)])
	end)
	if ok and r then
		return r, g, b
	end
	return unpack(REACTION.neutral)
end

-- The unit's classification (CLASSIFICATION), nil for a normal unit or
-- one that can't be read. Blizzard doesn't mark it secret, but in case.
local function classification(unit)
	local ok, c = pcall(UnitClassification, unit)
	if ok and ns.IsKnown(c) then
		return CLASSIFICATION[c]
	end
end
Target.Classification = classification

-- A word in its classification's colour.
local function colored(style, text)
	local r, g, b = unpack(style.color)
	local function hex(x)
		return math.floor(x * 255 + 0.5)
	end
	return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), text)
end

-- The classification tag: the word on a dark plate with a coloured edge.
local function makeTag(parent, level, size)
	local t = CreateFrame("Frame", nil, parent)
	t:SetFrameLevel(level)
	t.edge = t:CreateTexture(nil, "BACKGROUND")
	t.edge:SetAllPoints()
	t.fill = t:CreateTexture(nil, "BORDER")
	t.fill:SetPoint("TOPLEFT", 1, -1)
	t.fill:SetPoint("BOTTOMRIGHT", -1, 1)
	t.fill:SetColorTexture(0, 0, 0, 0.85)
	t.text = t:CreateFontString(nil, "OVERLAY")
	font(t.text, size)
	t.text:SetPoint("CENTER", 0, 0)
	t.size = size
	t:Hide()
	return t
end

local function setTag(t, style)
	if not style then
		t:Hide()
		return
	end
	t.text:SetText(style.text)
	t.text:SetTextColor(unpack(style.color))
	t.edge:SetColorTexture(unpack(style.edge or style.color))
	local w = t.text:GetStringWidth()
	if not ns.IsNumber(w) or w <= 0 then
		w = #style.text * t.size * 0.6
	end
	t:SetSize(w + 8, t.size + 5)
	t:Show()
end

-- The dragon around a portrait: a texture on `frame` (placed with the
-- portrait, Layout.DragonRect), drawn over the portrait and its frame art
-- and under the bars and text.
local function makeDragon(frame)
	local t = frame:CreateTexture(nil, "OVERLAY")
	t:Hide()
	return t
end

-- Shows the dragon for `style` (nil: none) and says whether it did; with the
-- option off there is none and the tag says it.
local function setDragon(t, style)
	local kind = style and style.dragon
	if not (t and kind and ns.db.consoleOpts.targetDragon) then
		if t then
			t:Hide()
		end
		return false
	end
	if t.kind ~= kind then
		t:SetTexture(ns:ArtPath("other\\dragon_" .. kind))
		t.kind = kind
	end
	t:Show()
	return true
end

-- The tag and the dragon for `style` together.
local function setMarks(v, style)
	local dragon = setDragon(v.dragon, style)
	setTag(v.tag, (not dragon or style.keepTag) and style or nil)
end

-- Your threat on the target, as the tooltip has it: the share of what it
-- takes to pull it (100 % while you hold it), on the same kind of plate as
-- the classification tag, coloured as the game's threat warnings (grey,
-- yellow, orange, red). Only while you are on its threat list, and with the
-- option on (consoleOpts.targetThreat). In some fights (bosses, in
-- instances) the numbers are secret: the percentage then goes to the font
-- string as is, for the client to format, in white, and only while you are
-- in combat (a secret can't be tested for 0).
local THREAT_COLORS = {
	[0] = { 0.69, 0.69, 0.69 }, { 1, 1, 0.47 }, { 1, 0.6, 0 }, { 1, 0, 0 },
}

local function threatColor(status)
	if not ns.IsNumber(status) then
		return 1, 1, 1
	end
	if GetThreatStatusColor then
		local ok, r, g, b = pcall(GetThreatStatusColor, status)
		if ok and ns.IsNumber(r) and ns.IsNumber(g) and ns.IsNumber(b) then
			return r, g, b
		end
	end
	return unpack(THREAT_COLORS[status] or THREAT_COLORS[0])
end

-- Your threat on `unit`: the percentage (maybe secret) and the threat
-- status (maybe secret), or nothing when there is none to show.
local function threatOn(unit)
	if not (ns.db.consoleOpts.targetThreat and UnitDetailedThreatSituation and UnitExists(unit)) then
		return
	end
	local ok, _, status, pct = pcall(UnitDetailedThreatSituation, "player", unit)
	if not ok or pct == nil then
		return
	end
	if isSecret(pct) then
		if UnitAffectingCombat("player") then
			return pct, status
		end
		return
	end
	if ns.IsNumber(pct) and pct > 0 then
		return pct, status
	end
end

local function setThreat(t, unit)
	local pct, status = threatOn(unit)
	if pct == nil then
		t:Hide()
		return
	end
	local shown
	if isSecret(pct) then
		shown = pcall(t.text.SetFormattedText, t.text, "%.0f%%", pct)
	else
		t.text:SetText(("%d%%"):format(math.floor(pct + 0.5)))
		shown = true
	end
	if not shown then
		t:Hide()
		return
	end
	local r, g, b = threatColor(status)
	t.text:SetTextColor(r, g, b)
	t.edge:SetColorTexture(r, g, b)
	-- A secret percentage makes the string's width secret too.
	local w = t.text:GetStringWidth()
	if not ns.IsNumber(w) or w <= 0 then
		w = 4 * t.size * 0.6
	end
	t:SetSize(w + 8, t.size + 5)
	t:Show()
end
Target.ThreatOn = threatOn

-- "Level 12 Elite Humanoid", "Level ?? Boss Dragonkin", "Level 60 Warrior".
-- In instances any part can be secret: a part that can't be read is left
-- out (a secret level reads "??"), the rest still shows.
local function infoText(unit)
	local levelText = "??"
	pcall(function()
		local level = UnitLevel(unit)
		if not isSecret(level) and level and level > 0 then
			levelText = tostring(level)
		end
	end)
	local text = (LEVEL or "Level") .. " " .. levelText
	local style = classification(unit)
	if style then
		text = text .. " " .. colored(style, style.text)
	end
	pcall(function()
		local kind
		if UnitIsPlayer(unit) then
			kind = (UnitClass(unit))
		else
			kind = UnitCreatureType(unit)
		end
		if isSecret(kind) or kind then
			text = text .. " " .. kind
		end
	end)
	return text
end

-- 950, 12.3k, 123k, 1.2m: plain numbers only (secret ones are left to the
-- client's AbbreviateLargeNumbers).
local function short(n)
	if n >= 1e8 then
		return ("%dm"):format(n / 1e6)
	elseif n >= 1e6 then
		return ("%.1fm"):format(n / 1e6)
	elseif n >= 1e5 then
		return ("%dk"):format(n / 1e3)
	elseif n >= 1e4 then
		return ("%.1fk"):format(n / 1e3)
	end
	return tostring(n)
end

local function abbreviate(v)
	if type(v) == "number" and not isSecret(v) then
		return short(v)
	end
	return AbbreviateLargeNumbers and AbbreviateLargeNumbers(v) or v
end

-- "cur / max" for health and power; empty when the client will not say.
local function setPair(fs, cur, max)
	local ok = pcall(function()
		fs:SetFormattedText("%s / %s", abbreviate(cur), abbreviate(max))
	end)
	if not ok then
		fs:SetText("")
	end
end

local MIN_PAIR_SIZE = 6

-- setPair, then shrink the font until the text fits its width: never "...".
-- When the width cannot be measured (secret text), the smallest size.
local function fitPair(fs, cur, max)
	local path, size = fs:GetFont()
	fs.fitSize = fs.fitSize or size
	if path then
		ns:ResizeFont(fs, fs.fitSize)
	end
	setPair(fs, cur, max)
	local ok = pcall(function()
		local maxW = fs:GetWidth()
		local measure = fs.GetUnboundedStringWidth or fs.GetStringWidth
		size = fs.fitSize
		while measure(fs) > maxW and size > MIN_PAIR_SIZE do
			size = size - 1
			ns:ResizeFont(fs, size)
		end
	end)
	if not ok and path then
		ns:ResizeFont(fs, MIN_PAIR_SIZE)
	end
end

-- Whether the unit has no power bar (a maximum of 0). Unknown, as when the
-- value is secret, counts as having one.
local function noPower(max)
	if isSecret(max) then
		return false
	end
	local ok, none = pcall(function() return max == 0 end)
	return ok and none or false
end

local function comboPoints()
	if GetComboPoints then
		return GetComboPoints("player", "target")
	end
	local enum = Enum and Enum.PowerType and Enum.PowerType.ComboPoints
	return enum and UnitPower("player", enum) or 0
end

----------------------------------------------------------------------------
-- Building blocks

local function makeBar(parent, level, textSize)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetFrameLevel(level)
	bar:SetStatusBarTexture(BAR_TEXTURE)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(1)
	local back = bar:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0, 0, 0, 0.6)
	bar.back = back
	if textSize then
		bar.text = bar:CreateFontString(nil, "OVERLAY")
		font(bar.text, textSize)
		bar.text:SetPoint("CENTER")
		bar.text:SetTextColor(1, 1, 1)
		bar.text:SetWordWrap(false)
	end
	return bar
end

-- Five gold diamonds on dark sockets.
local function makeCombo(parent)
	local pips = {}
	for i = 1, MAX_COMBO do
		local socket = parent:CreateTexture(nil, "ARTWORK")
		socket:SetColorTexture(0, 0, 0, 0.8)
		local gem = parent:CreateTexture(nil, "OVERLAY")
		gem:SetColorTexture(1, 0.78, 0.1, 1)
		if socket.SetRotation then
			socket:SetRotation(math.pi / 4)
			gem:SetRotation(math.pi / 4)
		end
		pips[i] = { socket = socket, gem = gem }
	end
	return pips
end

local function placeCombo(pips, c, anchor)
	for i, pip in ipairs(pips) do
		local x = c.x + (i - 1) * c.step
		place(pip.socket, { x = x - 1, y = c.y - 1, w = c.size + 2, h = c.size + 2 }, anchor)
		place(pip.gem, { x = x + 1, y = c.y + 1, w = c.size - 2, h = c.size - 2 }, anchor)
	end
end

-- The target's cast bar: spell name inside, gold while casting, green while
-- channelling.
--
-- Cast info of any unit but the player and their pet is secret (Blizzard's
-- SecretWhenUnitSpellCastRestricted, everywhere, not only in instances): the
-- spell's name and its start and end can't be tested, compared or added up.
-- So they go into the bar untouched: its range is the cast's start to end
-- (in ms), its value the time now, and the client works out the fill. A
-- channel drains: the bar fills backwards in the background colour over a
-- green back, so the green that is left shrinks the same way. The bar goes
-- away on the cast's stop events (and at its end, when the end is known).
local CAST_COLOR, CHANNEL_COLOR = { 1, 0.7, 0 }, { 0.2, 0.85, 0.2 }
local INTERRUPT_COLOR, INTERRUPT_HOLD = { 0.85, 0.1, 0.1 }, 0.6
-- Seconds after a stop that can't be matched to the cast on the bar before
-- the cast is read again, and between reads while there is no cast.
local CAST_RECHECK, CAST_WATCH = 0.2, 0.5

-- `active` says a cast is on the bar: `endMS` may be secret, never tested.
-- `held` is the interrupt shown on it, if any (see interruptCast).
-- `castID` is the cast's id when it is known (casts only, channels have
-- none), `stoppedAt` when the bar last went away.
local function stopCast(bar)
	bar.active, bar.endMS, bar.channel, bar.held, bar.castID = false, nil, false, nil, nil
	bar.stoppedAt = GetTime()
	bar:Hide()
end

-- Interrupted: the bar stays a moment, full and red, saying so, as
-- Blizzard's does (and as ours did not, so Blizzard's showed instead). A
-- new cast in the meantime takes the bar over; its timer then lets it be.
local function interruptCast(bar)
	local held = {}
	bar.active, bar.endMS, bar.channel, bar.held, bar.castID = false, nil, false, held, nil
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(1)
	if bar.SetReverseFill then
		bar:SetReverseFill(false)
	end
	bar:SetStatusBarColor(INTERRUPT_COLOR[1], INTERRUPT_COLOR[2], INTERRUPT_COLOR[3])
	bar.back:SetColorTexture(0, 0, 0, 0.6)
	if bar.text then
		bar.text:SetText(_G.INTERRUPTED or "Interrupted")
	end
	bar:Show()
	C_Timer.After(INTERRUPT_HOLD, function()
		if bar.held == held then
			stopCast(bar)
		end
	end)
end

local function makeCast(parent, level, textSize)
	local bar = makeBar(parent, level, textSize)
	bar:Hide()
	bar:SetScript("OnUpdate", function(b)
		if not b.active then
			return
		end
		local now = GetTime() * 1000
		if not isSecret(b.endMS) and now >= b.endMS then
			stopCast(b)
			return
		end
		b:SetValue(now)
	end)
	return bar
end

-- The unit's cast or channel now: name, start and end (ms, maybe secret),
-- whether it is a channel and the cast's id (maybe secret, nil for a
-- channel); nothing when it casts nothing. A secret name means there is a
-- cast, so that is checked before the name is looked at.
local function castInfo(unit)
	local name, _, _, startMS, endMS, _, castID = UnitCastingInfo(unit)
	if isSecret(name) or name ~= nil then
		return name, startMS, endMS, false, castID
	end
	if UnitChannelInfo then
		name, _, _, startMS, endMS = UnitChannelInfo(unit)
		if isSecret(name) or name ~= nil then
			return name, startMS, endMS, true
		end
	end
end


local function showCast(bar, name, startMS, endMS, channel, castID)
	bar.channel = channel and true or false
	bar.castID = castID
	bar:SetMinMaxValues(startMS, endMS)
	bar:SetValue(GetTime() * 1000)
	if bar.SetReverseFill then
		bar:SetReverseFill(channel)
	end
	if channel then
		bar:SetStatusBarColor(0, 0, 0, 0.85)
		bar.back:SetColorTexture(CHANNEL_COLOR[1], CHANNEL_COLOR[2], CHANNEL_COLOR[3], 1)
	else
		bar:SetStatusBarColor(CAST_COLOR[1], CAST_COLOR[2], CAST_COLOR[3])
		bar.back:SetColorTexture(0, 0, 0, 0.6)
	end
	if bar.text then
		bar.text:SetText(name)
	end
	bar.active, bar.endMS, bar.held = true, endMS, nil
	bar:Show()
end

local function secureButton(name, unit, level)
	local b = CreateFrame("Button", name, ns.root, "SecureUnitButtonTemplate")
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(level)
	b:SetAttribute("unit", unit)
	b:SetAttribute("*type1", "target")
	b:SetAttribute("*type2", "togglemenu")
	b:RegisterForClicks("AnyUp")
	b.unit = unit
	b:SetScript("OnEnter", function(f)
		GameTooltip_SetDefaultAnchor(GameTooltip, f)
		GameTooltip:SetUnit(f.unit)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	RegisterUnitWatch(b)
	return b
end

----------------------------------------------------------------------------

function Target:Mode()
	return ns.db.consoleOpts.targetMode == "plate" and "plate" or "swap"
end

function Target:SetMode(mode)
	ns.db.consoleOpts.targetMode = mode == "plate" and "plate" or "swap"
	ns:RunOutOfCombat("target-buttons", function() self:PlaceButtons() end)
	-- Blizzard's aura icons follow, through the Edit Mode layout, which the
	-- game only takes in at a reload; and only in our layout.
	-- A frame the player placed in Edit Mode was placed for the other
	-- display: it comes along too (they can move it again).
	local placed = ns.db.consoleOpts.targetAuraOwn
	ns.db.consoleOpts.targetAuraOwn, ns.db.consoleOpts.targetAuraLast = nil, nil
	if placed then
		ns:Print("the target frame you moved in Edit Mode goes with the target display; move it again there if you like.")
	end
	ns:RunOutOfCombat("target-auras", function()
		ns:SetupEditMode(("the target's buffs and debuffs move %s once the UI reloads."):format(self:AuraSpotName()))
		local name = activeLayoutName()
		if name ~= ns.EDIT_LAYOUT then
			self:SayOtherLayout()
		end
	end)
	self:Refresh()
end

-- Where the aura icons go in this mode, for messages.
function Target:AuraSpotName()
	return self:PlateInUse() and "above the wall plate" or "beside the target of target"
end

activeLayoutName = function()
	return (ns:ActiveEditLayout())
end

-- Another Edit Mode layout is active: our places don't apply there.
function Target:SayOtherLayout()
	ns:SayOtherEditLayout(true)
end

-- Where Blizzard's target frame puts its first aura icon now, in UI units
-- (nil when it can't tell), and how far that is from where we want it.
function Target:AuraSpotNow()
	local tf, spot = _G.TargetFrame, self:AuraSpot()
	if not (tf and spot and tf.GetLeft) then
		return nil
	end
	local ok, x, y, off = pcall(function()
		local left, topY, scale = tf:GetLeft(), tf:GetTop(), tf:GetScale()
		if type(left) ~= "number" or type(topY) ~= "number" or type(scale) ~= "number" or scale <= 0 then
			return nil
		end
		local k = ns:ConsoleScale()
		local ax, ay = (left + ns.TARGET_AURA_X) * scale, (topY + ns.TARGET_AURA_Y) * scale
		return ax, ay, math.max(math.abs(ax - spot.x0 * k), math.abs(ay - spot.y * k))
	end)
	if ok and x then
		return x, y, off
	end
	return nil
end

-- Once a session, a while after login: if the icons are not where they
-- belong (another Edit Mode layout is active, or the game hasn't taken in
-- ours yet), say why in chat. No reload popup: some games hand the layout
-- back unchanged, and a popup at every login is worse than the icons.
function Target:CheckAuraSpot()
	if ns.db.consoleOpts.targetAuraOwn then
		return -- placed by the player in Edit Mode
	end
	local _, _, off = self:AuraSpotNow()
	if not off or off <= 4 then
		return
	end
	local name = activeLayoutName()
	if name ~= ns.EDIT_LAYOUT then
		ns:SayOtherEditLayout()
	else
		ns:Print(("the target's buffs and debuffs are not %s yet: Blizzard's target frame is %.0f away from its"
			.. " place in the %q Edit Mode layout. /reload should put it there."):format(
			self:AuraSpotName(), off, ns.EDIT_LAYOUT)
			.. " Or move the Target Frame where you like them in Edit Mode.")
	end
end

function Target:CreateSwap()
	-- The bars and cast bar that replace the stat icons; name, level line
	-- and portrait are the hero screen's own.
	local f = CreateFrame("Frame", nil, ns.root)
	f:SetFrameStrata("LOW")
	f:SetFrameLevel(10)
	f:SetAllPoints(ns.root)
	f:Hide()
	local v = { frame = f }
	v.health = makeBar(f, 11, 11)
	ns:AddHealPrediction(v.health)
	v.power = makeBar(f, 11, 10)
	v.healthText, v.powerText = v.health.text, v.power.text
	v.combo = makeCombo(f)
	v.cast = makeCast(f, 11, 9)
	-- Around the hero's portrait (placed in OnLayout): over the wall art and
	-- the portrait (BACKGROUND), under the hero's own bars (LOW, level 2 up).
	local dragon = CreateFrame("Frame", nil, f)
	dragon:SetFrameStrata("LOW")
	dragon:SetFrameLevel(1)
	dragon:SetAllPoints(f)
	v.dragon = makeDragon(dragon)
	-- Over the hero's portrait (placed in OnLayout).
	v.tag = makeTag(f, 20, 9)
	-- Your threat at the top of the portrait.
	v.threat = makeTag(f, 20, 9)
	self.swap = v
end

function Target:CreatePlate()
	local hero = ns.modules.hero
	-- The plate's own frame, its size and place (PlacePlate): everything on
	-- it is placed from its corner, so it all moves, grows and turns with it.
	local f = CreateFrame("Frame", "ReforgedUITargetPlate", ns.root)
	f:SetFrameStrata("LOW")
	f:SetFrameLevel(10)
	f:SetSize(1, 1)
	f:SetPoint("BOTTOMLEFT", ns.root, "BOTTOMLEFT", 0, 0)
	f:Hide()
	local v = { frame = f }
	-- Black behind the model, the model, then the plate over both: the arch
	-- window shapes the portrait, as on the hero screen.
	v.portraitBg = f:CreateTexture(nil, "BACKGROUND")
	v.portraitBg:SetTexture(ns:ArtPath("other\\black_background"))
	v.flatPortrait = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	v.flatPortrait:Hide()
	local model = CreateFrame("PlayerModel", nil, f)
	model:SetFrameLevel(11)
	model:SetScript("OnShow", function(m)
		ns:SetUnitModel(m, v.flatPortrait, "target")
	end)
	v.model = model
	local art = CreateFrame("Frame", nil, f)
	art:SetFrameLevel(12)
	art:SetAllPoints(f)
	v.art = art:CreateTexture(nil, "ARTWORK")
	-- Around the portrait, over the plate's art and under its bars and text.
	v.dragon = makeDragon(art)
	-- Over the plate: the hero screen's bars in the arch's foot, its level
	-- plate in the info window, combo points and cast bar under it.
	local top = CreateFrame("Frame", nil, f)
	top:SetFrameLevel(13)
	top:SetAllPoints(f)
	v.health = hero.MakeBar(top, 14, 9)
	ns:AddHealPrediction(v.health)
	v.power = hero.MakeBar(top, 14, 9)
	v.healthText, v.powerText = v.health.text, v.power.text
	-- The plate stands above the wall, and some themes' plates are open
	-- under the bars: a solid background, so the world doesn't show through
	-- the empty part of a bar.
	v.health.back:SetColorTexture(0, 0, 0, 1)
	v.power.back:SetColorTexture(0, 0, 0, 1)
	for _, fs in ipairs({ v.healthText, v.powerText }) do
		fs:SetJustifyH("CENTER")
		fs:SetWordWrap(false)
	end
	v.plate = hero.CreateLevelPlate(top, 13, 10)
	v.plate.bar:Hide() -- no experience fill for a target
	v.name, v.info = v.plate.name, v.plate.level
	v.combo = makeCombo(top)
	v.cast = makeCast(top, 15, 8)
	-- At the foot of the arch's window, over the portrait.
	v.tag = makeTag(top, 16, 9)
	v.tag:SetPoint("BOTTOM", model, "BOTTOM", 0, 3)
	-- Your threat at its top, under the arch.
	v.threat = makeTag(top, 16, 9)
	v.threat:SetPoint("TOP", model, "TOP", 0, -8)
	self.plate = v
	self:CreatePlateMover()
end

----------------------------------------------------------------------------
-- Moving the wall plate. Out of combat, hold Shift and drag it, or drag it
-- while Edit Mode is open (it shows then, target or not). It can also be
-- made bigger or smaller (db.consoleOpts.targetPlateSize) and turned the
-- other way (targetPlateMirror: portrait on the right). Its place is kept
-- in console units from the screen's bottom centre (targetPlateSpot), the
-- same on every theme. What belongs to it comes along: its cast bar, combo
-- points and classification tag are on it; the secure target button over
-- it and the target of target beside it follow after the drag (they are
-- secure, so out of combat); and the target's buffs and debuffs, which are
-- Blizzard's own and placed through the Edit Mode layout every character
-- shares, follow at the next reload, as with any change to their place.

ns.TARGET_PLATE_SIZE_MIN, ns.TARGET_PLATE_SIZE_MAX = 50, 150

-- The plate's size, 50-150 % in steps of 5 (a bad saved value reads as 100).
function ns:TargetPlateSize()
	local p = tonumber(self.db.consoleOpts.targetPlateSize) or 100
	p = math.floor(p / 5 + 0.5) * 5
	return math.max(self.TARGET_PLATE_SIZE_MIN, math.min(self.TARGET_PLATE_SIZE_MAX, p))
end

-- Whether the target shows on the plate (not on the hero screen).
function Target:PlateInUse()
	return not (self:Mode() == "swap" and ns.modules.hero.enabled)
end

function Target:PlateMirrored()
	return ns.db.consoleOpts.targetPlateMirror and true or false
end

-- Where the plate stands now, in console units: its corner and size, its
-- scale `k`, and whether the player moved it.
function Target:PlateRect()
	local L = self.layout
	local P = L.targetPlate.frame
	local k = ns:TargetPlateSize() / 100
	local w, h = P.w * k, P.h * k
	local spot = ns.db.consoleOpts.targetPlateSpot
	if type(spot) == "table" and ns.IsNumber(spot.x) and ns.IsNumber(spot.y) then
		-- On the screen, whatever its size now.
		local x = math.max(0, math.min(L.W - w, L.W / 2 + spot.x))
		local y = math.max(0, math.min(L.H - h, spot.y))
		return { x = x, y = y, w = w, h = h, k = k, moved = true }
	end
	-- On the wall, bigger or smaller about its middle, its foot where it was.
	return { x = P.x + (P.w - w) / 2, y = P.y, w = w, h = h, k = k, moved = false }
end

-- Puts the plate's frame in its place at its size. Its parts are placed on
-- it once per layout (PlacePlateParts) and only move with it.
function Target:PlacePlate()
	local f = self.plate.frame
	if not self.layout or f.dragging then
		return
	end
	local r, P = self:PlateRect(), self.layout.targetPlate.frame
	f:SetScale(r.k)
	f:SetSize(P.w, P.h)
	f:ClearAllPoints()
	-- The frame's own offsets are in its scale's units.
	f:SetPoint("BOTTOMLEFT", ns.root, "BOTTOMLEFT", r.x / r.k, r.y / r.k)
end

-- The target of target stands beside the plate's portrait once the plate
-- is moved (left of it, or right of it turned the other way), as it does
-- on the wall; else on the wall above the hero's portrait.
function Target:ToTSpot()
	local L = self.layout
	local T = L.tot.frame
	if not self:PlateInUse() then
		return T
	end
	local r = self:PlateRect()
	if not r.moved then
		return T
	end
	local P = L.targetPlate.frame
	local gap, dy = P.x - (T.x + T.w), T.y - P.y
	local rightSide = self:PlateMirrored()
	-- No room on that side at the screen's edge: the other side.
	if rightSide and r.x + r.w + gap + T.w > L.W then
		rightSide = false
	elseif not rightSide and r.x - gap - T.w < 0 then
		rightSide = true
	end
	local x = rightSide and r.x + r.w + gap or r.x - gap - T.w
	return { x = x, y = r.y + dy, w = T.w, h = T.h }
end

-- The plate's place, size or side changed: the secure buttons follow (out
-- of combat), and Blizzard's aura icons through the Edit Mode layout (left
-- for when Edit Mode closes if it is open: the game's own layout is being
-- edited then).
function Target:PlateMoved(auras)
	self:PlacePlate()
	self:PlacePlateParts()
	self:RefreshPlateModel()
	ns:RunOutOfCombat("target-buttons", function() self:PlaceButtons() end)
	if auras then
		self:PlateAurasFollow()
	end
end

function Target:PlateAurasFollow()
	if not self:PlateInUse() then
		return
	end
	if self.plateEditing then
		self.plateAurasPending = true
	else
		self:PlacePlateAuras()
	end
end

function Target:PlacePlateAuras()
	self.plateAurasPending = nil
	ns:RunOutOfCombat("target-auras", function()
		ns:SetupEditMode("the target's buffs and debuffs follow the wall plate once the UI reloads.")
	end)
end

-- A 3D model keeps the camera it had when its unit was set: once the plate
-- is scaled, moved or turned, the portrait would draw at its old size and
-- place (outside its window) until the next target. Set the unit again, as
-- the hero screen does after its layout. The stand-in has no model to fix.
function Target:RefreshPlateModel()
	local v = self.plate
	if not (v and v.frame:IsShown() and self:View() == v) then
		return
	end
	v.model:ClearModel()
	ns:SetUnitModel(v.model, v.flatPortrait, "target")
end

-- After a drag: the plate's corner from the screen's bottom centre.
function Target:SavePlateSpot()
	local f, root, L = self.plate.frame, ns.root, self.layout
	local k = f:GetScale()
	local left, bottom = f:GetLeft(), f:GetBottom()
	local rl, rb = root:GetLeft(), root:GetBottom()
	if L and ns.IsNumber(k) and ns.IsNumber(left) and ns.IsNumber(bottom) and ns.IsNumber(rl) and ns.IsNumber(rb) then
		ns.db.consoleOpts.targetPlateSpot = {
			x = math.floor(left * k - rl - L.W / 2 + 0.5),
			y = math.floor(bottom * k - rb + 0.5),
		}
	end
	if f.SetUserPlaced then
		f:SetUserPlaced(false) -- ours to save, not the client's layout cache
	end
	self:PlateMoved(true)
end

function Target:ResetPlateSpot()
	ns.db.consoleOpts.targetPlateSpot = false
	self:PlateMoved(true)
end

-- `later`: the aura icons follow later (PlateAurasFollow), as a slider
-- is let go.
function Target:SetPlateSize(pct, later)
	ns.db.consoleOpts.targetPlateSize = tonumber(pct) or 100
	ns.db.consoleOpts.targetPlateSize = ns:TargetPlateSize()
	self:PlateMoved(not later)
	return ns.db.consoleOpts.targetPlateSize
end

-- Turned the other way: the art and its windows swap sides (the text
-- stays readable). The buffs keep their place over the plate.
function Target:SetPlateMirrored(on)
	ns.db.consoleOpts.targetPlateMirror = on and true or false
	self:PlateMoved(false)
end

-- A frame over the plate that takes the mouse only while the plate can be
-- moved (Shift held out of combat, or Edit Mode open), over the secure
-- target button; dragging it drags the plate.
function Target:CreatePlateMover()
	local f = self.plate.frame
	local m = CreateFrame("Frame", "ReforgedUITargetPlateMover", f)
	m:SetFrameStrata("HIGH")
	m:SetAllPoints(f)
	-- While it can be moved in Edit Mode: Edit Mode's blue, and its name.
	m.highlight = m:CreateTexture(nil, "OVERLAY")
	m.highlight:SetAllPoints()
	m.highlight:SetColorTexture(0.25, 0.55, 1, 0.3)
	m.highlight:Hide()
	m.label = m:CreateFontString(nil, "OVERLAY")
	font(m.label, 14)
	m.label:SetPoint("CENTER")
	m.label:SetText("Wall plate")
	m.label:Hide()
	-- The plate is what moves (ns:StartDrag/StopDrag); it saves on drop.
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f.onDrop = function() self:SavePlateSpot() end
	m:RegisterForDrag("LeftButton")
	m:SetScript("OnDragStart", function()
		if self:PlateCanMove() then
			ns:StartDrag(f)
		end
	end)
	m:SetScript("OnDragStop", function() ns:StopDrag(f) end)
	-- Hidden mid-drag (Edit Mode closed, the target lost): end the drag here,
	-- or it would never let go of the mouse.
	f:SetScript("OnHide", function(frame)
		if ns:StopDrag(frame) then
			self:UpdatePlateMouse()
		end
	end)
	m:SetScript("OnEnter", function(frame)
		GameTooltip_SetDefaultAnchor(GameTooltip, frame)
		GameTooltip:SetText("Reforged UI: wall plate")
		GameTooltip:AddLine("Drag to move it. /rui plate reset puts it back on the wall.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	m:SetScript("OnLeave", GameTooltip_Hide)
	m:EnableMouse(false)
	self.plateMover = m

	for _, e in ipairs({ "MODIFIER_STATE_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
		ns:On(e, function() self:UpdatePlateMouse() end)
	end
	-- Shown and movable while Edit Mode is open, target or not; a move
	-- made there reaches the Edit Mode layout once it closes.
	ns:OnEditMode(function(open)
		self.plateEditing = open and true or false
		if not open and self.plateAurasPending then
			self:PlacePlateAuras()
		end
		self:Refresh()
	end)
end

function Target:PlateCanMove()
	if not self:PlateInUse() or InCombatLockdown() then
		return false
	end
	return self.plateEditing or (IsShiftKeyDown and IsShiftKeyDown()) and true or false
end

-- Click-through to the target button unless it can be moved; never let
-- go of in mid-drag.
function Target:UpdatePlateMouse()
	local m, f = self.plateMover, self.plate and self.plate.frame
	if not m then
		return
	end
	local movable = f:IsShown() and self:PlateCanMove() and true or false
	if movable or not f.dragging then
		m:EnableMouse(movable)
	end
	local editing = movable and self.plateEditing or false
	m.highlight:SetShown(editing)
	m.label:SetShown(editing)
end

-- Edit Mode without a target: an empty plate to place.
function Target:PlateStandIn()
	local v = self.plate
	v.model:ClearModel()
	v.flatPortrait:Hide()
	v.name:SetText("Target")
	v.name:SetTextColor(1, 1, 1)
	v.info:SetText("")
	for _, bar in ipairs({ v.health, v.power }) do
		bar:SetMinMaxValues(0, 1)
		bar:SetValue(1)
		bar.text:SetText("")
		bar:Show()
	end
	v.health:SetStatusBarColor(0, 1, 0)
	v.power:SetStatusBarColor(0.2, 0.4, 1)
	setMarks(v, nil)
	stopCast(v.cast)
	for _, pip in ipairs(v.combo) do
		pip.socket:Hide()
		pip.gem:Hide()
	end
end

-- A Warcraft III unit icon on a secure unit button (target of target,
-- pet): a square portrait over a small health bar (and a power bar), in the
-- theme's trim (Trim.lua, thinner than around a window). Its parts are placed relative to the button
-- (PlaceUnitIcon), so they move with it.
function Target.CreateUnitIcon(name, unit, level, power)
	local b = secureButton(name, unit, level)
	b.back = b:CreateTexture(nil, "BORDER")
	b.back:SetColorTexture(0, 0, 0, 1)
	b.portrait = b:CreateTexture(nil, "ARTWORK")
	b.portrait:SetTexCoord(0.12, 0.88, 0.12, 0.88)
	b.health = makeBar(b, level + 1)
	b.health:SetStatusBarColor(0.1, 0.9, 0.1)
	ns:AddHealPrediction(b.health)
	if power then
		b.power = makeBar(b, level + 1)
		b.power:SetStatusBarColor(0.2, 0.4, 1)
	end
	local holder = CreateFrame("Frame", nil, b)
	holder:SetFrameLevel(level + 2)
	holder:SetScale(ns.Layout.UNIT_TRIM_SCALE)
	holder:SetPoint("TOPLEFT", b.back, "TOPLEFT")
	holder:SetPoint("BOTTOMRIGHT", b.back, "BOTTOMRIGHT")
	b.trim = ReforgedUI.CreateTrim(holder)
	return b
end

-- Places a unit icon's parts from its layout `U` (Layout.lua's unitIcon).
function Target.PlaceUnitIcon(b, U)
	local o = U.frame
	local function at(region, r)
		region:ClearAllPoints()
		region:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", r.x - o.x, r.y - o.y)
		region:SetSize(math.max(r.w, 0.01), math.max(r.h, 0.01))
	end
	at(b.back, U.box)
	at(b.portrait, U.icon)
	at(b.health, U.health)
	if b.power and U.power then
		at(b.power, U.power)
	end
	b.trim:Paint()
end

function Target:CreateToT()
	local b = Target.CreateUnitIcon("ReforgedUITargetTarget", "targettarget", 32)
	-- Who it is, as Warcraft III's selection circles say it: a gem on the
	-- trim's top-right corner, red, yellow or green by reaction, blue for you.
	-- When an enemy has you targeted, crossed swords take the gem's place.
	local gem = CreateFrame("Frame", nil, b)
	gem:SetFrameLevel(b:GetFrameLevel() + 4)
	gem.socket = gem:CreateTexture(nil, "ARTWORK")
	gem.socket:SetColorTexture(0, 0, 0, 0.8)
	gem.socket:SetAllPoints()
	gem.stone = gem:CreateTexture(nil, "OVERLAY")
	gem.stone:SetColorTexture(1, 1, 1, 1)
	gem.stone:SetPoint("TOPLEFT", 1.5, -1.5)
	gem.stone:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
	if gem.socket.SetRotation then
		gem.socket:SetRotation(math.pi / 4)
		gem.stone:SetRotation(math.pi / 4)
	end
	gem.swords = gem:CreateTexture(nil, "OVERLAY", nil, 1)
	gem.swords:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
	gem.swords:SetTexCoord(0.5, 1, 0, 0.484375)
	gem.swords:SetPoint("TOPLEFT", -3, 3)
	gem.swords:SetPoint("BOTTOMRIGHT", 3, -3)
	gem.swords:Hide()
	b.reaction = gem
	-- The target's target has few events of its own; poll it while shown.
	local elapsed = 0
	b:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed > 0.2 then
			elapsed = 0
			self:UpdateToT()
		end
	end)
	b:HookScript("OnShow", function() self:UpdateToT() end)
	self.tot = b
	self:ApplyToTShown()
end

-- The target of target icon on the wall (or beside a moved plate) can be
-- turned off (db.consoleOpts.targetToT), for players who put the plate
-- where it gets in the way; the target of target bar can stand in for it.
-- It is a secure unit button shown by the unit watch, so this waits for
-- the end of combat.
function Target:ToTShown()
	return ns.db.consoleOpts.targetToT ~= false
end

function Target:ApplyToTShown()
	ns:RunOutOfCombat("target-tot-shown", function()
		local b = self.tot
		if self:ToTShown() then
			RegisterUnitWatch(b)
		else
			UnregisterUnitWatch(b)
			b:Hide()
		end
	end)
end

function Target:SetToTShown(on)
	ns.db.consoleOpts.targetToT = on and true or false
	self:ApplyToTShown()
end

----------------------------------------------------------------------------
-- Buffs and debuffs. In combat the client lets no addon read a target's
-- auras ("cannot be accessed when secret while tainted"), only Blizzard's
-- own code. So Blizzard's target frame stays, showing nothing but its aura
-- icons: its portrait, bars, art, cast bar and target of target are made
-- invisible, and the "Reforged UI" Edit Mode layout (EditMode.lua) places it,
-- buffs on top, so the icons stand on the wall beside the target of target
-- (above the plate in plate mode).

-- Where the first aura icon's bottom-left corner goes, in console units.
function Target:AuraSpot()
	local L = self.layout
	if not L then
		return nil
	end
	local T = L.targetAuras
	if not self:PlateInUse() then
		return T.swap
	end
	-- Above the plate: where the layout has it, as much higher as the plate
	-- grew, or over a moved plate's top from its left edge (the target of
	-- target stands beside it), as wide a room as on the wall.
	local r, P = self:PlateRect(), L.targetPlate.frame
	if r.moved then
		local x0 = r.x + 2
		return { x0 = x0, x1 = x0 + (T.plate.x1 - T.plate.x0), y = r.y + r.h + 4 }
	elseif r.k ~= 1 then
		return { x0 = T.plate.x0, x1 = T.plate.x1, y = T.plate.y + r.h - P.h }
	end
	return T.plate
end

-- Blizzard's target frame keeps only its aura icons. Its named parts (cast
-- bar, target of target, combo points...) are hidden whole. The unnamed
-- frames it groups the rest in are not, as the aura icons live in one of
-- them on modern clients: only what they hold at login is hidden, their
-- textures and text and, frame by frame, everything inside. Aura buttons,
-- which are made as auras appear, stay visible.
local function isAuraButton(f)
	local name = f.GetName and f:GetName()
	if type(name) == "string" and (name:find("Buff%d") or name:find("Debuff%d")) then
		return true
	end
	return (f.Icon or f.icon) and (f.Cooldown or f.cooldown) and true or false
end

local hiddenByUs = {}
local function concealedByUs(f)
	return hiddenByUs[f] or false
end

local function keepAuras(frame, depth)
	for _, region in ipairs({ frame:GetRegions() }) do
		ns:ConcealRegion(region)
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if not isAuraButton(child) then
			if child:GetName() or depth >= 5 then
				ns:Conceal(child)
				hiddenByUs[child] = true
			else
				keepAuras(child, depth + 1)
				hiddenByUs[child] = "parts"
				ns:RunOutOfCombat(child, function()
					if child.EnableMouse then
						child:EnableMouse(false)
					end
				end)
			end
		end
	end
end

-- The target's name and the strip behind it, tinted by reaction (yellow
-- when neutral). Blizzard shows and recolours them on every target change,
-- and the name could come back past its hidden alpha, so they are hidden
-- outright, not only made clear.
local stripsHidden = {}
local function hideNameStrips(tf)
	local content = tf.TargetFrameContent
	local main = content and content.TargetFrameContentMain
	for _, region in ipairs({ main and main.ReputationColor or false, tf.nameBackground or false,
		_G.TargetFrameNameBackground or false, main and main.Name or false, tf.name or false }) do
		if region and region.Hide then
			ns:ConcealRegion(region)
			region:Hide()
			if not stripsHidden[region] then
				stripsHidden[region] = true
				hooksecurefunc(region, "Show", region.Hide)
				if region.SetShown then
					hooksecurefunc(region, "SetShown", region.Hide)
				end
			end
		end
	end
end

-- Blizzard's target cast bar. Clear is not enough: on an interrupt it plays
-- its fade-out animation, which shows it again without a SetAlpha call, as
-- the default bar over the plate's name and level. It is no secure frame,
-- so it is kept hidden outright (shown again, hidden again).
local castBarHidden = {}
local function hideCastBar(bar)
	if not bar or ns.IsForbidden(bar) then
		return
	end
	ns:Conceal(bar)
	bar:Hide()
	if not castBarHidden[bar] then
		castBarHidden[bar] = true
		hooksecurefunc(bar, "Show", bar.Hide)
		bar:HookScript("OnShow", bar.Hide)
	end
end

function Target:KeepBlizzardAuras()
	local tf = TargetFrame
	if not tf then
		return
	end
	-- Again on each target change: parts Blizzard makes later get hidden too.
	keepAuras(tf, 1)
	hideNameStrips(tf)
	for _, f in ipairs({ tf.totFrame or TargetFrameToT, _G.TargetFrameNumericalThreat }) do
		ns:Conceal(f)
	end
	hideCastBar(tf.spellbar or _G.TargetFrameSpellBar)
	-- Clicks go to our own target button; the aura icons keep theirs.
	ns:RunOutOfCombat("target-frame-mouse", function() tf:EnableMouse(false) end)
end

-- The order of the aura icons. Blizzard's aura container lays out two
-- groups, one after the other from the frame's edge (buffs on top: from the
-- bottom row up): buffs first for a friendly target, debuffs first for any
-- other. With "Target buffs first" (consoleOpts.targetBuffsFirst) every
-- target counts as friendly to the container, so its buffs stand on the
-- bottom rows, on the portrait, and its debuffs come after them. The same
-- flag lets the container show other players' debuffs on hostile creatures
-- too, as the game's own "show all debuffs on target" option does.
-- Blizzard sets the flag again on each aura update (ConfigureAuraContainer,
-- hooked below), so turning the option off needs nothing more.
local function auraContainer(tf)
	local ok, c = pcall(function() return tf:GetAuraContainer() end)
	return ok and c or nil
end

local function putBuffsFirst(tf)
	if not ns.db.consoleOpts.targetBuffsFirst then
		return
	end
	local c = auraContainer(tf)
	if c then
		pcall(function() c:SetTargetIsFriendly(true) end)
	end
end

function Target:HookAuraOrder()
	local tf = TargetFrame
	if self.auraOrderHooked or not (tf and type(tf.ConfigureAuraContainer) == "function") then
		return
	end
	self.auraOrderHooked = true
	hooksecurefunc(tf, "ConfigureAuraContainer", putBuffsFirst)
end

function Target:SetBuffsFirst(on)
	ns.db.consoleOpts.targetBuffsFirst = on and true or false
	if on and TargetFrame then
		putBuffsFirst(TargetFrame)
	end
end

-- For /rui auras: where Blizzard's target frame and its aura icons are.
function Target:DescribeAuras()
	local function n(v)
		local ok, text = pcall(function() return ("%.0f"):format(v) end)
		return ok and text or "?"
	end
	local lines = {}
	local api = C_EditMode
	if api and api.GetLayouts then
		local ok, info = pcall(api.GetLayouts)
		if ok and type(info) == "table" then
			local presets = 2
			local manager = _G.EditModePresetLayoutManager
			if manager and manager.GetCopyOfPresetLayouts then
				local okP, list = pcall(manager.GetCopyOfPresetLayouts, manager)
				presets = okP and type(list) == "table" and #list or presets
			end
			local layout = (info.layouts or {})[(info.activeLayout or 0) - presets]
			lines[#lines + 1] = ("Edit Mode layout: %s (%s)"):format(tostring(info.activeLayout),
				layout and tostring(layout.layoutName) or "a preset")
		end
	end
	local tf = TargetFrame
	if not tf then
		lines[#lines + 1] = "no TargetFrame"
		return lines
	end
	lines[#lines + 1] = ("TargetFrame: shown %s, alpha %s, left %s, top %s, scale %s, buffs on top %s"):format(
		tostring(tf:IsShown()), n(tf:GetAlpha() * 100), n(tf:GetLeft()), n(tf:GetTop()), n(tf:GetScale() * 100),
		tostring(tf.buffsOnTop))
	local auras, kids = {}, {}
	for _, child in ipairs({ tf:GetChildren() }) do
		local name = child:GetName() or ("<" .. child:GetObjectType() .. ">")
		local by = concealedByUs(child)
		kids[#kids + 1] = ("%s%s%s"):format(name, child:IsShown() and "" or " (hidden)",
			by == "parts" and " (parts hidden)" or by and " (hidden by us)" or "")
	end
	local function scan(frame, path, depth)
		for i, child in ipairs({ frame:GetChildren() }) do
			local name = child:GetName() or (path .. "." .. i)
			if isAuraButton(child) then
				if child:IsShown() then
					auras[#auras + 1] = ("%s at %s,%s alpha %s"):format(name, n(child:GetLeft()), n(child:GetBottom()),
						n((child.GetEffectiveAlpha and child:GetEffectiveAlpha() or child:GetAlpha()) * 100))
				end
			elseif depth < 5 then
				scan(child, name, depth + 1)
			end
		end
	end
	scan(tf, "TargetFrame", 1)
	lines[#lines + 1] = ("children (%d): %s"):format(#kids, table.concat(kids, ", "))
	local c = auraContainer(tf)
	-- The flag can be secret (Blizzard sets it from UnitIsFriend).
	local okF, order = pcall(function()
		local friendly = c:IsTargetFriendly()
		return friendly == true and "buffs first" or friendly == false and "debuffs first" or "?"
	end)
	lines[#lines + 1] = ("aura order: %s (buffs first wanted: %s, hooked: %s)"):format(
		not c and "no aura container" or okF and order or "unreadable",
		tostring(ns.db.consoleOpts.targetBuffsFirst and true or false), tostring(self.auraOrderHooked or false))
	-- Anything of the frame still drawn, besides the aura icons.
	local drawn = {}
	local function regions(frame, path, depth)
		for i, region in ipairs({ frame:GetRegions() }) do
			if region:IsVisible() and region:GetAlpha() > 0 then
				drawn[#drawn + 1] = ("%s at %s,%s"):format(region:GetName() or (region.GetParentKey and region:GetParentKey()) or (path .. ":" .. i),
					n(region:GetLeft()), n(region:GetBottom()))
			end
		end
		for i, child in ipairs({ frame:GetChildren() }) do
			if depth < 5 and not isAuraButton(child) and child:IsVisible() and child:GetAlpha() > 0 then
				regions(child, child:GetName() or (path .. "." .. i), depth + 1)
			end
		end
	end
	regions(tf, "TargetFrame", 1)
	lines[#lines + 1] = ("still drawn (%d): %s"):format(#drawn, table.concat(drawn, ", ", 1, math.min(#drawn, 6)))
	lines[#lines + 1] = ("aura icons shown: %d%s"):format(#auras, #auras > 0 and (": " .. table.concat(auras, "; ", 1,
		math.min(#auras, 4))) or "")
	-- Out of combat the auras can be read, to tell "none" from "not drawn".
	local api2 = _G.C_UnitAuras
	if api2 and api2.GetAuraDataByIndex then
		local counts = {}
		for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
			local count = 0
			for i = 1, 40 do
				local ok, data = pcall(api2.GetAuraDataByIndex, "target", i, filter)
				if not ok then
					count = "unreadable"
					break
				elseif type(data) ~= "table" then
					break
				end
				count = count + 1
			end
			counts[#counts + 1] = filter:lower() .. " " .. tostring(count)
		end
		lines[#lines + 1] = "target has: " .. table.concat(counts, ", ")
	end
	for _, key in ipairs({ "auraPools", "buffPool", "debuffPool" }) do
		local pool = tf[key]
		if pool then
			local ok, active = pcall(function() return pool:GetNumActive() end)
			lines[#lines + 1] = ("%s: %s active"):format(key, ok and tostring(active) or "?")
		end
	end
	local spot, L = self:AuraSpot(), self.layout
	if spot and L then
		local k = ns:ConsoleScale()
		lines[#lines + 1] = ("wanted: first icon at %s,%s"):format(n(spot.x0 * k), n(spot.y * k))
		if ns.db.consoleOpts.targetAuraOwn then
			lines[#lines + 1] = "placed by you in Edit Mode (/rui auras reset puts them back)"
		end
		local x, y, off = self:AuraSpotNow()
		lines[#lines + 1] = x and ("now: first icon at %s,%s (%s off)"):format(n(x), n(y), n(off)) or "now: unknown"
		local want, fit = ns:TargetAuraSize(spot)
		lines[#lines + 1] = want and ("wanted size: %d%%, fits %d%%"):format(want, fit) or "wanted size: as Edit Mode has it"
	end
	return lines
end

function Target:OnEnable()
	self:KeepBlizzardAuras()
	self:HookAuraOrder()

	self:CreateSwap()
	self:CreatePlate()
	-- Clicks on the target: over the hero's portrait in swap mode, over the
	-- plate in plate mode (above the hero's own player button).
	self.button = secureButton("ReforgedUITargetButton", "target", 30)
	self:CreateToT()
	self:CreateBar()

	local function unitEvent(events, fn)
		for _, e in ipairs(events) do
			ns:On(e, function(_, unit)
				if unit == "target" then
					fn(self)
				end
			end)
		end
	end
	unitEvent({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_HEAL_PREDICTION" }, self.UpdateHealth)
	unitEvent({ "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }, self.UpdatePower)
	unitEvent({ "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION", "UNIT_CLASSIFICATION_CHANGED" }, self.UpdateName)
	unitEvent({ "UNIT_MODEL_CHANGED", "UNIT_PORTRAIT_UPDATE" }, self.UpdateModel)
	unitEvent({ "UNIT_TARGET" }, self.UpdateToT)
	unitEvent({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_HEAL_PREDICTION", "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT",
		"UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION",
		"UNIT_CLASSIFICATION_CHANGED" }, self.UpdateBar)
	for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
		"UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
		"UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE" }) do
		ns:On(e, function(_, unit, castGUID)
			if unit == "target" then
				self:UpdateCast(e, castGUID)
			end
		end)
	end
	-- A cast that started where we couldn't hear it (the target out of range
	-- then) is picked up while it lasts.
	local watch, since = CreateFrame("Frame"), 0
	watch:SetScript("OnUpdate", function(_, elapsed)
		since = since + (elapsed or 0)
		if since >= CAST_WATCH then
			since = 0
			self:RecheckCast(CAST_WATCH)
		end
	end)
	ns:On("PLAYER_TARGET_CHANGED", function()
		self:KeepBlizzardAuras()
		self:Refresh()
	end)
	ns:On("PLAYER_COMBO_POINTS", function() self:UpdateCombo() end)
	-- Threat: the target's threat list (any unit's, so the event's unit isn't
	-- checked), your threat status, and leaving combat (gone with it).
	for _, e in ipairs({ "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "PLAYER_REGEN_DISABLED",
		"PLAYER_REGEN_ENABLED" }) do
		ns:On(e, function() self:UpdateThreat() end)
	end
	ns:On("PLAYER_ENTERING_WORLD", function()
		if self.auraSpotChecked then
			return
		end
		self.auraSpotChecked = true
		C_Timer.After(5, function()
			ns:RunOutOfCombat("target-aura-check", function() self:CheckAuraSpot() end)
		end)
	end)
	ns:On("UNIT_POWER_UPDATE", function(_, unit)
		if unit == "player" then self:UpdateCombo() end
	end)
end

-- The view that shows the target now (nil without a target).
function Target:View()
	return self.active
end

-- Switch between the player's hero screen, the swapped one and the plate.
-- Runs on PLAYER_TARGET_CHANGED, in combat too: touches no secure frame.
function Target:Refresh()
	local hero = ns.modules.hero
	local has = UnitExists("target") and true or false
	local swap = self:Mode() == "swap" and hero.enabled
	local active
	if has then
		active = swap and self.swap or self.plate
	end
	self.active = active
	self:RefreshBar()
	self.swap.frame:SetShown(active == self.swap)
	-- In Edit Mode the plate shows to be moved, target or not.
	local standIn = not has and self.plateEditing and self:PlateInUse() or false
	self.plate.frame:SetShown(active == self.plate or standIn)
	if standIn then
		self:PlateStandIn()
	end
	self:UpdatePlateMouse()
	if hero.enabled then
		local want = active == self.swap and "target" or "player"
		if want == "target" or hero.viewUnit ~= "player" then
			hero:SetView(want)
		end
	end
	if active then
		self:UpdateAll()
	end
end

function Target:UpdateAll()
	self:UpdateModel()
	self:UpdateName()
	self:UpdateHealth()
	self:UpdatePower()
	self:UpdateCombo()
	self:UpdateCast()
	self:UpdateToT()
	self:UpdateThreat()
end

function Target:UpdateModel()
	local v = self:View()
	if not v then
		return
	end
	if v == self.swap then
		ns.modules.hero.RefreshModel()
	else
		v.model:ClearModel()
		ns:SetUnitModel(v.model, v.flatPortrait, "target")
	end
end

-- Name and level line: the hero screen's in swap mode, the plate's own.
function Target:UpdateName()
	local v = self:View()
	if not v then
		return
	end
	local name, info = v.name, v.info
	if v == self.swap then
		local xp = ns.modules.hero.xp
		name, info = xp.name, xp.level
	end
	ns:FitText(name, ns:FullName("target"))
	name:SetTextColor(nameColor("target"))
	ns:FitText(info, infoText("target"))
	setMarks(v, classification("target"))
end

function Target:SetDragonShown(on)
	ns.db.consoleOpts.targetDragon = on and true or false
	self:UpdateName()
end

-- Your threat on the target, on whichever of its displays are shown.
function Target:UpdateThreat()
	local v = self:View()
	if v then
		setThreat(v.threat, "target")
	end
	local bar = self.bar
	if bar and bar.threat and bar.frame:IsShown() and UnitExists("target") then
		setThreat(bar.threat, "target")
	end
end

function Target:SetThreatShown(on)
	ns.db.consoleOpts.targetThreat = on and true or false
	self:UpdateThreat()
end

function Target:UpdateHealth()
	local v = self:View()
	if not v then
		return
	end
	local cur, max = UnitHealth("target"), UnitHealthMax("target")
	v.health:SetMinMaxValues(0, max)
	v.health:SetValue(cur)
	ns:UpdateHealPrediction(v.health, "target", max)
	local tapped = UnitIsTapDenied and UnitIsTapDenied("target")
	if not isSecret(tapped) and tapped then
		v.health:SetStatusBarColor(unpack(TAPPED))
	elseif v == self.plate then
		v.health:SetStatusBarColor(0, 1, 0) -- the hero's green
	else
		v.health:SetStatusBarColor(0.1, 0.85, 0.1)
	end
	if v == self.plate then
		fitPair(v.healthText, cur, max)
	else
		setPair(v.healthText, cur, max)
	end
end

function Target:UpdatePower()
	local v = self:View()
	if not v then
		return
	end
	local ptype, token = UnitPowerType("target")
	local cur, max = UnitPower("target", ptype), UnitPowerMax("target", ptype)
	v.power:SetMinMaxValues(0, max)
	v.power:SetValue(cur)
	local r, g, b = 0.2, 0.4, 1
	local c = PowerBarColor and token and PowerBarColor[token]
	if token ~= "MANA" and c and c.r then
		r, g, b = c.r, c.g, c.b
	end
	v.power:SetStatusBarColor(r, g, b)
	if v == self.plate then
		-- The arch's second slot stays empty for units without power.
		v.power:SetShown(not noPower(max))
		fitPair(v.powerText, cur, max)
	else
		setPair(v.powerText, cur, max)
	end
end

-- Lit gems for the player's combo points; the row only shows with any.
function Target:UpdateCombo()
	local v = self:View()
	if not v then
		return
	end
	local ok = pcall(function()
		local n = comboPoints() or 0
		for i, pip in ipairs(v.combo) do
			pip.socket:SetShown(n > 0)
			pip.gem:SetShown(i <= n)
		end
	end)
	if not ok then
		for _, pip in ipairs(v.combo) do
			pip.socket:Hide()
			pip.gem:Hide()
		end
	end
end

-- Every cast bar showing the target: the console's (swap or plate) and the
-- target bar's.
function Target:CastBars()
	local bars = {}
	local v = self:View()
	if v then
		bars[#bars + 1] = v.cast
	end
	if self.bar and self.bar.frame:IsShown() and UnitExists("target") then
		bars[#bars + 1] = self.bar.cast
	end
	return bars
end

-- `event` is the spellcast event that asked (nil on a target change) and
-- `castGUID` the cast it is about. A stop hides the bar outright: the cast's
-- info may not be gone yet, and a secret end can't be waited for. But only
-- the stop of the cast on the bar: a failed second spell (pressed while it
-- casts), or the last cast's stop coming after the next one's start, would
-- hide a cast that goes on. When the ids can't be compared (secret, or not
-- given), the bar goes anyway and the cast is read again a moment later.
local CAST_STOPS = { UNIT_SPELLCAST_STOP = false, UNIT_SPELLCAST_FAILED = false,
	UNIT_SPELLCAST_INTERRUPTED = false, UNIT_SPELLCAST_CHANNEL_STOP = true }
-- Whether `castGUID` is the cast on the bar: true, false, or nil when that
-- can't be told.
local function sameCast(bar, castGUID)
	local id = bar.castID
	if id == nil or castGUID == nil or isSecret(id) or isSecret(castGUID) then
		return nil
	end
	return id == castGUID
end

local function readCast(bar)
	local ok, name, startMS, endMS, channel, castID = pcall(castInfo, "target")
	if ok and (isSecret(name) or name ~= nil) then
		if pcall(showCast, bar, name, startMS, endMS, channel, castID) then
			return true
		end
	end
	return false
end

function Target:UpdateCast(event, castGUID)
	local stopChannel = event and CAST_STOPS[event]
	local recheck = false
	for _, bar in ipairs(self:CastBars()) do
		if stopChannel ~= nil then
			if bar.active and bar.channel == stopChannel then
				local same = not stopChannel and sameCast(bar, castGUID)
				if same ~= false then
					if event == "UNIT_SPELLCAST_INTERRUPTED" then
						interruptCast(bar)
					else
						stopCast(bar)
					end
					recheck = recheck or same == nil
				end
			end
		elseif not readCast(bar) then
			stopCast(bar)
		end
	end
	if recheck then
		C_Timer.After(CAST_RECHECK, function() self:RecheckCast() end)
	end
end

-- Read the target's cast again for every bar without one (an interrupt
-- shown on it gives way to a cast still going). `quiet`: only bars that have
-- been without a cast that long, so a cast just stopped isn't read back
-- from info the game hasn't cleared yet.
function Target:RecheckCast(quiet)
	if not UnitExists("target") then
		return
	end
	local now = GetTime()
	for _, bar in ipairs(self:CastBars()) do
		if not bar.active and not (quiet and (bar.held or now - (bar.stoppedAt or 0) < quiet)) then
			readCast(bar)
		end
	end
end

-- Target of target: portrait, health and its reaction gem: blue for you,
-- else green, yellow or red by reaction.
function Target:UpdateToT()
	local tot = self.tot
	if not UnitExists("targettarget") then
		return
	end
	SetPortraitTexture(tot.portrait, "targettarget")
	local isMe = UnitIsUnit and UnitIsUnit("targettarget", "player")
	if isSecret(isMe) then
		isMe = false -- not known in instances: coloured by reaction instead
	end
	local kind = isMe and "player" or reactionKind("targettarget")
	tot.kind = kind
	local c = REACTION[kind]
	local gem = tot.reaction
	gem.stone:SetVertexColor(c[1], c[2], c[3], 1)
	local warn = kind == "player" and reactionKind("target") == "hostile"
	gem.socket:SetShown(not warn)
	gem.stone:SetShown(not warn)
	gem.swords:SetShown(warn)
	local max = UnitHealthMax("targettarget")
	tot.health:SetMinMaxValues(0, max)
	tot.health:SetValue(UnitHealth("targettarget"))
	ns:UpdateHealPrediction(tot.health, "targettarget", max)
end

----------------------------------------------------------------------------
-- The target bar (db.consoleOpts.targetBar, off by default): the target's
-- name, level, health and power (and its cast bar, hung under it while it
-- casts) in a small free-standing frame the player
-- can put anywhere, nearer the middle of the screen than the console's
-- target display. It is shown in both modes, beside that display. Not
-- secure, so it shows and hides in combat; it is click-through except while
-- Shift is held out of combat or Edit Mode is open, when it can be dragged
-- (in combat Shift is left to the player's own keybinds). Its place is
-- its own (db.consoleOpts.targetBarPos, from the screen's centre) and never
-- feeds the Edit Mode layout.
--
-- The target of target bar (db.consoleOpts.totBar, off by default) is the
-- same window for the target's target, without a cast bar, placed on its
-- own (totBarPos); it starts to the right of the target bar. Both share a
-- size (db.consoleOpts.targetBarSize, 100-200 %), for players who want them
-- bigger.

local BAR_W, BAR_NAME_H, BAR_HEALTH_H, BAR_POWER_H, BAR_CAST_H = 230, 16, 18, 10, 14
local BAR_SPOT = { x = 0, y = -150 }
ns.TARGET_BAR_SIZE_MIN, ns.TARGET_BAR_SIZE_MAX = 100, 200

-- One spec per bar: its unit, its settings and the words it uses.
local BAR_SPECS = {
	{
		id = "target", unit = "target", global = "ReforgedUITargetBar", key = "targetBar", posKey = "targetBarPos",
		spot = BAR_SPOT, cast = true, title = "target bar", standIn = "Target", slash = "targetbar",
	},
	{
		id = "tot", unit = "targettarget", global = "ReforgedUITargetTargetBar", key = "totBar", posKey = "totBarPos",
		spot = { x = BAR_SPOT.x + BAR_W + 20, y = BAR_SPOT.y }, title = "target of target bar",
		standIn = "Target of target", slash = "totbar",
	},
}

-- The bars' size, 100-200 % (a bad saved value reads as 100).
function ns:TargetBarSize()
	local p = tonumber(self.db.consoleOpts.targetBarSize) or self.TARGET_BAR_SIZE_MIN
	return math.max(self.TARGET_BAR_SIZE_MIN, math.min(self.TARGET_BAR_SIZE_MAX, math.floor(p + 0.5)))
end

function Target:MakeUnitBar(spec)
	local f = CreateFrame("Frame", spec.global, UIParent, "BackdropTemplate")
	-- Above the console's buttons (the bag slots, the action grid), so it can
	-- stand over them; it lets clicks through to them.
	f:SetFrameStrata("HIGH")
	f:SetSize(BAR_W, BAR_NAME_H + BAR_HEALTH_H + BAR_POWER_H + 12)
	f:SetClampedToScreen(true)
	f:EnableMouse(false)
	if f.SetBackdrop then
		f:SetBackdrop({
			bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
		f:SetBackdropColor(0, 0, 0, 0.7)
		f:SetBackdropBorderColor(0.8, 0.7, 0.4, 1)
	end
	f:Hide()
	local v = { frame = f, spec = spec, unit = spec.unit }
	v.name = f:CreateFontString(nil, "OVERLAY")
	font(v.name, 12)
	v.name:SetJustifyH("LEFT")
	v.name:SetPoint("TOPLEFT", 6, -5)
	v.name:SetPoint("TOPRIGHT", -50, -5)
	v.name:SetHeight(BAR_NAME_H - 2)
	v.level = f:CreateFontString(nil, "OVERLAY")
	font(v.level, 11)
	v.level:SetJustifyH("RIGHT")
	v.level:SetPoint("TOPRIGHT", -6, -5)
	v.level:SetSize(44, BAR_NAME_H - 2)
	v.level:SetTextColor(1, 0.82, 0)
	-- Rare, elite or boss: a tag standing on the frame's top edge, over the level.
	v.tag = makeTag(f, f:GetFrameLevel() + 3, 9)
	v.tag:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -6, -3)
	if spec.unit == "target" then
		-- Your threat on its top edge, at the other end.
		v.threat = makeTag(f, f:GetFrameLevel() + 3, 9)
		v.threat:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 6, -3)
	end
	v.health = makeBar(f, f:GetFrameLevel() + 1, 11)
	v.health:SetPoint("TOPLEFT", 5, -(BAR_NAME_H + 3))
	v.health:SetPoint("TOPRIGHT", -5, -(BAR_NAME_H + 3))
	v.health:SetHeight(BAR_HEALTH_H)
	ns:AddHealPrediction(v.health)
	v.power = makeBar(f, f:GetFrameLevel() + 1, 9)
	v.power:SetPoint("TOPLEFT", v.health, "BOTTOMLEFT", 0, -1)
	v.power:SetPoint("TOPRIGHT", v.health, "BOTTOMRIGHT", 0, -1)
	v.power:SetHeight(BAR_POWER_H)
	if spec.cast then
		-- The target's cast, hung just under the frame while it casts.
		v.cast = makeCast(f, f:GetFrameLevel() + 1, 9)
		v.cast:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 5, -2)
		v.cast:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -5, -2)
		v.cast:SetHeight(BAR_CAST_H)
	end
	-- While it can be moved: Edit Mode's blue, and its name.
	v.highlight = f:CreateTexture(nil, "OVERLAY")
	v.highlight:SetAllPoints()
	v.highlight:SetColorTexture(0.25, 0.55, 1, 0.3)
	v.highlight:Hide()

	-- Dragged whenever the mouse reaches it (see UpdateBarMouse).
	ns:MakeDraggable(f, function() self:SaveBarSpot(v) end)
	-- Hidden mid-drag (Edit Mode closed, the target lost): end the drag here,
	-- or it would never let go of the mouse.
	f:SetScript("OnHide", function(frame)
		if ns:StopDrag(frame) then
			self:UpdateBarMouse()
		end
	end)
	f:SetScript("OnEnter", function(frame)
		GameTooltip_SetDefaultAnchor(GameTooltip, frame)
		GameTooltip:SetText("Reforged UI: " .. spec.title)
		GameTooltip:AddLine(("Drag to move it. /rui %s reset puts it back."):format(spec.slash), 1, 1, 1, true)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", GameTooltip_Hide)
	if spec.unit ~= "target" then
		-- The target's target has few events of its own; poll it while shown.
		local elapsed = 0
		f:SetScript("OnUpdate", function(_, dt)
			elapsed = elapsed + dt
			if elapsed > 0.2 then
				elapsed = 0
				if UnitExists(v.unit) then
					self:UpdateBar(v)
				elseif not self.barEditing then
					self:RefreshBar()
				end
			end
		end)
	end
	return v
end

function Target:CreateBar()
	self.bars = {}
	for _, spec in ipairs(BAR_SPECS) do
		local v = self:MakeUnitBar(spec)
		self.bars[#self.bars + 1] = v
		self[spec.id == "target" and "bar" or "totBar"] = v
	end

	for _, e in ipairs({ "MODIFIER_STATE_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
		ns:On(e, function() self:UpdateBarMouse() end)
	end
	-- The target picked a new target: the target of target bar shows or hides.
	ns:On("UNIT_TARGET", function(_, unit)
		if unit == "target" then
			self:RefreshBar()
		end
	end)
	-- Shown and movable while Edit Mode is open, target or not.
	ns:OnEditMode(function(open) self:SetBarEditing(open) end)
	self:ApplyBarSize()
end

-- The target bar by default; `v` names another (Target.totBar).
function Target:BarEnabled(v)
	v = v or self.bar
	return v and ns.db.consoleOpts[v.spec.key] and true or false
end

function Target:SetBarEnabled(on, v)
	v = v or self.bar
	ns.db.consoleOpts[v.spec.key] = on and true or false
	self:RefreshBar()
end

-- Both bars at the size option, each kept in its place.
function Target:ApplyBarSize()
	local k = ns:TargetBarSize() / 100
	for _, v in ipairs(self.bars or {}) do
		v.frame:SetScale(k)
		self:PlaceBar(v)
	end
end

function Target:SetBarSize(pct)
	ns.db.consoleOpts.targetBarSize = pct
	ns.db.consoleOpts.targetBarSize = ns:TargetBarSize()
	self:ApplyBarSize()
	return ns.db.consoleOpts.targetBarSize
end

-- Saved spots are in UIParent units from its centre; the frame's own
-- offsets are in its scale's units.
function Target:PlaceBar(v)
	v = v or self.bar
	local f, spot = v.frame, ns.db.consoleOpts[v.spec.posKey]
	if type(spot) ~= "table" or type(spot.x) ~= "number" or type(spot.y) ~= "number" then
		spot = v.spec.spot
	end
	local k = f:GetScale()
	k = (type(k) == "number" and k > 0) and k or 1
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, "CENTER", spot.x / k, spot.y / k)
end

-- After a drag: kept as an offset from the screen's centre, so it stays put
-- through resolution and UI scale changes.
function Target:SaveBarSpot(v)
	v = v or self.bar
	local f = v.frame
	local x, y = f:GetCenter()
	local ux, uy = UIParent:GetCenter()
	if x and ux then
		local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
		ns.db.consoleOpts[v.spec.posKey] = { x = math.floor(x * k - ux + 0.5), y = math.floor(y * k - uy + 0.5) }
	end
	if f.SetUserPlaced then
		f:SetUserPlaced(false) -- ours to save, not the client's layout cache
	end
	self:PlaceBar(v)
end

function Target:ResetBarSpot(v)
	v = v or self.bar
	ns.db.consoleOpts[v.spec.posKey] = false
	self:PlaceBar(v)
end

function Target:SetBarEditing(on)
	self.barEditing = on and true or false
	self:RefreshBar()
end

-- Click-through unless it can be moved; never let go of in mid-drag.
function Target:UpdateBarMouse()
	local shift = IsShiftKeyDown and IsShiftKeyDown() and not InCombatLockdown() and true or false
	for _, v in ipairs(self.bars or {}) do
		local movable = self:BarEnabled(v) and (self.barEditing or shift)
		if movable or not v.frame.dragging then
			v.frame:EnableMouse(movable)
		end
		v.highlight:SetShown(movable and self.barEditing)
	end
end

function Target:RefreshBar()
	for _, v in ipairs(self.bars or {}) do
		local has = UnitExists(v.unit) and true or false
		local show = self:BarEnabled(v) and (has or self.barEditing)
		v.frame:SetShown(show)
		if v.cast and not (show and has) then
			stopCast(v.cast)
		end
		if show and has then
			self:UpdateBar(v)
			if v.cast then
				self:UpdateCast()
			end
		elseif show then
			-- Edit Mode without the unit: a stand-in to place.
			v.name:SetText(v.spec.standIn)
			v.name:SetTextColor(1, 1, 1)
			v.level:SetText("")
			v.tag:Hide()
			if v.threat then
				v.threat:Hide()
			end
			for _, bar in ipairs({ v.health, v.power }) do
				bar:SetMinMaxValues(0, 1)
				bar:SetValue(1)
				bar.text:SetText("")
				bar:Show()
			end
			v.health:SetStatusBarColor(0.1, 0.85, 0.1)
			v.power:SetStatusBarColor(0.2, 0.4, 1)
		end
	end
	self:UpdateBarMouse()
end

-- At or under the options' HP warning threshold (red then, like the hero's
-- warning). Secret health can't be compared, so it never reads as low.
function Target:BarLow(cur, max)
	if isSecret(cur) or isSecret(max) then
		return false
	end
	local ok, low = pcall(function()
		return max > 0 and cur > 0 and cur / max <= (tonumber(ns.db.consoleOpts.hpWarning) or 25) / 100
	end)
	return ok and low or false
end

-- Name and level, health and power, all as guarded as the console's own.
-- The target bar by default (unit events pass the module only).
function Target:UpdateBar(v)
	v = v or self.bar
	local unit = v and v.unit
	if not (v and v.frame:IsShown() and UnitExists(unit)) then
		return
	end
	ns:FitText(v.name, ns:FullName(unit))
	v.name:SetTextColor(nameColor(unit))
	local level = "??"
	pcall(function()
		local n = UnitLevel(unit)
		if not isSecret(n) and n and n > 0 then
			level = tostring(n)
		end
	end)
	local style = classification(unit)
	if style and style.short ~= "" then
		level = level .. colored(style, style.short)
	end
	v.level:SetText(level)
	setTag(v.tag, style)
	if v.threat then
		setThreat(v.threat, unit)
	end

	local cur, max = UnitHealth(unit), UnitHealthMax(unit)
	v.health:SetMinMaxValues(0, max)
	v.health:SetValue(cur)
	ns:UpdateHealPrediction(v.health, unit, max)
	local tapped = UnitIsTapDenied and UnitIsTapDenied(unit)
	if not isSecret(tapped) and tapped then
		v.health:SetStatusBarColor(unpack(TAPPED))
	elseif self:BarLow(cur, max) then
		v.health:SetStatusBarColor(0.9, 0.1, 0.1)
	else
		v.health:SetStatusBarColor(0.1, 0.85, 0.1)
	end
	setPair(v.health.text, cur, max)

	local ptype, token = UnitPowerType(unit)
	local pcur, pmax = UnitPower(unit, ptype), UnitPowerMax(unit, ptype)
	v.power:SetMinMaxValues(0, pmax)
	v.power:SetValue(pcur)
	local r, g, b = 0.2, 0.4, 1
	local c = PowerBarColor and token and PowerBarColor[token]
	if token ~= "MANA" and c and c.r then
		r, g, b = c.r, c.g, c.b
	end
	v.power:SetStatusBarColor(r, g, b)
	v.power:SetShown(not noPower(pmax))
	setPair(v.power.text, pcur, pmax)
end

----------------------------------------------------------------------------
-- Layout

-- Secure frames: placed out of combat only (unit watches show and hide them).
function Target:PlaceButtons()
	local L = self.layout
	if not L then
		return
	end
	local b = self.button
	if self:PlateInUse() then
		place(b, self:PlateRect())
	else
		place(b, L.portrait)
	end
	place(self.tot, self:ToTSpot())
end

-- The plate's parts on its frame, from its corner (Layout.lua has them in
-- console units), the other way round when it is turned.
function Target:PlacePlateParts()
	local L = self.layout
	if not L then
		return
	end
	local P, pl = L.targetPlate, self.plate
	local O, mirror, f = P.frame, self:PlateMirrored(), pl.frame
	local function x(r, w)
		local d = r.x - O.x
		return mirror and O.w - d - w or d
	end
	local function at(region, r)
		place(region, { x = x(r, r.w), y = r.y - O.y, w = r.w, h = r.h }, f)
	end
	at(pl.art, O)
	if mirror then
		pl.art:SetTexCoord(1, 0, 0, 1)
	else
		pl.art:SetTexCoord(0, 1, 0, 1)
	end
	at(pl.dragon, ns.Layout.DragonRect(P.portrait, ns.Layout.DRAGON.plate))
	if mirror then
		pl.dragon:SetTexCoord(1, 0, 0, 1)
	else
		pl.dragon:SetTexCoord(0, 1, 0, 1)
	end
	at(pl.portraitBg, P.portraitBg)
	at(pl.model, P.portrait)
	at(pl.flatPortrait, P.portrait)
	at(pl.health, P.health)
	at(pl.power, P.power)
	-- The numbers fit their bar (fitPair measures against this width).
	for _, bar in ipairs({ pl.health, pl.power }) do
		local w = bar:GetWidth()
		if w then
			bar.text:SetWidth(math.max(1, w - 2))
		end
	end
	at(pl.cast, P.cast)
	-- The level plate and the combo row keep their own order, as a whole
	-- on the other side.
	local X = P.level
	local dx, dy = x(X.left, X.width) - X.left.x, -O.y
	local function moved(r)
		return { x = r.x + dx, y = r.y + dy, w = r.w, h = r.h }
	end
	ns.modules.hero.PlaceLevelPlate(pl.plate, {
		left = moved(X.left), middle = moved(X.middle), right = moved(X.right), bar = moved(X.bar),
		width = X.width, cx = X.cx + dx, nameY = X.nameY + dy, levelY = X.levelY + dy,
	}, f)
	local C = P.combo
	local rowW = (MAX_COMBO - 1) * C.step + C.size
	placeCombo(pl.combo, { x = x(C, rowW), y = C.y - O.y, size = C.size, step = C.step }, f)
end

function Target:OnLayout(L)
	self.layout = L
	local S = L.targetSwap
	local sw = self.swap
	place(sw.health, S.health)
	place(sw.power, S.power)
	placeCombo(sw.combo, S.combo)
	place(sw.cast, S.cast)

	self.plate.art:SetTexture(ns:ArtPath(L.targetPlate.file))
	self:PlacePlate()
	self:PlacePlateParts()
	self:RefreshPlateModel()

	-- Its parts follow the button, which PlaceButtons places (out of combat).
	place(sw.dragon, ns.Layout.DragonRect(L.portrait))
	local heroModel = ns.modules.hero.model
	if heroModel then
		sw.tag:ClearAllPoints()
		sw.tag:SetPoint("BOTTOM", heroModel, "BOTTOM", 0, 3)
		sw.threat:ClearAllPoints()
		sw.threat:SetPoint("TOP", heroModel, "TOP", 0, -8)
	end

	Target.PlaceUnitIcon(self.tot, L.tot)
	local T, gem = L.tot, self.tot.reaction
	local size = 0.25 * T.box.w
	gem:ClearAllPoints()
	gem:SetPoint("CENTER", self.tot, "BOTTOMLEFT", T.box.x + T.box.w + 1.5 - T.frame.x,
		T.box.y + T.box.h + 1.5 - T.frame.y)
	gem:SetSize(size, size)

	ns:RunOutOfCombat("target-buttons", function() self:PlaceButtons() end)
	self:Refresh()
end
