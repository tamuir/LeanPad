local wow = require("spec.wow")

-- Generic gamepad key names from Blizzard_SharedXML/SharedConstants.lua, build 12.1.5 (70448).
local PAD_KEYS = {}
for key in ([[PADDUP PADDRIGHT PADDDOWN PADDLEFT PAD1 PAD2 PAD3 PAD4 PAD5 PAD6 PADLSTICK PADRSTICK
	PADLSHOULDER PADRSHOULDER PADLTRIGGER PADRTRIGGER PADLSTICKUP PADLSTICKRIGHT PADLSTICKDOWN PADLSTICKLEFT
	PADRSTICKUP PADRSTICKRIGHT PADRSTICKDOWN PADRSTICKLEFT PADPADDLE1 PADPADDLE2 PADPADDLE3 PADPADDLE4
	PADFORWARD PADBACK PADSYSTEM PADSOCIAL]]):gmatch("%S+") do
	PAD_KEYS[key] = true
end

-- Binding commands LeanPad uses, as defined in Blizzard_FrameXML/Bindings_Standard.xml, build 12.1.5 (70448), plus LeanPad's own Bindings.xml.
local COMMANDS = {}
for command in ([[JUMP INTERACTTARGET TARGETNEARESTENEMY TARGETPREVIOUSENEMY TOGGLEAUTORUN OPENALLBAGS
	TOGGLEGAMEMENU TOGGLEWORLDMAP TOGGLECHARACTER0 TOGGLESPELLBOOK TOGGLETALENTS TOGGLEQUESTLOG TOGGLECOLLECTIONS
	LEANPAD_TOGGLE_CURSOR]]):gmatch("%S+") do
	COMMANDS[command] = true
end
for i = 1, 12 do
	COMMANDS["ACTIONBUTTON" .. i] = true
	for bar = 1, 7 do COMMANDS["MULTIACTIONBAR" .. bar .. "BUTTON" .. i] = true end
end

local MODIFIER_PREFIXES = { [""] = true, ["SHIFT-"] = true, ["CTRL-"] = true, ["CTRL-SHIFT-"] = true }

local function count(t)
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	return n
end

