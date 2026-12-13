local addonName, ns = ...
local C = ns.COLORS
local MARGIN, GAP, COLUMN, ROW, CONTROL = 16, 18, 664, 40, 264
local SOFT_TARGETS = { "SoftTargetEnemy", "SoftTargetFriend", "SoftTargetInteract" }
local SOFT_TARGET_LABELS = { "Enemies", "Friends", "Interact" }
local STYLES = { { "auto", "Auto" }, { "xbox", "Xbox" }, { "playstation", "PlayStation" } }
local CROSSBARS = {
	{ "off", OFF }, { "active", "Diamond" }, { "all", "All diamonds" },
	{ "strip", "Single row" }, { "ghost", "Fading row" },
	{ "grid", "Grid" }, { "rows", "Layer rows" }, { "stacked", "Stacked rows" },
}
local SCALES = { { "0.6", "60%" }, { "0.8", "80%" }, { "1", "100%" }, { "1.2", "120%" } }
ns.CrossbarViews = { unpack(CROSSBARS, 2) }
local OPACITIES = { { "1", "100%" }, { "0.8", "80%" }, { "0.6", "60%" }, { "0.4", "40%" } }
local PLAYSTYLES = { { "manual", "Keep my own settings" }, { "auto", "Auto" }, { "tank", "Tank" }, { "melee", "Melee" }, { "ranged", "Ranged" }, { "healer", "Healer" } }
local PARTY = { { "off", "Off" }, { "ring", "Right stick" }, { "dpad", "D-pad" } }
local SPEEDS = { { "0.6", "Slow" }, { "1", "Normal" }, { "1.5", "Fast" } }
local WINDOW_SCALES = { { "0.8", "80%" }, { "0.9", "90%" }, { "1", "100%" }, { "1.1", "110%" }, { "1.25", "125%" } }
local STICK_HIDES ={ { "0", "Never" }, { "1", "When the character moves" }, { "2", "When either stick moves" } }
local CLICKS = { { "GamePadCursorLeftClick", "Left click" }, { "GamePadCursorRightClick", "Right click" } }
local INFO_ICON = "Interface\\common\\help-i" -- Blizzard's own (i), from its help plates
local HELP = {
	["Gamepad input"] = "Turns WoW's own gamepad support on or off. LeanPad needs it on.",
	["Active pad"] = "Which connected controller WoW listens to. All connected takes input from every pad.",
	["Button labels"] = "The button names and glyphs LeanPad shows: Xbox or PlayStation. Auto follows the pad in use.",
	["Targeting preset"] = "Auto follows your spec. Tanks face enemies. Healers can move freely and aim at allies. Choose Keep my own settings to leave targeting unchanged.",
	["Enemies"] = "When the pad aims at enemies by itself, without you picking a target first.",
	["Friends"] = "When the pad aims at friendly players and NPCs by itself, for heals and buffs.",
	["Interact"] = "When the pad picks the nearest NPC or object for the Interact button, to talk, loot or gather.",
	["View"] = "How the crossbar shows your layers: one set that swaps as you hold a layer button, all of them at once, or a row or grid. Off hides it.",
	["Opacity"] = "How see-through the crossbar is.",
	["Show empty buttons"] = "Shows crossbar buttons with nothing on them, so you can see where spells can go.",
	["Mouse and cursor interaction"] = "Lets the mouse or gamepad cursor click crossbar buttons, drop spells on them and show their tooltips. Off, the crossbar ignores the mouse.",
	["Left click"] = "The pad button that clicks like the mouse's left button while the cursor is up.",
	["Right click"] = "The pad button that clicks like the mouse's right button while the cursor is up.",
	["Speed"] = "How fast the gamepad cursor moves.",
	["Start position (X, Y)"] = "Where Toggle gamepad cursor puts the cursor, as an offset from the screen's centre. Blank leaves it where it was; Pick sets it by clicking the spot.",
	["Show when windows open"] = "Brings the cursor up by itself when a window such as your bags or a vendor opens.",
	["Hide cursor"] = "Puts the cursor away when you move your character, or when either stick moves.",
	["Use touchpad"] = "On pads with a touchpad, such as the DualSense, sliding a finger moves the cursor.",
	["Use LeanPad for conversations"] = "Uses LeanPad's window instead of Blizzard's for talking to NPCs and doing quests, answered from the pad.",
	["Text size"] = "How large the NPC's words, the quest's title and the choices are, without changing the window's other parts.",
	["Animated NPC portrait"] = "The NPC stands beside their words as a 3D model, talking. Off shows a round portrait.",
	["Reveal text gradually"] = "Press confirm to reveal all text, then again to answer.",
	["Camera zoom"] = "Moves the camera in close while you talk, and back out after.",
	["Answer pop-ups with controller"] = "Lets the pad press the buttons on Blizzard's pop-ups, such as group invites, Release Spirit and the dungeon queue.",
	["Dialogue preview"] = "Shows the window with sample words, where and as large as it will appear, so you can try your settings.",
}
local page, parent, controls
local function track(control) table.insert(controls, control) return control end
local function softTargetOptions()
	local flags = Enum.SoftTargetEnableFlags
	return { { tostring(flags.None), OFF }, { tostring(flags.Gamepad), "Gamepad" }, { tostring(flags.Kbm), "Keyboard and mouse" }, { tostring(flags.Any), ALWAYS } }
