local _, ns = ...

-- Right-click menus.
--
-- With the mouse they are the game's own (MenuUtil). In gamepad mode they
-- are not: the game's gamepad navigation tracks every one of its menus, and
-- when a menu an addon opened closes (a click elsewhere, say), the menu's
-- tainted frame drags that navigation code into protected calls it may not
-- make from an addon (SetPreferredGamepadInteractTarget), even out of
-- combat. So in gamepad mode the same menu is shown in a small frame of our
-- own, which the game's navigation never sees.

local ROW_H = 16
local MAX_ROWS = 20
local INDENT = 12
local PAD = 8

-- Gamepad mode, as the game's gamepad navigation sees it.
function ns:GamepadMenus()
	local util = InputUtil
	if util and util.IsGamepadUIEnabled then
		local ok, on = pcall(util.IsGamepadUIEnabled)
		if ok then
			return on and true or false
		end
	end
	return self:GamepadUI()
end

----------------------------------------------------------------------------
-- Collecting a MenuUtil generator's items

-- A stand-in for the game's menu descriptions: it records titles, radios,
-- buttons and checkboxes (children of an item indented under it) and takes
-- anything else (dividers, scroll modes, tooltips) without complaint.
local Collector = {}
local noop = function() end
Collector.__index = function(_, k)
	return Collector[k] or noop
end

local function collector(entries, depth, entry)
	return setmetatable({ entries = entries, depth = depth, entry = entry }, Collector)
end

local function add(desc, entry)
	entry.depth = desc.depth
	desc.entries[#desc.entries + 1] = entry
	return collector(desc.entries, desc.depth + 1, entry)
end

function Collector:CreateTitle(text)
	return add(self, { text = text, title = true })
end

function Collector:CreateRadio(text, isSelected, onSelect, data)
	return add(self, { text = text, isSelected = isSelected, onSelect = onSelect, data = data, mark = "radio" })
end

function Collector:CreateCheckbox(text, isSelected, onSelect, data)
	return add(self, { text = text, isSelected = isSelected, onSelect = onSelect, data = data, mark = "check" })
end

function Collector:CreateButton(text, onSelect, data)
	return add(self, { text = text, onSelect = onSelect, data = data })
end

function Collector:SetTooltip(fn)
	if self.entry then
		self.entry.tooltip = fn
	end
end

function ns.CollectMenu(generator, owner)
	local entries = {}
	generator(owner, collector(entries, 0))
	return entries
end

----------------------------------------------------------------------------
-- Our menu frame

local menu

local function selected(entry)
	if type(entry.isSelected) ~= "function" then
		return false
	end
	local ok, on = pcall(entry.isSelected, entry.data)
	return ok and on and true or false
end

local function rowEnter(row)
	local entry = row.entry
	if entry and entry.tooltip then
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		local ok = pcall(entry.tooltip, GameTooltip)
		if ok then
			GameTooltip:Show()
		else
			GameTooltip:Hide()
		end
	end
end

local function rowLeave(row)
	if row.entry and row.entry.tooltip then
		GameTooltip:Hide()
	end
end

local function rowClick(row)
	local entry = row.entry
	if not (entry and entry.onSelect) then
		return
	end
	menu:Hide()
	local ok, err = pcall(entry.onSelect, entry.data)
	if not ok then
		geterrorhandler()(err)
	end
end

local function getRow(i)
	local row = menu.rows[i]
	if not row then
		row = CreateFrame("Button", nil, menu)
		row:SetHeight(ROW_H)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		local hl = row:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.15)
		row.highlight = hl
		row.mark = row:CreateTexture(nil, "ARTWORK")
		row.mark:SetSize(12, 12)
		row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.text:SetJustifyH("LEFT")
		row.text:SetWordWrap(false)
		row:SetScript("OnEnter", rowEnter)
		row:SetScript("OnLeave", rowLeave)
		row:SetScript("OnClick", rowClick)
		menu.rows[i] = row
	end
	return row
end

