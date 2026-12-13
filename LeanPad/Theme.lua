local _, ns = ...
ns.WHITE = "Interface\\Buttons\\WHITE8X8"
ns.COLORS = {
	bg = { 0.039, 0.051, 0.071 }, panel = { 0.063, 0.082, 0.11 }, raised = { 0.106, 0.141, 0.188 }, hover = { 0.133, 0.176, 0.231 },
	line = { 0.133, 0.188, 0.251 }, edge = { 0.169, 0.216, 0.278 },
	text = { 0.91, 0.933, 0.957 }, text2 = { 0.624, 0.69, 0.753 }, muted = { 0.624, 0.69, 0.753 },
	accent = { 0.965, 0.718, 0.235 }, accentHover = { 1, 0.824, 0.478 }, ink = { 0.102, 0.071, 0 }, warning = { 1, 0.451, 0.404 },
}
local C = ns.COLORS
ns.MUTED_HEX = "|cff9fb0c0"
local fonts, fontCount, readable = {}, 0, {}
local function paint(font, color) if ns.db and ns.db.highContrast then font:SetTextColor(1, 1, 1) else font:SetTextColor(unpack(color)) end end
function ns.RefreshContrast() for font, color in pairs(readable) do paint(font, color) end end
local highlights = { cyan = { 0.3, 0.94, 1 }, lime = { 0.75, 1, 0.34 } }
function ns.TraceColor() return highlights[ns.db.traceColor] or C.accent end
-- One font object per size, colour and face, shared by every text that uses it. Arial Narrow unless a face is given.
function ns.Font(size, color, face)
	local key = size .. table.concat(color, ",") .. (face or "")
	if not fonts[key] then
		fontCount = fontCount + 1
		local font = CreateFont("LeanPadFont" .. fontCount) font:SetFont(face or "Fonts\\ARIALN.TTF", size, "")
		if color == C.text or color == C.text2 or color == C.muted then readable[font] = color paint(font, color) else font:SetTextColor(unpack(color)) end
		fonts[key] = font
	end
	return fonts[key]
end
function ns.Text(parent, size, color, justify, face)
	local text = parent:CreateFontString(nil, "ARTWORK") text:SetFontObject(ns.Font(size, color, face)) text:SetJustifyH(justify or "LEFT")
	return text
end
function ns.Label(parent, size, color, justify, ...) local text = ns.Text(parent, size, color, justify) text:SetPoint(...) return text end
function ns.Backdrop(frame, fill, edge)
	frame:SetBackdrop({ bgFile = ns.WHITE, edgeFile = edge and ns.WHITE or nil, edgeSize = 1 }) frame:SetBackdropColor(unpack(fill))
	if edge then frame:SetBackdropBorderColor(unpack(edge)) end
end
function ns.Panel(parent, fill, edge)
	local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	ns.Backdrop(panel, fill, edge)
	return panel
end
function ns.MovablePanel(frame)
	frame:SetClampedToScreen(true) frame:SetMovable(true) frame:EnableMouse(true) frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving) frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
end
function ns.Icon(parent, atlas, size, ...)
	local icon = parent:CreateTexture(nil, "ARTWORK")
	if atlas then icon:SetAtlas(atlas) end
	icon:SetSize(size, size) icon:SetPoint(...)
	return icon
end
function ns.Rule(parent)
	local rule = parent:CreateTexture(nil, "ARTWORK") rule:SetColorTexture(unpack(C.line)) rule:SetHeight(1)
	return rule
end
function ns.Button(parent, text, width, onClick, primary, tooltip)
	local button = CreateFrame("Button", nil, parent, "BackdropTemplate") button:SetSize(width, 32)
	local fill, hover = primary and C.accent or C.raised, primary and C.accentHover or C.hover
	ns.Backdrop(button, fill, primary and C.accent or C.edge)
	button:SetNormalFontObject(ns.Font(14, primary and C.ink or C.text))
	button:SetDisabledFontObject(ns.Font(13, C.muted)) button:SetText(text) button:SetScript("OnClick", onClick)
	button:SetScript("OnEnter", function(self)
		self:SetBackdropColor(unpack(hover))
		if tooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP") GameTooltip:SetText(tooltip, nil, nil, nil, nil, true) GameTooltip:Show() end
	end)
	button:SetScript("OnLeave", function(self) self:SetBackdropColor(unpack(fill)) if tooltip then GameTooltip:Hide() end end)
	return button