end
local function deviceOptions()
	local options = { { "0", "All connected" } }
	for _, id in ipairs(C_GamePad.GetAllDeviceIDs()) do
		local state = C_GamePad.GetDeviceMappedState(id)
		table.insert(options, { tostring(id), state and state.name or ("Controller " .. id) })
	end
	return options
end
local function withAuto(options, picked)
	local list = { unpack(options) }
	for i, option in ipairs(list) do
		if option[1] == "auto" and picked then list[i] = { "auto", "Auto (" .. ns.LabelOf(list, picked) .. ")" } end
	end
	return list
end
local function playstyleOptions() return withAuto(PLAYSTYLES, ns.SpecStyle()) end
function ns.StyleName(value) return ns.LabelOf(playstyleOptions(), value) end
local function styleOptions() return withAuto(STYLES, ns.DetectedStyle()) end
local function choice(options, current, set)
	local function list() return type(options) == "function" and options() or options end
	return track(ns.Dropdown(parent, CONTROL, function() return ns.LabelOf(list(), current()) end, function(root)
		ns.Radios(root, list(), current, function(value) set(value) ns.RefreshOptions() end)
	end))
end
local function cvarChoice(options, cvar, default)
	return choice(options, function() return GetCVar(cvar) or default end, function(value) ns.WriteCVar(cvar, value) end)
end
-- Offsets are relative to screen center. Two blank coordinates keep the last position.
local picker
local function pickSpot(onPicked)
	if not picker then
		picker = CreateFrame("Button", "LeanPadCursorPicker", UIParent) picker:SetAllPoints(UIParent)
		picker:SetFrameStrata("FULLSCREEN_DIALOG") picker:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		local shade = picker:CreateTexture(nil, "BACKGROUND") shade:SetAllPoints() shade:SetColorTexture(0, 0, 0, 0.5)
		for _, across in ipairs({ true, false }) do
			local line = picker:CreateTexture(nil, "ARTWORK") line:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.6) line:SetPoint("CENTER")
			if across then line:SetSize(4000, 1) else line:SetSize(1, 4000) end
		end
		picker.Marker = picker:CreateTexture(nil, "OVERLAY") picker.Marker:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Art\\Ring")
		picker.Marker:SetVertexColor(unpack(C.accent)) picker.Marker:SetSize(36, 36)
		local hint = ns.Label(picker, 16, C.text, "CENTER", "TOP", 0, -140)
		hint:SetText("Click where Toggle gamepad cursor should put the cursor. The lines cross at the screen's centre.\nRight-click or Escape cancels.")
		-- Escape cancels here rather than through UISpecialFrames, which would close LeanPad's window as well.
		picker:EnableKeyboard(true)
		picker:SetScript("OnKeyDown", function(self, key) if key == "ESCAPE" then self:Hide() end end)
		-- LeanPad's window turns invisible while picking, so the whole screen can be picked; hiding it would
		-- reset the editor and leave the settings page.
		picker:SetScript("OnShow", function() ns.window:SetAlpha(0) end)
		picker:SetScript("OnHide", function() ns.window:SetAlpha(1) end)
		picker:Hide()
	end
	local spot = ns.db.cursorStart
	picker.Marker:SetShown(spot ~= nil) picker.Marker:SetPoint("CENTER", UIParent, "CENTER", spot and spot[1] or 0, spot and spot[2] or 0)
	picker:SetScript("OnClick", function(self, button)
		self:Hide()
		if button ~= "LeftButton" then return end
		local scale, x, y = UIParent:GetEffectiveScale(), GetCursorPosition()
		onPicked(math.floor(x / scale - UIParent:GetWidth() / 2 + 0.5), math.floor(y / scale - UIParent:GetHeight() / 2 + 0.5))
	end)
	picker:Show()
