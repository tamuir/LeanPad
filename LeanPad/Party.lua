local _, ns = ...
-- Native bindings work in combat. Only pass unit names to SetText, as they can be secret.
local COMMANDS = { "TARGETPARTYMEMBER1", "TARGETPARTYMEMBER2", "TARGETPARTYMEMBER3", "TARGETPARTYMEMBER4", "TARGETSELF" }
-- Up, right, down, left, then the press that is the player: the right stick and its click, or the D-pad and A.
local STYLES = {
	ring = { "PADRSTICKUP", "PADRSTICKRIGHT", "PADRSTICKDOWN", "PADRSTICKLEFT", "PADRSTICK" },
	dpad = { "PADDUP", "PADDRIGHT", "PADDDOWN", "PADDLEFT", "PAD1" },
}
local UNITS = { "party1", "party2", "party3", "party4", "player" }
-- Each name's place around the ring's centre: its own point, the ring's point, then the offset.
local PLACES = { { "BOTTOM", "TOP", 0, 6 }, { "LEFT", "RIGHT", 6, 0 }, { "TOP", "BOTTOM", 0, -6 }, { "RIGHT", "LEFT", -6, 0 }, { "CENTER", "CENTER", 0, 0 } }
-- Check all five keys before touching the current preset.
function ns.SetupParty(style)
	local keys = STYLES[style]
	if not keys and style ~= "off" then return print("LeanPad: type /lp party ring, /lp party dpad or /lp party off.") end
	ns.OutOfCombat(function()
		if keys and ns.LayerButtonKey("GamePadEmulateAlt") == "none" then return ns.Warn("choose Layer 3 in Settings > Device before enabling party targeting.") end
		for i, key in ipairs(keys or {}) do
			local action = GetBindingAction("ALT-" .. key)
			if action ~= "" and action ~= COMMANDS[i] then return ns.Warn("Layer 3 + " .. ns.KeyName(key) .. " is already bound. Clear it or choose another party preset.") end
		end
		for _, old in pairs(STYLES) do
			for i, key in ipairs(old) do if GetBindingAction("ALT-" .. key) == COMMANDS[i] then ns.BindKey("ALT-" .. key, "") end end
		end
		for i, key in ipairs(keys or {}) do ns.BindKey("ALT-" .. key, COMMANDS[i]) end
		if style == "ring" then SetCVar("GamePadStickAxisButtons", "1") end
		ns.SaveBindings()
		if not keys then return print("LeanPad: party targeting is off.") end
		print(("LeanPad: party targeting is on the %s. Hold the Layer 3 button and press a direction."):format(style == "ring" and "right stick" or "D-pad"))
	end)
end
-- The style bound now, read from the bindings so the settings page and the ring follow whatever set them.
function ns.PartyStyle()
	for style, keys in pairs(STYLES) do
		local complete = true
		for i, key in ipairs(keys) do if GetBindingAction("ALT-" .. key) ~= COMMANDS[i] then complete = false end end
		if complete then return style end
	end
	return "off"
end
local ring, faces = nil, { "PAD4", "PAD2", "PAD1", "PAD3" }
local function build()
	ring = CreateFrame("Frame", "LeanPadPartyRing", UIParent) ring:SetSize(110, 110) ring:SetPoint("CENTER")
	ring:SetFrameStrata("HIGH") ring.names = {}
	for i, place in ipairs(PLACES) do
		local name = ns.Panel(ring, ns.COLORS.bg, i == 5 and ns.COLORS.edge or ns.COLORS.accent) name:SetSize(140, 26)
		name:SetPoint(place[1], ring, place[2], place[3], place[4])
		name.Text = ns.Label(name, 15, ns.COLORS.text, "CENTER", "LEFT", 6, 0)
		name.Text:SetPoint("RIGHT", -6, 0) name.Text:SetWordWrap(false)
		ring.names[i] = name
	end
end
-- The button that fires a command on the held layer, without the layer's modifiers; nil when none does.
local function heldKey(command, prefix)
	for _, key in ipairs({ GetBindingKey(command) }) do
		local rest = key:sub(1, #prefix) == prefix and key:sub(#prefix + 1)
		if rest and not rest:find("-", 1, true) then return rest end
	end
end
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("MODIFIER_STATE_CHANGED") watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
watcher:RegisterEvent("GAME_PAD_DISCONNECTED")
watcher:SetScript("OnEvent", function(_, event)
	local prefix, keys = event == "GAME_PAD_DISCONNECTED" and "" or ns.HeldPrefix(), {}
	if prefix ~= "" and IsInGroup() then for i, command in ipairs(COMMANDS) do keys[i] = heldKey(command, prefix) end end
	local wheel = not next(keys) and ns.db and ns.db.utilityLayer == prefix and not InCombatLockdown() and not (ns.window and ns.window:IsShown())
	local trigger = wheel and ns.LayerButtonKey(prefix == "SHIFT-" and "GamePadEmulateShift" or "GamePadEmulateCtrl")
	if not next(keys) and (not trigger or trigger == "none") then if ring then ring:Hide() end return end
	if not ring then build() end
	for i, name in ipairs(ring.names) do
		local key = wheel and faces[i] or keys[i]
		local shown = wheel or key ~= nil and UnitExists(UNITS[i])
		name:SetShown(shown) name:SetWidth(wheel and i < 5 and 194 or 140)
		if wheel then
			local label = key and (ns.ActionInfo(prefix .. key) or NOT_BOUND) or ns.KeyName(trigger)
			name.Text:SetText(key and ns.Glyphed(key, (ns.GlyphAtlas(key) and "" or ns.KeyName(key) .. "   ") .. label, 18) or label)
		elseif shown then name.Text:SetText(ns.Glyphed(key, (UnitName(UNITS[i])), 18)) end
	end
	ring:Show()
end)