describe("Setup", function()
	local ns, w
	before_each(function() ns, w = wow.boot(nil) end)
	after_each(wow.restore)

	describe("preset", function()
		it("uses only real pad keys, modifier prefixes and binding commands", function()
			for key, action in pairs(ns.BINDINGS) do
				local prefix, button = key:match("^(.-)(PAD.*)$")
				assert.is_truthy(button, key)
				assert.is_true(MODIFIER_PREFIXES[prefix], "modifier prefix of " .. key)
				assert.is_true(PAD_KEYS[button], "pad key " .. key)
				assert.is_true(action == "" or COMMANDS[action], "command " .. action)
			end
		end)

		it("sets the standard pad controls on all four layers and reserves both triggers", function()
			assert.equal(16 + 3 * 14, count(ns.BINDINGS))
			assert.equal("", ns.BINDINGS.PADLTRIGGER)
			assert.equal("", ns.BINDINGS.PADRTRIGGER)
			for prefix in pairs(MODIFIER_PREFIXES) do
				assert.is_truthy(ns.BINDINGS[prefix .. "PADFORWARD"])
				assert.is_truthy(ns.BINDINGS[prefix .. "PADBACK"])
			end
		end)

		it("maps each trigger layer onto all 12 slots of its own bar", function()
			local cross = { "PADDUP", "PADDRIGHT", "PADDDOWN", "PADDLEFT", "PAD4", "PAD2", "PAD1", "PAD3", "PADLSHOULDER", "PADRSHOULDER", "PADLSTICK", "PADRSTICK" }
			local layers = { ["SHIFT-"] = 1, ["CTRL-"] = 2, ["CTRL-SHIFT-"] = 3 }
			for prefix, bar in pairs(layers) do
				for slot, key in ipairs(cross) do
					assert.equal(("MULTIACTIONBAR%dBUTTON%d"):format(bar, slot), ns.BINDINGS[prefix .. key])
				end
			end
		end)

		it("makes the triggers Shift and Ctrl and keeps cursor clicks off them", function()
			assert.equal("1", ns.CVARS.GamePadEnable)
			assert.equal("PADLTRIGGER", ns.CVARS.GamePadEmulateShift)
			assert.equal("PADRTRIGGER", ns.CVARS.GamePadEmulateCtrl)
			for _, cvar in ipairs({ "GamePadCursorLeftClick", "GamePadCursorRightClick" }) do
				assert.not_equal(ns.CVARS.GamePadEmulateShift, ns.CVARS[cvar])
				assert.not_equal(ns.CVARS.GamePadEmulateCtrl, ns.CVARS[cvar])
			end
		end)

		it("turns on gamepad soft targeting for enemies, friends and interact", function()
			for _, cvar in ipairs({ "SoftTargetEnemy", "SoftTargetFriend", "SoftTargetInteract" }) do
				assert.equal("1", ns.CVARS[cvar])
			end
		end)
	end)

	describe("OutOfCombat", function()
		it("runs right away out of combat", function()
			local ran = 0
			ns.OutOfCombat(function() ran = ran + 1 end)
			assert.equal(1, ran)
			wow.fire("PLAYER_REGEN_ENABLED")
			assert.equal(1, ran)
		end)

		it("waits for PLAYER_REGEN_ENABLED in combat", function()
			local ran = 0
			w.combat = true
			ns.OutOfCombat(function() ran = ran + 1 end)
			assert.equal(0, ran)
			assert.same({ "LeanPad: will apply when combat ends." }, w.printed)
			w.combat = false
			wow.fire("PLAYER_REGEN_ENABLED")
			assert.equal(1, ran)
		end)
	end)

	describe("Apply", function()
		it("writes every CVar and binding and saves the current binding set", function()
			w.bindingSet = Enum.BindingSet.Character
			w.bindings.PADRTRIGGER = "ACTIONBUTTON2" -- a leftover the preset must clear
			ns.Apply()
			for cvar, value in pairs(ns.CVARS) do assert.equal(value, w.cvars[cvar]) end
			for key, action in pairs(ns.BINDINGS) do assert.equal(action ~= "" and action or nil, w.bindings[key]) end
			assert.is_nil(w.bindings.PADRTRIGGER)
			assert.same({ Enum.BindingSet.Character }, w.saved)
			assert.matches("controller set up", w.printed[1])
		end)

		it("backs up the controller CVars and every pad binding on any modifier, but no keyboard key", function()
			w.cvars.GamePadEmulateCtrl = "PADLSHOULDER"
			w.bindings = { PAD1 = "JUMP", ["ALT-PADPADDLE1"] = "SOME_ADDON_COMMAND", SPACE = "JUMP", ["SHIFT--"] = "ACTIONBUTTON1", NUMPAD1 = "JUMP" }
			ns.Apply()
			assert.equal("PADLSHOULDER", ns.db.backup.cvars.GamePadEmulateCtrl)
			assert.same({ PAD1 = "JUMP", ["ALT-PADPADDLE1"] = "SOME_ADDON_COMMAND" }, ns.db.backup.bindings)
			assert.is_true(ns.db.backup.all)
			assert.same(ns.db.backup, ns.db.undo)
		end)

		it("starts over: pad bindings outside the preset are cleared, keyboard keys are kept", function()
			w.bindings = { ["ALT-PADPADDLE1"] = "SOME_ADDON_COMMAND", SPACE = "JUMP" }
			ns.Apply()
			assert.is_nil(w.bindings["ALT-PADPADDLE1"])
			assert.equal("JUMP", w.bindings.SPACE)
		end)

		it("keeps the first backup when run again, and the layout it replaced for Undo reset", function()
			w.bindings.PAD1 = "SOME_ADDON_COMMAND"
			ns.Apply()
			w.bindings["ALT-PADPADDLE1"] = "SOME_ADDON_COMMAND" -- the player's own change
			ns.Apply()
			assert.equal("SOME_ADDON_COMMAND", ns.db.backup.bindings.PAD1)
			assert.equal("JUMP", ns.db.undo.bindings.PAD1)
			assert.equal("SOME_ADDON_COMMAND", ns.db.undo.bindings["ALT-PADPADDLE1"])
		end)
	end)

	describe("UndoReset", function()
		it("says so when there is no reset to undo", function()
			ns.UndoReset()
			assert.same({ "LeanPad: no reset to undo." }, w.printed)
			assert.same({}, w.saved)
		end)

		it("puts back the layout the last reset replaced, keeping the pre-LeanPad backup", function()
			ns.Apply()
			w.bindings.PAD1 = "SOME_ADDON_COMMAND"
			w.cvars.GamePadEmulateCtrl = "PADLSHOULDER"
			ns.Apply()
			ns.UndoReset()
			assert.equal("SOME_ADDON_COMMAND", w.bindings.PAD1)
			assert.equal("PADLSHOULDER", w.cvars.GamePadEmulateCtrl)
			assert.is_nil(ns.db.undo)
			assert.is_table(ns.db.backup)
			assert.matches("before the last reset", w.printed[#w.printed])
		end)
	end)

	describe("Restore", function()
		it("says so when there is nothing to restore", function()
			ns.Restore()
			assert.same({ "LeanPad: nothing to restore." }, w.printed)
			assert.same({}, w.saved)
		end)

		it("puts back CVars and bindings, unbinding keys that were free, then drops the backup", function()
			w.cvars.GamePadEnable = "0"
			w.bindings.PAD1 = "SOME_ADDON_COMMAND"
			ns.Apply()
			ns.Restore()
			assert.equal("0", w.cvars.GamePadEnable)
			assert.equal("SOME_ADDON_COMMAND", w.bindings.PAD1)
			assert.is_nil(w.bindings["SHIFT-PADDUP"])
			assert.is_nil(ns.db.backup)
			assert.is_nil(ns.db.undo)
			assert.same({ Enum.BindingSet.Account, Enum.BindingSet.Account }, w.saved)
			assert.matches("restored", w.printed[2])
		end)

		it("leaves pad keys an old backup never held, since old setups never touched them", function()
			ns.db.backup = { cvars = {}, bindings = { PAD1 = "SOME_ADDON_COMMAND" } }
			w.bindings["ALT-PADPADDLE1"] = "JUMP"
			ns.Restore()
			assert.equal("SOME_ADDON_COMMAND", w.bindings.PAD1)
			assert.equal("JUMP", w.bindings["ALT-PADPADDLE1"])
		end)
	end)

	describe("existing layout", function()
		local dialog
		before_each(function()
			dialog = StaticPopupDialogs.LEANPAD_SETUP_EXISTING
			w.cvars = { GamePadEnable = "0", GamePadEmulateShift = "PADLSHOULDER", GamePadEmulateCtrl = "PADLTRIGGER" }
			w.bindings = { PAD1 = "JUMP", ["CTRL-PAD1"] = "SOME_ADDON_COMMAND" }
		end)

		it("offers to keep even bindings outside the preset that clearPad would remove", function()
			assert.is_true(ns.HasPadLayout())
			w.bindings = { PADSYSTEM = "JUMP" }
			assert.is_true(ns.HasPadLayout())
		end)

		it("offers Keep, Cancel and Use LeanPad layout, keep first", function()
			assert.equal("Keep my layout", dialog.button1)
			assert.equal(CANCEL, dialog.button2)
			assert.equal("Use LeanPad layout", dialog.button3)
			assert.equal(0, dialog.timeout)
			assert.is_true(dialog.whileDead)
			assert.is_true(dialog.hideOnEscape)
		end)

		it("keeping only turns the gamepad on and leaves modifiers and bindings alone", function()
			dialog.OnAccept()
			assert.same({ GamePadEnable = "1", GamePadEmulateShift = "PADLSHOULDER", GamePadEmulateCtrl = "PADLTRIGGER" }, w.cvars)
			assert.same({ PAD1 = "JUMP", ["CTRL-PAD1"] = "SOME_ADDON_COMMAND" }, w.bindings)
			assert.same({}, w.saved)
			assert.is_nil(ns.db.backup)
			assert.matches("layout is unchanged", w.printed[1])
		end)

		it("keeping waits for combat to end", function()
			w.combat = true
			dialog.OnAccept()
			assert.equal("0", w.cvars.GamePadEnable)
			w.combat = false
			wow.fire("PLAYER_REGEN_ENABLED")
			assert.equal("1", w.cvars.GamePadEnable)
		end)

		it("switching applies the preset and backs up the player's layout", function()
			dialog.OnAlt()
			assert.equal("PADRTRIGGER", w.cvars.GamePadEmulateCtrl)
			assert.equal("MULTIACTIONBAR2BUTTON7", w.bindings["CTRL-PAD1"])
			assert.equal("SOME_ADDON_COMMAND", ns.db.backup.bindings["CTRL-PAD1"])
			assert.equal("PADLSHOULDER", ns.db.backup.cvars.GamePadEmulateShift)
		end)
	end)

	describe("setup prompt", function()
		it("is a confirm dialog that applies on accept", function()
			local dialog = StaticPopupDialogs.LEANPAD_SETUP
			assert.equal("Use defaults", dialog.button1)
			assert.equal(CANCEL, dialog.button2)
			assert.equal(0, dialog.timeout)
			assert.is_true(dialog.whileDead)
			assert.is_true(dialog.hideOnEscape)
			dialog.OnAccept()
			assert.equal("PADRTRIGGER", w.cvars.GamePadEmulateCtrl)
		end)

		it("defers accepting until combat ends", function()
			w.combat = true
			StaticPopupDialogs.LEANPAD_SETUP.OnAccept()
			assert.is_nil(w.cvars.GamePadEnable)
			w.combat = false
			wow.fire("PLAYER_REGEN_ENABLED")
			assert.equal("1", w.cvars.GamePadEnable)
		end)

		it("shows once on the first login", function()
			wow.fire("PLAYER_ENTERING_WORLD")
			assert.same({ "LEANPAD_SETUP" }, w.popups)
			assert.is_true(ns.db.prompted)
		end)

		it("offers to keep a layout the player already has", function()
			w.bindings["SHIFT-PAD1"] = "INTERACTTARGET"
			wow.fire("PLAYER_ENTERING_WORLD")
			assert.same({ "LEANPAD_SETUP_EXISTING" }, w.popups)
		end)

		it("does not show again in a later session", function()
			ns, w = wow.boot({ prompted = true })
			wow.fire("PLAYER_ENTERING_WORLD")
			assert.same({}, w.popups)
		end)
	end)

	describe("bar addon overrides", function()
		-- The frame that listens for bindings loading and changing, and nothing else.
		local function claimer()
			for _, widget in ipairs(w.widgets) do
				local events = rawget(widget, "events")
				if events and events.UPDATE_BINDINGS and count(events) == 2 then return widget end
			end
		end

		before_each(function()
			w.bindings = { ["SHIFT-PAD1"] = "MULTIACTIONBAR1BUTTON1", ["1"] = "MULTIACTIONBAR1BUTTON1", PAD3 = "ACTIONBUTTON1", PAD1 = "JUMP" }
		end)

		it("gives pad keys on Bars 2-8 their own binding back, ahead of other addons' overrides", function()
			claimer():Fire("OnEvent", "UPDATE_BINDINGS")
			assert.same({ "SHIFT-PAD1" }, (function()
				local keys = {}
				for key in pairs(w.overrides) do table.insert(keys, key) end
				return keys
			end)())
			local override = w.overrides["SHIFT-PAD1"]
			assert.equal("MULTIACTIONBAR1BUTTON1", override.action)
			assert.is_true(override.priority)
		end)

		it("drops an override once the key is bound elsewhere", function()
			claimer():Fire("OnEvent", "UPDATE_BINDINGS")
			w.bindings["SHIFT-PAD1"] = "JUMP"
			claimer():Fire("OnEvent", "UPDATE_BINDINGS")
			assert.is_nil(next(w.overrides))
		end)

		it("waits for combat to end", function()
			w.combat = true
			claimer():Fire("OnEvent", "UPDATE_BINDINGS")
			assert.is_nil(next(w.overrides))
			w.combat = false
			wow.fire("PLAYER_REGEN_ENABLED")
			assert.equal("MULTIACTIONBAR1BUTTON1", w.overrides["SHIFT-PAD1"].action)
		end)

		describe("changes from outside LeanPad", function()
			local function bindingsUpdate()
				claimer():Fire("OnEvent", "UPDATE_BINDINGS")
				wow.nextFrame()
			end

			-- The bindings as they finish loading are LeanPad's starting point.
			local function loaded() claimer():Fire("OnEvent", "BINDINGS_LOADED") end

			it("says nothing while the saved bindings are still loading, and starts from them once they have", function()
				local saved = w.bindings
				w.bindings = {} -- as GetBinding lists them while the UI loads: no keys at all
				bindingsUpdate()
				loaded()
				w.bindings = saved
				wow.nextFrame()
				assert.same({}, w.popups)
				w.bindings.PAD1 = nil
				loaded() -- a second load, such as a switch of binding set, is a change like any other
				wow.nextFrame()
				assert.same({ "LEANPAD_CHANGED" }, w.popups)
			end)

			it("starts from the first bindings to show when none were listed at load, rather than offer to put nothing back", function()
				local saved = w.bindings
				w.bindings = {}
				loaded()
				wow.nextFrame()
				w.bindings = saved -- as when the controller connects after login
				bindingsUpdate()
				assert.same({}, w.popups)
				w.bindings.PAD1 = nil
				bindingsUpdate()
				assert.same({ "LEANPAD_CHANGED" }, w.popups)
			end)

			describe("once loaded", function()
			before_each(function()
				loaded()
				wow.nextFrame()
			end)

			it("says so, and puts LeanPad's layout back on request", function()
				assert.same({}, w.popups)
				w.bindings.PAD1, w.bindings.PAD2 = nil, "SOME_ADDON_COMMAND"
				bindingsUpdate()
				assert.same({ "LEANPAD_CHANGED" }, w.popups)
				assert.same({ "LeanPad: controller bindings changed outside LeanPad. PAD1: JUMP -> nothing, PAD2: nothing -> SOME_ADDON_COMMAND" }, w.printed)
				local dialog = StaticPopupDialogs.LEANPAD_CHANGED
				assert.is_nil(dialog.hideOnEscape)
				dialog.OnAccept()
				assert.equal("JUMP", w.bindings.PAD1)
				assert.is_nil(w.bindings.PAD2)
				bindingsUpdate()
				assert.same({ "LEANPAD_CHANGED" }, w.popups)
			end)

			it("keeps the new bindings when the player chooses them, and asks no more", function()
				w.bindings.PAD1 = nil
				bindingsUpdate()
				StaticPopupDialogs.LEANPAD_CHANGED.OnCancel()
				bindingsUpdate()
				assert.is_nil(w.bindings.PAD1)
				assert.same({ "LEANPAD_CHANGED" }, w.popups)
			end)

			it("says nothing as the controller disconnects and connects again", function()
				w.padGone = true
				bindingsUpdate()
				w.bindings.PAD1 = nil -- a real change still shows
				bindingsUpdate()
				assert.same({ "LeanPad: controller bindings changed outside LeanPad. PAD1: JUMP -> nothing" }, w.printed)
				w.bindings.PAD1, w.padGone = "JUMP", nil
				bindingsUpdate()
				assert.same({ "LEANPAD_CHANGED" }, w.popups)
			end)

			it("takes no keys listed at all as the client not listing them", function()
				local saved = w.bindings
				w.bindings = {}
				bindingsUpdate()
				w.bindings = saved
				bindingsUpdate()
				assert.same({}, w.popups)
			end)

			it("stays quiet about LeanPad's own changes", function()
				ns.Apply()
				bindingsUpdate()
				assert.same({}, w.popups)
			end)
			end)
		end)
	end)
end)