end
local function cursorStartInput()
	local holder = CreateFrame("Frame", nil, parent) holder:SetSize(CONTROL, 28)
	local boxes = {}
	local function commit()
		local x, y = tonumber(boxes[1]:GetText()), tonumber(boxes[2]:GetText())
		ns.db.cursorStart = (x or y) and { x or 0, y or 0 } or nil
		holder:Refresh()
		ns.Saved()
	end
	function holder:Refresh() for _, box in ipairs(boxes) do box:Refresh() end end
	for axis = 1, 2 do
		boxes[axis] = ns.Input(holder, 74, function()
			local spot = ns.db.cursorStart
			return spot and tostring(spot[axis]) or ""
		end, commit)
		boxes[axis]:SetPoint("RIGHT", holder, "RIGHT", (axis - 3) * 88, 0)
	end
	holder.X, holder.Y = boxes[1], boxes[2]
	holder.Pick = ns.Button(holder, "Pick...", 74, function()
		pickSpot(function(x, y)
			ns.db.cursorStart = { x, y }
			holder:Refresh()
			ns.Saved()
		end)
	end, false, "Pick the spot on screen: lines show the centre, a ring the spot set now.")
	holder.pickButton = holder.Pick
	holder.Pick.padClick = function(self) SetGamePadCursorControl(true) self:GetScript("OnClick")(self) end
	holder.Pick:SetHeight(28) holder.Pick:SetPoint("RIGHT")
	return track(holder)
end
function ns.CursorIssue()
	local left, right = GetCVar("GamePadCursorLeftClick"), GetCVar("GamePadCursorRightClick")
	if not ns.CursorReachable() then return "Enable automatic display or bind a cursor toggle." end
	if not left or not right or left == "none" or right == "none" then return "Choose both click buttons." end
	if left == right then return "Choose different buttons for left and right click." end
end
local function cvarCheckbox(cvar)
	return track(ns.Checkbox(parent, function() return GetCVar(cvar) == "1" end, function(on) ns.WriteCVar(cvar, on and "1" or "0") ns.RefreshOptions() end))
end
local function heading(x, y, text)
	local title = ns.Label(parent, 16, C.text, nil, "TOPLEFT", x, -y) title:SetText(text)
	local rule = ns.Rule(parent) rule:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -(y + 23))
	rule:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + COLUMN, -(y + 23))
	return y + 32, title
end
local function row(x, y, label, control, help)
	table.insert(parent.nav, control.pickButton or control)
	local text = ns.Label(parent, 15, C.text2, nil, "LEFT", parent, "TOPLEFT", x, -(y + ROW / 2)) text:SetText(label)
	help = help or HELP[label]
	if help then
		text.Info = CreateFrame("Button", nil, parent)
		parent.nav[#parent.nav].padInfo = function(on)
			text:SetFontObject(ns.Font(15, on and C.accent or C.text2))
			page.HelpTitle:SetText(on and label or "") page.Help:SetText(on and help or "")
		end
		text.Info:SetSize(16, 16) text.Info:SetPoint("LEFT", text, "RIGHT", 4, 0)
		local mark = text.Info:CreateTexture(nil, "ARTWORK") mark:SetAllPoints() mark:SetTexture(INFO_ICON) mark:SetDesaturated(true)
		text.Info:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT") GameTooltip:SetText(label, 1, 1, 1)
			GameTooltip:AddLine(help, nil, nil, nil, true) GameTooltip:Show()
		end)
		text.Info:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	control:SetPoint("RIGHT", parent, "TOPLEFT", x + COLUMN, -(y + ROW / 2))
	return y + ROW