end
-- On Forever, Blizzard menus taint SetPreferredGamepadInteractTarget. Pad input shares this renderer.
local MENU_ROW, MENU_MIN_WIDTH, MENU_MAX_HEIGHT = 24, 160, 17 * 24
function ns.ConfirmMenu(root, title, label, callback)
	root:CreateTitle(title)
	root:CreateButton(CANCEL, function() end)
	root:CreateButton(label, callback)
end
local padOwner, depth, heading, desk
local menuLevels, menuUI = {}, {}
local function newMenu(text, callback, review, category)
	local menu = { text = text, callback = callback, entries = {} }
	function menu:CreateButton(label, onClick)
		local entry = newMenu(label, onClick, review, category or label)
		entry.category, entry.review = category, onClick and review
		table.insert(self.entries, entry)
		return entry
	end
	function menu:CreateTitle(title) table.insert(self.entries, { text = title, title = true, entries = {} }) end
	function menu:CreateDivider() table.insert(self.entries, { divider = true, entries = {} }) end
	function menu:CreateRadio(label, isSelected, set, data)
		self:CreateButton(label, function() set(data) end).selected = isSelected(data)
	end
	function menu:SetScrollMode() end -- every level scrolls once it outgrows MENU_MAX_HEIGHT
	return menu
end
-- Fills the screen behind the menu, so a click anywhere else closes it. Named for Escape's UISpecialFrames list.
local menuCatcher = CreateFrame("Button", "LeanPadMenu", UIParent)
menuCatcher:SetAllPoints(UIParent) menuCatcher:SetFrameStrata("FULLSCREEN_DIALOG") menuCatcher:Hide()
menuCatcher:SetScript("OnClick", menuCatcher.Hide)
menuCatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
menuCatcher:SetScript("OnEvent", menuCatcher.Hide)
menuCatcher:SetScript("OnHide", function() if desk then desk:Hide() end depth, desk = nil, nil end)
local function closeLevels(from) for depth = from, #menuLevels do menuLevels[depth]:Hide() end end
local function inspect(panel, entry)
	if not desk or panel.right then return end
	closeLevels(panel.depth + 1)
	desk.left = panel.depth
	local t = entry and entry.target
	if entry and entry.inspect then return entry.inspect(desk) end
	desk:display(t, entry and entry.text, t and "BUTTON LOCATION" or nil, entry and entry.populate and "Select to choose a spell for this button." or t and "Select to inspect this position in the controller editor." or nil)
end
local function shortcuts(panel)
	local page = panel.page and ("       " .. ns.KeyName("PADLSHOULDER") .. " / " .. ns.KeyName("PADRSHOULDER") .. "  Page       Row " .. (panel.index or 1) .. " of " .. panel.count) or ""
	local cycle = panel.cycle and ("       " .. ns.KeyName("PAD3") .. " / " .. ns.KeyName("PAD4") .. (panel.right and "  Browse buttons" or "  Switch layer")) or ""
	desk.help:SetText("D-pad   Move       " .. ns.KeyName("PAD1") .. "   Select       " .. ns.KeyName("PAD2") .. "   Back" .. page .. cycle .. "       " .. ns.KeyName("PADFORWARD") .. "   Close")