local function layout()
	local entries, first = menu.entries, menu.offset + 1
	local shown = math.min(#entries, MAX_ROWS)
	local width = 0
	for i = 1, shown do
		local entry = entries[first + i - 1]
		local row = getRow(i)
		row.entry = entry
		local x = PAD + (entry.depth or 0) * INDENT
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", menu, "TOPLEFT", PAD, -PAD - (i - 1) * ROW_H)
		row:SetPoint("RIGHT", menu, "RIGHT", -PAD, 0)
		row.mark:ClearAllPoints()
		row.mark:SetPoint("LEFT", row, "LEFT", x - PAD, 0)
		row.text:ClearAllPoints()
		if entry.title then
			row.text:SetFontObject("GameFontNormalSmall")
			row.text:SetPoint("LEFT", row, "LEFT", x - PAD, 0)
			row.mark:Hide()
			row:EnableMouse(false)
		else
			row.text:SetFontObject("GameFontHighlightSmall")
			row.text:SetPoint("LEFT", row.mark, "RIGHT", 4, 0)
			if entry.mark then
				row.mark:SetTexture(entry.mark == "radio" and "Interface\\Buttons\\UI-RadioButton"
					or "Interface\\Buttons\\UI-CheckBox-Check")
				if entry.mark == "radio" then
					-- The radio texture is a strip: the empty and the filled circle.
					local on = selected(entry)
					row.mark:SetTexCoord(on and 0.25 or 0, on and 0.5 or 0.25, 0, 1)
					row.mark:Show()
				else
					row.mark:SetTexCoord(0, 1, 0, 1)
					row.mark:SetShown(selected(entry))
				end
			else
				row.mark:Hide()
			end
			row:EnableMouse(true)
		end
		row.text:SetText(entry.text or "")
		row.text:SetPoint("RIGHT", row, "RIGHT", 0, 0)
		local text = row.text
		local w = ((text.GetUnboundedStringWidth and text:GetUnboundedStringWidth()) or text:GetStringWidth() or 0)
			+ (x - PAD) + (entry.title and 0 or 16)
		width = math.max(width, w)
		row:Show()
	end
	for i = shown + 1, #menu.rows do
		menu.rows[i]:Hide()
		menu.rows[i].entry = nil
	end
	menu.more:SetShown(#entries > MAX_ROWS)
	if #entries > MAX_ROWS then
		menu.more:SetFormattedText("%d-%d of %d", first, first + shown - 1, #entries)
	end
	menu:SetSize(math.max(120, width + 2 * PAD + 4), shown * ROW_H + 2 * PAD + (#entries > MAX_ROWS and ROW_H or 0))
end

local function createMenu()
	menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:SetClampedToScreen(true)
	menu:EnableMouse(true)
	menu:EnableMouseWheel(true)
	if menu.SetBackdrop then
		menu:SetBackdrop({
			bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
		menu:SetBackdropColor(0, 0, 0, 0.9)
	end
	menu.rows, menu.entries, menu.offset = {}, {}, 0
	menu.more = menu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	menu.more:SetPoint("BOTTOM", menu, "BOTTOM", 0, PAD)
	menu:SetScript("OnMouseWheel", function(_, delta)
		local last = math.max(0, #menu.entries - MAX_ROWS)
		local offset = math.min(last, math.max(0, menu.offset - delta * 3))
		if offset ~= menu.offset then
			menu.offset = offset
			layout()
		end
	end)
	-- Close on a click anywhere else, or when what opened it goes away.
	menu:SetScript("OnEvent", function(self)
		if not self:IsMouseOver() then
			self:Hide()
		end
	end)
	menu:SetScript("OnUpdate", function(self)
		if self.owner and not self.owner:IsVisible() then
			self:Hide()
		end
	end)
	menu:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
	menu:SetScript("OnHide", function(self)
		self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
		self.owner = nil
	end)
	menu:Hide()
	return menu
end

-- Shows `entries` (from CollectMenu) at the cursor.
function ns:ShowOwnMenu(owner, entries)
	menu = menu or createMenu()
	menu:Hide()
	menu.owner, menu.entries, menu.offset = owner, entries, 0
	layout()
	local x, y = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	menu:ClearAllPoints()
	menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
	menu:Show()
	return menu
end

function ns:HideOwnMenu()
	if menu then
		menu:Hide()
	end
end

-- Opens a right-click menu built by `generator` (as MenuUtil.CreateContextMenu
-- takes it). Returns true.
function ns:ContextMenu(owner, generator)
	if MenuUtil and MenuUtil.CreateContextMenu and not self:GamepadMenus() then
		MenuUtil.CreateContextMenu(owner, generator)
	else
		self:ShowOwnMenu(owner, ns.CollectMenu(generator, owner))
	end
	return true
end