end
local function note(x, y, text, lines)
	local line = ns.Label(parent, 13, C.text2, nil, "TOPLEFT", x, -(y + 2)) line:SetWidth(COLUMN) line:SetSpacing(2) line:SetText(text)
	return y + lines * 17 + 6
end
local function preference(key, apply, convert)
	return function(value)
		ns.db[key] = convert and convert(value) or value
		apply() ns.Saved()
	end
end
local function buildController(x, y)
	y = heading(x, y, "Connected device")
	y = row(x, y, "Gamepad input", cvarCheckbox("GamePadEnable"))
	y = row(x, y, "Active pad", cvarChoice(deviceOptions, "GamePadSingleActiveID", "0"))
	y = row(x, y, "Button labels", choice(styleOptions, function() return ns.db.padStyle or "auto" end, preference("padStyle", ns.RefreshController)))
	y = heading(x, y + GAP, "Layer buttons")
	for _, layer in ipairs(ns.LayerButtons()) do
		y = row(x, y, layer[2], choice(ns.KeyOptions(ns.MODIFIER_KEYS), function() return ns.LayerButtonKey(layer[1]) end,
			function(key) ns.SetLayerButton(layer[1], key) end), "The button you hold to use this layer's set of actions.")
	end
	note(x, y, "Layer buttons switch actions while held. Assigning one removes its own bindings.", 1)
end
local function buildTargeting(x, y)
	y = heading(x, y, "Targeting")
	y = row(x, y, "Targeting preset", choice(playstyleOptions, function() return ns.db.playstyle or "manual" end, function(value)
		ns.db.playstyle = value ~= "manual" and value or nil
		ns.ApplyPlaystyle() ns.Saved()
	end))
	for i, cvar in ipairs(SOFT_TARGETS) do y = row(x, y, SOFT_TARGET_LABELS[i], cvarChoice(softTargetOptions(), cvar, "0")) end
	y = heading(x, y + GAP, "Party")
	y = row(x, y, "Party targeting", choice(PARTY, ns.PartyStyle, ns.SetupParty),
		"Hold the Layer 3 button and press a direction to target that party member: the right stick, and its click for yourself, or the D-pad, and the bottom face button for yourself. A ring names who is where.")
	note(x, y, "Choose a Layer 3 button under Device first. Hold it and press a direction to target a party member.", 2)
end
local function crossbarChoice()
	return choice(CROSSBARS, function() return ns.db.crossbar == false and "off" or (ns.db.crossbarStyle or "active") end, function(value)
		if value ~= "off" then ns.SetCrossbarStyle(value) end
		ns.SetCrossbarShown(value ~= "off")
		ns.RefreshOptions()
		ns.Saved()
	end)
end
local function lockButton()
	local button = ns.Button(parent, "", CONTROL, function(self)
		if ns.CrossbarLocked() then ns.EditCrossbar() else ns.SetCrossbarLocked(true) end
		self:Refresh()
	end)
	button:SetHeight(28)
	function button:Refresh() self:SetText(ns.PlacementPaused() and "Resume placement" or ns.db.crossbar == false and "Show and edit" or ns.CrossbarLocked() and "Edit placement" or "Done editing") end
	button:Refresh()
	return track(button)
end
local function checkbox(isChecked, onToggle) return track(ns.Checkbox(parent, isChecked, function(on) onToggle(on) ns.Saved() end)) end
local function scaleChoice(options, key, apply)
	return choice(options, function() return tostring(ns.db[key] or 1) end, function(value) apply(tonumber(value)) ns.Saved() end)