end
local function makeMenuRow(panel)
	local row = CreateFrame("Button", nil, panel.Child) row:SetHeight(MENU_ROW)
	row.Hover = row:CreateTexture(nil, "BACKGROUND") row.Hover:SetAllPoints()
	row.Text = ns.Label(row, 13, C.text, nil, "LEFT", 24, 0)
	row.Detail = ns.Label(row, 13, C.text2, "RIGHT", "RIGHT", -26, 0)
	row.Check = ns.Icon(row, "common-icon-checkmark", 12, "LEFT", 6, 0)
	row.Arrow = ns.Icon(row, "common-icon-forwardarrow", 12, "RIGHT", -6, 0)
	row.Rule = ns.Rule(row) row.Rule:SetPoint("LEFT", 6, 0) row.Rule:SetPoint("RIGHT", -6, 0)
	row:SetScript("OnEnter", function(self)
		if depth and heading and panel.index ~= self.index then self.Text:SetFontObject(ns.Font(panel.font, C.accent)) end
		if depth then return end
		local entry = self.entry
		closeLevels(panel.depth + 1)
		self.Hover:SetShown(entry.callback ~= nil or #entry.entries > 0)
		if #entry.entries > 0 then menuUI.showLevel(panel.depth + 1, entry, self, true) end
	end)
	row:SetScript("OnLeave", function(self) if not depth then self.Hover:Hide() elseif heading and panel.index ~= self.index then self.Text:SetFontObject(ns.Font(panel.font, self.entry.title and C.muted or C.text)) end end)
	row:SetScript("OnClick", function(self)
		if desk then
			depth = panel.depth
			if not panel.right then
				closeLevels(depth + 1)
				if panel.index and panel.index ~= self.index then panel.rows[panel.index].Hover:Hide() end
				panel.index = self.index
			end
		end
		if depth and (#self.entry.entries > 0 or self.entry.populate or self.entry.review) then return menuUI.enter(panel, self.entry) end
		if not self.entry.callback then return end
		if desk and self.entry.text == CANCEL then return ns.MenuKey("PAD2") end
		if not self.entry.inspect and not panel.keep then menuCatcher:Hide() end
		self.entry.callback()
	end)
	return row
end
local function makeMenuLevel(depth)
	local panel = ns.Panel(menuCatcher, C.raised, C.edge)
	panel.depth, panel.rows, panel.Search = depth, {}, false
	panel:EnableMouse(true) panel:SetClampedToScreen(true) panel:SetFrameLevel(menuCatcher:GetFrameLevel() + depth * 5)
	panel.Scroll = CreateFrame("ScrollFrame", nil, panel)
	panel.Back = ns.Button(panel, "", 76, function() if desk then depth = panel.depth closeLevels(depth + 1) end ns.MenuKey("PAD2") end)
	panel.Back:SetPoint("TOPLEFT", 10, -10)
	panel.Heading = ns.Label(panel, 15, C.accent, nil, "TOPLEFT", 100, -8)
	panel.Path = ns.Label(panel, 13, C.text2, nil, "TOPLEFT", 100, -29)
	panel.Scroll:SetPoint("BOTTOMRIGHT", -1, 1)
	panel.Child = CreateFrame("Frame", nil, panel.Scroll)
	panel.Scroll:SetScrollChild(panel.Child) panel.Scroll:EnableMouseWheel(true)
	panel.Scroll:SetScript("OnMouseWheel", function(self, delta)
		self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScroll() - delta * panel.step, self:GetVerticalScrollRange())))
	end)
	return panel
end
local function spellSearch(panel, menu, query)
	if not panel.Search then
		panel.Find = ns.Label(panel, 13, C.text, nil, "TOPLEFT", 12, -60)
		panel.Search = ns.Input(panel, 298, function() return "" end, function() end)
		panel.Search:SetMaxLetters(60) panel.Search:SetPoint("TOPLEFT", 100, -52)
		ns.Backdrop(panel.Search, C.bg, C.edge)
		panel.Search:SetScript("OnTextChanged", function(box)
			if not panel.source or not panel.Search:IsShown() or not panel:IsShown() then return end
			local query = box:GetText():lower():match("^%s*(.-)%s*$")
			if query == panel.query and panel.layer == panel.source.layer then return end
			if desk then depth = panel.depth end
			menuUI.showLevel(panel.depth, panel.source, nil, nil, query)
			ns.MenuKey("PADDDOWN")
		end)
	end
	if not query then
		panel.source, menu.layer = nil, 0
		panel.Find:SetText(menu.open and "Bar or key" or menu.mappings and "Spell or key" or "Find spell")
		panel.Search:Refresh()
		panel.source = menu
	end
	panel.query, panel.layer = query or "", menu.layer
	if not query or query == "" and menu.layer == 0 then return menu.entries end
	local matches = {}
	for _, entry in ipairs(menu.spells) do if (menu.layer == 0 or menu.layer == entry.layer) and entry.search:find(query, 1, true) then table.insert(matches, entry) end end
	if #matches == 0 then matches[1] = { title = true, text = menu.layer ~= 0 and "No matches. Change layer or clear the search." or menu.open and "No empty buttons match. Clear the search." or "No spells found. Clear the search to browse.", entries = {} } end
	return matches
