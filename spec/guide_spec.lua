local wow = require("spec.wow")

describe("Guided setup", function()
	local ns, w
	before_each(function() ns, w = wow.boot() end)
	after_each(wow.restore)

	local function click(label)
		for _, widget in ipairs(w.widgets) do
			if widget.kind == "Button" and widget.parent == ns.window.Guide and widget.text == label then return widget:Fire("OnClick") end
		end
		error("Missing button " .. label)
	end

	it("resumes interrupted crossbar editing from setup and returns after cancel", function()
		ns.OpenGuide()
		click("Edit crossbar")
		LeanPadCrossbar.Outline:Fire("OnGamePadButtonDown", "PADDUP")
		wow.trigger("EditMode.Exit")
		ns.OpenGuide()
		assert.matches("restore", ns.window.Guide.Placement.text)
		click("Resume placement")
		LeanPadCrossbar.Outline.Cancel:Fire("OnClick")
		assert.is_true(ns.window.Guide:IsShown())
		assert.equal("Edit crossbar", ns.window.Guide.Edit.text)
		assert.is_nil(ns.db["crossbarPoint.active"])
	end)

	it("separates a returning player's unidentified spell from genuinely empty slots", function()
		w.bindings = { PAD3 = "ACTIONBUTTON1", PAD2 = "ACTIONBUTTON2" }
		w.actions[1] = { kind = "spell", id = 205385 }
		C_Spell.GetSpellName = function() return nil end
		ns.OpenGuide()
		assert.matches("1 empty", ns.window.Guide.Map[1][4].text)
		assert.matches("1 unknown", ns.window.Guide.Map[1][4].text)
		click("Assign actions")
		ns.window:Fire("OnGamePadButtonDown", "PAD3")
		assert.matches("Unknown spell", ns.window.Editor.Strip.Name.text)
		assert.matches("spellbook", ns.window.Editor.Strip.Note.text)
		assert.equal(205385, w.actions[1].id)
	end)

	it("reviews the Priest's old bindings, prioritising unknown spells without applying a preset", function()
		ns.db.playstyle, ns.db.padStyle = "tank", "playstation"
		w.specID, w.specList[1] = 258, { 258, "Shadow" }
		w.cvars.GamePadEmulateShift, w.cvars.GamePadEmulateCtrl = "PADLSHOULDER", "PADLTRIGGER"
		w.bindings = { PAD1 = "ACTIONBUTTON2", ["CTRL-SHIFT-PAD2"] = "ACTIONBUTTON1" }
		w.actions[1] = { kind = "spell", id = 205385 }
		C_Spell.GetSpellName = function() return nil end
		local original, cvars = CopyTable(w.bindings), CopyTable(w.cvars)
		ns.OpenGuide()
		local guide = ns.window.Guide
		assert.matches("Shadow", guide.Title.text)
		assert.matches("Tank.*Suggested.*Ranged", guide.Target.text)
		assert.matches("automatic display", guide.Input.text)
		assert.is_true(guide.Review:IsShown())
		guide.Review:Fire("OnClick")
		local entries = w.menu.root.entries
		assert.matches("Unknown spell.*L1.*L2.*Circle", entries[1].text)
		assert.matches("Empty slot.*Base", entries[2].text)
		assert.matches("Unbound", entries[3].text)
		entries[1].callback()
		assert.is_true(ns.window.Editor:IsShown())
		assert.matches("Unknown spell", ns.window.Editor.Strip.Name.text)
		assert.equal("Circle", ns.window.Editor.Strip.Key.text)
		ns.OpenGuide()
		click("Targeting settings")
		assert.is_true(ns.window.Options.Targeting:IsShown())
		assert.same(original, w.bindings)
		assert.same(cvars, w.cvars)
		assert.equal("tank", ns.db.playstyle)
		assert.same({}, w.saved)
	end)

	it("updates a character check when the spec or layout changes", function()
		ns.db.playstyle = "tank"
		ns.OpenGuide()
		local guide = ns.window.Guide
		assert.matches("No action slots bound", guide.Assign.text)
		w.role = "TANK"
		ns.window:Fire("OnEvent", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED")
		assert.equal("Tank", guide.Target.text)
		ns.db.playstyle, w.role = "auto", "HEALER"
		ns.RefreshController()
		assert.equal("Auto (Healer)", guide.Target.text)
		ns.db.playstyle, w.spec = nil, nil
		for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT" }) do
			w.bindings[key] = "ACTIONBUTTON1"
		end
		w.actions[1] = { kind = "spell", id = 1 }
		ns.window:Fire("OnEvent", "UPDATE_BINDINGS")
		assert.equal("Priest", guide.Title.text)
		assert.equal("Keep my own settings", guide.Target.text)
		assert.is_false(guide.Review:IsShown())
	end)

	it("keeps a returning character's setup findings in the guide even after login timers", function()
		ns.db.prompted, ns.db.playstyle, w.cvars.GamePadEnable = true, "tank", "1"
		wow.fire("PLAYER_ENTERING_WORLD")
		wow.nextFrame()
		w.bindings = { PAD1 = "ACTIONBUTTON1", PAD2 = "MULTIACTIONBAR1BUTTON1" }
		w.barsShown[1] = false
		w.actions[1] = { kind = "spell", id = 205385 }
		local spellName = C_Spell.GetSpellName
		C_Spell.GetSpellName = function(id) if id ~= 205385 then return spellName(id) end end
		wow.tick()
		assert.is_nil(ns.window)
		assert.same({}, w.printed)
		ns.OpenGuide()
		assert.matches("Turn on Action Bar 2", ns.window.Guide.Bars.text)
		assert.matches("1 unknown", ns.window.Guide.Map[1][4].text)
		assert.matches("Suggested", ns.window.Guide.Target.text)
		assert.same({}, w.printed)
	end)

	it("keeps chat quiet on a fresh alt with bars 3 and 4 off", function()
		ns.db.prompted, w.cvars.GamePadEnable = true, "1"
		w.bindings = { PAD1 = "MULTIACTIONBAR2BUTTON1", PAD2 = "MULTIACTIONBAR3BUTTON1" }
		w.barsShown[2], w.barsShown[3] = false, false
		wow.fire("SETTINGS_LOADED")
		wow.fire("PLAYER_ENTERING_WORLD")
		wow.nextFrame()
		wow.tick()
		assert.same({}, w.printed)
		assert.is_nil(ns.window)
		ns.OpenGuide()
		assert.matches("Turn on Action Bars 3 and 4", ns.window.Guide.Bars.text)
	end)

	it("fits all eight layers and clears unused rows when a modifier goes away", function()
		ns.Apply()
		w.cvars.GamePadEmulateAlt = "PADLSHOULDER"
		ns.OpenGuide()
		assert.is_true(ns.window.Guide:GetFrameLevel() > ns.window:GetFrameLevel() + 1)
		local rows = ns.window.Guide.Map
		for i, row in ipairs(rows) do
			assert.is_true(row[1]:IsShown())
			assert.is_not.equal("", row[2].text)
			assert.is_true(row[2].point[3] > -480)
			if i > 1 then assert.is_true(rows[i-1][2].point[3] - row[2].point[3] >= 28) end
		end
		w.cvars.GamePadEmulateAlt = "none"
		ns.RefreshController()
		assert.is_false(rows[5][1]:IsShown())
		assert.equal("", rows[8][2].text)
	end)

	it("checks the preset after acceptance and follows bar settings without reopening", function()
		w.barsShown[1], w.barsShown[3] = false, false
		StaticPopupDialogs.LEANPAD_SETUP.OnAccept()
		local frame, guide = ns.window, ns.window.Guide
		assert.is_true(guide:IsShown())
		assert.matches("No controller detected", guide.Device.text)
		assert.matches("Bars 2 and 4", guide.Bars.text)
		for i = 1, 4 do assert.matches("Bar " .. i, guide.Map[i][3].text) end
		assert.matches("empty", guide.Map[1][4].text)
		guide.OpenBars:Fire("OnClick")
		assert.same({ Settings.ACTION_BAR_CATEGORY_ID }, w.opened)
		w.barsShown[1], w.barsShown[3] = true, true
		wow.trigger("ActionBarShownSettingUpdated")
		assert.matches("Connect a controller", guide.Bars.text)
		click("Assign actions")
		assert.is_true(frame.Editor:IsShown())
		frame.Setup:Fire("OnClick")
		click("Edit crossbar")
		assert.is_false(frame:IsShown())
		LeanPadCrossbar.Outline.Done:Fire("OnClick")
		assert.is_true(frame:IsShown() and guide:IsShown())
		click("Edit crossbar")
		LeanPadCrossbar.Outline.Cancel:Fire("OnClick")
		assert.is_true(frame:IsShown() and guide:IsShown())
		click("Start practice")
		assert.is_true(frame.Editor.Shield:IsShown())
		frame:Fire("OnGamePadButtonDown", "PADFORWARD")
		assert.is_true(guide:IsShown())
		frame:Fire("OnGamePadButtonDown", "PADFORWARD")
		assert.is_false(frame:IsShown())
	end)

	it("uses actual bindings and defers to the player's bar addon", function()
		w.bindings = { PAD1 = "MULTIACTIONBAR5BUTTON3", PAD2 = "ACTIONBUTTON5" }
		w.barsShown[5] = false
		UIParent:SetSize(800, 498)
		SlashCmdList.LEANPAD("setup")
		local guide = ns.window.Guide
		assert.equal(0.75, ns.window.scale)
		ns.SetCrossbarShown(true)
		ns.SetCrossbarStyle("all")
		assert.equal(800 / 1464, LeanPadCrossbar.scale)
		assert.matches("Bars 1, 6", guide.Map[1][3].text)
		assert.matches("Bars off", ns.window.Setup.text)
		guide.Layout:Fire("OnClick")
		assert.same({ "LEANPAD_SETUP_EXISTING" }, w.popups)
		w.addons.Dominos = true
		ns.RefreshController()
		assert.matches("Dominos", guide.Bars.text)
		assert.matches("Blizzard Bars 1, 6", guide.Map[1][3].text)
		assert.is_false(guide.OpenBars:IsShown())
	end)

	it("keeps Blizzard's gamepad UI out of retail setup", function()
		ns, w = wow.bootForever()
		ns.OpenGuide()
		assert.is_false(ns.window.Guide.Layout:IsShown())
		assert.is_false(ns.window.Guide.OpenBars:IsShown())
	end)

	it("cancels a live preview across views, including an initially hidden bar", function()
		ns.db.crossbar, ns.db.clusterScales = false, { 1.2 }
		SlashCmdList.LEANPAD("edit")
		local panel = LeanPadCrossbar.Outline
		ns.db.clusterScales[1] = 1.5
		panel.View:Fire("OnClick")
		wow.entry(w.menu.root, "Layer rows").callback()
		assert.equal("rows", ns.db.crossbarStyle)
		ns.db["socketPoints.rows"] = { PAD1 = { 12, 20 } }
		panel.Cancel:Fire("OnClick")
		assert.is_true(ns.CrossbarLocked())
		assert.is_false(LeanPadCrossbar:IsShown())
		assert.same({ 1.2 }, ns.db.clusterScales)
		assert.is_nil(ns.db.crossbarStyle)
		assert.is_nil(ns.db["socketPoints.rows"])
		ns.EditCrossbar()
		panel.Done:Fire("OnClick")
		assert.is_true(LeanPadCrossbar:IsShown())
		assert.is_true(ns.CrossbarLocked())
	end)

	it("migrates a shared anchor once and cancels moves independently across views", function()
		ns.db.crossbarPoint = { "BOTTOM", "BOTTOM", 12, 74 }
		ns.SetCrossbarShown(true)
		local bar = LeanPadCrossbar
		ns.EditCrossbar()
		ns.SetCrossbarStyle("all")
		assert.equal(180, bar.point[5])
		bar:Fire("OnDragStart")
		bar.point = { "BOTTOM", UIParent, "BOTTOM", 10, 220 }
		bar:Fire("OnDragStop")
		ns.SetCrossbarStyle("active")
		assert.equal(74, bar.point[5])
		ns.SetCrossbarStyle("all")
		assert.equal(220, bar.point[5])
		bar.Outline.Cancel:Fire("OnClick")
		assert.equal(74, bar.point[5])
		assert.is_nil(ns.db["crossbarPoint.all"])
	end)

	it("keeps both backups after switching binding sets", function()
		w.bindingSet = 1
		ns.Apply()
		w.bindingSet = 2
		ns.UndoReset()
		ns.Restore()
		assert.is_table(ns.db.undo)
		assert.is_table(ns.db.backup)
		assert.equal(1, #w.saved)
	end)

	it("ends editing in combat and refuses to reopen", function()
		ns.EditCrossbar()
		w.combat = true
		LeanPadCrossbar:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
		assert.is_true(ns.CrossbarLocked())
		ns.EditCrossbar()
		assert.is_true(ns.CrossbarLocked())
	end)
end)