end
local function buildCrossbar(x, y)
	y = heading(x, y, "Crossbar")
	y = row(x, y, "View", crossbarChoice())
	y = row(x, y, "Size", scaleChoice(SCALES, "crossbarScale", ns.SetCrossbarScale), "How large the crossbar is drawn.")
	y = row(x, y, "Opacity", scaleChoice(OPACITIES, "crossbarAlpha", ns.SetCrossbarOpacity))
	y = row(x, y, "Position", lockButton(), "Move the bar, groups or individual buttons. Cancel restores your previous placement.")
	y = row(x, y, "Show empty buttons", checkbox(ns.ShowEmptySockets, ns.SetCrossbarEmpty))
	local wheel = { { "off", OFF }, { "SHIFT-", "Hold Layer 1" }, { "CTRL-", "Hold Layer 2" } }
	y = row(x, y, "Utility wheel", choice(wheel, function() return ns.db.utilityLayer or "off" end, preference("utilityLayer", ns.RefreshCrossbar)),
		"Hold the chosen layer outside combat to see its four face buttons. Place mounts, items or macros on those slots. Existing bindings stay unchanged.")
	y = row(x, y, "Mouse and cursor interaction", checkbox(function() return ns.db.crossbarMouse == true end, ns.SetCrossbarMouse)) + GAP
	y = heading(x, y, "Range feedback")
	local modes = { { "tint", "Red tint" }, { "both", "Red tint and marker" }, { "mark", "Marker only" } }
	y = row(x, y, "Out of range", choice(modes, function() return ns.db.rangeMode or "tint" end, preference("rangeMode", ns.RefreshCrossbar)),
		"Choose how the crossbar flags an action when your target is too far away. Unknown range stays unmarked.")
	ns.RangeMark(parent, "TOPLEFT", x, -y)
	ns.Label(parent, 13, C.text2, nil, "TOPLEFT", x + 26, -y):SetText("This marker means the target is out of range.")
	local addon = ns.BarAddon()
	if addon then note(x, y + 32, ns.BarAddonNote(addon), 2) end
end
local function startCursor()
	if ns.CursorIssue() then
		ns.WriteCVar("GamePadCursorAutoEnable", "1")
		for _, click in ipairs(CLICKS) do ns.WriteCVar(click[1], ns.CVARS[click[1]]) end
	end
	SetGamePadCursorControl(true)
	ns.RefreshOptions()
end
local function buildCursor(x, y)
	local y, cursorTitle = heading(x, y, "Cursor")
	local warning = ns.Label(parent, 13, C.warning, nil, "LEFT", cursorTitle, "RIGHT", 10, 0)
	track({ Refresh = function() warning:SetText(ns.CursorIssue() or "") end })
	y = row(x, y, "Show when windows open", cvarCheckbox("GamePadCursorAutoEnable"))
	for _, click in ipairs(CLICKS) do y = row(x, y, click[2], cvarChoice(ns.KeyOptions(ns.CLICK_KEYS), click[1], "none")) end
	y = heading(x, y + GAP, "Movement")
	y = row(x, y, "Speed", cvarChoice(SPEEDS, "GamePadCursorSpeedMax", "1"))
	y = row(x, y, "Start position (X, Y)", cursorStartInput())
	y = row(x, y, "Hide cursor", cvarChoice(STICK_HIDES, "GamePadCursorAutoDisableSticks", "2"))
	y = row(x, y, "Use touchpad", cvarCheckbox("GamePadTouchCursorEnable"))
	if ns.UsesGamepadUI() then return end
	local quick = track(ns.Button(parent, "", CONTROL, startCursor))
	function quick:Refresh() self:SetText(ns.Glyphed("PAD3", ns.CursorIssue() and "Use cursor defaults" or "Test cursor", 16)) end
	row(x, y + GAP, "Controller shortcut", quick, "Show the cursor now. Defaults change cursor settings only.")
	note(x, y + GAP + ROW, "Defaults enable automatic display and use the bottom and right face buttons for clicks. Gameplay bindings stay unchanged.", 2)