end
function menuUI.showLevel(depth, menu, anchor, isSubmenu, query)
	menuLevels[depth] = menuLevels[depth] or makeMenuLevel(depth)
	local panel = menuLevels[depth]
	local entries = menu.spells and spellSearch(panel, menu, query) or menu.entries
	if panel.Search then panel.Search:SetShown(menu.spells ~= nil) panel.Find:SetShown(menu.spells ~= nil) panel.Search:SetWidth(desk and 238 or 298) end
	panel.index, panel.count = menu.first and (not query or query == "") and menu.first - 1 or nil, #entries
	panel.right, panel.keep = menu.right, menu.preview or menu.choices
	if desk and not panel.right then inspect(panel, menu.target and { target = menu.target, text = menu.target.label }) end
	panel.cycle = menu.preview or menu.mappings and function(delta)
		menu.layer = (menu.layer + delta) % (#menu.mappings + 1)
		panel.Search:GetScript("OnTextChanged")(panel.Search)
	end
	local top = menu.spells and 88 or heading and 54 or 0
	local step = desk and (menu.confirm and 62 or panel.right and 36 or 29) or MENU_ROW
	panel.font = desk and not panel.right and 16 or heading and 14 or 13
	panel.step, panel.limit = step, desk and ((panel.right and 322 or 500) - top - 2) or MENU_MAX_HEIGHT
	local height = step * #entries
	panel.page = desk and not panel.right and height > panel.limit and math.floor(panel.limit / step)
	panel.Scroll:SetPoint("TOPLEFT", 1, -1 - top)
	panel.Back:SetShown(heading ~= nil) panel.Back:SetText(depth == 1 and (desk and (ns.window.fromGuide and "Setup" or "Editor") or "Close") or "Back")
	panel.Heading:SetText(desk and (menu.preview and "Placement" or menu.target and menu.target.label or menu.workspace and "Abilities" or menu.text) or heading or "")
	local path = menu.spells and "Spells   /   " or menu.text
	if menu.mappings then path = (menu.layer == 0 and "All layers" or menu.mappings[menu.layer].label) .. "   /   " end
	if menu.spells and (menu.layer ~= 0 or query and query ~= "") then path = path .. (entries[1].title and 0 or #entries) .. " of " end
	if menu.spells then path = path .. #menu.spells .. (menu.open and " open" or menu.mappings and " mappings" or " available") end
	panel.Path:SetText(menu.workspace and not menu.target and menu.text or heading and (path or "Choose an option") or "") panel.Path:SetShown(not desk or menu.mappings ~= nil or menu.target ~= nil)
	panel.Heading:SetWidth(desk and 242 or 0) panel.Heading:SetWordWrap(not desk)
	local width = heading and math.max(410, panel.Heading:GetStringWidth() + 120, panel.Path:GetStringWidth() + 120) or MENU_MIN_WIDTH
	for index, entry in ipairs(entries) do
		panel.rows[index] = panel.rows[index] or makeMenuRow(panel)
		local row = panel.rows[index]
		row.entry, row.index = entry, index
		row:SetHeight(step) row.Text:SetText(entry.text or "")
		row.Detail:SetText(entry.counter or entry.assignment or "") row.Detail:SetFontObject(ns.Font(13, C.text2))
		row.Text:SetWordWrap(not desk or menu.confirm == true) row.Text:SetWidth(desk and (298 - (row.Detail:GetText() ~= "" and row.Detail:GetStringWidth() or 0)) or 0)
		row.Text:SetFontObject(ns.Font(panel.font, entry.title and C.muted or C.text))
		row.Check:SetShown(entry.selected == true)
		if heading and entry.selected then panel.index = index - 1 end
		row.Arrow:SetShown(entry.populate ~= nil or #entry.entries > 0)
		row.Rule:SetShown(entry.divider == true)
		row.Hover:Hide() row.Hover:SetColorTexture(unpack(menuCatcher.pad and C.accent or C.hover))
		row:ClearAllPoints() row:SetPoint("TOPLEFT", panel.Child, "TOPLEFT", 0, -(index - 1) * step)
		row:SetPoint("RIGHT", panel.Child, "RIGHT") row:Show()
		width = math.max(width, row.Text:GetStringWidth() + (entry.assignment and row.Detail:GetStringWidth() or 0) + 68)
	end
	for index = #entries + 1, #panel.rows do panel.rows[index]:Hide() end
	if desk then width = 352 end
	panel.Child:SetSize(width, height) panel.Scroll:SetVerticalScroll(0)
	local panelHeight = math.min(height, MENU_MAX_HEIGHT) + 2 + top
	panel:SetSize(width + 2, panelHeight) panel:ClearAllPoints()
	panel:SetScale(desk and desk.scale or math.min(ns.db.windowScale or 1, UIParent:GetWidth() / (width + 2), UIParent:GetHeight() / panelHeight))
	if desk then
		panel:SetSize(354, panel.right and 322 or 500)
		panel:SetPoint("TOPLEFT", desk, "TOPLEFT", panel.right and 790 or 16, panel.right and -270 or -92)
		if depth == 1 or not menu.preview then shortcuts(panel) end
	elseif heading then panel:SetPoint("TOP", ns.window, "TOP", 0, menu.spells and -104 or -124) elseif menuCatcher.pad then panel:SetPoint("CENTER") else panel:SetPoint("TOPLEFT", anchor, isSubmenu and "TOPRIGHT" or "BOTTOMLEFT") end
	panel:Show()
end
function ns.Placement(passive, generate)
	local root = newMenu()
	root.right = true
	generate(desk, root)
	closeLevels(desk.left + 1)
	menuUI.showLevel(desk.left + 1, root, ns.window)
	if not passive then
		local left = menuLevels[desk.left]
		for i = 1, left.count do
			local row = left.rows[i]
			row.Hover:Hide() row.Text:SetFontObject(ns.Font(left.font, i == left.index and C.accent or C.text)) row.Detail:SetFontObject(ns.Font(13, C.text2))
		end
		depth = desk.left + 1
		shortcuts(menuLevels[depth]) ns.MenuKey("PADDDOWN")
	end
end
local listed
function ns.ContextMenu(owner, generator, title, review)
	if not title and owner ~= padOwner and not ns.UsesGamepadUI() then return MenuUtil.CreateContextMenu(owner, generator) end
	if not listed then table.insert(UISpecialFrames, "LeanPadMenu") listed = true end
	heading = title
	menuCatcher.pad = title ~= nil or owner == padOwner
	depth = menuCatcher.pad and 1 or nil
	local root = newMenu(nil, nil, review)
	generator(owner, root)
	if desk then desk:Hide() end
	desk = root.workspace and ns.BindingDesk(menuCatcher, root.text, root.receipt)
	closeLevels(1) menuCatcher:Show()
	menuUI.showLevel(1, root, owner)
	if depth then ns.MenuKey("PADDDOWN") end
end
function ns.PadClick(button)
	padOwner = button
	local click = button.padClick or button:GetScript("OnClick")
	click(button) padOwner = nil
end
function menuUI.enter(panel, entry)
	if entry.populate then entry.populate() end
	depth, entry.right = panel.depth + 1, panel.right
	panel:Hide()
	if entry.review then
		local confirm = newMenu(entry.text .. (entry.assignment and "     /     " .. entry.assignment or ""))
		entry.review(confirm, entry.text, entry.callback, entry.category)
		entry = confirm
	end
	menuUI.showLevel(depth, entry, ns.window)
	ns.MenuKey("PADDDOWN")
end
function ns.MenuKey(key)
	if not depth then return end
	local panel = menuLevels[depth]
	local row = panel.rows[panel.index]
	local jump = panel.page and (key == "PADLSHOULDER" or key == "PADRSHOULDER")
	if panel.cycle and (key == "PAD3" or key == "PAD4") then panel.cycle(key == "PAD3" and -1 or 1)
	elseif key == "PAD2" or key == "PADDLEFT" then
		panel:Hide() depth = depth - 1
		if depth == 0 then
			if desk and ns.window.fromGuide then ns.OpenGuide() return true end
			menuCatcher:Hide()
		else
			local previous = menuLevels[depth] previous:Show()
			if desk then
				shortcuts(previous)
				if not previous.right and previous.index then previous.index = previous.index - 1 ns.MenuKey("PADDDOWN") end
			end
		end
	elseif row and (key == "PAD1" or key == "PADDRIGHT") then
		if key == "PAD1" or row.entry.inspect or row.entry.populate or #row.entry.entries > 0 then ns.PadClick(row) end
	elseif jump or key == "PADDUP" or key == "PADDDOWN" then
		local delta = (key == "PADDUP" or key == "PADLSHOULDER") and -1 or 1
		if row then row.Hover:Hide() row.Detail:SetFontObject(ns.Font(13, C.text2)) row.Text:SetFontObject(ns.Font(panel.font, C.text)) end
		local i = panel.index or (delta < 0 and 1 or 0)
		if jump then i = math.max(1, math.min(panel.count, i + delta * panel.page)) - delta end
		for _ = 1, panel.count do
			i = (i - 1 + delta) % panel.count + 1
			row = panel.rows[i]
			if row.entry.callback or #row.entry.entries > 0 then
				panel.index = i row.Hover:Show()
				row.Detail:SetFontObject(ns.Font(13, C.ink))
				row.Text:SetFontObject(ns.Font(panel.font, C.ink))
				local offset = math.min(panel.Scroll:GetVerticalScroll(), (i - 1) * panel.step)
				panel.Scroll:SetVerticalScroll(math.max(offset, i * panel.step - panel.limit))
				if panel.page then shortcuts(panel) end
				inspect(panel, row.entry)
				break
			end
		end
	end
	return true
end
function ns.Dropdown(parent, width, getLabel, fill)
	local dropdown = ns.Button(parent, "", width, function(self) ns.ContextMenu(self, function(_, root) fill(root) end) end)
	dropdown:SetHeight(28)
	local chevron = ns.Icon(dropdown, "uitools-icon-chevron-down", 10, "RIGHT", -10, 0)
	-- A label too long for the box ends in an ellipsis before the chevron rather than running out of it.
	dropdown.Label = ns.Label(dropdown, 14, C.text, nil, "LEFT", 10, 0)
	dropdown.Label:SetPoint("RIGHT", chevron, "LEFT", -6, 0) dropdown.Label:SetWordWrap(false)
	function dropdown:Refresh() self.Label:SetText(getLabel()) end
	dropdown:Refresh() return dropdown
end
-- One radio per option, each a { value, label } pair, ticking the one current() returns.
function ns.Radios(root, options, current, set)
	for _, option in ipairs(options) do root:CreateRadio(option[2], function(value) return current() == value end, set, option[1]) end
end
function ns.LabelOf(options, value)
	for _, option in ipairs(options) do if option[1] == value then return option[2] end end
	return value
end
-- A flat one-line text box. It commits on Enter or when it loses focus; Escape puts back what was there.
function ns.Input(parent, width, getText, onCommit)
	local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate") box:SetSize(width, 28)
	ns.Backdrop(box, C.raised, C.edge)
	box:SetFontObject(ns.Font(13, C.text)) box:SetTextInsets(8, 8, 0, 0) box:SetAutoFocus(false) box:SetMaxLetters(6)
	function box:Refresh() self:SetText(getText()) end
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEscapePressed", function(self) self:Refresh() self:ClearFocus() end)
	box:SetScript("OnEditFocusLost", function(self) onCommit(self:GetText()) end)
	box:Refresh() return box
end
function ns.Checkbox(parent, isChecked, onToggle)
	local box = CreateFrame("Button", nil, parent, "BackdropTemplate") box:SetSize(24, 24)
	ns.Backdrop(box, C.raised, C.edge)
	box.Check = ns.Icon(box, "common-icon-checkmark", 16, "CENTER") box.Check:SetVertexColor(unpack(C.ink))
	function box:Refresh()
		local on = isChecked()
		self:SetBackdropColor(unpack(on and C.accent or C.raised))
		self.Check:SetShown(on)
	end
	box:SetScript("OnClick", function(self) onToggle(not isChecked()) self:Refresh() end)
	box:Refresh()
	return box
end
