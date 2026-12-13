local addonName, ns = ...
local ART = "Interface\\AddOns\\" .. addonName .. "\\Art\\"
-- Tabs list modifier layers left trigger first; binding keys spell them ALT-CTRL-SHIFT-, WoW's order.
local TAB_ORDER = { "SHIFT-", "CTRL-", "ALT-" }
local MODIFIER_CVARS = { ["SHIFT-"] = "GamePadEmulateShift", ["CTRL-"] = "GamePadEmulateCtrl", ["ALT-"] = "GamePadEmulateAlt" }
local MODIFIER_NAMES = { ["SHIFT-"] = "Shift", ["CTRL-"] = "Ctrl", ["ALT-"] = "Alt" }
ns.MODIFIER_NAMES = MODIFIER_NAMES
ns.MODIFIER_KEYS = { "none", "PADLTRIGGER", "PADRTRIGGER", "PADLSHOULDER", "PADRSHOULDER", "PADPADDLE1", "PADPADDLE2", "PADPADDLE3", "PADPADDLE4" }
ns.CLICK_KEYS = { "none", "PAD1", "PAD2", "PAD3", "PAD4", "PADLSTICK", "PADRSTICK", "PADLSHOULDER", "PADRSHOULDER", "PADRTRIGGER" }
local function prefixOf(held) return (held["ALT-"] and "ALT-" or "") .. (held["CTRL-"] and "CTRL-" or "") .. (held["SHIFT-"] and "SHIFT-" or "") end
local function emulatedModifiers(cvar, replacement)
	local active = {}
	for _, modifier in ipairs(TAB_ORDER) do
		local key = cvar == MODIFIER_CVARS[modifier] and replacement or GetCVar(MODIFIER_CVARS[modifier])
		if key and key ~= "" and key ~= "none" then table.insert(active, { modifier = modifier, key = key }) end
	end
	return active