end
local function askName(text, done)
	StaticPopup_ShowCustomGenericInputBox({ text = text, text_arg1 = ns.char.profile, callback = done, acceptText = ACCEPT, maxLetters = 24 })
end
local function profileMenu(root)
	local current, names = ns.char.profile, {}
	for _, name in ipairs(ns.ProfileNames()) do table.insert(names, { name, name }) end
	ns.Radios(root, names, function() return ns.char.profile end, function(name) ns.SwitchProfile(name) end)
	root:CreateDivider()
	local n = 1 while ns.db.profiles["Controller " .. n] do n = n + 1 end
	local quick = "Controller " .. n
	root:CreateButton("Save as " .. quick, function() ns.SaveProfileAs(quick) end)
	root:CreateButton("Save current setup as...", function() askName("Name the profile to save your current setup as. You don't switch to it: pick it in this menu when you want it.", ns.SaveProfileAs) end)
	if current then
		root:CreateButton("Rename...", function() askName("Rename %s to:", ns.RenameProfile) end)
		root:CreateButton("Delete...", function()
			StaticPopup_ShowCustomGenericConfirmation({ text = "Delete profile %s? Your setup stays as it is now.", text_arg1 = current, callback = function() ns.DeleteProfile(current) end })
		end)
	end
	root:CreateDivider()
	root:CreateTitle("Switch profile when you change spec")
	local links = { { false, NONE } }
	for _, option in ipairs(names) do table.insert(links, option) end
	for index = 1, GetNumSpecializations() do
		local spec, specName = C_SpecializationInfo.GetSpecializationInfo(index)
		local submenu = root:CreateButton(("%s: %s"):format(specName, ns.char.specs[spec] or NONE))
		ns.Radios(submenu, links, function() return ns.char.specs[spec] or false end, function(name) ns.LinkSpec(spec, name) end)
	end
end
local function buildDialogue(x, y)
	y = heading(x, y, "NPCs and quests")
	y = row(x, y, "Use LeanPad for conversations", checkbox(ns.QuestPromptsEnabled, function(on) ns.db.questPrompts = on ns.ClaimDialogues() end))
	y = row(x, y, "Position", choice(ns.DIALOGUE_POSITIONS, ns.DialoguePosition, preference("dialoguePosition", ns.PlaceDialogue)),
		"Where on screen the window appears, at any of nine places.")
	y = row(x, y, "Size", choice(WINDOW_SCALES, function() return tostring(ns.db.dialogueScale or 1) end, preference("dialogueScale", ns.PlaceDialogue, tonumber)),
		"How large the whole window is, its words included.")
	y = row(x, y, "Text size", choice(ns.DIALOGUE_TEXT_SIZES, function() return tostring(ns.db.dialogueTextSize or 17) end, preference("dialogueTextSize", ns.PlaceDialogue, tonumber)))
	y = row(x, y, "Animated NPC portrait", checkbox(function() return ns.db.dialogueModel ~= false end, preference("dialogueModel", ns.PlaceDialogue)))
	y = row(x, y, "Reveal text gradually", checkbox(function() return ns.db.dialogueReveal ~= false end, function(on) ns.db.dialogueReveal = on end))
	y = row(x, y, "Camera zoom", checkbox(function() return ns.db.dialogueCamera == true end, function(on) ns.db.dialogueCamera = on end))
	y = note(x, y, "D-pad selects. Bumpers scroll. Combat uses Blizzard windows.", 1) + 8
	y = heading(x, y, "Pop-ups")
	y = row(x, y, "Answer pop-ups with controller", checkbox(ns.PopupsEnabled, function(on) ns.db.padPopups = on ns.UpdatePopups() end))
	y = note(x, y, "Use face buttons for ready checks and invites. In combat, use the cursor.", 1) + 4
	local preview = ns.Button(parent, "Toggle preview", CONTROL, function() ns.PreviewDialogue(not ns.DialoguePreviewing()) end)
	preview:SetHeight(28)
	y = row(x, y, "Dialogue preview", preview)
	parent:SetScript("OnHide", function() ns.PreviewDialogue(false) end)
