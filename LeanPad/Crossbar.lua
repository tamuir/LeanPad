local addonName, ns = ...
-- Preserve the saved width IDs. Double the clear gap on both sides of the middle group.
ns.CROSSBAR_BUTTON_SIZE = 46
local widths = { { 56, "Compact" }, { 64, "Standard" }, { 68, "Wide" } }
local function diamonds(used, width)
	local points, middle, pitch = {}, {}, width == 56 and 52 or width == 68 and 63 or 59.2
	for hand, side in ipairs({ { "PADLSHOULDER", "PADLTRIGGER", "PADLSTICK" }, { "PADRSHOULDER", "PADRTRIGGER", "PADRSTICK" } }) do
		local column = {}
		for _, key in ipairs(side) do if not used or used[key] then table.insert(column, key) table.insert(middle, key) end end
		for i, key in ipairs(column) do points[key] = { (hand - 1.5) * pitch, ((#column + 1) / 2 - i) * 60 } end
	end
	-- One or two controls occupy the middle row even if both are on the same hand.
	if #middle <= 2 then
		for i, key in ipairs(middle) do points[key] = { (i - (#middle + 1) / 2) * pitch, 0 } end
	end
	local gap = pitch - ns.CROSSBAR_BUTTON_SIZE
	local x = (#middle == 0 and pitch / 2 + gap / 2 or #middle == 1 and pitch + gap or 1.5 * pitch + gap) + pitch
	points.PADDUP, points.PADDDOWN, points.PADDLEFT, points.PADDRIGHT = { -x, 32 }, { -x, -32 }, { -x - pitch, 0 }, { -x + pitch, 0 }
	points.PAD4, points.PAD1, points.PAD2, points.PAD3 = { x, 32 }, { x, -32 }, { x + pitch, 0 }, { x - pitch, 0 }
	return points
end
ns.CROSSBAR = diamonds(nil, 64)
ns.CROSSBAR_CLUSTER_SIZE = { 524, 220 }
-- Four simultaneous layers, ordered Base, left, right, both. Alt chords share the fourth position.
ns.CROSSBAR_CLUSTERS = { { 0, 60 }, { -470, 60 }, { 470, 60 }, { 0, -135 } }
ns.CROSSBAR_BLINK = 0.25 -- seconds a press blink takes to fade
ns.CROSSBAR_IDLE_SCALE = 0.75
ns.CROSSBAR_IDLE_ALPHA = 0.6
ns.CROSSBAR_QUIET_ALPHA = 0.35
ns.CROSSBAR_EMPTY_ALPHA = 0.35
-- Keep the same columns across layers, skipping keys absent from every layer.
local groups = { { "PADLTRIGGER", "PADLSTICK", "PADLSHOULDER" }, { "PADDLEFT", "PADDUP", "PADDRIGHT", "PADDDOWN" },
		{ "PAD3", "PAD4", "PAD2", "PAD1" }, { "PADRSHOULDER", "PADRSTICK", "PADRTRIGGER" } }
local function row(step, gap, used)
	local points, x = {}, 0
	for _, group in ipairs(groups) do
		local start = x
		for _, key in ipairs(group) do if not used or used[key] then points[key], x = { x, 0 }, x + step end end
		if x > start then x = x + gap end
	end
	for _, point in pairs(points) do point[1] = point[1] - (x - step - gap) / 2 end
	return points, (x - gap) / 2
end
-- Grid columns pair the same direction on each hand.
local function grid(pitch)
	local points = {}
	for c, column in ipairs({ { "PADLTRIGGER", "PADRTRIGGER" }, { "PADDLEFT", "PAD3" }, { "PADDUP", "PAD4" }, { "PADDRIGHT", "PAD2" },
		{ "PADDDOWN", "PAD1" }, { "PADLSHOULDER", "PADRSHOULDER" }, { "PADLSTICK", "PADRSTICK" } }) do
		points[column[1]] = { (c - 4) * pitch, pitch / 2 }
		points[column[2]] = { (c - 4) * pitch, -pitch / 2 }
	end
	return points
end
-- Clickable clusters stay the same size because secure hit targets cannot move in combat.
ns.CROSSBAR_STYLES = {
	active = { points = ns.CROSSBAR, inner = true },
	all = { points = ns.CROSSBAR, inner = true, all = true, clusters = ns.CROSSBAR_CLUSTERS, idleScale = ns.CROSSBAR_IDLE_SCALE },
	strip = { pitch = 54, points = row(54, 16), label = { 0, 50 }, size = { 780, 70 } },
	ghost = { pitch = 54, points = row(54, 16), label = { 0, 50 }, size = { 780, 70 }, quiet = true },
	grid = { points = grid(48), label = { 0, 64 }, size = { 360, 110 }, square = true },
	rows = { pitch = 48, points = row(48, 6), all = true, clusters = { { 0, 116 }, { 0, 68 }, { 0, 20 }, { 0, -28 } }, label = { -392, 0 }, size = { 720, 50 }, square = true },
	stacked = { pitch = 54, points = row(54, 16), all = true, clusters = { { 0, -36 }, { 0, 20 }, { 0, 76 }, { 0, 132 } }, label = { -440, 0 }, size = { 780, 56 } },
}
-- Blizzard's circular alpha mask makes icons, sweeps and the rim round without any art of LeanPad's own.
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
-- The rim: a dark ring around the icon.
ns.RIM = { 0.05, 0.05, 0.05, 0.9 }
-- Icon tints: plain, or red while the target is out of the action's range.
ns.IN_RANGE, ns.OUT_OF_RANGE = { 1, 1, 1 }, { 1, 0.25, 0.25 }
-- The proc glow: Blizzard's spell alert gold, and a paler spark.
ns.PROC, ns.PROC_SPARK = { 1, 0.82, 0 }, { 1, 0.95, 0.7 }
-- Cooldowns, charges and usability change often; only these refresh the filled buttons' state.
-- Range changes come from the checks Blizzard's own bar buttons enable for these same slots.
local STATE_EVENTS = {
	ACTIONBAR_UPDATE_COOLDOWN = true, ACTIONBAR_UPDATE_USABLE = true, ACTIONBAR_UPDATE_STATE = true, SPELL_UPDATE_CHARGES = true,
	ACTION_RANGE_CHECK_UPDATE = true, SPELL_ACTIVATION_OVERLAY_GLOW_SHOW = true, SPELL_ACTIVATION_OVERLAY_GLOW_HIDE = true,
}
-- Blizzard re-points its bar buttons on these, possibly after LeanPad's handler runs.
local LAYOUT_EVENTS = {
	"ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_VEHICLE_ACTIONBAR", "UPDATE_OVERRIDE_ACTIONBAR", "PLAYER_ENTERING_WORLD",
	"UPDATE_BINDINGS", "MODIFIER_STATE_CHANGED", "ACTIONBAR_SLOT_CHANGED", "CVAR_UPDATE", "GAME_PAD_ACTIVE_CHANGED", "PLAYER_REGEN_DISABLED",
}
local locked, bar, before, guided, moving = true
-- Toggles that make no sense on a hotbar keep their face in the editor only.
local HUD_SKIP = { LEANPAD_TOGGLE_CURSOR = true, TOGGLEAUTORUN = true }
local NOT_BOUND = "Not bound"
local clusters = {}
local function eachButton(fn) for _, cluster in ipairs(clusters) do for _, button in pairs(cluster.buttons) do fn(button) end end end
-- A blink ends on its own because a bound button's release never reaches addons.
local function blink(key)
	if ns.db.reduceMotion then return end
	local prefix = ns.HeldPrefix()
	for _, cluster in ipairs(clusters) do
		if cluster.frame.prefix == prefix then
			local button = cluster.buttons[key]
			button.Blink:Stop() button.Blink:Play()
		end
	end
end
-- Listen on a child so hiding the bar stops press flashes. Enable and propagate input outside combat.
local function listen()
	local pad = CreateFrame("Frame", nil, bar) pad:EnableGamePadButton(true) pad:SetPropagateKeyboardInput(true)
	pad:SetScript("OnGamePadButtonDown", function(_, key) if locked and ns.CROSSBAR[key] then blink(key) end end)
	bar.Pad = pad
end
-- The proc glow pops in, then breathes and spins until it goes. A lit glow stays as is through state refreshes.
local function setGlow(button, on)
	local glow = button.Glow
	if glow:IsShown() ~= on then glow:SetShown(on) end
	local animate = on and not ns.db.reduceMotion
	if animate and not glow.Spin:IsPlaying() then
		glow.Birth:Play() glow.Breathe:Play() glow.Spin:Play()
	elseif not animate and glow.Spin:IsPlaying() then
		glow.Birth:Stop() glow.Breathe:Stop() glow.Spin:Stop()
	end
end
local function glowTexture(glow, name, color)
	local texture = glow:CreateTexture(nil, "OVERLAY") texture:SetAllPoints()
	texture:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Art\\" .. name) texture:SetVertexColor(unpack(color)) texture:SetBlendMode("ADD")
	return texture
end
-- Some actions have no cooldown or charge duration object; clear the sweep for those.
local function setDuration(cooldown, duration)
	if duration then cooldown:SetCooldownFromDurationObject(duration) else cooldown:Clear() end
end
-- Duration objects let the Cooldown widget animate secret combat cooldowns without addon code reading them.
local function updateState(button)
	local slot = button.slot
	setDuration(button.Cooldown, C_ActionBar.GetActionCooldownDuration(slot))
	setDuration(button.ChargeCooldown, C_ActionBar.GetActionChargeDuration(slot))
	button.Count:SetText(C_ActionBar.GetActionDisplayCount(slot))
	button.Icon:SetDesaturated(not C_ActionBar.IsUsableAction(slot))
	-- Only an explicit false means out of range. A missing target is neutral.
	local far, mode = C_ActionBar.IsActionInRange(slot) == false, ns.db.rangeMode
	button.Icon:SetVertexColor(unpack(far and mode ~= "mark" and ns.OUT_OF_RANGE or ns.IN_RANGE))
	if button.rangeMark then button.rangeMark:SetShown(far and (mode == "both" or mode == "mark")) end
	-- A proc lights the socket as it does Blizzard's button: asked of the slot's spell, as UpdateSpellAlert does,
	-- so no event payload is compared. A macro's id is its spell's when it casts one.
	local kind, id = GetActionInfo(slot)
	setGlow(button, (kind == "spell" or kind == "macro") and id ~= nil and C_SpellActivationOverlay.IsSpellOverlayed(id))
end
local function faced(action) local face = ns.CommandIcon(action) return face and not HUD_SKIP[action] and face or nil end
-- The player's choice, else this client's default: on for Forever, off for retail.
function ns.ShowEmptySockets()
	if ns.db.crossbarEmpty ~= nil then return ns.db.crossbarEmpty end
	return ns.CROSSBAR_EMPTY_DEFAULT == true
end
-- Hide modifiers. Unless showing empty sockets, require a bar binding or a faced command (bar only for stick clicks).
local STICK_CLICKS = { PADLSTICK = true, PADRSTICK = true }
local function actionKeys(layers)
	local used, layerButtons, showEmpty = {}, ns.ModifierKeys(), ns.ShowEmptySockets()
	for key in pairs(ns.CROSSBAR) do
		for _, layer in ipairs(layers) do
			local action = ns.BindingAction(layer.prefix .. key)
			if not layerButtons[key] and (showEmpty or ns.ButtonForCommand(action) or (faced(action) and not STICK_CLICKS[key])) then used[key] = true end
		end
	end
	return used
end
-- A faint empty slot, which is also what a button whose action can't be read keeps showing.
local function clearButton(button)
	button.slot = nil
	button:SetAlpha(ns.CROSSBAR_EMPTY_ALPHA)
	button.Icon:SetDesaturated(false) button.Icon:SetVertexColor(unpack(ns.IN_RANGE)) button.Icon:SetColorTexture(0, 0, 0, 0.5)
	button.Cooldown:Clear() button.ChargeCooldown:Clear()
	button.Count:SetText("")
	if button.rangeMark then button.rangeMark:Hide() end
	setGlow(button, false)
end
local function refreshButton(button, key, prefix, hideNumbers)
	clearButton(button)
	ns.SetGlyph(button, key)
	local action = ns.BindingAction(prefix .. key)
	local slot = ns.SlotForCommand(action)
	if slot and C_ActionBar.HasAction(slot) then
		button.slot = slot
		if not button.rangeMark and (ns.db.rangeMode == "both" or ns.db.rangeMode == "mark") then
			button.rangeMark = ns.RangeMark(button.Overlay, "TOPLEFT", -1, -3) button.rangeMark:Hide()
		end
		button:SetAlpha(1)
		button.Icon:SetTexture(C_ActionBar.GetActionTexture(slot))
		button.Cooldown:SetHideCountdownNumbers(hideNumbers)
		updateState(button)
	else
		-- Commands off the bars have no cooldown to show, just their face and badge.
		local face = faced(action)
		if face then
			button:SetAlpha(1)
			ns.ShowIcon(button.Icon, face)
			button.Count:SetText(face.badge or "")
		end
	end
end
-- Snap to the grid and align one axis with neighbours. Shift bypasses both.
local SNAP_GRID, SNAP_PULL = 8, 12
local function snap(x, y, neighbours)
	if IsShiftKeyDown() then return x, y end
	x, y = math.floor(x / SNAP_GRID + 0.5) * SNAP_GRID, math.floor(y / SNAP_GRID + 0.5) * SNAP_GRID
	for _, point in ipairs(neighbours) do
		local dx, dy = math.abs(x - point[1]), math.abs(y - point[2])
		if dx <= SNAP_PULL and dy > SNAP_PULL then
			x = point[1]
		elseif dy <= SNAP_PULL and dx > SNAP_PULL then
			y = point[2]
		end
	end
	return x, y
end
local function style() return ns.CROSSBAR_STYLES[ns.db.crossbarStyle] or ns.CROSSBAR_STYLES.active end
-- Dragged spots and sizes are kept per style; the two classic styles share the original fields.
local function field(name)
	local id = ns.db.crossbarStyle
	return (id == nil or id == "active" or id == "all") and name or name .. "." .. id
end
local function saved(name) return ns.db[field(name)] or {} end
local function clusterPoint(index) return saved("clusterPoints")[index] or (style().clusters or ns.CROSSBAR_CLUSTERS)[index] end
local visiblePoints, halfRow
local function socketPoint(key) return saved("socketPoints")[key] or visiblePoints and visiblePoints[key] or style().points[key] end
local function otherPoints(points, except)
	local list = {}
	for key in pairs(points) do if key ~= except then table.insert(list, type(key) == "number" and clusterPoint(key) or socketPoint(key)) end end
	return list
end
local function heldLayer(layers, held)
	for _, layer in ipairs(layers) do if layer.prefix == held then return layer end end
	return { prefix = held, label = "Base" }
end
-- Divide offsets by the combined scale to keep each centre fixed while resizing.
local function placeCluster(cluster, index, active)
	local s = style()
	local scale = (s.idleScale and ns.db.crossbarMouse and 0.85 or active and 1 or s.idleScale or 1) * (saved("clusterScales")[index] or 1)
	local point = clusterPoint(index)
	cluster.frame:SetSize(unpack(s.size or ns.CROSSBAR_CLUSTER_SIZE)) cluster.frame:SetScale(scale)
	cluster.frame:SetAlpha(active and 1 or (s.quiet and ns.CROSSBAR_QUIET_ALPHA or ns.CROSSBAR_IDLE_ALPHA))
	cluster.frame:ClearAllPoints() cluster.frame:SetPoint("CENTER", bar, "CENTER", point[1] / scale, point[2] / scale)
	cluster.Label:ClearAllPoints()
	cluster.Label:SetPoint("CENTER", cluster.frame, "CENTER", unpack(halfRow and s.all and { -halfRow - 54, 0 } or s.label or { 0, 92 }))
end
-- Where a dragged frame's centre landed, from its parent's centre, in the parent's units.
local function droppedOffset(frame, parent)
	local x, y = frame:GetCenter()
	local px, py = parent:GetCenter()
	local scale, parentScale = frame:GetEffectiveScale(), parent:GetEffectiveScale()
	return (x * scale - px * parentScale) / parentScale, (y * scale - py * parentScale) / parentScale
end
-- A carried spell takes priority over moving a frame or picking up another action.
local function draggable(frame, onDrop, onLockedDrag)
	frame:SetMovable(true) frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self)
		if GetCursorInfo() then return end
		if locked then return onLockedDrag and onLockedDrag(self) end
		moving = self self:StartMoving()
	end)
	frame:SetScript("OnDragStop", function(self)
		if moving ~= self then return end
		moving = nil self:StopMovingOrSizing()
		onDrop(self)
	end)
end
local function layoutValues()
	local values = {}
	for key, value in pairs(ns.db) do
		if key == "diamondPitch" or key:match("^crossbarPoint") or key == "crossbarStyle" or key == "crossbar" or key:match("^clusterPoints") or key:match("^clusterScales") or key:match("^socketPoints") then
			values[key] = value
		end
	end
	return values
end
local previous, target, step, cursor, changed
local function checkpoint() changed, previous = true, CopyTable(layoutValues()) end
local function restore(snapshot)
	for key in pairs(layoutValues()) do ns.db[key] = nil end
	for key, value in pairs(snapshot) do ns.db[key] = value end
end
local function remember(name, key, value)
	checkpoint()
	local f = field(name)
	ns.db[f] = ns.db[f] or {}
	ns.db[f][key] = value
	ns.RefreshCrossbar()
end
-- Secure twins under UIParent can stay fixed in combat while sockets move. Modifier actions need a mouse-button suffix (shift-action*).
-- Page changes use a secure driver. In combat, hiding or resizing sets leaves twins at their last out-of-combat positions.
local PAGE_STATES = "[vehicleui] v; [possessbar] p; [overridebar] o; [shapeshift] s; [bar:2] 2; [bar:3] 3; [bar:4] 4; [bar:5] 5; [bar:6] 6; [bonusbar:1] b1; [bonusbar:2] b2; [bonusbar:3] b3; [bonusbar:4] b4; [bonusbar:5] b5; 1"
local PAGE_UPDATE = [[
	local page = GetActionBarPage()
	if HasVehicleActionBar() then
		page = GetVehicleBarIndex()
	elseif HasOverrideActionBar() then
		page = GetOverrideBarIndex()
	elseif HasTempShapeshiftActionBar() then
		page = GetTempShapeshiftBarIndex()
	elseif page == 1 and HasBonusActionBar() then
		page = GetBonusBarIndex()
	end
	for i = 1, self:GetAttribute("count") do
		local twin = self:GetFrameRef("twin" .. i)
		for mod, index in gmatch(twin:GetAttribute("bar1"), "([%a%-%*]*)=(%d+)") do
			twin:SetAttribute(mod .. "action*", tonumber(index) + (page - 1) * 12)
		end
	end
]]
-- Every modifier prefix a click can carry, in SecureButton_GetModifierPrefix's order, and * for any of them.
local CLICK_PREFIXES = { "", "shift-", "ctrl-", "ctrl-shift-", "alt-", "alt-shift-", "alt-ctrl-", "alt-ctrl-shift-", "*" }
local header, twins, twinsQueued
local function makeTwins()
	header = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
	twins = {}
	for _, cluster in ipairs(clusters) do
		for key, socket in pairs(cluster.buttons) do
			local twin = CreateFrame("Button", nil, header, "SecureActionButtonTemplate")
			twin:RegisterForClicks("AnyUp", "AnyDown") -- it acts on one of them, by ActionButtonUseKeyDown
			twin:RegisterForDrag("LeftButton") twin:SetScript("OnEnter", socket.tooltip)
			twin:SetScript("OnLeave", function() GameTooltip:Hide() end)
			twin:SetScript("OnReceiveDrag", socket.drop)
			twin:SetScript("OnDragStart", function() if not GetCursorInfo() then socket.pickup() end end)
			twin:SetAttribute("bar1", "") -- no Action Bar 1 slots until aimed
			twin:Hide()
			table.insert(twins, { twin = twin, socket = socket, cluster = cluster, key = key })
			header:SetFrameRef("twin" .. #twins, twin)
		end
	end
	header:SetAttribute("count", #twins) header:SetAttribute("_onstate-page", PAGE_UPDATE)
	RegisterStateDriver(header, "page", PAGE_STATES)
end
-- Set each click prefix explicitly to prevent unbound layers falling through to the base action.
local function aim(twin, key, layers)
	local bar1 = {}
	for _, mod in ipairs(CLICK_PREFIXES) do twin:SetAttribute(mod .. "type*", nil) twin:SetAttribute(mod .. "action*", nil) end
	for mod, prefix in pairs(layers) do
		local action = ns.BindingAction(prefix .. key)
		local index = action:match("^ACTIONBUTTON(%d+)$")
		local slot = not index and ns.SlotForCommand(action)
		twin:SetAttribute(mod .. "type*", (index or slot) and "action" or ATTRIBUTE_NOOP)
		if index then table.insert(bar1, mod .. "=" .. index) end
		if slot then twin:SetAttribute(mod .. "action*", slot) end
	end
	twin:SetAttribute("bar1", table.concat(bar1, ";"))
end
-- With three modifiers, keep the two-trigger set in fourth place until Alt is held.
local function fourth(layers, held) return held:match("^ALT%-") and heldLayer(layers, held) or layers[5] end
local function syncTwins()
	if InCombatLockdown() then
		if not twinsQueued then
			twinsQueued = true
			EventUtil.RegisterOnceFrameEventAndCallback("PLAYER_REGEN_ENABLED", function() twinsQueued = nil syncTwins() end)
		end
		return
	end
	if not header then makeTwins() end
	local on = locked and ns.db.crossbarMouse == true and bar:IsShown()
	local allLayers, uiScale = style().all, UIParent:GetEffectiveScale()
	local layers, byModifiers, overflow = ns.Layers(), {}, {}
	for _, layer in ipairs(layers) do
		local mod = layer.prefix:lower()
		byModifiers[mod] = layer.prefix
		if layers[5] then overflow[mod] = fourth(layers, layer.prefix).prefix end
	end
	for _, entry in ipairs(twins) do
		local socket, twin = entry.socket, entry.twin
		local shown = on and entry.cluster.frame:IsShown() and socket:IsShown()
		twin:SetShown(shown)
		if shown then
			local scale = socket:GetEffectiveScale() / uiScale
			local x, y = socket:GetCenter()
			twin:ClearAllPoints() twin:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * scale, y * scale)
			twin:SetSize(ns.CROSSBAR_BUTTON_SIZE * scale, ns.CROSSBAR_BUTTON_SIZE * scale) twin:SetFrameLevel(socket.Overlay:GetFrameLevel() + 1)
			local dynamic = entry.cluster == clusters[4] and layers[5]
			aim(twin, entry.key, dynamic and overflow or allLayers and { ["*"] = entry.cluster.frame.prefix } or byModifiers)
		end
	end
	header:Execute(PAGE_UPDATE)
end
-- Square styles swap the round masks for square ones, square the sweeps and tuck the glyph into the corner.
local function shape(button, square)
	local mask = square and ns.WHITE or CIRCLE
	button.IconMask:SetTexture(mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	button.RimMask:SetTexture(mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	for _, cooldown in ipairs({ button.Cooldown, button.ChargeCooldown }) do
		cooldown:SetSwipeTexture(mask) cooldown:SetUseCircularEdge(not square)
	end
	button.Glyph:ClearAllPoints()
	if square then
		button.Glyph:SetPoint("BOTTOMLEFT", button.Face, "BOTTOMLEFT", 1, 1)
	else
		button.Glyph:SetPoint("BOTTOM", button.Face, "TOP", 0, -6)
	end
end
-- Refresh each socket separately so one error cannot prevent the remaining updates.
function ns.RefreshCrossbar()
	if not bar then return end
	local layers, held, s = ns.Layers(), ns.HeldPrefix(), style()
	local allLayers = s.all
	local hideNumbers = not GetCVarBool("countdownForCooldowns")
	local used = actionKeys(layers)
	visiblePoints, halfRow = s.inner and diamonds(used, ns.db.diamondPitch or 64) or nil, nil
	if s.pitch and next(used) then visiblePoints, halfRow = row(s.pitch, s.square and 6 or 16, used) end
	if not locked then
		local spacing = ns.db.socketPoints and "Custom" or ns.LabelOf(widths, ns.db.diamondPitch or 64)
		bar.Outline.Space:SetText(s.inner and "Spacing - " .. spacing or "Button positions")
	end
	local empty = not next(used) and "No controller buttons are bound to actions. Type /lp to set them up."
	for index, cluster in ipairs(clusters) do
		local layer = allLayers and layers[index] or (index == 1 and heldLayer(layers, held)) or nil
		if allLayers and index == 4 and layers[5] then layer = fourth(layers, held) end
		cluster.frame:SetShown(layer ~= nil)
		if layer then
			placeCluster(cluster, index, allLayers and layer.prefix == held or not allLayers and (not s.quiet or held ~= ""))
			cluster.frame.prefix = layer.prefix
			cluster.Label:SetText(index == 1 and empty or (layer.prefix ~= "" or halfRow and allLayers) and layer.label or "")
			for key, button in pairs(cluster.buttons) do
				local point = socketPoint(key)
				button:ClearAllPoints() button:SetPoint("CENTER", cluster.frame, "CENTER", point[1], point[2]) button:SetShown(used[key] == true)
				shape(button, s.square)
				securecallfunction(refreshButton, button, key, layer.prefix, hideNumbers)
			end
		end
	end
	if not locked then bar.Outline:Placement(0) end
	syncTwins()
end
-- Coalesce bursts until Blizzard has updated its buttons. Layer changes redraw immediately.
local queued
local function refreshSoon()
	if queued then return end
	queued = true
	RunNextFrame(function() queued = nil ns.RefreshCrossbar() end)
end
local function onEvent(_, event)
	if event == "PLAYER_REGEN_DISABLED" then ns.SetCrossbarLocked(true, true)
	elseif STATE_EVENTS[event] then
		eachButton(function(button) if button.slot then securecallfunction(updateState, button) end end)
	elseif event == "MODIFIER_STATE_CHANGED" then ns.RefreshCrossbar()
	else refreshSoon() end
end
local function circleMask(parent, size)
	local mask = parent:CreateMaskTexture() mask:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetSize(size, size) mask:SetPoint("CENTER")
	return mask
end
local function makeCooldown(parent)
	local cooldown = CreateFrame("Cooldown", nil, parent, "CooldownFrameTemplate") cooldown:SetAllPoints()
	cooldown:SetSwipeTexture(CIRCLE) cooldown:SetUseCircularEdge(true)
	return cooldown
end
function ns.MakeSocket(frameType, parent, size)
	local button = CreateFrame(frameType, nil, parent) button:SetSize(size, size)
	-- Everything sits on Face, centred on the button, so a press can shrink it in place.
	local face = CreateFrame("Frame", nil, button) face:SetSize(size, size) face:SetPoint("CENTER")
	button.Face = face
	-- A slightly larger dark disc behind the icon reads as a thin rim.
	button.Rim = face:CreateTexture(nil, "BACKGROUND") button.Rim:SetSize(size + 4, size + 4) button.Rim:SetPoint("CENTER")
	button.RimMask = circleMask(face, size + 4)
	button.Rim:AddMaskTexture(button.RimMask) button.Rim:SetColorTexture(unpack(ns.RIM))
	button.IconMask = circleMask(face, size)
	button.Icon = face:CreateTexture(nil, "ARTWORK") button.Icon:SetAllPoints()
	button.Icon:AddMaskTexture(button.IconMask)
	-- The glyph sits on its own frame, which callers raise above anything they add, such as cooldowns.
	button.Overlay = CreateFrame("Frame", nil, face) button.Overlay:SetAllPoints()
	button.Glyph = button.Overlay:CreateTexture(nil, "OVERLAY", nil, 1) button.Glyph:SetSize(18, 18)
	button.Glyph:SetPoint("BOTTOM", face, "TOP", 0, -6) -- mostly above the icon, so it does not cover the art
	return button
end
function ns.SetGlyph(button, key)
	local glyph = ns.GlyphAtlas(key)
	button.Glyph:SetShown(glyph ~= nil)
	if glyph then button.Glyph:SetAtlas(glyph) end
end
function ns.RangeMark(parent, ...)
	local mark = ns.Panel(parent, ns.COLORS.bg, ns.COLORS.text) mark:SetSize(17, 14) mark:SetPoint(...)
	ns.Label(mark, 14, ns.COLORS.text, "CENTER", "CENTER"):SetText(">>")
	return mark
end
local function makeButton(parent, key)
	local button = ns.MakeSocket("Frame", parent, ns.CROSSBAR_BUTTON_SIZE)
	-- Unlocked, a button can be dragged to a new spot, shared by every set. Locked, with the mouse on, dragging
	-- it takes its action out of the bar slot, as on Blizzard's bars.
	function button.pickup() ns.PickupFromButton(parent.prefix .. key) end
	draggable(button, function(self)
		local x, y = droppedOffset(self, parent)
		remember("socketPoints", key, { snap(x, y, otherPoints(visiblePoints or style().points, key)) })
	end, button.pickup)
	-- With the mouse on, a spell dropped on a socket goes into the bar slot its button fires, and hovering tells the action.
	-- The secure twin over a socket hands its tooltip and drops back here.
	function button.drop() ns.PlaceOnButton(parent.prefix .. key) end
	function button.tooltip(owner)
		GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
		if button.slot then
			GameTooltip:SetAction(button.slot)
		else
			GameTooltip:SetText(ns.ActionInfo(parent.prefix .. key) or NOT_BOUND)
		end
		GameTooltip:Show()
	end
	button:SetScript("OnReceiveDrag", button.drop)
	button:SetScript("OnMouseUp", function() if GetCursorInfo() then button.drop() end end)
	button:SetScript("OnEnter", button.tooltip)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	button.Cooldown = makeCooldown(button.Face)
	button.ChargeCooldown = makeCooldown(button.Face) button.ChargeCooldown:SetDrawSwipe(false)
	-- Flash, glyph and count sit above both cooldowns, which would otherwise cover them.
	local overlay = button.Overlay
	overlay:SetFrameLevel(button.ChargeCooldown:GetFrameLevel() + 1)
	button.Flash = overlay:CreateTexture(nil, "OVERLAY") button.Flash:SetAllPoints()
	button.Flash:SetColorTexture(1, 1, 1, 0.6) button.Flash:SetBlendMode("ADD")
	button.Flash:AddMaskTexture(button.IconMask)
	button.Flash:SetAlpha(0) -- seen only while a blink plays
	-- A press blinks: the flash fades out, and a faint empty socket shows in full meanwhile. The client runs it.
	local blink = button:CreateAnimationGroup()
	local full = blink:CreateAnimation("Alpha") full:SetFromAlpha(1) full:SetToAlpha(1) full:SetDuration(ns.CROSSBAR_BLINK)
	local fade = blink:CreateAnimation("Alpha") fade:SetTarget(button.Flash) fade:SetFromAlpha(1) fade:SetToAlpha(0)
	fade:SetDuration(ns.CROSSBAR_BLINK)
	button.Blink = blink
	-- A proc lights the round take on Blizzard's square spell alert, in LeanPad's own art: a gold ring that pops in
	-- and breathes, and a spark running round it. The client runs all three animations while it shows.
	local glow = CreateFrame("Frame", nil, overlay) glow:SetSize(ns.CROSSBAR_BUTTON_SIZE * 1.6, ns.CROSSBAR_BUTTON_SIZE * 1.6)
	glow:SetPoint("CENTER") glow:Hide()
	glow.Ring = glowTexture(glow, "ProcGlow", ns.PROC)
	glow.Spark = glowTexture(glow, "ProcSpark", ns.PROC_SPARK)
	glow.Birth = glow.Ring:CreateAnimationGroup()
	local pop = glow.Birth:CreateAnimation("Scale") pop:SetScaleFrom(1.5, 1.5) pop:SetScaleTo(1, 1) pop:SetDuration(0.25)
	glow.Breathe = glow.Ring:CreateAnimationGroup() glow.Breathe:SetLooping("BOUNCE")
	local breathe = glow.Breathe:CreateAnimation("Alpha") breathe:SetFromAlpha(1) breathe:SetToAlpha(0.55) breathe:SetDuration(0.6)
	glow.Spin = glow.Spark:CreateAnimationGroup() glow.Spin:SetLooping("REPEAT")
	local spin = glow.Spin:CreateAnimation("Rotation")
	spin:SetDegrees(-360) -- clockwise
	spin:SetDuration(1.2)
	button.Glow = glow
	button.Count = overlay:CreateFontString(nil, "OVERLAY", "NumberFontNormal") button.Count:SetPoint("BOTTOMRIGHT", -2, 2)
	return button
end
local function makeCluster(index)
	local frame = CreateFrame("Frame", nil, bar) frame:SetSize(unpack(ns.CROSSBAR_CLUSTER_SIZE))
	local cluster = { frame = frame, buttons = {} }
	frame.buttons = cluster.buttons
	-- Unlocked, a set can be dragged anywhere on the bar and sized with the wheel, in steps of 5%.
	draggable(frame, function(self)
		local x, y = droppedOffset(self, bar)
		remember("clusterPoints", index, { snap(x, y, otherPoints(style().clusters or ns.CROSSBAR_CLUSTERS, index)) })
	end)
	frame:SetScript("OnMouseWheel", function(_, delta)
		local scale = saved("clusterScales")[index] or 1
		remember("clusterScales", index, math.max(0.5, math.min(2, scale + delta * 0.05)))
	end)
	for key in pairs(ns.CROSSBAR) do cluster.buttons[key] = makeButton(frame, key) end
	cluster.Label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge") cluster.Label:SetPoint("CENTER", frame, "CENTER", 0, 92)
	return cluster
end
-- Sets take the mouse only while unlocked; buttons also when the player wants drops and tooltips.
local function applyMouse()
	local buttons = not locked or ns.db.crossbarMouse == true
	for _, cluster in ipairs(clusters) do
		cluster.frame:EnableMouse(not locked) cluster.frame:EnableMouseWheel(not locked)
		for _, button in pairs(cluster.buttons) do button:EnableMouse(buttons) end
	end
end
local function pointKey() return "crossbarPoint." .. (ns.db.crossbarStyle or "active") end
local function anchor()
	-- Keep the old shared position on the view that was in use before the update.
	if ns.db.crossbarPoint then ns.db[pointKey()], ns.db.crossbarPoint = ns.db.crossbarPoint, nil end
	local point = ns.db[pointKey()] or { "BOTTOM", "BOTTOM", 0, style().idleScale and 180 or style().all and 75 or 60 }
	bar:ClearAllPoints() bar:SetPoint(point[1], UIParent, point[2], point[3], point[4])
end
local function fitBar()
	local width = style().idleScale and 1464 or 1200
	bar:SetSize(width, 420) bar:SetScale(math.min(ns.db.crossbarScale or 1, UIParent:GetWidth() / width, UIParent:GetHeight() / 420))
	if not InCombatLockdown() then bar:SetHitRectInsets(width / 2 - 140, width / 2 - 140, 0, 386) end
end
local directions = { PADDUP = {0,1}, PADDDOWN = {0,-1}, PADDLEFT = {-1,0}, PADDRIGHT = {1,0} }
local function placement(panel, delta)
	local list, index = { 0 }, 1
	for i, c in ipairs(clusters) do if c.frame:IsShown() then table.insert(list, i) end end
	for _, group in ipairs(groups) do
		for _, k in ipairs(group) do if clusters[1].buttons[k]:IsShown() then table.insert(list, k) end end
	end
	for i, v in ipairs(list) do if v == target then index = i end end
	target = list[(index - 1 + delta) % #list + 1]
	local name = target == 0 and "Whole bar" or type(target) == "string" and ns.KeyName(target) .. " (all sets)"
		or ("Set %d  /  %.0f%%"):format(target, (saved("clusterScales")[target] or 1) * 100)
	panel.Marker:ClearAllPoints()
	panel.Marker:SetAllPoints(target == 0 and bar.Handle or clusters[target] and clusters[target].frame or clusters[1].buttons[target])
	panel.Target:SetText(name .. "    /    Move with D-pad    /    Step " .. step)
	panel.Undo:SetEnabled(previous ~= nil)
end
local function undo() if previous then restore(previous) previous = nil anchor() ns.RefreshCrossbar() end end
local function editKey(panel, key)
	if locked or InCombatLockdown() then return end
	panel:SetPropagateKeyboardInput(ns.PopupAnswering())
	if ns.popupVisible then return end
	if directions[key] and IsGamePadCursorControlEnabled() then cursor = true SetGamePadCursorControl(false) end
	if IsGamePadCursorControlEnabled() and (key == GetCVar("GamePadCursorLeftClick") or key == GetCVar("GamePadCursorRightClick")) then return end
	if ns.MenuKey(key) or LeanPadMenu:IsShown() then return end
	local d, set = directions[key], type(target) == "number" and clusters[target]
	if key == "PAD1" then return ns.PadClick(panel.Done)
	elseif key == "PAD2" then return ns.PadClick(panel.Cancel)
	elseif key == "PAD3" then step = step == 1 and 8 or 1
	elseif key == "PAD4" then undo()
	elseif key == "PADBACK" or key == "PADFORWARD" then return ns.PadClick(key == "PADBACK" and panel.View or panel.Space)
	elseif set and (key == "PADLTRIGGER" or key == "PADRTRIGGER") then
		set.frame:GetScript("OnMouseWheel")(set.frame, key == "PADLTRIGGER" and -1 or 1)
	elseif d and target == 0 then
		local a, _, b, x, y = bar:GetPoint(1)
		checkpoint()
		ns.db[pointKey()] = { a, b, x + d[1] * step, y + d[2] * step }
		anchor()
	elseif d then
		local p = set and clusterPoint(target) or socketPoint(target)
		remember(set and "clusterPoints" or "socketPoints", target, { p[1] + d[1] * step, p[2] + d[2] * step })
	end
	placement(panel, key == "PADLSHOULDER" and -1 or key == "PADRSHOULDER" and 1 or 0)
end
local function build()
	bar = CreateFrame("Frame", "LeanPadCrossbar", UIParent)
	fitBar() anchor()
	bar:SetAlpha(ns.db.crossbarAlpha or 1)
	for index = 1, #ns.CROSSBAR_CLUSTERS do clusters[index] = makeCluster(index) end
	bar:SetClampedToScreen(true)
	draggable(bar, function()
		local point, _, relativePoint, x, y = bar:GetPoint(1)
		checkpoint() bar.Outline.Undo:SetEnabled(true)
		ns.db[pointKey()] = { point, relativePoint, x, y }
	end)
	bar.Handle = ns.Panel(bar, ns.COLORS.bg, ns.COLORS.accent) bar.Handle:SetSize(280, 32) bar.Handle:SetPoint("TOP")
	local grip = ns.Text(bar.Handle, 15, ns.COLORS.accent, "CENTER") grip:SetPoint("CENTER") grip:SetText("Drag to move the whole crossbar")
	bar.Handle:Hide()
	local panel = ns.Panel(UIParent, ns.COLORS.bg, ns.COLORS.accent)
	bar.Outline = panel
	panel:SetSize(750, 152) panel:SetScale(math.min(1, UIParent:GetWidth() / 750)) panel:SetPoint("TOP", 0, -8) panel:SetFrameStrata("DIALOG")
	ns.MovablePanel(panel)
	panel.Hint = ns.Label(panel, 14, ns.COLORS.text, nil, "TOPLEFT", 16, -14)
	panel.Target = ns.Label(panel, 16, ns.COLORS.accent, nil, "TOPLEFT", 16, -42)
	panel.Undo = ns.Button(panel, "Undo", 96, undo) panel.Undo:SetPoint("TOPRIGHT", -16, -34)
	panel.Keys = ns.Label(panel, 14, ns.COLORS.text, nil, "TOPLEFT", 16, -78)
	panel.Marker = ns.Panel(panel, { 0, 0, 0, 0 }, ns.COLORS.accent)
	panel:SetScript("OnGamePadButtonDown", editKey) panel.Placement = placement
	local function current() return ns.db.crossbarStyle or "active" end
	panel.View = ns.Dropdown(panel, 186, function() return ns.LabelOf(ns.CrossbarViews, current()) end, function(root)
		ns.Radios(root, ns.CrossbarViews, current, ns.SetCrossbarStyle)
	end)
	panel.View:SetPoint("BOTTOMLEFT", 16, 16)
	local function space(pitch)
		checkpoint()
		if pitch then ns.db.diamondPitch = pitch end
		ns.db[field("socketPoints")] = nil
		ns.RefreshCrossbar()
	end
	panel.Space = ns.Button(panel, "Spacing", 172, function(self)
		GameTooltip:Hide()
		ns.ContextMenu(self, function(_, root)
			if not style().inner then return root:CreateButton("Restore button positions", function() space() end) end
			root:CreateTitle("Replace custom positions in both diamonds")
			ns.Radios(root, widths, function() return ns.db.diamondPitch or 64 end, space)
		end)
	end, false, "Restore button positions without moving or resizing sets. Diamond views also offer three widths.")
	panel.Space:SetPoint("LEFT", panel.View, "RIGHT", 12, 0)
	local reset = ns.Button(panel, "Reset placement", 140, function()
		checkpoint()
		ns.db[pointKey()] = nil
		if style().inner then ns.db.diamondPitch = nil end
		for _, name in ipairs({ "clusterPoints", "clusterScales", "socketPoints" }) do ns.db[field(name)] = nil end
		anchor()
		ns.RefreshCrossbar()
	end)
	reset:SetPoint("LEFT", panel.Space, "RIGHT", 8, 0)
	panel.Cancel = ns.Button(panel, CANCEL, 88, function()
		local resume = guided
		restore(before)
		ns.ApplyCrossbarSettings()
		if resume then ns.OpenGuide(true) end
	end)
	panel.Cancel:SetPoint("LEFT", reset, "RIGHT", 8, 0)
	panel.Done = ns.Button(panel, "Done", 96, function() local resume = guided ns.SetCrossbarLocked(true) if resume then ns.OpenGuide(true) end end, true)
	panel.Done:SetPoint("LEFT", panel.Cancel, "RIGHT", 8, 0)
	bar.Outline:Hide()
	applyMouse()
	if InCombatLockdown() then EventUtil.RegisterOnceFrameEventAndCallback("PLAYER_REGEN_ENABLED", function() fitBar() listen() end)
	else listen() end
	-- Listen only while shown, so a hidden crossbar costs nothing.
	bar:SetScript("OnShow", function()
		for _, event in ipairs(LAYOUT_EVENTS) do bar:RegisterEvent(event) end
		for event in pairs(STATE_EVENTS) do bar:RegisterEvent(event) end
		ns.RefreshCrossbar()
		-- First shown during login, when Blizzard may not have pointed its main bar buttons at slots yet.
		RunNextFrame(ns.RefreshCrossbar)
	end)
	bar:SetScript("OnHide", function() bar:UnregisterAllEvents() syncTwins() end)
	bar:SetScript("OnEvent", onEvent) bar:Hide()
end
function ns.SetCrossbarShown(shown)
	if not shown and not locked then ns.SetCrossbarLocked(true) end
	if locked then before = nil end
	ns.db.crossbar = shown
	if not bar then build() end
	bar:SetShown(shown)
end
function ns.SetCrossbarStyle(style)
	if locked then before = nil end
	previous, target = nil, 0
	ns.db.crossbarStyle = style
	if bar then fitBar() anchor() bar.Outline.View:Refresh() end
	if bar and bar:IsShown() then ns.RefreshCrossbar() end
end
function ns.SetCrossbarScale(scale) ns.db.crossbarScale = scale if bar then fitBar() syncTwins() end end
function ns.SetCrossbarOpacity(alpha) ns.db.crossbarAlpha = alpha if bar then bar:SetAlpha(alpha) end end
function ns.EditCrossbar(fromGuide)
	if ns.ConversationOpen() then return end
	if InCombatLockdown() then return ns.Warn("edit the crossbar after combat.") end
	if ns.window then ns.window:Hide() end
	ns.SetCrossbarLocked(false)
	guided = fromGuide == true
end
function ns.SetCrossbarLocked(lock, interrupted)
	if lock == locked then return end
	-- A paused edit owns its original snapshot until Done, Cancel or a different layout takes over.
	local resuming = not lock and before
	if lock then
		if moving then moving:GetScript("OnDragStop")(moving) end
		if not interrupted or not (changed or before.crossbar == false or before.crossbarStyle ~= ns.db.crossbarStyle) then before = nil end
	elseif not before then
		before, previous, target, step, changed = CopyTable(layoutValues()), nil, 0, 8, false
	end
	locked, guided = lock, nil
	if not locked then ns.SetCrossbarShown(true) end
	if lock then LeanPadMenu:Hide() end
	if lock and cursor and not InCombatLockdown() then SetGamePadCursorControl(true) end
	cursor = nil
	bar:EnableMouse(not locked)
	bar.Handle:SetShown(not locked)
	bar.Outline:SetShown(not locked) bar.Outline.View:Refresh()
	if not lock then
		bar.Outline.Hint:SetText(resuming and "Placement resumed. Done keeps your changes. Cancel restores the layout you started with."
			or "Drag a set or button to move it. Scroll to resize a set. Hold Shift to skip snapping.")
		bar.Outline:EnableGamePadButton(true) bar.Outline:SetPropagateKeyboardInput(false)
		local function k(key) return ns.GlyphAtlas(key) and ns.Glyphed(key, "", 18) or ns.KeyName(key) end
		bar.Outline.Keys:SetText(("Shoulders select    Triggers resize set    %s Step    %s Undo    %s View    %s Spacing    %s Done    %s Cancel"):format(k("PAD3"), k("PAD4"), k("PADBACK"), k("PADFORWARD"), k("PAD1"), k("PAD2")))
		ns.RefreshCrossbar()
	end
	ns.RefreshOptions()
	applyMouse() syncTwins()
end
function ns.SetCrossbarEmpty(on) ns.db.crossbarEmpty = on if bar and bar:IsShown() then ns.RefreshCrossbar() end end
function ns.SetCrossbarMouse(on) ns.db.crossbarMouse = on if bar then applyMouse() ns.RefreshCrossbar() end end
function ns.CrossbarLocked() return locked end
function ns.PlacementPaused() return locked and before ~= nil end
-- Reads every crossbar setting again, once a profile switch has replaced them.
function ns.ApplyCrossbarSettings()
	if moving then moving:StopMovingOrSizing() moving = nil end
	ns.SetCrossbarLocked(true)
	ns.SetCrossbarShown(ns.db.crossbar ~= false)
	anchor() fitBar()
	bar:SetAlpha(ns.db.crossbarAlpha or 1)
	applyMouse() ns.RefreshCrossbar()
end
-- Blizzard's Edit Mode unlocks the crossbar too, so it moves along with the rest of the HUD.
EventRegistry:RegisterCallback("EditMode.Enter", function() if ns.db.crossbar ~= false then ns.EditCrossbar() end end)
EventRegistry:RegisterCallback("EditMode.Exit", function() ns.SetCrossbarLocked(true, true) end)
EventUtil.RegisterOnceFrameEventAndCallback("PLAYER_ENTERING_WORLD", function() ns.SetCrossbarShown(ns.db.crossbar ~= false) end)