end
-- Singles first, then pairs, then all three. The order is also used by the crossbar.
function ns.Layers(plain, cvar, replacement)
	local active, layers = emulatedModifiers(cvar, replacement), {}
	for _, mask in ipairs({ 0, 1, 2, 4, 3, 5, 6, 7 }) do
		if mask < 2 ^ #active then
			local held, glyphs = {}, {}
			for i, entry in ipairs(active) do
				if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then
					held[entry.modifier] = true
					table.insert(glyphs, plain and ns.KeyName(entry.key) or GetBindingText(entry.key))
				end
			end
			table.insert(layers, { prefix = prefixOf(held), label = #glyphs > 0 and table.concat(glyphs, " + ") or "Base" })
		end
	end
	return layers
end
function ns.ModifierKeys()
	local keys = {}
	for _, entry in ipairs(emulatedModifiers()) do keys[entry.key] = entry.modifier end
	return keys
end
function ns.LayerKeyNames()
	local names = {}
	for _, entry in ipairs(emulatedModifiers()) do table.insert(names, { entry.key, MODIFIER_NAMES[entry.modifier] }) end
	return names
end
local LAYER_BUTTONS = {
	{ "GamePadEmulateShift", "Layer 1, acts as Shift" }, { "GamePadEmulateCtrl", "Layer 2, acts as Ctrl" }, { "GamePadEmulateAlt", "Layer 3, acts as Alt" },
}
function ns.LayerButtons() return LAYER_BUTTONS end
function ns.LayerButtonKey(id) return GetCVar(id) or "none" end
local function heldModifiers() return { ["ALT-"] = IsAltKeyDown(), ["CTRL-"] = IsControlKeyDown(), ["SHIFT-"] = IsShiftKeyDown() } end
function ns.HeldPrefix() return prefixOf(heldModifiers()) end
function ns.DetectedStyle()
	local state = C_GamePad.GetDeviceMappedState()
	return state and state.labelStyle == "Shapes" and "playstation" or "xbox"
end
function ns.ControllerStyle()
	local forced = ns.db and ns.db.padStyle
	return forced and forced ~= "auto" and forced or ns.DetectedStyle()
end
function ns.HeldModifierKeys()
	local down, held = heldModifiers(), {}
	for _, entry in ipairs(emulatedModifiers()) do if down[entry.modifier] then held[entry.key] = true end end
	return held
end
-- Cache Blizzard's stable command targets across layer switches.
local commandButtons = {}
function ns.ButtonForCommand(command)
	if commandButtons[command] or not command:find("BUTTON%d+$") then return commandButtons[command] end
	for _, name in ipairs(ActionButtonUtil.ActionBarButtonNames) do
		for i = 1, NUM_ACTIONBAR_BUTTONS do
			local button = _G[name .. i]
			if button and button.bindingAction == command then commandButtons[command] = button return button end
		end
	end
end
-- Read live paging directly because action bar addons can leave Blizzard's hidden buttons stale.
function ns.LivePage()
	if C_ActionBar.HasVehicleActionBar() then return C_ActionBar.GetVehicleBarIndex() end
	if C_ActionBar.HasOverrideActionBar() then return C_ActionBar.GetOverrideBarIndex() end
	if C_ActionBar.HasTempShapeshiftActionBar() then return C_ActionBar.GetTempShapeshiftBarIndex() end
	local page = C_ActionBar.GetActionBarPage()
	if page == 1 and C_ActionBar.HasBonusActionBar() then return C_ActionBar.GetBonusBarIndex() end
	return page
end
-- The editor can show another form's page of Action Bar 1 than the one in play; nil follows the game.
local viewedPage
function ns.MainBarPage() return viewedPage or ns.LivePage() end
function ns.SlotForCommand(command)
	local index = command:match("^ACTIONBUTTON(%d+)$")
	if index then return tonumber(index) + (ns.MainBarPage() - 1) * NUM_ACTIONBAR_BUTTONS end
	local button = ns.ButtonForCommand(command)
	return button and button.action
end
-- Learn bonus pages on use, including separate stealth pages such as Prowl.
local function learnPage()
	local page = ns.LivePage()
	if not (C_ActionBar.HasBonusActionBar() and page == C_ActionBar.GetBonusBarIndex()) then return end
	local form = GetShapeshiftForm()
	local spell = form > 0 and select(4, GetShapeshiftFormInfo(form))
	if not spell then return end
	ns.char.formPages = ns.char.formPages or {}
	ns.char.formPages[page] = { spell = spell, stealth = IsStealthed() or nil }
end
local pageWatcher = CreateFrame("Frame")
pageWatcher:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
pageWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
pageWatcher:SetScript("OnEvent", learnPage)
-- Keep legacy account data available to alts, but only use pages for this character's current forms.
local function formPages()
	local spells, pages = {}, {}
	for i = 1, GetNumShapeshiftForms() do
		local spell = select(4, GetShapeshiftFormInfo(i))
		if spell then spells[spell] = true end
	end
	for _, source in ipairs({ ns.db.formPages or {}, ns.char.formPages or {} }) do
		for page, form in pairs(source) do if page ~= 1 and spells[form.spell] then pages[page] = form end end
	end
	return pages
end
function ns.PageName(page, form)
	form = form or page ~= 1 and formPages()[page]
	if form then return (C_Spell.GetSpellName(form.spell) or "?") .. (form.stealth and " (stealth)" or "") end
	return page == 1 and "Normal" or ("Page " .. page)
end
function ns.PageOptions()
	local options = { { 1, ns.PageName(1) } }
	for page, form in pairs(formPages()) do table.insert(options, { page, ns.PageName(page, form) }) end
	table.sort(options, function(a, b) return a[1] < b[1] end)
	return options
end
-- Bar replacements manage visibility themselves. ElvUI creates Bar1 only when its bars are enabled.
function ns.BarAddon()
	if _G.ElvUI_Bar1 then return "ElvUI" end
	for _, name in ipairs({ "Bartender4", "Dominos" }) do if C_AddOns.IsAddOnLoaded(name) then return name end end
end
-- ElvUI binds Blizzard's Action Bar 2-4 commands to its Bars 6, 5 and 3, on the same slots (ElvUI's barDefaults).
function ns.BarAddonNote(addon)
	if addon == "ElvUI" then return "ElvUI runs your action bars. Bar 1 follows your form. By default, its Bars 6, 5 and 3 match Blizzard Bars 2, 3 and 4." end
	return addon .. " runs your action bars. Check its settings for the bars assigned to each Blizzard action bar."
end
EventUtil.RegisterOnceFrameEventAndCallback("PLAYER_ENTERING_WORLD", function()
	if C_AddOns.IsAddOnLoaded("ConsolePort") then ns.Warn("ConsolePort is on as well. Both set the controller's bindings and settings and will undo each other's; turn one of them off.") end
end)
local function missingSpell(slot)
	local kind, id = GetActionInfo(slot)
	return kind == "spell" and (not id or not C_Spell.GetSpellName(id))
end
local function slotName(slot)
	local kind, id, subtype = GetActionInfo(slot)
	if kind == "spell" then return id and C_Spell.GetSpellName(id) or "|cffff735fUnknown spell|r" end
	if kind == "companion" and subtype == "MOUNT" then return C_Spell.GetSpellName(id) end
	if kind == "summonmount" and id and C_MountJournal then return C_MountJournal.GetMountInfoByID(id) end
	if kind == "item" then return C_Item.GetItemNameByID(id) end
	if kind == "macro" then return C_ActionBar.GetActionText(slot) end
end
-- Blizzard's mouse-button commands are hidden bindings with no name string, so GetBindingName echoes the command.
ns.HIDDEN_NAMES = { CAMERAORSELECTORMOVE = "Left-click: select, camera", TURNORACTION = "Right-click: interact, turn" }
local function bindingName(action) return ns.HIDDEN_NAMES[action] or GetBindingName(action) end
function ns.ActionInfo(binding)
	local action = ns.BindingAction(binding)
	if action == "" then return end
	local slot = ns.SlotForCommand(action)
	if not slot then return bindingName(action) end
	if not C_ActionBar.HasAction(slot) then return ns.MUTED_HEX .. "Empty slot|r" end
	return slotName(slot) or bindingName(action), C_ActionBar.GetActionTexture(slot)
end
-- Icons and optional corner badges for commands without action slots.
local NEXT, PREVIOUS = "|A:common-icon-forwardarrow:12:12|a", "|A:common-icon-backarrow:12:12|a"
local function own(name, badge) return { texture = ART .. "Icon" .. name, badge = badge } end
local function micro(name) return { atlas = "UI-HUD-MicroMenu-" .. name .. "-Up" } end
ns.COMMAND_ICONS = {
	TARGETNEARESTENEMY = own("TargetEnemy", NEXT), TARGETPREVIOUSENEMY = own("TargetEnemy", PREVIOUS),
	TARGETNEARESTFRIEND = own("TargetFriend", NEXT), TARGETPREVIOUSFRIEND = own("TargetFriend", PREVIOUS), TARGETSELF = own("TargetFriend"),
	TARGETPARTYMEMBER1 = own("TargetFriend", "1"), TARGETPARTYMEMBER2 = own("TargetFriend", "2"),
	TARGETPARTYMEMBER3 = own("TargetFriend", "3"), TARGETPARTYMEMBER4 = own("TargetFriend", "4"),
	INTERACTTARGET = { texture = "Interface\\Cursor\\Interact" }, -- the cursor the game shows over what you can interact with
	JUMP = own("Jump"), TOGGLEAUTORUN = own("Autorun"), LEANPAD_TOGGLE_CURSOR = own("Cursor"),
	OPENALLBAGS = own("Bags"), TOGGLEGAMEMENU = own("Menu"), TOGGLEWORLDMAP = own("Map"), TOGGLESPELLBOOK = own("Spellbook"),
	TOGGLECHARACTER0 = own("Character"),
	TOGGLETALENTS = micro("SpecTalents"), TOGGLEQUESTLOG = micro("Questlog"), TOGGLECOLLECTIONS = micro("Collections"),
	TOGGLEACHIEVEMENT = micro("Achievements"), TOGGLEGROUPFINDER = micro("Groupfinder"), TOGGLEENCOUNTERJOURNAL = micro("AdventureGuide"),
	TOGGLEPROFESSIONBOOK = micro("Professions"),
}
function ns.CommandIcon(action) return ns.COMMAND_ICONS[action] end
function ns.ShowIcon(texture, icon)
	if icon.atlas then return texture:SetAtlas(icon.atlas) end
	texture:SetTexture(icon.texture)
end
local function bind(binding, action)
	if SetBinding(binding, action) then return true end
	ns.Warn(("WoW couldn't change the binding for %s."):format(ns.BindingTitle(binding)))
end
function ns.Assign(binding, action) ns.OutOfCombat(function() if bind(binding, action) then ns.SaveBindings() ns.Saved() end end) end
function ns.WriteCVar(cvar, value) ns.OutOfCombat(function() ns.WritePadCVar(cvar, value) ns.Saved() end) end
-- Clear confirmed conflicts to prevent a quick modifier tap from firing another action.
function ns.SetLayerButton(cvar, key, approved)
	ns.OutOfCombat(function()
		if key == ns.LayerButtonKey(cvar) then return end
		if ns.ModifierKeys()[key] then return ns.Warn("that button already opens another layer.") end
		local lost, names = {}, {}
		for _, layer in ipairs(ns.Layers(true, cvar, key)) do
			local binding = layer.prefix .. key
			local action = GetBindingAction(binding)
			if key ~= "none" and action ~= "" then
				lost[binding] = action
				table.insert(names, layer.label .. " - " .. bindingName(action))
			end
		end
		local scope = GetCurrentBindingSet()
		if #names > 0 and (not approved or approved.scope ~= scope or ns.Differs(lost, approved)) then
			lost.scope = scope
			local owner = scope == Enum.BindingSet.Character and "character" or "account"
			return StaticPopup_ShowCustomGenericConfirmation({
				text = "Use " .. ns.KeyName(key) .. " as a layer button? This removes these " .. owner .. " bindings.\n\n" .. table.concat(names, "\n"),
				callback = function() ns.SetLayerButton(cvar, key, lost) end,
			})
		end
		SetCVar(cvar, key)
		if key ~= "none" then
			for binding in pairs(lost) do SetBinding(binding, nil) end
			ns.SaveBindings()
			print(("LeanPad: %s is now a layer button, so its own bindings were cleared."):format(ns.KeyName(key)))
		end
		ns.RefreshOptions()
		ns.Saved()
	end)
end
-- Like a Blizzard drag, pickup empties the source slot.
function ns.PickupFromButton(binding)
	if InCombatLockdown() then return ns.Warn("action bars can't change in combat.") end
	local slot = ns.SlotForCommand(ns.BindingAction(binding))
	if slot and C_ActionBar.HasAction(slot) then PickupAction(slot) end
end
local function iconLabel(icon, name) return (icon and ("|T%s:16|t "):format(icon) or "") .. name end
local function commandLabel(action)
	local slot = ns.SlotForCommand(action)
	return iconLabel(slot and C_ActionBar.GetActionTexture(slot), bindingName(action))
end
-- Keyboard bindings do not reserve slots for the pad.
local function padBound(command)
	for _, key in ipairs({ GetBindingKey(command) }) do if key:match("^PAD") or key:match("%-PAD[%u%d]+$") then return true end end
	return false
end
-- Cursor clicks need a way to activate the pointer.
function ns.CursorReachable() return GetCVar("GamePadCursorAutoEnable") == "1" or padBound("LEANPAD_TOGGLE_CURSOR") end
-- Prefer the layer's own bar, then the spare bars, then any other enabled bar with room.
function ns.SlotForPlacement(binding)
	local slot = ns.SlotForCommand(ns.BindingAction(binding))
	if slot then return slot end
	local own = ns.LAYER_BARS[binding:match("^(.-)PAD[%u%d]+$")]
	local bars = { "MULTIACTIONBAR4BUTTON", "MULTIACTIONBAR5BUTTON", "MULTIACTIONBAR6BUTTON", "MULTIACTIONBAR7BUTTON" }
	if own then table.insert(bars, 1, own) end
	for _, bar in ipairs({ "ACTIONBUTTON", "MULTIACTIONBAR1BUTTON", "MULTIACTIONBAR2BUTTON", "MULTIACTIONBAR3BUTTON" }) do
		if bar ~= own then table.insert(bars, bar) end
	end
	for _, bar in ipairs(bars) do
		if not ns.BarOff(bar .. "1") then
			for i = 1, NUM_ACTIONBAR_BUTTONS do
				local command = bar .. i
				slot = ns.SlotForCommand(command)
				if slot and not C_ActionBar.HasAction(slot) and not padBound(command) then return slot, command end
			end
		end
	end
	ns.Warn("no free slot on an enabled action bar. Turn on another bar in Options, clear a slot, or choose one under Change action > Bar slots.")
end
-- A new binding only becomes permanent once WoW takes the action from the cursor.
function ns.PlaceOnButton(binding)
	if InCombatLockdown() then return ns.Warn("action bars can't change in combat.") end
	local kind, id = GetCursorInfo()
	if not kind then return end
	local slot, command = ns.SlotForPlacement(binding)
	if not slot then return end
	local previous = ns.BindingAction(binding)
	if command and not bind(binding, command) then return end
	PlaceAction(slot)
	local after, afterID = GetCursorInfo()
	if after == kind and afterID == id then
		if command then bind(binding, previous ~= "" and previous or nil) end
		return ns.Warn("that couldn't go on this button.")
	end
	if command then ns.SaveBindings() end
	ns.Saved()
end
local function put(binding, pickup)
	ns.OutOfCombat(function()
		ClearCursor()
		pickup()
		if not GetCursorInfo() then return ns.Warn("WoW couldn't pick up that action.") end
		ns.PlaceOnButton(binding)
		ClearCursor()
	end)
end
function ns.PutSpell(binding, index) put(binding, function() C_SpellBook.PickupSpellBookItem(index, Enum.SpellBookSpellBank.Player) end) end
function ns.PutMacro(binding, index) put(binding, function() PickupMacro(index) end) end
local function isBarSlot(action) return action:find("^ACTIONBUTTON%d+$") or action:find("^MULTIACTIONBAR%dBUTTON%d+$") end
local function scanPad(binding)
	local scan, modifiers = { assigned = {}, targets = {}, bySlot = {}, duplicates = {}, onPad = {}, off = {} }, ns.ModifierKeys()
	for i, layer in ipairs(ns.Layers(true)) do
		for key in pairs(ns.PADS.playstation.keys) do
			local chord = layer.prefix .. key
			local action = ns.BindingAction(chord)
			local slot = not modifiers[key] and ns.SlotForCommand(action)
			if slot then
				local kind, id = GetActionInfo(slot)
				local label = layer.label .. " + " .. ns.KeyName(key)
				if kind == "spell" and id then
					local old = scan.assigned[id]
					if old then scan.duplicates[id] = true end
					if chord == binding then scan.assigned[id] = "Current"
					elseif not old or old ~= "Current" and label < old then scan.assigned[id] = label end
				end
				if not binding then
					local off = ns.BarOff(action)
					if off then scan.off[off] = true end
					local target = { key = key, layer = i, chord = chord, action = action, label = label, slot = slot }
					if kind == "spell" and id then target.id, target.name = id, slotName(slot) table.insert(scan.onPad, target) end
					if scan.bySlot[slot] ~= nil or off or not (isBarSlot(action) or ns.SlotOnly(chord)) then target = false end
					scan.bySlot[slot] = target
					if target and not kind and not C_ActionBar.HasAction(slot) and (key:match("^PAD[1-4]$") or key:match("^PADD") or key:match("SHOULDER$") or key:match("TRIGGER$")) then
						table.insert(scan.targets, target)
					end
				end
			end
		end
	end
	for i = #scan.targets, 1, -1 do if not scan.bySlot[scan.targets[i].slot] then table.remove(scan.targets, i) end end
	return scan
end
local function readBook(visit)
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local tab = C_SpellBook.GetSpellBookSkillLineInfo(line)
		if tab and not tab.shouldHide and not tab.offSpecID then
			local spells = {}
			for index = tab.itemIndexOffset + 1, tab.itemIndexOffset + tab.numSpellBookItems do
				local item = C_SpellBook.GetSpellBookItemInfo(index, Enum.SpellBookSpellBank.Player)
				if item and item.name and item.name ~= "" and item.itemType == Enum.SpellBookItemType.Spell and not item.isPassive and not item.isOffSpec then
					table.insert(spells, { index = index, name = item.name, icon = item.iconID, id = item.spellID, base = item.actionID })
				end
			end
			if #spells > 0 then visit(tab, spells, line) end
		end
	end
end
local function validSpell(spell)
	local now = C_SpellBook.GetSpellBookItemInfo(spell.index, Enum.SpellBookSpellBank.Player)
	return now and now.name == spell.name and now.itemType == Enum.SpellBookItemType.Spell and now.spellID == spell.id and now.actionID == spell.base and not now.isPassive and not now.isOffSpec
end
local function spellMenu(root, binding, browser)
	local assigned, all = browser and scanPad(binding).assigned or {}, {}
	readBook(function(tab, spells)
		local submenu = root:CreateButton(iconLabel(tab.iconID, tab.name) .. (browser and ("   (" .. #spells .. ")") or "")) submenu:SetScrollMode(400)
		table.sort(spells, function(a, b) return a.name < b.name end)
		for _, spell in ipairs(spells) do
			local entry = submenu:CreateButton(iconLabel(spell.icon, spell.name), function()
				if not validSpell(spell) then return ns.Warn("spellbook changed. Pick the spell again.") end
				ns.PutSpell(binding, spell.index)
			end)
			if browser then
				entry.search = spell.name:lower()
				entry.assignment = assigned[spell.base] == "Current" and "Current" or assigned[spell.id] or assigned[spell.base]
				table.insert(all, entry)
			end
		end
	end)
	if not browser then return end
	root.spells = all
	table.sort(all, function(a, b) return a.search < b.search end)
	for _, group in ipairs({ "Unassigned", "Assigned" }) do
		local list = {}
		for _, entry in ipairs(all) do if (entry.assignment ~= nil) == (group == "Assigned") then table.insert(list, entry) end end
		if #list > 0 then root:CreateButton(group .. "   (" .. #list .. ")").entries = list end
	end
	if #all == 0 then root:CreateTitle("No active spells available") end
end
-- Account macros, then this character's, which the client numbers after the account's full set.
local function macroMenu(root, binding)
	local account, character = GetNumMacros()
	if account + character == 0 then root:CreateTitle("No macros available") end
	local function add(index)
		local name, icon = GetMacroInfo(index)
		root:CreateButton(iconLabel(icon, name), function()
			if GetMacroInfo(index) ~= name then return ns.Warn("macro changed. Pick it again.") end
			ns.PutMacro(binding, index)
		end)
	end
	for index = 1, account do add(index) end
	for index = 1, character do add(Constants.MacroConsts.MAX_ACCOUNT_MACROS + index) end
end
local QUICK_COMMANDS = { "LEANPAD_TOGGLE_CURSOR", "INTERACTTARGET" }
local function commandMenu(root, binding)
	local slots, commands = root:CreateButton("Bar slots"), root:CreateButton("Commands")
	for _, action in ipairs(QUICK_COMMANDS) do commands:CreateButton(commandLabel(action), function() ns.Assign(binding, action) end) end
	local categories = {}
	for i = 1, GetNumBindings() do
		local action, category = GetBinding(i)
		if not action:find("^HEADER") and not action:find("^PREFACE") then
			category = category or "BINDING_HEADER_OTHER"
			if not categories[category] then
				categories[category] = (isBarSlot(action) and slots or commands):CreateButton(_G[category] or category)
				categories[category]:SetScrollMode(400)
			end
			categories[category]:CreateButton(commandLabel(action), function() ns.Assign(binding, action) end)
		end
	end
end
function ns.BuildAssignMenu(root, binding, browser)
	if not browser then root:CreateTitle(ns.BindingTitle(binding)) end
	spellMenu(root:CreateButton("Spells"), binding, browser)
	macroMenu(root:CreateButton("Macros"), binding)
	if not ns.SlotOnly(binding) then commandMenu(root, binding) end
	if ns.BindingAction(binding) ~= "" then root:CreateButton(UNBIND, function() ns.Assign(binding, nil) end) end
end
-- Art coordinates match tools/draw-pads.js. Optional seventh value lifts a trace over nearby buttons.
ns.PADS = {
	playstation = {
		texture = ART .. "PadPlayStation", viewBox = { 150, 420, 1748, 1200 },
		keys = {
			PADLTRIGGER = { 497, 444, 210, 36, "L", 1 }, PADRTRIGGER = { 1551, 444, 210, 36, "R", 1 },
			PADLSHOULDER = { 512, 490, 240, 32, "L", 2 }, PADRSHOULDER = { 1536, 490, 240, 32, "R", 2 },
			PADBACK = { 712, 650, 30, 62, "L", 3, 12 }, PADFORWARD = { 1336, 650, 30, 62, "R", 3, 24 },
			PADDUP = { 468, 752, 80, 104, "L", 4 }, PADDDOWN = { 468, 908, 80, 104, "L", 7 },
			PADDLEFT = { 390, 830, 104, 80, "L", 5 }, PADDRIGHT = { 546, 830, 104, 80, "L", 6 },
			PAD4 = { 1580, 708, 112, 112, "R", 4 }, PAD3 = { 1458, 830, 112, 112, "R", 6 }, PAD2 = { 1702, 830, 112, 112, "R", 5 }, PAD1 = { 1580, 952, 112, 112, "R", 7 },
			PADLSTICK = { 772, 1112, 224, 224, "L", 8 }, PADRSTICK = { 1276, 1112, 224, 224, "R", 8 }, PADSYSTEM = { 1024, 1108, 68, 68 },
		},
	},
	xbox = {
		texture = ART .. "PadXbox", viewBox = { 200, 470, 1648, 1150 },
		keys = {
			PADLTRIGGER = { 520, 498, 200, 36, "L", 1 }, PADRTRIGGER = { 1528, 498, 200, 36, "R", 1 },
			PADLSHOULDER = { 535, 544, 230, 32, "L", 2 }, PADRSHOULDER = { 1513, 544, 230, 32, "R", 2 },
			PADBACK = { 900, 830, 52, 52, "L", 4 }, PADFORWARD = { 1148, 830, 52, 52, "R", 6 }, PADSYSTEM = { 1024, 700, 104, 104 },
			PADDUP = { 830, 1025, 70, 78, "L", 5 }, PADDDOWN = { 830, 1155, 70, 78, "L", 8 },
			PADDLEFT = { 765, 1090, 78, 70, "L", 6 }, PADDRIGHT = { 895, 1090, 78, 70, "L", 7 },
			PAD4 = { 1410, 720, 100, 100, "R", 3 }, PAD3 = { 1300, 830, 100, 100, "R", 5 }, PAD2 = { 1520, 830, 100, 100, "R", 4 }, PAD1 = { 1410, 940, 100, 100, "R", 7 },
			PADLSTICK = { 640, 830, 224, 224, "L", 3 }, PADRSTICK = { 1218, 1090, 224, 224, "R", 8 },
		},
	},
}
-- Blizzard's KEY_PAD* strings are glyph markup only, so buttons get their printed names here.
local KEY_NAMES = {
	playstation = {
		PAD1 = "Cross", PAD2 = "Circle", PAD3 = "Square", PAD4 = "Triangle", PADLSHOULDER = "L1", PADRSHOULDER = "R1",
		PADLTRIGGER = "L2", PADRTRIGGER = "R2", PADLSTICK = "L3", PADRSTICK = "R3", PADBACK = "Create", PADFORWARD = "Options", PADSYSTEM = "PS button",
	},
	xbox = {
		PAD1 = "A", PAD2 = "B", PAD3 = "X", PAD4 = "Y", PADLSHOULDER = "LB", PADRSHOULDER = "RB",
		PADLTRIGGER = "LT", PADRTRIGGER = "RT", PADLSTICK = "Left stick click", PADRSTICK = "Right stick click", PADBACK = "View", PADFORWARD = "Menu", PADSYSTEM = "Guide button",
	},
}
local SHARED_NAMES = {
	PADDUP = "D-pad Up", PADDDOWN = "D-pad Down", PADDLEFT = "D-pad Left", PADDRIGHT = "D-pad Right",
	PADPADDLE1 = "Paddle 1", PADPADDLE2 = "Paddle 2", PADPADDLE3 = "Paddle 3", PADPADDLE4 = "Paddle 4",
}
function ns.KeyName(key) return KEY_NAMES[ns.ControllerStyle()][key] or SHARED_NAMES[key] or key end
function ns.GlyphAtlas(key) return GetBindingText(key):match("|A:([^:|]+)") end
function ns.Glyphed(key, text, size, after)
	local atlas = ns.GlyphAtlas(key)
	if not atlas then return text end
	local glyph = ("|A:%s:%d:%d|a"):format(atlas, size, size)
	return after and (text .. " " .. glyph) or (glyph .. " " .. text)
end
function ns.KeyOptions(keys)
	local options = {}
	for _, key in ipairs(keys) do table.insert(options, { key, key == "none" and NONE or ns.Glyphed(key, ns.KeyName(key), 16) }) end
	return options
end
local WIDTH, HEIGHT = 920, 664
local MARGIN, COL, ROW, ROW_TOP = 16, 200, 32, 186
local ART_HEIGHT, ART_CX, ART_CY = 300, WIDTH / 2, 298
local TITLE_HEIGHT, TOOLBAR_Y, DIVIDER_Y, STRIP_Y, FOOTER_Y = 36, 107, 480, 496, 616
local MAX_TABS = 8
local MENU_KEY = "PADFORWARD" -- closes the editor, as it opens and closes Blizzard's own panels
local POWER = { "battery critical", "battery low", "battery medium", "battery high", "wired" } -- Enum.GamePadPowerLevel + 1
local SHOWN_EVENTS = {
	"UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "CVAR_UPDATE", "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONNECTED",
	"GAME_PAD_DISCONNECTED", "GAME_PAD_POWER_CHANGED", "MODIFIER_STATE_CHANGED", "PLAYER_REGEN_DISABLED", "UPDATE_BONUS_ACTIONBAR", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED",
}
local C, NOT_BOUND = ns.COLORS, ns.MUTED_HEX .. "Not bound|r"
function ns.KeyGeometry(pad, key)
	local spot = pad.keys[key]
	if not spot then return end
	local vx, vy, vw, vh = unpack(pad.viewBox)
	local scale = ART_HEIGHT / vh
	return (spot[1] - vx - vw / 2) * scale, (vy + vh / 2 - spot[2]) * scale, spot[3] * scale, spot[4] * scale
end
function ns.ActionPlace(action)
	local bar, slot = action:match("^MULTIACTIONBAR(%d)BUTTON(%d+)$")
	if bar then return ("Action Bar %d, slot %s"):format(bar + 1, slot) end
	slot = action:match("^ACTIONBUTTON(%d+)$")
	if slot then
		local page = ns.MainBarPage()
		return ("Action Bar 1, slot %s"):format(slot) .. (page ~= 1 and (", " .. ns.PageName(page)) or "")
	end
	return "Key binding command"
end
-- GetActionBarToggles lists Bars 2-8 in MULTIACTIONBAR order.
function ns.BarOff(action)
	if ns.BarAddon() then return end
	local bar = action:match("^MULTIACTIONBAR(%d)BUTTON")
	if bar and not select(bar, GetActionBarToggles()) then return bar + 1 end
end
local BARS_OPTION = "Options > Gameplay > Action Bars"
function ns.OffBars(map)
	local off, bars = {}, {}
	if map then map.issues, map.slots, map.filled = {}, 0, 0 end
	if ns.UsesGamepadUI() then
		if map then for i, layer in ipairs(ns.Layers()) do map[i] = { layer.label, "Gamepad page", "" } end end
		return bars
	end
	local addon, toggles = ns.BarAddon(), { GetActionBarToggles() }
	for i, layer in ipairs(ns.Layers(true)) do
		local used, empty, unknown = {}, 0, 0
		for key in pairs(ns.PADS.playstation.keys) do
			local action = ns.BindingAction(layer.prefix .. key)
			local index = tonumber(action:match("^MULTIACTIONBAR(%d)BUTTON")) or action:match("^ACTIONBUTTON") and 0
			if index then used[index + 1] = true end
			local slot = map and index and ns.SlotForCommand(action)
			if map and i == 1 and action == "" and (key:match("^PADD") or key:match("^PAD[1-4]$")) then
				table.insert(map.issues, { index = i, key = key, label = "Unbound   /   Base + " .. ns.KeyName(key), rank = 3 })
			elseif slot then
				map.slots = map.slots + 1
				local missing = not C_ActionBar.HasAction(slot)
				if missing or missingSpell(slot) then
					if missing then empty = empty + 1 else unknown = unknown + 1 end
					local label = (missing and "Empty slot" or "Unknown spell") .. "   /   " .. layer.label .. " + " .. ns.KeyName(key)
					table.insert(map.issues, { index = i, key = key, label = label, slot = slot, chord = layer.prefix .. key, rank = missing and 2 or 1 })
				else map.filled = map.filled + 1 end
			end
			if index and index > 0 and not addon and not toggles[index] then off[index + 1] = true end
		end
		if map then
			local ids = {}
			for i = 1, 8 do if used[i] then table.insert(ids, i) end end
			local label = #ids == 0 and "No bar slots" or (#ids == 1 and "Bar " or "Bars ") .. table.concat(ids, ", ")
			local slots = empty > 0 and (empty .. " empty") or ""
			if unknown > 0 then slots = slots .. (empty > 0 and "   " or "") .. "|cffff735f" .. unknown .. " unknown|r" end
			table.insert(map, { layer.label, (addon and #ids > 0 and "Blizzard " or "") .. label, slots ~= "" and slots or #ids > 0 and "Filled" or "—" })
		end
	end
	for i = 2, 8 do if off[i] then table.insert(bars, i) end end
	return bars
end
local function mismatch()
	local chosen, suggested = ns.db.playstyle, ns.SpecStyle()
	if ns.PLAYSTYLES[chosen] and suggested and chosen ~= suggested then return suggested end
end
local function note(key, action)
	local off = ns.BarOff(action)
	if off then return ("|cffff5050Action Bar %d is off.|r Enable it in %s."):format(off, BARS_OPTION) end
	local slot = ns.SlotForCommand(action)
	if slot and missingSpell(slot) then return "WoW could not identify this spell. Check your spellbook before replacing it." end
	if action == "LEANPAD_TOGGLE_CURSOR" then return "Keeps the gamepad cursor reachable." end
	local clicks = GetCVar("GamePadCursorLeftClick") == key or GetCVar("GamePadCursorRightClick") == key
	if clicks and not ns.CursorReachable() then return "|cffff5050Cursor unavailable.|r Bind Toggle gamepad cursor or enable Show when windows open in Settings > Cursor." end
	if GetCVar("GamePadCursorLeftClick") == key then return "Also the cursor's left-click." end
	if GetCVar("GamePadCursorRightClick") == key then return "Also the cursor's right-click." end
	return ""
end
local frame, editor, art, ring, strip, prompt, toolbar, status, layers, tabIndex, selected, options, guide
local practice, restoreCursor, presses = false
local hits, tabs, callouts = {}, {}, {}
local function currentPrefix() return layers[tabIndex].prefix end
local function layerIndexFor(prefix) for index, layer in ipairs(layers) do if layer.prefix == prefix then return index end end end
local function deviceLine()
	local state = C_GamePad.GetDeviceMappedState()
	if not state then return "No controller detected" end
	local level = POWER[C_GamePad.GetPowerLevel() + 1]
	return state.name .. (level and (" · " .. level) or "")
end
local function promptText()
	local keys = {}
	for key in pairs(ns.ModifierKeys()) do table.insert(keys, ns.KeyName(key)) end
	table.sort(keys)
	local hold = #keys > 0 and ("Hold %s first to see that layer. "):format(table.concat(keys, " or ")) or ""
	return hold .. ns.KeyName(MENU_KEY) .. " closes this window. Using the cursor? Click a button on the picture."
end
local function layerButtonName(key) return "Opens the " .. ns.KeyName(key) .. " layer" end
local function calloutName(key)
	if ns.ModifierKeys()[key] then return layerButtonName(key) end
	return ns.ActionInfo(currentPrefix() .. key) or NOT_BOUND
end
-- Lines run from the physical button outwards. Only a newly selected row animates.
local function trace(c, elapsed)
	c.progress = ns.db.reduceMotion and 1 or c.progress + elapsed * 6
	for i, line in ipairs(c.lines) do
		local lit = c.picked and i <= c.progress * #c.lines
		local color = (lit or c.hover and not c.picked) and ns.TraceColor() or C.text2
		line:SetVertexColor(color[1], color[2], color[3], lit and 1 or c.hover and not c.picked and 0.6 or ns.db.highContrast and 0.45 or 0.23)
		line:SetThickness(lit and (ns.db.highContrast and 6 or 4.5) or 3)
	end
	if c.progress >= 1 then c.hit:SetScript("OnUpdate", nil) end
end
local function shadeRow(c, hover)
	c.hover = hover
	local picked = c.hit.key == selected
	c.fill:SetColorTexture(unpack(picked and C.raised or hover and C.hover or C.panel))
	c.mark:SetShown(picked) c.mark:SetColorTexture(unpack(ns.TraceColor()))
	if picked and not c.picked and #c.lines > 0 then c.progress = 0 c.hit:SetScript("OnUpdate", c.animate) end
	if not picked or #c.lines == 0 then c.progress = 1 end
	c.picked = picked
	trace(c, 0)
	c.preview:SetShown(hover == true and not picked)
end
local function placeCallout(key, spot, hx, hy, hw, hh)
	local c, side, row = callouts[key], spot[5], spot[6]
	c.hit:SetShown(side ~= nil)
	if not side then return end
	local anchor, dir = side == "L" and "RIGHT" or "LEFT", side == "L" and -1 or 1
	local y = ROW_TOP + ROW * (row - 1) + (row <= 2 and -8 or row == 8 and 8 or 0)
	local x = side == "L" and MARGIN + COL or WIDTH - MARGIN - COL
	c.hit:SetPoint(anchor, editor, "TOPLEFT", x, -y)
	if c.spot ~= spot then
		c.spot = spot
		local bx, by = ART_CX + hx + dir * (hw / 2 + 6), ART_CY - hy
		if key == "PADDRIGHT" then bx, by = bx + 2, by + hh / 2 + 1 end
		local px, py = bx, by
		for i = 1, 14 do
			local t, overlap = i / 14, i == 1 and 0 or .10
			local nx, ny = bx + (x - dir * 2 - bx) * t, by + (y - by) * t * t * (3 - 2 * t)
			if spot[7] then ny = ny - spot[7] * 4 * t * (1 - t) end
			local line = c.lines[i] or editor:CreateLine(nil, "OVERLAY") line:SetTexture(ART .. "Curves")
			line:SetStartPoint("TOPLEFT", editor, px + (px-nx)*overlap, -py + (ny-py)*overlap) line:SetEndPoint("TOPLEFT", editor, nx, -ny)
			c.lines[i], px, py = line, nx, ny
		end
	end
	c.mark:SetPoint(anchor, c.hit, anchor)
	local atlas = ns.GlyphAtlas(key)
	c.glyph:SetText(atlas and ("|A:%s:18:18|a"):format(atlas) or ns.KeyName(key)) c.glyph:SetPoint(anchor, c.hit, anchor, dir * 8, 0)
	local inset = 16 + math.max(18, c.glyph:GetStringWidth())
	c.text:SetWidth(COL - inset - 6) c.text:SetJustifyH(anchor) c.text:SetPoint(anchor, c.hit, anchor, dir * inset, 0)
	c.text:SetFontObject(ns.Font(13, key == selected and ns.TraceColor() or C.text)) c.text:SetText(calloutName(key))
	shadeRow(c, c.hover)
end
local function fillStrip()
	local key, binding = selected, currentPrefix() .. selected
	local action, layerButton = ns.BindingAction(binding), ns.ModifierKeys()[key] ~= nil
	ns.SetGlyph(strip, key)
	strip.Key:SetText(ns.KeyName(key))
	strip.Layer:SetText(layers[tabIndex].label .. " layer")
	local name, icon = ns.ActionInfo(binding)
	if layerButton then name, icon = layerButtonName(key), nil end
	local face = not layerButton and not icon and ns.CommandIcon(action) or nil
	if icon then strip.Icon:SetTexture(icon) elseif face then ns.ShowIcon(strip.Icon, face) end
	strip.Icon:SetShown((icon or face) ~= nil)
	strip.Name:SetPoint("TOPLEFT", strip, "TOPLEFT", (icon or face) and 56 or 0, 0)
	strip.Name:SetWidth((icon or face) and 320 or 376) strip.Name:SetText(name or NOT_BOUND)
	strip.Place:SetText(layerButton and "Hold this button while pressing another."
		or name and ns.ActionPlace(action) or practice and "No action assigned" or "Pick an action, or drop a spell here.")
	strip.Note:SetText(note(key, action))
	strip.Clear:SetEnabled(action ~= "")
	for _, item in ipairs(strip.editControls) do item:SetShown(not practice and not layerButton) end
	strip.Compare:SetShown(not practice and not layerButton and #layers > 1)
	strip.Sequence:SetShown(practice)
	if practice then
		local prefix = not layerButton and tabIndex > 1 and ns.Layers(true)[tabIndex].label .. " + " or ""
		strip.Sequence:SetText("Press " .. presses .. "\n" .. prefix .. ns.KeyName(key))
	end
	for i, row in ipairs(strip.Others) do
		row.index = i < tabIndex and i or i + 1
		local layer = layers[row.index]
		row:SetShown(not layerButton and layer ~= nil) row:EnableMouse(not practice)
		row.Arrow:SetShown(not practice)
		if layer and not layerButton then row.Layer:SetText(layer.label) row.Action:SetText(ns.ActionInfo(layer.prefix .. key) or NOT_BOUND) end
	end
	strip.Compare:SetText(#layers > 4 and ("Compare all " .. #layers .. " layers") or "Compare layers")
end
-- The thin trigger and bumper drawings have a three-unit gap. Keep hover, selection and clicks inside it.
local TOP_BUTTONS = { PADLTRIGGER = true, PADRTRIGGER = true, PADLSHOULDER = true, PADRSHOULDER = true }
local function place()
	local pad = ns.PADS[ns.ControllerStyle()]
	local _, _, vw, vh = unpack(pad.viewBox)
	local width = ART_HEIGHT * vw / vh
	local crop = (1 - width / (2 * ART_HEIGHT)) / 2 -- the texture is 2:1 with the drawing centred at full height
	art:SetTexture(pad.texture) art:SetTexCoord(crop, 1 - crop, 0, 1) art:SetSize(width, ART_HEIGHT)
	local x, y, w, h = ns.KeyGeometry(pad, selected)
	strip:SetShown(selected ~= nil) prompt:SetShown(selected == nil)
	ring:SetShown(x ~= nil) ring:SetVertexColor(unpack(ns.TraceColor()))
	if selected then fillStrip() end
	if x then
		ring:SetTexture(ART .. (w == h and "Ring" or "RingSquare")) ring:SetSize(w + 12, h + (TOP_BUTTONS[selected] and 2 or 12))
		ring:SetPoint("CENTER", editor, "TOPLEFT", ART_CX + x, -(ART_CY - y))
	end
	for key, hit in pairs(hits) do
		local hx, hy, hw, hh = ns.KeyGeometry(pad, key)
		hit:SetShown(hx ~= nil)
		if hx then
			hit:SetSize(math.max(hw, 20) + 12, TOP_BUTTONS[key] and hh + 2 or math.max(hh, 20) + 12)
			hit:SetPoint("CENTER", editor, "TOPLEFT", ART_CX + hx, -(ART_CY - hy))
			local texture = ART .. (hw == hh and "Ring" or "RingSquare")
			hit:SetHighlightTexture(texture)
			hit:GetHighlightTexture():SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.6)
			callouts[key].preview:SetTexture(texture)
			placeCallout(key, pad.keys[key], hx, hy, hw, hh)
		end
	end
end
local function openSettings(tab) ns.OpenOptions() ns.ShowSettingsTab(tab) end
local assistant, skipped, placed, usage = nil, {}, {}, {}
local function reviewButtons(self)
	ns.ContextMenu(self, function(_, root)
		root:SetScrollMode(400)
		for _, issue in ipairs(guide.issues) do
			root:CreateButton(issue.label, function()
				if InCombatLockdown() or not frame:IsShown() or not guide:IsShown() then return end
				tabIndex, selected = issue.index, issue.key
				ns.ShowPage("editor") ns.RefreshController()
				if issue.rank == 2 then assistant(issue.slot, issue.chord) end
			end)
		end
	end)
end
-- Use Blizzard's per-bar settings so its shared toggle cache and visibility callbacks stay in sync.
local function barKey(id) return "PROXY_SHOW_ACTIONBAR_" .. id end
local function openBars() Settings.OpenToCategory(Settings.ACTION_BAR_CATEGORY_ID) end
local function barList(ids) return #ids == 1 and "Action Bar " .. ids[1] or "Action Bars " .. table.concat(ids, ", "):gsub(", (%d+)$", " and %1") end
local function barChanges(enable, off)
	if ns.BarAddon() or ns.UsesGamepadUI() or C_GameRules.IsMultiActionBarVisibilityForced() then return {} end
	local ids = enable and (off or ns.OffBars()) or ns.char.barUndo or {}
	for _, id in ipairs(ids) do if Settings.GetValue(barKey(id)) ~= (not enable) then return {} end end
	return ids
end
local applying
-- A later manual disable relinquishes ownership, even if the player turns the bar back on.
local function keepEnabled(ids)
	local undo = {}
	for _, id in ipairs(ids) do if Settings.GetValue(barKey(id)) then table.insert(undo, id) end end
	ns.char.barUndo = #undo > 0 and undo or nil
	return #undo
end
EventRegistry:RegisterCallback("ActionBarShownSettingUpdated", function()
	if not applying and ns.char and ns.char.barUndo then keepEnabled(ns.char.barUndo) end
	if frame and frame:IsShown() then ns.RefreshController() end
end)
local function barMenu(self, enable)
	if applying or InCombatLockdown() then return end
	local ids = barChanges(enable)
	if #ids == 0 then return openBars() end
	local label = (enable and "Enable " or "Disable ") .. barList(ids)
	ns.ContextMenu(self, function(_, root)
		ns.ConfirmMenu(root, enable and "Show these bars on this character. Bindings and spells stay the same." or "Undo bar setup? Buttons on these bars will stop working.", label, function()
			if applying or InCombatLockdown() or not frame:IsShown() or not guide:IsShown() then return end
			if table.concat(ids) ~= table.concat(barChanges(enable)) then return ns.Warn("bar settings changed. Check setup again.") end
			applying = true
			local changed = enable and ns.char.barUndo or {}
			local expected = enable and (#changed + #ids) or 0
			for _, id in ipairs(ids) do
				if not pcall(Settings.SetValue, barKey(id), enable) then break end
				table.insert(changed, id)
			end
			C_Timer.After(0.5, function()
				applying = false
				if keepEnabled(enable and changed or ids) ~= expected then ns.Warn("check Action Bars in Options. WoW did not apply every change.") end
				if ns.window:IsShown() then ns.RefreshController() end
			end)
		end)
		root:CreateButton("Open Action Bars", openBars)
	end)
end
local function readiness(off, map, native, addon)
	local function device() openSettings("Controls") end
	if native then return "Blizzard gamepad bars", "Use the gamepad pages to arrange your actions." end
	if applying then return "Checking action bars...", "Waiting for WoW to update the bar settings." end
	if addon then return addon .. " action bars", ns.BarAddonNote(addon) end
	if #off > 0 then
		local auto = #barChanges(true, off) > 0
		return "Turn on " .. barList(off), auto and "Review the change before enabling these bars. Your bindings and spells stay the same." or "Enable these bars in Options, then return here.", auto and "Review fix" or "Open Action Bars", function(self) barMenu(self, true) end
	end
	if not GetCVarBool("GamePadEnable") then return "Enable gamepad input", "Turn on Gamepad input under Device to use your controller.", "Device settings", device end
	if not C_GamePad.GetDeviceMappedState() then return "Connect a controller", "Connect your pad or check which device is active.", "Device settings", device end
	if map.slots == 0 then return "Choose your bindings", "Choose a layout below or assign buttons individually.", "Assign actions", function() ns.ShowPage("editor") end end
	if map.issues[1] and map.issues[1].rank == 1 then return "Check unknown spells", "Check your spellbook before replacing an unknown spell.", "Review buttons", reviewButtons end
	if map.filled == 0 and #scanPad().targets > 0 then return "Add your first action", "Choose a spell and preview a free button. Confirm only the placements you want.", "Binding assistant", ns.OpenAssistant end
	if map.filled == 0 then return "Add your first action", "Pick an empty slot, then choose a spell or macro.", "Review buttons", reviewButtons end
	return "Ready to play", "Required bars are enabled. Empty slots and cursor shortcuts are optional.", "Try your controls", ns.OpenPractice
end
local function fixedLabel(parent, x, y, w, size, color, text, align)
	local l = ns.Label(parent, size, color, align, "TOPLEFT", x, -y) l:SetWidth(w) l:SetText(text or "") return l
end
local function buildGuide()
	guide = CreateFrame("Frame", nil, frame) guide:SetAllPoints()
	guide:SetFrameLevel(frame:GetFrameLevel() + 2) -- keep the cards above the shared content backdrop
	frame.Guide, guide.nav, guide.Map = guide, {}, {}
	local function block(x, y, w, h, color, layer)
		local bg = guide:CreateTexture(nil, layer or "BACKGROUND") bg:SetPoint("TOPLEFT", x, -y) bg:SetSize(w, h) bg:SetColorTexture(unpack(color)) return bg
	end
	local function action(x, y, width, label, click, primary)
		local button = ns.Button(guide, label, width, function(self) guide.last = self click(self) end, primary)
		table.insert(guide.nav, button) button:SetPoint("TOPLEFT", x, -y) return button
	end
	guide.Title = fixedLabel(guide, 24, 42, 420, 21, C.text)
	guide.Device = fixedLabel(guide, 446, 48, 450, 14, C.text2, nil, "RIGHT") guide.Device:SetWordWrap(false)
	block(24, 92, 872, 76, C.raised)
	guide.Mark = block(24, 92, 4, 76, C.accent, "BORDER")
	guide.Bars = fixedLabel(guide, 44, 104, 636, 19, C.text)
	guide.Detail = fixedLabel(guide, 44, 132, 644, 14, C.text2)
	guide.Next = action(698, 114, 178, "", function(self) guide.proceed(self) end, true)
	block(24, 182, 508, 418, C.bg)
	fixedLabel(guide, 44, 200, 460, 19, C.text, "Button layers")
	fixedLabel(guide, 44, 235, 130, 12, C.text2, "LAYER")
	fixedLabel(guide, 176, 235, 200, 12, C.text2, "ACTION BARS")
	fixedLabel(guide, 376, 235, 146, 12, C.text2, "SLOTS")
	for i = 1, MAX_TABS do
		guide.Map[i] = { block(44, 0, 468, 1, C.edge), fixedLabel(guide, 44, 0, 126, 15, C.accent), fixedLabel(guide, 176, 0, 195, 15, C.text), fixedLabel(guide, 376, 0, 146, 14, C.text2) }
		for j = 2, 4 do guide.Map[i][j]:SetWordWrap(false) end
	end
	block(44, 492, 468, 1, C.edge)
	guide.Assign = fixedLabel(guide, 44, 505, 468, 14, C.text2)
	action(44, 549, 122, "Assign actions", function() ns.ShowPage("editor") end)
	guide.Review = action(190, 549, 150, "Review buttons", reviewButtons)
	guide.Assistant = action(364, 549, 148, "Binding assistant", ns.OpenAssistant)
	block(548, 182, 348, 218, C.bg)
	fixedLabel(guide, 568, 200, 308, 18, C.text, "Layout and cursor")
	guide.Input = fixedLabel(guide, 568, 227, 308, 14, C.text2)
	guide.Layout = action(568, 268, 143, "Choose layout...", ns.ShowSetup)
	guide.Cursor = action(736, 268, 140, "Check cursor", function() openSettings("Cursor") end)
	guide.Layout.padClick = function(self)
		ns.ContextMenu(self, function(_, root)
			root:CreateButton("Keep my layout and enable input", function() ns.KeepLayout() ns.OpenGuide() end)
			local defaults = root:CreateButton("Use LeanPad defaults...")
			ns.ConfirmMenu(defaults, "Replace bindings, use trigger layers, soft targeting and Bars 1-4?", "Save current layout and replace", StaticPopupDialogs.LEANPAD_SETUP.OnAccept)
		end)
	end
	block(568, 315, 308, 1, C.edge)
	fixedLabel(guide, 568, 330, 154, 17, C.text, "Targeting")
	guide.Target = fixedLabel(guide, 568, 355, 308, 14, C.text2)
	action(736, 325, 140, "Targeting settings", function() openSettings("Targeting") end)
	block(548, 414, 348, 186, C.bg)
	fixedLabel(guide, 568, 432, 148, 18, C.text, "Crossbar")
	guide.Placement = fixedLabel(guide, 568, 459, 308, 14, C.text2)
	guide.Edit = action(736, 425, 140, "Edit crossbar", function() ns.EditCrossbar(true) end)
	block(568, 502, 308, 1, C.edge)
	fixedLabel(guide, 568, 522, 148, 18, C.text, "Practice")
	fixedLabel(guide, 568, 550, 308, 14, C.text2, "Try a button or a combination with editing locked.")
	guide.Practice = action(736, 515, 140, "Start practice", ns.OpenPractice)
	guide.Help = fixedLabel(guide, 24, 632, 872, 14, C.text2, nil, "CENTER")
	guide.OpenBars = action(698, 4, 166, "Action Bars", function(self) barMenu(self, false) end)
	guide.OpenBars:SetHeight(28)
end
local function refreshGuide(off, map)
	local native, addon, spec = ns.UsesGamepadUI(), ns.BarAddon(), C_SpecializationInfo.GetSpecialization()
	local cursor, style, chosen = ns.CursorIssue(), mismatch(), ns.db.playstyle or "manual"
	local function hint(key, label) return ns.Glyphed(key, ns.GlyphAtlas(key) and label or ns.KeyName(key) .. "  " .. label, 18) end
	guide.Help:SetText("D-pad   Move        " .. hint("PAD1", "Select") .. "        " .. hint("PAD2", "Bindings") .. "        " .. hint("PAD4", "Practice") .. "        " .. hint(MENU_KEY, "Close"))
	local specName = spec and select(2, C_SpecializationInfo.GetSpecializationInfo(spec))
	guide.Edit:SetText(ns.PlacementPaused() and "Resume placement" or "Edit crossbar")
	guide.Placement:SetText(ns.PlacementPaused() and "Resume to keep changes or restore the original layout." or "Preview layouts, move buttons or resize groups.")
	guide.Title:SetText((specName and specName .. " " or "") .. UnitClass("player"))
	guide.Device:SetText(deviceLine() .. (GetCVarBool("GamePadEnable") and "    |cff81d8b4Input on|r" or "    |cffff735fInput off|r"))
	guide.Input:SetText(native and "Blizzard's Gamepad UI controls your layout." or cursor or "Cursor controls configured.")
	guide.Cursor:SetShown(not native) guide.Cursor:SetText(ns.Glyphed("PAD3", cursor and "Check cursor" or "Cursor settings", 16))
	guide.Target:SetText(ns.StyleName(chosen) .. (style and "    |cfff6b73cSuggested  " .. ns.StyleName(style) .. "|r" or ""))
	guide.Layout:SetShown(not native)
	guide.OpenBars:SetShown(not native and not addon) guide.OpenBars:SetText(#barChanges(false) > 0 and "Undo bar setup..." or "Action Bars")
	guide.issues = map.issues
	guide.Assistant:SetShown((native or map.slots > 0) and #off == 0 and not applying)
	table.sort(map.issues, function(a, b) return a.rank == b.rank and a.label < b.label or a.rank < b.rank end)
	local title, detail, label, proceed = readiness(off, map, native, addon)
	guide.proceed = proceed
	guide.Next:SetShown(label ~= nil) guide.Next:SetText(label or "")
	guide.Mark:SetColorTexture(unpack(proceed == ns.OpenPractice and { 0.51, 0.85, 0.71 } or proceed and C.accent or C.edge))
	guide.Bars:SetText(title) guide.Detail:SetText(detail)
	local height = 232 / math.max(4, #map)
	for i, row in ipairs(guide.Map) do
		local entry = map[i]
		row[1]:SetShown(entry ~= nil)
		row[1]:SetPoint("TOPLEFT", 44, -254 - (i - 1) * height)
		for j, x in ipairs({ 44, 176, 376 }) do
			row[j + 1]:SetPoint("TOPLEFT", x, -246 - (i - 0.5) * height)
			row[j + 1]:SetText(entry and entry[j] or "")
		end
	end
	guide.Review:SetShown(#map.issues > 0) guide.Review:SetText("Review buttons (" .. #map.issues .. ")")
	guide.Assign:SetText(native and "Select a button to inspect its action." or map.slots == 0 and "No action slots bound. Choose a layout or assign an action."
		or #map.issues > 0 and "Empty slots are optional. Review a free button to choose a spell." or "Select a layer and button to change its action.")
end
local function refresh()
	layers = ns.Layers()
	if not layers[tabIndex] then tabIndex = 1 end
	local x = 12
	for i = 1, MAX_TABS do
		local layer, tab = layers[i], tabs[i]
		tab:SetShown(layer ~= nil)
		if layer then
			local on = i == tabIndex
			tab:SetNormalFontObject(ns.Font(13, on and C.text or C.text2)) tab:SetText(layer.label) tab:SetWidth(tab:GetTextWidth() + 28)
			tab:SetPoint("TOPLEFT", editor, "TOPLEFT", x, -TITLE_HEIGHT)
			tab.Underline:SetShown(on)
			x = x + tab:GetTextWidth() + 28
		end
	end
	local modifiers = {}
	for _, entry in ipairs(ns.LayerKeyNames()) do table.insert(modifiers, ns.Glyphed(entry[1], entry[2], 18)) end
	toolbar.Modifiers:SetText(#modifiers > 0 and table.concat(modifiers, "   ") or "none")
	toolbar.Device:SetText(deviceLine())
	local pages, valid = ns.PageOptions(), false
	for _, entry in ipairs(pages) do if entry[1] == viewedPage then valid = true end end
	if #pages < 2 or not valid then viewedPage = nil end
	toolbar.Page:SetShown(not practice and #pages > 1) toolbar.Page:Refresh()
	prompt.Text:SetText(practice and "Press a button, then hold a layer button and try it again." or promptText())
	editor.Actions:SetText(ns.KeyName("PADBACK") .. "  /  Actions")
	status:SetText(practice and ("Practice   /   Editing locked   /   " .. ns.KeyName(MENU_KEY) .. (frame.fromGuide and " returns to setup" or " exits")) or GetCurrentBindingSet() == Enum.BindingSet.Character
		and "Changes save to this character's key bindings" or "Changes save to your account's key bindings")
	place()
	local map = guide and guide:IsShown() and {}
	local off = ns.OffBars(map)
	if map then refreshGuide(off, map) end
	frame.Title:SetText(practice and "LeanPad   /   Practice" or "LeanPad Controller")
	frame.Setup:SetText(#off > 0 and "|cffff735fBars off   " .. table.concat(off, ", ") .. "   /   Setup|r" or "Setup guide")
	ns.RefreshOptions()
end
ns.RefreshController = refresh
local function pick(key, index)
	if callouts[key] then callouts[key].picked = false end
	selected, tabIndex = key, index or tabIndex
	refresh()
end
-- A cursor click and a pad selection must never activate two different controls.
local function editorCursor(on)
	if IsGamePadCursorControlEnabled() == on then return end
	if restoreCursor == nil then restoreCursor = not on end
	SetGamePadCursorControl(on)
end
local focus
function ns.ClearFocus()
	if focus and focus.padInfo then focus.padInfo(false) end
	if focus then focus.pointer:Hide() focus = nil end
end
function ns.HighlightControl(button)
	focus = button
	if not focus then return end
	if not focus.pointer then
		focus.pointer = ns.Icon(focus, "common-icon-forwardarrow", 18, "RIGHT", focus, "LEFT", -3, 0) focus.pointer:SetVertexColor(unpack(C.accent))
	end
	focus.pointer:Show()
	if focus.padInfo then focus.padInfo(true) end
end
local function navigate(page, key)
	if key == "PAD2" then return ns.BackToBindings() end
	if key == "PAD1" and focus and focus:IsShown() then GameTooltip:Hide() return ns.PadClick(focus) end
	if key ~= "PADDUP" and key ~= "PADDDOWN" then return end
	local buttons, index = page.nav, key == "PADDUP" and 1 or 0
	for i, button in ipairs(buttons) do if focus == button then index = i end end
	ns.ClearFocus()
	for _ = 1, #buttons do
		index = (index + (key == "PADDUP" and -2 or 0)) % #buttons + 1
		if buttons[index]:IsShown() then focus = buttons[index] break end
	end
	page.lastFocus = focus
	ns.HighlightControl(focus)
end
local function chooseAction(self)
	local binding, scope = currentPrefix() .. selected, GetCurrentBindingSet()
	local action = ns.BindingAction(binding)
	local slot, current = ns.SlotForCommand(action), ns.ActionInfo(binding) or NOT_BOUND
	local kind, id
	if slot then kind, id = GetActionInfo(slot) end
	local title = layers[tabIndex].label .. "  +  " .. ns.KeyName(selected) .. "     /     " .. current
	local function review(root, label, apply, category)
		local clear, place = label == UNBIND, category == "Spells" or category == "Macros"
		local target, command
		if place then
			target, command = ns.SlotForPlacement(binding)
			if not target then return root:CreateButton(CANCEL, function() end) end
		end
		local detail = clear and (ns.SlotOnly(binding) and "Remove the action from this gamepad slot?" or "Remove this binding? Any shared bar slot stays intact.")
			or place and (ns.ActionPlace(command or action) .. (kind and "   /   Replaces the action on this shared slot." or "   /   Adds the action to this slot."))
			or "Change the button binding and keep existing bar contents?"
		ns.ConfirmMenu(root, detail, clear and "Confirm removal" or "Apply change", function()
			if InCombatLockdown() or not frame:IsShown() or not editor:IsShown() or practice then return end
			local newKind, newID
			if slot then newKind, newID = GetActionInfo(slot) end
			if binding ~= currentPrefix() .. (selected or "") or scope ~= GetCurrentBindingSet() or action ~= ns.BindingAction(binding)
				or slot ~= ns.SlotForCommand(action) or kind ~= newKind or id ~= newID or place and target ~= ns.SlotForPlacement(binding) then
				return ns.Warn("this button changed. Review it again.")
			end
			apply()
			refresh()
		end)
	end
	ns.ContextMenu(self, function(_, root)
		if self == strip.Clear then review(root, UNBIND, function() ns.Assign(binding, nil) end)
		else ns.BuildAssignMenu(root, binding, true) end
	end, title, self ~= strip.Clear and review or nil)
end
local function compareLayers(self)
	ns.ContextMenu(self, function(_, root)
		for i, layer in ipairs(layers) do
			local name, icon = ns.ActionInfo(layer.prefix .. selected)
			root:CreateRadio(layer.label .. "     " .. iconLabel(icon, name or NOT_BOUND), function() return tabIndex == i end, function() pick(selected, i) end)
		end
	end, ns.KeyName(selected) .. "    /    Choose a layer")
end
-- Suggestions use only unique, already mapped empty slots. Never save a key binding here.
local function context()
	local spec = C_SpecializationInfo.GetSpecialization()
	return table.concat({ spec and C_SpecializationInfo.GetSpecializationInfo(spec) or 0, GetCurrentBindingSet(), ns.MainBarPage(), ns.char.profile or "" }, "/")
end
local function available(scan, s) return not scan.assigned[s.id] and not scan.assigned[s.base] end
local function temporaryBar() return C_ActionBar.HasVehicleActionBar() or C_ActionBar.HasOverrideActionBar() or C_ActionBar.HasTempShapeshiftActionBar() end
local function commit(s, t, undo)
	if InCombatLockdown() or practice or not frame:IsShown() or not editor:IsShown() then return end
	if GetCursorInfo() then return ns.Warn("clear your cursor before changing a slot.") end
	local scan, kind, id = scanPad(), GetActionInfo(t.slot)
	local live = scan.bySlot[t.slot]
	local changed = temporaryBar() or context() ~= s.scope or not live or live.chord ~= t.chord or live.action ~= t.action or live.label ~= t.label
	if changed or (undo and (placed[t.slot] ~= s or kind ~= "spell" or id ~= s.saved))
		or (not undo and (kind or C_ActionBar.HasAction(t.slot) or not validSpell(s) or not available(scan, s))) then
		return ns.Warn("layout or spell changed. Reopen the assistant.")
	end
	if undo then
		PickupAction(t.slot)
	else
		C_SpellBook.PickupSpellBookItem(s.index, Enum.SpellBookSpellBank.Player)
		if GetCursorInfo() == "spell" then PlaceAction(t.slot) end
	end
	ClearCursor()
	kind, id = GetActionInfo(t.slot)
	if undo and not C_ActionBar.HasAction(t.slot) then placed[t.slot] = nil
	elseif not undo and kind == "spell" and id and (id == s.id or id == s.base) then
		s.saved, s.target, placed[t.slot] = id, t, s
	else return ns.Warn("WoW did not confirm the slot change. Check your action bar.") end
	pick(t.key, t.layer) assistant(nil, nil, s, undo)
end
-- One reusable board under the two independently navigable list panes.
function ns.BindingDesk(parent, summary, receipt)
	local d = parent.desk
	if not d then
		d = ns.Panel(parent, C.bg, C.line) parent.desk = d
		d:SetSize(1160, 664) d:SetPoint("CENTER", frame) d:SetClampedToScreen(true) d:EnableMouse(true)
		fixedLabel(d, 22, 14, 400, 22, C.text, "Smart Binding Assistant")
		d.character = fixedLabel(d, 23, 46, 340, 14, C.text2)
		d.health = fixedLabel(d, 366, 28, 676, 16, C.accent, nil, "RIGHT")
		d.close = ns.Button(d, "Close", 80, function() frame:Hide() end) d.close:SetPoint("TOPRIGHT", -18, -21)
		for _, y in ipairs({76, 608}) do local rule = ns.Rule(d) rule:SetPoint("TOPLEFT", 0, -y) rule:SetPoint("TOPRIGHT", 0, -y) end
		d.help = fixedLabel(d, 16, 627, 1128, 14, C.text2, nil, "CENTER")
		d.layer = fixedLabel(d, 382, 132, 396, 19, C.text, nil, "CENTER")
		d.target = ns.Panel(d, C.panel, C.edge) d.target:SetSize(224, 74) d.target:SetPoint("TOPLEFT", 468, -469)
		d.glyph = ns.Icon(d.target, nil, 32, "LEFT", 16, 0)
		d.button = fixedLabel(d.target, 61, 11, 158, 20, C.text)
		d.receipt = fixedLabel(d, 378, 557, 404, 14, C.text, nil, "CENTER") d.receipt:SetMaxLines(2)
		d.place = fixedLabel(d.target, 61, 40, 158, 15, C.text2)
		d.card = d:CreateTexture(nil, "BORDER") d.card:SetColorTexture(unpack(C.panel)) d.card:SetPoint("TOPRIGHT", -16, -92) d.card:SetSize(354, 500)
		d.tag = fixedLabel(d, 812, 114, 310, 13, C.accent)
		d.name = fixedLabel(d, 812, 143, 310, 19, C.text) d.name:SetMaxLines(2)
		d.note = fixedLabel(d, 812, 206, 310, 14, C.text2) d.note:SetMaxLines(3)
		d.art = d:CreateTexture(nil, "ARTWORK") d.art:SetPoint("CENTER", d, "TOPLEFT", 580, -309)
		d.ring, d.lines, d.hit, d.buttons, d.compare = d:CreateTexture(nil, "OVERLAY"), {}, d, {}, {}
		for i = 1, MAX_TABS do d.compare[i] = fixedLabel(d, 812, 246 + i * 36, 310, 14, C.text) d.compare[i]:SetWordWrap(false) end
		for i = 1, 48 do d.lines[i] = d:CreateLine(nil, "OVERLAY") d.lines[i]:SetTexture(ART .. "Curves") end
		d.animate = function(_, elapsed) trace(d, elapsed) end
		for key in pairs(ns.PADS.playstation.keys) do
			local b = CreateFrame("Button", nil, d) d.buttons[key] = b
			b:SetScript("OnClick", function() if d.choose then d.choose(key) end end)
		end
	end
	local spec, pad = C_SpecializationInfo.GetSpecialization(), ns.PADS[ns.ControllerStyle()]
	d.character:SetText((UnitName("player") or "Player") .. "    /    " .. (spec and select(2, C_SpecializationInfo.GetSpecializationInfo(spec)) or "No specialization"))
	d.health:SetText(summary) d.receipt:SetText(receipt or "")
	d.scale = math.min(ns.db.windowScale or 1, UIParent:GetWidth() / 1160, UIParent:GetHeight() / 664) d:SetScale(d.scale) d:Show()
	local crop = (1 - pad.viewBox[3] / pad.viewBox[4] / 2) / 2
	d.art:SetTexture(pad.texture) d.art:SetTexCoord(crop, 1 - crop, 0, 1) d.art:SetSize(246 * pad.viewBox[3] / pad.viewBox[4], 246)
	function d:display(t, name, tag, note, choose)
		self.choose = choose self.tag:SetText(tag or "BINDING DETAILS") self.name:SetText(name or "Select an ability")
		self.note:SetText(note or "Browse the list to see a button and its action bar slot. Your bindings stay unchanged.")
		local map = ns.Layers(true)
		self.layer:SetText(t and map[t.layer] and map[t.layer].label or "Controller preview")
		for i, l in ipairs(self.compare) do
			l:SetText(t and choose == nil and map[i] and (map[i].label .. "     /     " .. (ns.ActionInfo(map[i].prefix .. t.key) or NOT_BOUND)) or "")
			l:SetFontObject(ns.Font(14, t and i == t.layer and C.accent or C.text2))
		end
		local atlas = t and ns.GlyphAtlas(t.key) self.target:SetShown(t ~= nil)
		self.glyph:SetShown(atlas ~= nil) if atlas then self.glyph:SetAtlas(atlas) end
		self.button:SetText(t and ns.KeyName(t.key) or "") self.button:SetFontObject(ns.Font(20, ns.TraceColor()))
		self.place:SetText(t and ns.ActionPlace(t.action) or "")
		local x, y, w, h = ns.KeyGeometry(pad, t and t.key) self.ring:SetShown(x ~= nil)
		self.ring:SetVertexColor(unpack(ns.TraceColor()))
		for key, b in pairs(self.buttons) do
			local bx, by, bw, bh = ns.KeyGeometry(pad, key)
			b:SetShown(not not choose and bx ~= nil and choose(key, true) ~= nil)
			if b:IsShown() then
				b:SetPoint("CENTER", self, "TOPLEFT", 580 + bx * .82, -309 + by * .82) b:SetSize(bw * .82 + 6, bh * .82 + 4)
				b:SetHighlightTexture(ART .. (bw == bh and "Ring" or "RingSquare"))
			end
		end
		self:SetScript("OnUpdate", nil)
		for _, line in ipairs(self.lines) do line:SetShown(x ~= nil) end
		if not x then return end
		x, y = 580 + x * .82, -309 + y * .82
		self.ring:SetTexture(ART .. (w == h and "Ring" or "RingSquare"))
		self.ring:SetPoint("CENTER", self, "TOPLEFT", x, y) self.ring:SetSize(w * .82 + 9, h * .82 + (TOP_BUTTONS[t.key] and 2 or 9))
		-- Two tangent arcs around the grip, or a direct curve for the inner keys.
		local dir, inner = x < 580 and -1 or 1, t.key == "PAD3" or t.key == "PADDRIGHT"
		local start = math.abs(x - 580) + (inner and -1 or 1) * (w * .41 + 5)
		local px, py = 580 + dir * start, y
		for i, line in ipairs(self.lines) do
			local u, overlap = i / #self.lines, i == 1 and 0 or .10
			local a, b = math.min(1, 2*u), math.max(0, 2*u-1)
			local offset = inner and start*(1-u)^2 or 192 - 80*b*b - (192-start)*(1-a)^2
			local nx, ny = 580 + dir*offset, y - (inner and (469+y)*u*u or (506+y)*(.48*a*a + .52*b*(2-b)))
			line:SetStartPoint("TOPLEFT", self, px + (px-nx)*overlap, py + (py-ny)*overlap) line:SetEndPoint("TOPLEFT", self, nx, ny)
			px, py = nx, ny
		end
		self.progress, self.picked = 0, true self:SetScript("OnUpdate", self.animate) trace(self, 0)
	end
	d:display() return d
end
local function confirmSpell(menu, s, t)
	menu.confirm = true
	ns.ConfirmMenu(menu, "Add " .. s.name .. " to " .. t.label .. " on " .. ns.ActionPlace(t.action) .. "?", "Add spell", function() commit(s, t) end)
end
local function preview(s, targets, index, passive)
	local easy = s.frequent or ns.db.easyReach or false
	local function score(a)
		local pad, cost = a.key:match("^PADD"), select(2, a.chord:gsub("-", "")) * 4
		return easy and cost + (pad and 3 or a.key:match("^PAD%d") and 0 or 1) or -cost + (pad and 0 or 2)
	end
	if not index and targets.order ~= easy then
		targets.order = easy
		table.sort(targets, function(a,b) return score(a) == score(b) and a.chord < b.chord or score(a) < score(b) end)
	end
	local t, pos = targets[index or 1], index or 1
	if not passive then pick(t.key, t.layer) end
	ns.Placement(passive, function(d, root)
		d:display(t, iconLabel(s.icon, s.name), pos == 1 and "SUGGESTED POSITION" or "CUSTOM POSITION", ns.db.easyReach and "Easy reach favors fewer held buttons for every spell." or s.frequent and "Frequent use favors easy reach and fewer held buttons." or "Occasional use keeps simpler combinations free.", function(key, check)
			for i, a in ipairs(targets) do
				if a.key == key and a.layer == t.layer then
					if check then return true end
					return preview(s, targets, i)
				end
			end
		end)
		root.preview = function(delta) preview(s, targets, (pos - 1 + delta) % #targets + 1) end
		root.text = s.kind
		confirmSpell(root:CreateButton("Review placement..."), s, t)
		local list = root:CreateButton("Choose another button...")
		list.choices, list.counter = true, ("%d of %d"):format(pos, #targets)
		for i, a in ipairs(targets) do
			list:CreateRadio(a.label .. "     /     " .. ns.ActionPlace(a.action), function() return a == t end, function() preview(s, targets, i) end)
		end
		if not ns.db.easyReach then root:CreateButton(s.frequent and "Use occasionally" or "Use frequently", function() s.frequent = not s.frequent usage[s.uid] = s.frequent preview(s, targets) end) end
		root:CreateButton("Skip " .. s.name, function() skipped[s.uid] = true assistant() end)
		root:CreateButton("All suggestions", assistant)
	end)
end
-- Build the spell list only for the chosen slot. Back preserves the filtered list of buttons.
local function fillSlot(menu, t, spells)
	pick(t.key, t.layer)
	if menu.spells then return end
	menu:CreateButton("Inspect in editor", function() pick(t.key, t.layer) end).target = t
	menu.spells, menu.first = {}, 2
	for _, spell in ipairs(spells) do
		local name = iconLabel(spell.icon, spell.name)
		local item = menu:CreateButton(name, function()
			ns.Placement(false, function(d, review)
				d:display(t, name, "SELECTED BUTTON", "Only this slot will change. Cancel returns to your spell list.", false)
				review.text = "Review placement"
				confirmSpell(review, spell, t)
			end)
		end)
		item.search = spell.name:lower()
		item.inspect = function(d) d:display(t, name, "SELECTED BUTTON", "Select this spell to review placement on " .. t.label .. ".") end
		table.insert(menu.spells, item)
	end
end
assistant = function(slot, chord, result, removed)
	if InCombatLockdown() or not editor:IsShown() or practice then return end
	local scan, scope, healer = scanPad(), context(), ns.SpecStyle() == "healer"
	local missing, seen, count, dup, total, direct = {}, {}, 0, 0, 0
	readBook(function(tab, spells, line)
		for _, s in ipairs(spells) do
			local id = s.id or s.base
			if id and not seen[id] then
				seen[id], s.uid, s.scope = true, scope .. "/" .. id, scope
				if available(scan, s) then
					s.kind = C_Spell.IsSpellHarmful(id) and "Hostile" or C_Spell.IsSpellHelpful(id) and "Friendly" or "Utility"
					s.frequent = tab.specID ~= nil or s.kind == (healer and "Friendly" or "Hostile")
					if usage[s.uid] ~= nil then s.frequent = usage[s.uid] end
					s.general = line == 1 and not tab.specID
					total = total + 1
					if not skipped[s.uid] then table.insert(missing, s) end
				end
			end
		end
	end)
	table.sort(missing, function(a,b)
		if a.general ~= b.general then return b.general end
		return a.frequent == b.frequent and a.name < b.name or a.frequent and not b.frequent
	end)
	if type(slot) == "number" then
		for _, t in ipairs(scan.targets) do if t.slot == slot and t.chord == chord then direct = t end end
		if not direct or #missing == 0 or temporaryBar() then return end
		frame.fromGuide = true
	end
	for _ in pairs(scan.assigned) do count = count + 1 end
	for _ in pairs(scan.duplicates) do dup = dup + 1 end
	ns.ContextMenu(editor.Assistant, function(_, root)
		root.workspace, root.target = true, direct
		root.text = ("%d assigned    /    %d unassigned    /    %d open    /    %d duplicate%s"):format(count, total, #scan.targets, dup, dup == 1 and "" or "s")
		if temporaryBar() then return root:CreateTitle("Leave the temporary action bar and try again.") end
		if direct then return fillSlot(root, direct, missing) end
		local nextSpell = result and #scan.targets > 0 and missing[1]
		if result then
			root.receipt = (removed and "Removed " or "Added ") .. result.name .. "   /   " .. result.target.label
			root.first = 1
			if nextSpell then
				local nextRow = root:CreateButton("Next   /   " .. nextSpell.name, function() preview(nextSpell, scan.targets) end)
				nextRow.inspect = function() preview(nextSpell, scan.targets, nil, true) end
			end
		end
		local function addUndo(slot, s)
			if s.scope == scope and scan.bySlot[slot] and scan.bySlot[slot].id == s.saved then
				local undo = root:CreateButton("Undo " .. s.name .. "     /     " .. s.target.label) undo.confirm = true
				ns.ConfirmMenu(undo, "Return " .. ns.ActionPlace(s.target.action) .. " to empty?", "Undo placement", function() commit(s, s.target, true) end)
			end
		end
		if result and not removed then addUndo(result.target.slot, result) end
		if result or next(placed) then root:CreateButton("Finish and practice", ns.OpenPractice) end
		for slot, s in pairs(placed) do if s ~= result then addUndo(slot, s) end end
		if next(scan.off) then root:CreateButton("Disabled bars excluded   /   Check setup", ns.OpenGuide) end
		local duplicates = dup > 0 and root:CreateButton("Review duplicate spells")
		table.sort(scan.onPad, function(a,b) return a.name == b.name and a.label < b.label or a.name < b.name end)
		table.sort(scan.targets, function(a,b) return a.layer == b.layer and a.label < b.label or a.layer < b.layer end)
		for _, rows in ipairs({scan.onPad, scan.targets}) do
			local open, list = rows == scan.targets, #rows > 0 and root:CreateButton(rows == scan.targets and "Find empty buttons" or "Find assigned spells")
			if list then list.spells, list.mappings, list.open = list.entries, ns.Layers(true), open end
			for _, t in ipairs(rows) do
				local name = open and ns.ActionPlace(t.action) or iconLabel(C_ActionBar.GetActionTexture(t.slot), t.name)
				local entry = list:CreateButton(open and t.label or name, function() pick(t.key, t.layer) end)
				entry.target = t
				if open and #missing > 0 then entry.populate = function() fillSlot(entry, t, missing) end end
				entry.layer, entry.assignment, entry.search = t.layer, open and name or t.label, ((t.name or name) .. " " .. t.label):lower()
				if scan.duplicates[t.id] then table.insert(duplicates.entries, entry) end
			end
		end
		if total == 0 then root:CreateTitle("No unassigned spells on this page.")
		elseif #scan.targets == 0 then root:CreateButton("No safe empty buttons   /   Check setup", ns.OpenGuide)
		else
			root:CreateTitle("Unassigned abilities")
			local general
			root.spells = #missing > 0 and {} or nil
			for _, s in ipairs(missing) do
				if s.general and not general then general = root:CreateButton("General abilities") end
				local entry = (general or root):CreateButton(iconLabel(s.icon, s.name), function() preview(s, scan.targets) end)
				entry.inspect = function() preview(s, scan.targets, nil, true) end
				entry.search, entry.assignment = s.name:lower(), s.kind .. (s.frequent and "   /   Frequent" or "   /   Occasional")
				table.insert(root.spells, entry)
				if not general and not root.first then root.first = #root.entries end
			end
			if total > #missing then root:CreateButton("Show skipped spells", function() skipped = {} assistant() end) end
		end
	end, "Smart Binding Assistant")
end
-- Copy first, then finish the source only after the destination has accepted the action.
local lastEdit
local function contents(slot)
	local kind, id, sub = GetActionInfo(slot)
	if not kind and not C_ActionBar.HasAction(slot) then return "empty" end
	if id and (kind == "spell" and not missingSpell(slot) or kind == "macro" and slotName(slot) or kind == "item" and slotName(slot)) then
		return kind .. ":" .. id .. ":" .. tostring(sub) .. ":" .. (kind == "macro" and slotName(slot) or "")
	end
end
local function validSlot(scan, t)
	local now = scan.bySlot[t.slot]
	return now and now.chord == t.chord and now.action == t.action and now.label == t.label and contents(t.slot) == t.value
end
local function transfer(op, a, b, undo)
	if practice or InCombatLockdown() or not frame:IsShown() or not editor:IsShown() then return end
	local scan = scanPad()
	if temporaryBar() or GetCursorInfo() or context() ~= a.scope or not validSlot(scan, a) or not validSlot(scan, b) or undo and lastEdit ~= undo then
		return ns.Warn("check your cursor and both buttons. Reopen Arrange actions.")
	end
	local x, y = a.slot, b.slot
	local afterA, afterB = op == "Copy" and a.value or b.value, a.value
	if undo and op == "Copy" then
		afterA, afterB = "empty", b.value
		PickupAction(x)
	else
		PickupAction(x, true)
		if GetCursorInfo() then
			if contents(x) == a.value then PlaceAction(y) elseif contents(x) == "empty" then PlaceAction(x) end
		end
		if contents(y) == afterB then
			if op == "Swap" and GetCursorInfo() then PlaceAction(x)
			elseif op == "Move" and not GetCursorInfo() then PickupAction(x) end
			if contents(x) ~= afterA then
				if op == "Swap" and GetCursorInfo() then PlaceAction(y)
				elseif op == "Move" and contents(x) == a.value then PickupAction(y) end
			end
		end
	end
	local ok = contents(x) == afterA and contents(y) == afterB
	if ok or contents(x) == a.value and contents(y) == b.value then ClearCursor() end
	if not ok then return ns.Warn("WoW did not confirm the change. Check both bar slots and your cursor.") end
	a.value, b.value, lastEdit = afterA, afterB, not undo and { op, b, a }
	pick(b.key, b.layer)
end
local function arrange(self)
	local scan, scope, rows, source = scanPad(), context(), {}
	for _, t in pairs(scan.bySlot) do
		if t and t.key ~= MENU_KEY and t.key ~= "PADSYSTEM" then
			t.value, t.scope, t.caption = contents(t.slot), scope, t.label .. "   /   " .. ns.ActionPlace(t.action)
			if t.chord == currentPrefix() .. selected then source = t elseif t.value then table.insert(rows, t) end
		end
	end
	table.sort(rows, function(a,b) return a.layer == b.layer and a.label < b.label or a.layer < b.layer end)
	ns.ContextMenu(self, function(_, root)
		local function review(menu, op, a, b, undo)
			local first, second = slotName(a.slot) or "Empty", slotName(b.slot) or "Empty"
			menu:CreateTitle(a.caption .. "     " .. first .. "  >  " .. (op == "Swap" and second or (op == "Move" or undo) and "Empty" or first))
			menu:CreateTitle(b.caption .. "     " .. second .. "  >  " .. (undo and op == "Copy" and second or first))
			ns.ConfirmMenu(menu, "Changes these bar slots everywhere they appear. Key bindings stay the same.", undo and "Confirm undo" or "Confirm " .. op:lower(), function() transfer(op, a, b, undo) end)
		end
		if temporaryBar() then return root:CreateTitle("Leave the temporary bar to arrange actions.") end
		if lastEdit and lastEdit[2].scope == scope and validSlot(scan, lastEdit[2]) and validSlot(scan, lastEdit[3]) then
			review(root:CreateButton("Undo " .. lastEdit[1]:lower()), lastEdit[1], lastEdit[2], lastEdit[3], lastEdit)
		end
		if not source or not source.value or source.value == "empty" then return root:CreateTitle("Select a spell, macro or item on an enabled, unshared slot.") end
		for _, op in ipairs({ "Move", "Swap", "Copy" }) do
			local menu
			for _, t in ipairs(rows) do
				if (op == "Swap") == (t.value ~= "empty") and t.value ~= source.value then
					menu = menu or root:CreateButton(op .. (op == "Swap" and " with occupied button" or " to empty button"))
					review(menu:CreateButton(t.caption .. "     " .. ns.ActionInfo(t.chord)), op, source, t)
				end
			end
		end
		if #root.entries == 0 then root:CreateTitle("No other eligible controller slots on this page.") end
	end, "Arrange actions   /   " .. (ns.ActionInfo(currentPrefix() .. selected) or NOT_BOUND))
end
local function actions(self)
	ns.ContextMenu(self, function(_, root)
		root:CreateTitle("D-pad to move    " .. ns.KeyName("PAD1") .. " select    " .. ns.KeyName("PAD2") .. " back")
		if selected and not ns.ModifierKeys()[selected] then
			root:CreateButton("Change " .. layers[tabIndex].label .. " + " .. ns.KeyName(selected), function() ns.PadClick(strip.Change) end)
			if #layers > 1 then root:CreateButton("Compare layers", function() ns.PadClick(strip.Compare) end) end
			root:CreateButton("Arrange actions", function() ns.PadClick(strip.Hint) end)
		end
		root:CreateButton("Smart Binding Assistant", assistant)
		if toolbar.Page:IsShown() then root:CreateButton("Base page...", function() ns.PadClick(toolbar.Page) end) end
		root:CreateButton("Edit layers", function() ns.PadClick(toolbar.change) end)
		root:CreateButton("Practice", ns.OpenPractice)
		root:CreateButton("Setup guide", ns.OpenGuide)
		root:CreateButton(SETTINGS, ns.OpenOptions)
		root:CreateButton("Select " .. ns.KeyName(MENU_KEY) .. " (Close here)", function() pick(MENU_KEY) end)
		root:CreateButton("Use cursor", function() editorCursor(true) end)
		root:CreateButton("Select " .. ns.KeyName("PADBACK"), function() pick("PADBACK") end)
	end)
end
local function onGamePadButtonDown(self, key)
	if InCombatLockdown() then return end
	self:SetPropagateKeyboardInput(ns.PopupAnswering())
	if ns.PopupAnswering() or ns.popupVisible then return end
	if LeanPadCursorPicker and LeanPadCursorPicker:IsShown() then
		if key == "PAD2" or key == MENU_KEY then LeanPadCursorPicker:Hide() end
		return
	end
	if key == MENU_KEY then if practice and frame.fromGuide then return ns.OpenGuide() end return frame:Hide() end
	if key == "PADBACK" or key == "PADDUP" or key == "PADDDOWN" or practice then editorCursor(false) end
	if IsGamePadCursorControlEnabled() and (key == GetCVar("GamePadCursorLeftClick") or key == GetCVar("GamePadCursorRightClick")) then return end
	if ns.MenuKey(key) then return end
	if options and options:IsShown() then
		navigate(options[options.Tabs[options.current].key], key)
		return ns.SettingsKey(key)
	end
	if guide and guide:IsShown() then
		if key == "PAD3" and not ns.UsesGamepadUI() then guide.last = guide.Cursor return openSettings("Cursor") end
		if key == "PAD4" then guide.last = guide.Practice return ns.OpenPractice() end
		return navigate(guide, key)
	end
	if not practice and key == "PADBACK" then return ns.PadClick(editor.Actions) end
	if not practice and ns.ModifierKeys()[key] then return end
	if practice then presses = presses + 1 end
	tabIndex = layerIndexFor(ns.HeldPrefix()) or (practice and 1 or tabIndex)
	pick(key)
end
local function onEvent(_, event)
	if event == "PLAYER_REGEN_DISABLED" then return frame:Hide() end
	local reset = event == "ACTIVE_PLAYER_SPECIALIZATION_CHANGED" or event:find("^GAME_PAD_") and event ~= "GAME_PAD_POWER_CHANGED"
	if reset and LeanPadMenu.desk and LeanPadMenu.desk:IsShown() then assistant() end
	-- Keep a picked chord selected after the player releases the triggers.
	if event == "MODIFIER_STATE_CHANGED" and (not selected or practice and ns.ModifierKeys()[selected]) then tabIndex = layerIndexFor(ns.HeldPrefix()) or tabIndex end
	refresh()
end
local function placeHere()
	if practice or not selected then return end
	if ns.ModifierKeys()[selected] then return ns.Warn(("%s is a layer button and holds no action."):format(ns.KeyName(selected))) end
	ns.PlaceOnButton(currentPrefix() .. selected)
end
function ns.LayerMenu(_, root)
	for _, modifier in ipairs(TAB_ORDER) do
		local submenu = root:CreateButton(MODIFIER_NAMES[modifier] .. " button")
		ns.Radios(submenu, ns.KeyOptions(ns.MODIFIER_KEYS), function() return GetCVar(MODIFIER_CVARS[modifier]) or "none" end,
			function(key) ns.SetLayerButton(MODIFIER_CVARS[modifier], key) end)
	end
end
local function makeTab(index)
	local tab = CreateFrame("Button", nil, editor) tab:SetHeight(40) tab:SetHighlightFontObject(ns.Font(13, C.text))
	tab.Underline = tab:CreateTexture(nil, "ARTWORK")
	tab.Underline:SetColorTexture(unpack(C.accent)) tab.Underline:SetHeight(2) tab.Underline:SetPoint("BOTTOMLEFT")
	tab.Underline:SetPoint("BOTTOMRIGHT")
	tab:SetScript("OnClick", function() pick(selected, index) end)
	return tab
end
local function buildStrip()
	strip = CreateFrame("Frame", nil, editor) strip:SetPoint("TOPLEFT", MARGIN, -STRIP_Y) strip:SetSize(WIDTH - 2 * MARGIN, FOOTER_Y - STRIP_Y)
	-- Only the current action accepts drops. The other rows navigate without editing.
	strip:EnableMouse(true) strip:SetScript("OnReceiveDrag", placeHere) strip:RegisterForDrag("LeftButton")
	strip:SetScript("OnDragStart", function() if not practice then ns.PickupFromButton(currentPrefix() .. selected) end end)
	strip:SetScript("OnMouseUp", function() if GetCursorInfo() then placeHere() end end)
	strip.Icon = ns.Icon(strip, nil, 44, "TOPLEFT")
	strip.Name = ns.Text(strip, 18, C.text) strip.Name:SetWordWrap(false)
	strip.Place = ns.Label(strip, 13, C.text2, nil, "TOPLEFT", strip.Name, "BOTTOMLEFT", 0, -4)
	strip.Place:SetWidth(320) strip.Place:SetWordWrap(false)
	strip.Glyph = ns.Icon(strip, nil, 22, "TOPLEFT", 0, -51)
	strip.Key = ns.Label(strip, 14, C.accent, nil, "LEFT", strip.Glyph, "RIGHT", 7, 0)
	strip.Layer = ns.Label(strip, 13, C.text2, nil, "LEFT", strip.Key, "RIGHT", 14, 0)
	strip.Note = ns.Label(strip, 12, C.text, nil, "TOPLEFT", 0, -79) strip.Note:SetWidth(376)
	strip.Others = {}
	for i = 1, 3 do
		local row = CreateFrame("Button", nil, strip) row:SetSize(276, 24) row:SetPoint("TOPLEFT", 388, 2 - (i - 1) * 24)
		row.Layer = ns.Label(row, 13, C.text2, "RIGHT", "RIGHT", row, "LEFT", 76, 0)
		row.Action = ns.Label(row, 13, C.text, nil, "LEFT", 90, 0)
		row.Layer:SetWidth(76) row.Layer:SetWordWrap(false)
		row.Action:SetWidth(164) row.Action:SetWordWrap(false)
		row.Arrow = ns.Icon(row, "common-icon-forwardarrow", 12, "RIGHT", -4, 0)
		row:SetHighlightTexture(ns.WHITE) row:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.12)
		row:SetScript("OnClick", function(self) if not practice and not GetCursorInfo() then pick(selected, self.index) end end)
		strip.Others[i] = row
	end
	strip.Compare = ns.Button(strip, "Compare layers", 276, compareLayers) strip.Compare:SetPoint("TOPLEFT", 388, -76) strip.Compare:SetHeight(28)
	strip.Change = ns.Button(strip, "Change action...", COL, chooseAction, true) strip.Change:SetPoint("TOPRIGHT")
	strip.Clear = ns.Button(strip, "Unbind button", COL, chooseAction) strip.Clear:SetPoint("TOP", strip.Change, "BOTTOM", 0, -8)
	strip.Hint = ns.Button(strip, "Arrange actions...", COL, arrange) strip.Hint:SetHeight(28) strip.Hint:SetPoint("TOP", strip.Clear, "BOTTOM", 0, -6)
	strip.editControls = { strip.Change, strip.Clear, strip.Hint }
	strip.Sequence = ns.Label(strip, 16, C.accent, "CENTER", "TOPRIGHT", -4, -8) strip.Sequence:SetWidth(COL - 8)
end
local function buildEditor()
	editor = CreateFrame("Frame", nil, frame) editor:SetAllPoints()
	for i = 1, MAX_TABS do tabs[i] = makeTab(i) end
	editor.Tabs, editor.Hits, editor.Callouts = tabs, hits, callouts
	toolbar = {} editor.Toolbar = toolbar
	toolbar.Device = ns.Label(editor, 13, C.muted, nil, "LEFT", editor, "TOPLEFT", MARGIN, -TOOLBAR_Y)
	toolbar.Device:SetWidth(220) toolbar.Device:SetWordWrap(false)
	-- Which page of Action Bar 1 Base edits: the one in play, or another form's, set up without shifting.
	toolbar.Page = ns.Dropdown(editor, 220, function() return "Base: " .. ns.PageName(ns.MainBarPage()) end, function(root)
		root:CreateTitle(ns.UsesGamepadUI() and "Choose a gamepad page" or "Choose a form for Base")
		ns.Radios(root, ns.PageOptions(), ns.MainBarPage, function(page)
			viewedPage = page
			refresh()
			ns.RefreshCrossbar()
		end)
	end)
	toolbar.Page:SetPoint("LEFT", toolbar.Device, "RIGHT", 16, 0)
	local change = ns.Button(editor, "Edit layers", 84, function(self) ns.ContextMenu(self, ns.LayerMenu) end)
	toolbar.change = change change:SetHeight(28) change:SetPoint("RIGHT", editor, "TOPRIGHT", -MARGIN, -TOOLBAR_Y)
	toolbar.Modifiers = ns.Label(editor, 13, C.text, nil, "RIGHT", change, "LEFT", -10, 0)
	ns.Label(editor, 13, C.text2, nil, "RIGHT", toolbar.Modifiers, "LEFT", -10, 0):SetText("Layer buttons")
	art = editor:CreateTexture(nil, "ARTWORK") art:SetPoint("CENTER", editor, "TOPLEFT", ART_CX, -ART_CY)
	ring = editor:CreateTexture(nil, "OVERLAY")
	editor.Art, editor.Ring = art, ring
	-- Cursor users click the drawing; a spell dropped on a button goes into its bar slot.
	for key in pairs(ns.PADS.playstation.keys) do
		local hit = CreateFrame("Button", nil, editor)
		hit.key = key
		hit:SetScript("OnClick", function(self) pick(self.key) end)
		hit:SetScript("OnReceiveDrag", function(self) pick(self.key) placeHere() end)
		hit:RegisterForDrag("LeftButton")
		hit:SetScript("OnDragStart", function(self)
			if practice then return end
			pick(self.key)
			ns.PickupFromButton(currentPrefix() .. self.key)
		end)
		hits[key] = hit
		local row = CreateFrame("Button", nil, editor)
		row.key = key row:SetSize(COL, ROW - 2)
		local callout = { lines = {}, hit = row, text = ns.Text(row, 13, C.text), glyph = ns.Text(row, 12, C.text2) }
		callouts[key] = callout
		callout.animate = function(_, elapsed) trace(callout, elapsed) end
		callout.text:SetWordWrap(false)
		callout.fill = row:CreateTexture(nil, "BACKGROUND") callout.fill:SetAllPoints()
		callout.mark = row:CreateTexture(nil, "ARTWORK") callout.mark:SetSize(3, ROW - 2)
		callout.preview = hit:CreateTexture(nil, "OVERLAY") callout.preview:SetAllPoints()
		callout.preview:SetVertexColor(unpack(C.accent)) callout.preview:Hide()
		for _, target in ipairs({ hit, row }) do
			target:SetScript("OnEnter", function() shadeRow(callout, true) end)
			target:SetScript("OnLeave", function() shadeRow(callout, false) end)
			target:SetScript("OnHide", function() shadeRow(callout, false) end)
		end
		row:RegisterForDrag("LeftButton")
		for _, script in ipairs({ "OnClick", "OnReceiveDrag", "OnDragStart" }) do row:SetScript(script, hit:GetScript(script)) end
	end
	local divider = ns.Rule(editor) divider:SetPoint("TOPLEFT", MARGIN, -DIVIDER_Y) divider:SetPoint("TOPRIGHT", -MARGIN, -DIVIDER_Y)
	buildStrip() editor.Strip = strip
	prompt = CreateFrame("Frame", nil, editor) editor.Prompt = prompt
	prompt:SetPoint("TOPLEFT", MARGIN, -DIVIDER_Y) prompt:SetSize(WIDTH - 2 * MARGIN, FOOTER_Y - DIVIDER_Y)
	prompt.Title = ns.Label(prompt, 20, C.text, "CENTER", "CENTER", 0, 14) prompt.Title:SetText("Press any button on your controller")
	prompt.Text = ns.Label(prompt, 13, C.text2, "CENTER", "TOP", prompt.Title, "BOTTOM", 0, -8)
	local footer = ns.Rule(editor) footer:SetPoint("TOPLEFT", 0, -FOOTER_Y) footer:SetPoint("TOPRIGHT", 0, -FOOTER_Y)
	local reset = ns.Button(editor, "Replace bindings...", 190, function() ns.ShowReset() end)
	reset:SetPoint("TOPLEFT", MARGIN, -(FOOTER_Y + 8))
	status = ns.Label(editor, 12, C.muted, "CENTER", "TOP", editor, "TOP", 0, -(FOOTER_Y + 17))
	editor.Status = status
	editor.Saved = ns.Label(editor, 12, C.accent, "CENTER", "TOP", editor, "TOP", 0, -(FOOTER_Y + 17))
	editor.Saved:SetWidth(440) -- between the footer's buttons; a long warning wraps onto a second line
	editor.Saved:Hide()
	local bindings = ns.Button(editor, KEY_BINDINGS, 120, function() Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID) end)
	bindings:SetPoint("TOPRIGHT", -MARGIN, -(FOOTER_Y + 8))
	local settings = ns.Button(editor, SETTINGS, 100, ns.OpenOptions) settings:SetPoint("RIGHT", bindings, "LEFT", -8, 0)
	editor.Actions = ns.Button(frame, "", 156, actions) editor.Actions:SetHeight(26) editor.Actions:SetPoint("RIGHT", frame.Setup, "LEFT", -8, 0)
	editor.Assistant = ns.Button(editor, "Binding assistant", 144, assistant)
	editor.Assistant:SetHeight(26) editor.Assistant:SetPoint("RIGHT", editor.Actions, "LEFT", -8, 0)
	editor.mutable = { change, settings, bindings, reset, editor.Assistant }
	editor.Shield = CreateFrame("Button", nil, editor) editor.Shield:SetPoint("TOPLEFT", 0, -TITLE_HEIGHT) editor.Shield:SetPoint("BOTTOMRIGHT")
	editor.Shield:SetFrameLevel(editor:GetFrameLevel() + 10)
end
local function build()
	frame = CreateFrame("Frame", "LeanPadControllerFrame", UIParent, "BackdropTemplate")
	ns.Backdrop(frame, C.bg, C.line)
	frame:SetSize(WIDTH, HEIGHT) frame:SetPoint("CENTER") frame:SetToplevel(true)
	ns.MovablePanel(frame)
	table.insert(UISpecialFrames, frame:GetName())
	ns.window = frame
	frame.Title = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
	frame.Title:SetPoint("LEFT", frame, "TOPLEFT", MARGIN, -TITLE_HEIGHT / 2)
	frame.Setup = ns.Button(frame, "Setup guide", 208, function() ns.OpenGuide() end)
	frame.Setup:SetHeight(26) frame.Setup:SetPoint("TOPRIGHT", -48, -5)
	local close = CreateFrame("Button", nil, frame) close:SetSize(20, 20) close:SetPoint("TOPRIGHT", -10, -8) close:SetNormalAtlas("common-icon-redx")
	close:SetHighlightAtlas("common-icon-redx", "ADD") close:SetScript("OnClick", function() frame:Hide() end)
	local content = ns.Panel(frame, C.panel)
	content:SetPoint("TOPLEFT", 0, -(TITLE_HEIGHT + 41)) content:SetPoint("BOTTOMRIGHT", 0, HEIGHT - FOOTER_Y)
	local rule = ns.Rule(frame) rule:SetPoint("TOPLEFT", 0, -(TITLE_HEIGHT + 40)) rule:SetPoint("TOPRIGHT", 0, -(TITLE_HEIGHT + 40))
	buildEditor() frame.Editor = editor
	-- Capture only while visible. Combat closes the window.
	frame:SetScript("OnShow", function()
		ns.FitWindow()
		for _, event in ipairs(SHOWN_EVENTS) do frame:RegisterEvent(event) end
		frame:SetPropagateKeyboardInput(false) frame:EnableGamePadButton(true) frame:SetScript("OnGamePadButtonDown", onGamePadButtonDown)
		refresh()
	end)
	frame:SetScript("OnHide", function()
		frame:UnregisterAllEvents()
		if restoreCursor ~= nil and not InCombatLockdown() then SetGamePadCursorControl(restoreCursor) end
		restoreCursor = nil
		if LeanPadCursorPicker then LeanPadCursorPicker:Hide() end
		frame:EnableGamePadButton(false) frame:SetScript("OnGamePadButtonDown", nil)
		selected, frame.fromGuide, viewedPage = nil, nil, nil -- back to the page in play, on the crossbar too
		ns.RefreshCrossbar()
		ns.ShowPage("editor")
	end)
	frame:SetScript("OnEvent", onEvent) frame:Hide()
	tabIndex = 1
end
local timers = {}
local function note(text, color, seconds)
	local page = frame and frame:IsShown() and (editor:IsShown() and editor or options and options:IsShown() and options)
	if not page then return false end
	local idle, shown = page.Status, page.Saved
	shown:SetText(text or "|A:common-icon-checkmark:12:12|a " .. (page == editor and idle:GetText():gsub("^Changes save", "Saved") or "Saved"))
	shown:SetTextColor(unpack(color))
	idle:Hide() shown:Show()
	if timers[page] then timers[page]:Cancel() end
	timers[page] = C_Timer.NewTimer(seconds, function() shown:Hide() idle:Show() end)
	return true
end
function ns.Saved() note(nil, C.accent, 2) end
-- Why something the player tried didn't happen: in chat, and in the footer or else Blizzard's red text, which chat spam can't bury.
function ns.Warn(text)
	print("LeanPad: " .. text)
	if not note((text:gsub("^%l", string.upper)), C.warning, 6) then UIErrorsFrame:AddMessage("LeanPad: " .. text, RED_FONT_COLOR:GetRGB()) end
end
function ns.ShowPage(page)
	ns.ClearFocus()
	LeanPadMenu:Hide()
	if practice ~= (page == "practice") then
		practice, tabIndex, selected = page == "practice", 1, nil
		if practice then presses = 0 editorCursor(false) end
	end
	editor.Shield:SetShown(practice)
	for _, control in ipairs(editor.mutable) do control:SetShown(not practice) end
	editor.Actions:SetShown(page == "editor")
	frame.Setup:SetShown(page ~= "guide")
	if page == "guide" and not guide then buildGuide() end
	if page ~= "editor" and viewedPage then viewedPage = nil ns.RefreshCrossbar() end
	if guide then guide:SetShown(page == "guide") end
	editor:SetShown(page == "editor" or practice)
	if page == "options" then options = ns.BuildOptions(frame) end
	if options then options:SetShown(page == "options") end
end
local function open(page)
	if ns.ConversationOpen() or page == "practice" and ns.popupVisible then return end
	if InCombatLockdown() then return print("LeanPad: the controller editor opens out of combat.") end
	ns.SetCrossbarLocked(true, true)
	if not frame then build() end
	frame.fromGuide = page ~= "guide" and (guide and guide:IsShown() or page == "practice" and frame.fromGuide)
	ns.ShowPage(page)
	if frame:IsShown() then refresh() else frame:Show() end
end
function ns.OpenAssistant() if not (ns.ConversationOpen() or InCombatLockdown()) then open("editor") assistant() end end
function ns.OpenPractice() open("practice") end
function ns.BackToBindings() if frame.fromGuide then return ns.OpenGuide() end ns.ShowPage("editor") end
function ns.OpenGuide(resume)
	local returning = resume == true or frame and frame.fromGuide
	open("guide")
	if returning and guide and guide:IsShown() and guide.last and guide.last:IsShown() then ns.HighlightControl(guide.last) end
end
function ns.ToggleController() if frame and frame:IsShown() then frame:Hide() else open("editor") end end
function ns.OpenOptions() open("options") end
function ns.FitWindow() frame:SetScale(math.min(ns.db.windowScale or 1, UIParent:GetWidth() / WIDTH, UIParent:GetHeight() / HEIGHT)) end
function ns.SetWindowScale(scale) ns.db.windowScale = scale if frame then ns.FitWindow() end end