end
local EDITOR_SCALES = { unpack(WINDOW_SCALES) }
EDITOR_SCALES[6], EDITOR_SCALES[7] = { "1.4", "140%" }, { "1.5", "150%" }
local function buildAccessibility(x, y)
	y = heading(x, y, "Reading")
	y = row(x, y, "Window size", scaleChoice(EDITOR_SCALES, "windowScale", ns.SetWindowScale),
		"Enlarges the editor, setup guide and settings together. LeanPad limits the size to fit your screen.")
	y = row(x, y, "Higher contrast", checkbox(function() return ns.db.highContrast == true end,
		function(on) ns.db.highContrast = on ns.RefreshContrast() end), "Brightens labels and help text and thickens the selected line on the controller.")
	y = note(x, y, "For larger action buttons, use Crossbar. For quest text, use Dialogue.", 1) + GAP
	y = heading(x, y, "Controller map")
	local colors = { { "gold", "Gold" }, { "cyan", "Cyan" }, { "lime", "Lime" } }
	y = row(x, y, "Highlight color", choice(colors, function() return ns.db.traceColor or "gold" end,
		function(value) ns.db.traceColor = value ns.Saved() end), "Colors the selected button ring and the line to its action.")
	local sample = track(ns.Label(parent, 15, C.accent, nil, "TOPLEFT", x, -y))
	function sample:Refresh()
		self:SetTextColor(unpack(ns.TraceColor())) self:SetText("Selected button  ———  " .. ns.LabelOf(colors, ns.db.traceColor or "gold"))
	end
	y = heading(x, y + 28 + GAP, "Motion")
	y = row(x, y, "Reduce motion", checkbox(function() return ns.db.reduceMotion == true end,
		function(on) ns.db.reduceMotion = on ns.RefreshCrossbar() end), "Shows connections instantly, skips button flashes and keeps spell alerts steady.")
	y = note(x, y, "Also pauses NPC portraits, camera zoom, fades and gradual text in LeanPad dialogue. Your Dialogue choices stay saved.", 2)
	row(x, heading(x, y + GAP, "Binding assistant"), "Easy reach suggestions", checkbox(function() return ns.db.easyReach == true end, function(on) ns.db.easyReach = on end), "Favor fewer held buttons for all Smart Binding Assistant suggestions. You can still choose any free position.")
end
local TABS = {
	{ "Controls", "Device", buildController }, { "Targeting", "Targeting", buildTargeting },
	{ "Cursor", "Cursor", buildCursor }, { "Crossbar", "Crossbar", buildCrossbar },
	{ "Dialogue", "Dialogue", buildDialogue }, { "Accessibility", "Accessibility", buildAccessibility }, { "Recovery", "Recovery" },
}
function ns.ShowSettingsTab(key, restore)
	ns.ClearFocus()
	for i, tab in ipairs(page.Tabs) do
		local on = tab.key == key
		if on then page.current = i end
		page[tab.key]:SetShown(on)
		tab:SetNormalFontObject(ns.Font(15, on and C.accent or C.text2))
		tab.Underline:SetShown(on)
	end
	local last = restore and page[key].lastFocus
	if last and last:IsShown() then ns.HighlightControl(last) end
end
function ns.SettingsKey(key)
	if key == "PAD3" and page.Cursor:IsShown() and not ns.UsesGamepadUI() and not IsGamePadCursorControlEnabled() then return startCursor() end
	local delta = key == "PADLSHOULDER" and -1 or key == "PADRSHOULDER" and 1
	if delta then ns.ShowSettingsTab(TABS[(page.current - 1 + delta) % #TABS + 1][1], true) end
end
function ns.BuildOptions(frame)
	if page then return page end
	page = CreateFrame("Frame", nil, frame) page:SetAllPoints() frame.Options = page
	parent, controls = page, {}
	local back = ns.Button(page, "Bindings", 130, ns.BackToBindings) page.back = back
	back:SetHeight(28) back:SetPoint("TOPLEFT", MARGIN, -42)
	ns.Icon(back, "common-icon-backarrow", 12, "LEFT", 10, 0)
	back:GetFontString():SetPoint("LEFT", 28, 0)
	page.HelpTitle = ns.Label(page, 15, C.accent, nil, "TOPLEFT", MARGIN, -422) page.HelpTitle:SetWidth(168)
	page.Help = ns.Label(page, 14, C.text, nil, "TOPLEFT", page.HelpTitle, "BOTTOMLEFT", 0, -6) page.Help:SetWidth(168)
	page.Tabs = {}
	for i, info in ipairs(TABS) do
		local tab = ns.Button(page, info[2], 168, function(self) ns.ShowSettingsTab(self.key) end)
		tab.key = info[1]
		tab:SetHeight(38) tab:SetPoint("TOPLEFT", MARGIN, -100 - (i - 1) * 44)
		tab.Underline = tab:CreateTexture(nil, "ARTWORK") tab.Underline:SetColorTexture(unpack(C.accent))
		tab.Underline:SetSize(3, 36) tab.Underline:SetPoint("LEFT", 1, 0)
		parent = CreateFrame("Frame", nil, page)
		parent.nav = {} parent:SetAllPoints()
		page[tab.key], page.Tabs[i] = parent, tab
		if info[3] then info[3](224, 100) end
	end
	parent = page
	local profile = track(ns.Dropdown(page, 220, function() return "Profile: " .. (ns.char.profile or NONE) end, profileMenu))
	profile:SetPoint("TOPLEFT", 224, -42)
	local size = scaleChoice(EDITOR_SCALES, "windowScale", ns.SetWindowScale) size:SetSize(100, 28) size:SetPoint("TOPRIGHT", -MARGIN, -42)
	ns.Label(page, 13, C.text2, nil, "RIGHT", size, "LEFT", -10, 0):SetText("Window size")
	local footer = ns.Rule(page) footer:SetPoint("TOPLEFT", 0, -616) footer:SetPoint("TOPRIGHT", 0, -616)
	page.Status = ns.Label(page, 12, C.muted, nil, "LEFT", page, "TOPLEFT", MARGIN, -640)
	page.Saved = ns.Label(page, 12, C.accent, nil, "LEFT", page, "TOPLEFT", MARGIN, -640) page.Saved:Hide()
	parent = page.Recovery
	local y = heading(224, 100, "Controller bindings")
	local function recovery(label, text, click, help)
		local button = ns.Button(parent, text, CONTROL, click)
		button.padClick = function(self) ns.ContextMenu(self, function(_, root) ns.ConfirmMenu(root, help, text, click) end) end
		y = row(224, y, label, button, help)
	end
	recovery("LeanPad defaults", "Replace bindings...", ns.ShowReset, "Replace controller bindings. Your last layout is saved first.")
	recovery("Previous bindings", "Undo binding reset", function() ns.OutOfCombat(ns.UndoReset) end, "Restore the bindings saved before your most recent reset.")
	recovery("Before LeanPad", "Restore original settings", function() ns.OutOfCombat(ns.Restore) end, "Restore controller settings and bindings from before setup.")
	note(224, y + GAP, "To move or resize the crossbar, choose Crossbar and Edit placement. Your bindings will stay the same.", 2)
	local bindings = ns.Button(page, KEY_BINDINGS, 156, function() Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID) end)
	bindings:SetPoint("TOPRIGHT", -MARGIN, -624)
	for _, tab in ipairs(page.Tabs) do
		local nav = page[tab.key].nav
		table.insert(nav, profile)
		if tab.key ~= "Accessibility" then table.insert(nav, size) end
		table.insert(nav, bindings)
	end
	page:SetScript("OnHide", function() for _, tab in ipairs(page.Tabs) do page[tab.key].lastFocus = nil end end)
	ns.ShowSettingsTab("Controls") return page
end
function ns.RefreshOptions()
	if not page then return end
	page.back:SetText(ns.window.fromGuide and "Setup guide" or "Bindings")
	page.Status:SetText("Shoulders switch sections. D-pad moves. " .. ns.KeyName("PAD1") .. " selects. " .. ns.KeyName("PAD2") .. " goes back. Changes save automatically.")
	for _, control in ipairs(controls) do control:Refresh() end
end
