local wow = require("spec.wow")

describe("Smart Binding Assistant", function()
	local ns, w
	local function row(text)
		for _, widget in ipairs(w.widgets) do
			if widget.entry and widget:IsShown() and widget.parent.parent.parent:IsShown()
				and widget.entry.text and widget.entry.text:find(text, 1, true) then return widget end
		end
		error("No visible row containing " .. text)
	end
	local function click(text) row(text):Fire("OnClick") end
	local function panel(text) return row(text).parent.parent.parent end
	local function press(...)
		for _, key in ipairs({ ... }) do ns.window:Fire("OnGamePadButtonDown", key) end
	end
	local function location()
		local d = LeanPadMenu.desk
		return table.concat({ d.name.text, d.layer.text, "+", d.button.text, d.place.text }, " ")
	end
	local function book()
		w.spellBook[1].spellID, w.spellBook[3].spellID = 642, 20271
		w.spellBook[2] = { name = "Travel", itemType = 1, actionID = 99 }
	end
	before_each(function()
		ns, w = wow.boot()
		ns.Apply()
		book()
		w.bindings = { PAD3 = "ACTIONBUTTON1", PADDUP = "ACTIONBUTTON2", ["SHIFT-PAD2"] = "ACTIONBUTTON3",
			["CTRL-SHIFT-PADDLEFT"] = "ACTIONBUTTON4", PAD1 = "JUMP", PADLTRIGGER = "ACTIONBUTTON5" }
		w.saved = {}
		w.simulateBars = true
	end)
	after_each(wow.restore)

	local function review()
		ns.OpenAssistant()
		click("Judgment")
		click("Review placement")
	end

	it("opens from Actions and previews an empty face button with the layer, slot and gold trace", function()
		ns.ToggleController()
		press("PADBACK")
		click("Smart Binding Assistant")
		assert.matches("0 assigned.*3 unassigned.*4 open", panel("Judgment").Path.text)
		assert.matches("Hostile.*Frequent", row("Judgment").Detail.text)
		assert.has_error(function() row("Travel") end)
		press("PAD1")
		assert.matches("Judgment.*Base %+ X.*Action Bar 1, slot 1", location())
		assert.is_true(ns.window.Editor.Callouts.PAD3.mark:IsShown())
		press("PAD1", "PAD1")
		assert.same({}, w.pickups)
		assert.is_true(LeanPadMenu:IsShown())
		assert.is_true(row("Review placement"):IsShown())
	end)

	it("keeps search and placement together, animates the chosen key and exits cleanly", function()
		ns.OpenAssistant()
		local d, left = LeanPadMenu.desk, panel("Judgment")
		assert.is_true(d:IsShown())
		assert.matches("Judgment", d.name.text)
		assert.is_true(panel("Review placement").right)
		d:Fire("OnUpdate", .3)
		assert.is_nil(d:GetScript("OnUpdate"))
		left.Search:SetText("trav")
		assert.matches("Travel", d.name.text)
		left.Search:SetText("")
		assert.matches("Judgment", d.name.text)
		d.buttons.PADDUP:Fire("OnClick")
		assert.matches("D%-pad Up", d.button.text)
		assert.is_true(left:IsShown())
		press("PAD2", "PADDRIGHT")
		assert.matches("Browse buttons", d.help.text)
		left.Search:SetText("no results")
		assert.is_false(d.ring:IsShown())
		left.Search:SetText("shield")
		assert.matches("Divine Shield", d.name.text)
		d.close:Fire("OnClick")
		assert.is_false(d:IsShown())
		assert.same({}, w.pickups)
	end)

	it("draws a continuous textured curve on both pads and stops animating when idle", function()
		ns.db.reduceMotion = true
		ns.OpenAssistant()
		local desk = LeanPadMenu.desk
		for _, style in ipairs({"xbox","playstation"}) do
			ns.db.padStyle = style
			ns.OpenAssistant()
			for key in pairs(ns.PADS[style].keys) do
				desk:display({key = key, layer = 1, action = "ACTIONBUTTON1"}, "Test")
				local previous, vx, vy
				for _, line in ipairs(desk.lines) do
					assert.matches("Curves$", line.texture)
					if previous then assert.is_true(line.startPoint[4] > previous[4] and line.endPoint[4] < previous[4]) end
					local x, y = line.endPoint[3], line.endPoint[4]
					local dx, dy = x - line.startPoint[3], line.startPoint[4] - y
					assert.is_true(dy > 0 and math.abs(x - 580) <= 195)
					if vx then
						local cos = (vx*dx+vy*dy) / math.sqrt((vx*vx+vy*vy)*(dx*dx+dy*dy))
						assert.is_true(cos > .958, "Unexpected kink in " .. key)
					end
					previous, vx, vy = line.endPoint, dx, dy
				end
				local inner = key == "PAD3" or key == "PADDRIGHT"
				assert.is_true(desk.target:IsShown())
				assert.near(inner and 0 or desk.target:GetWidth()/2, math.abs(previous[3]-580), .001)
				assert.near(inner and -469 or -506, previous[4], .001)
				assert.is_nil(desk:GetScript("OnUpdate"))
			end
		end
		ns.db.reduceMotion = false
		desk:display({key = "PAD1", layer = 1, action = "ACTIONBUTTON1"})
		desk:Fire("OnUpdate", .08)
		assert.equal(1, desk.lines[1].vertexColor[4])
		assert.equal(.23, desk.lines[#desk.lines].vertexColor[4])
		desk:display()
		assert.is_false(desk.lines[1]:IsShown())
		assert.is_false(desk.target:IsShown())
		assert.is_nil(desk:GetScript("OnUpdate"))
	end)

	it("fits the desk on small screens and clears both panes on combat", function()
		UIParent:SetSize(900, 590)
		ns.OpenAssistant()
		local d = LeanPadMenu.desk
		assert.is_true(d.scale * d:GetWidth() <= 900 and d.scale * d:GetHeight() <= 590)
		click("Judgment")
		assert.is_truthy(row("Review placement"))
		w.combat = true
		LeanPadMenu:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
		assert.is_false(d:IsShown())
		assert.is_false(LeanPadMenu:IsShown())
		assert.same({}, w.pickups)
	end)

	it("cycles safe slots in both directions without editing or changing the confirmation", function()
		ns.OpenAssistant()
		click("Judgment")
		assert.matches("1 of 4", row("Choose another").Detail.text)
		press("PAD3")
		assert.matches("LT %+ RT %+ D%-pad Left", location())
		assert.matches("4 of 4", row("Choose another").Detail.text)
		press("PAD4", "PAD4")
		assert.matches("Base %+ D%-pad Up", location())
		click("Review placement")
		press("PAD3", "PAD4")
		assert.is_truthy(row("Add spell"))
		press("PAD2")
		assert.matches("2 of 4", row("Choose another").Detail.text)
		click("Choose another")
		click("LT + B")
		assert.matches("3 of 4", row("Choose another").Detail.text)
		press("PAD3")
		assert.matches("2 of 4", row("Choose another").Detail.text)
		click("Use occasionally")
		assert.matches("1 of 4", row("Choose another").Detail.text)
		assert.same({}, w.pickups)
		assert.same({}, w.saved)
	end)

	it("customizes frequency and button, skips a spell, then restores the list", function()
		SlashCmdList.LEANPAD("sba")
		click("Judgment")
		click("Use occasionally")
		assert.matches("LT %+ RT %+ D%-pad Left", location())
		click("Use frequently")
		click("Choose another")
		click("LT + B")
		assert.matches("LT %+ B", location())
		click("All suggestions")
		click("General abilities")
		click("Travel")
		click("Skip Travel")
		assert.is_truthy(row("Show skipped"))
		assert.has_error(function() row("Travel") end)
		click("Show skipped")
		click("General abilities")
		assert.matches("Utility.*Occasional", row("Travel").Detail.text)
		assert.same({}, w.pickups)
	end)

	it("continues to the next suggestion, undo and practice using the pad", function()
		review()
		click("Add spell")
		local desk = LeanPadMenu.desk
		assert.matches("Added Judgment.*Base %+ X", desk.receipt.text)
		assert.is_true(row("Next   /").Hover:IsShown())
		press("PAD1", "PAD1")
		assert.is_true(row("Cancel").Hover:IsShown())
		press("PADDDOWN", "PAD1")
		assert.equal(2, #w.placed)
		press("PADDDOWN", "PAD1", "PADDDOWN", "PAD1")
		assert.matches("Removed", desk.receipt.text)
		assert.equal(20271, w.actions[1].id)
		press("PADDDOWN", "PAD1")
		assert.is_true(ns.window.Editor.Shield:IsShown())
		assert.same({}, w.saved)
	end)

	it("remembers usage per spell and spec, with a global easy reach override", function()
		ns.OpenAssistant()
		click("Judgment")
		click("Use occasionally")
		click("All suggestions")
		assert.matches("Occasional", row("Judgment").Detail.text)
		assert.matches("LT %+ RT", location())
		ns.db.easyReach = true
		ns.OpenAssistant()
		assert.matches("Base %+ X", location())
		click("Judgment")
		assert.has_error(function() row("Use frequently") end)
		ns.db.easyReach, w.specID = nil, 270
		ns.OpenAssistant()
		assert.matches("Frequent", row("Judgment").Detail.text)
	end)

	it("ends the queue when the last safe slot is filled and offers practice", function()
		for i = 2, 4 do w.actions[i] = {kind = "item", id = i} end
		review()
		click("Add spell")
		assert.has_error(function() row("Next   /") end)
		assert.is_truthy(row("Undo Judgment"))
		click("Finish and practice")
		assert.is_true(ns.window.Editor.Shield:IsShown())
		assert.equal(1, #w.placed)
	end)

	it("drops a pending confirmation on reconnect and updates the controller drawing", function()
		review()
		ns.window:Fire("OnEvent", "GAME_PAD_DISCONNECTED")
		w.padState = { labelStyle = "Shapes", name = "DualSense" }
		ns.window:Fire("OnEvent", "GAME_PAD_CONNECTED")
		assert.has_error(function() row("Add spell") end)
		assert.matches("Square", location())
		assert.same({}, w.pickups)
	end)

	it("resets review on a specialization switch without placing anything", function()
		review()
		w.specID = 270
		ns.window:Fire("OnEvent", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED")
		assert.has_error(function() row("Add spell") end)
		assert.same({}, w.placed)
	end)

	it("keeps both columns and the selection in view on a handheld", function()
		UIParent:SetSize(1280, 800)
		ns.db.windowScale = 1.5
		ns.OpenAssistant()
		local d = LeanPadMenu.desk
		assert.is_true(d.scale * 1160 <= 1280 and d.scale * 664 <= 800)
		assert.equal(16, panel("Judgment").font)
		press("PADDRIGHT", "PAD2")
		assert.is_true(row("Judgment").Hover:IsShown())
	end)

	it("adds and undoes separate spells without saving or replacing bindings", function()
		local bindings = CopyTable(w.bindings)
		review()
		click("Add spell")
		assert.equal(20271, w.actions[1].id)
		assert.matches("1 assigned.*2 unassigned.*3 open", panel("Undo Judgment").Path.text)
		click("General abilities")
		click("Travel")
		click("Review placement")
		click("Add spell")
		assert.equal(99, w.actions[4].id)
		click("Undo Judgment")
		click("Undo placement")
		assert.is_nil(w.actions[1])
		assert.equal(99, w.actions[4].id)
		click("Undo Travel")
		click("Undo placement")
		assert.is_nil(w.actions[4])
		assert.same(bindings, w.bindings)
		assert.same({}, w.saved)
		assert.is_nil(w.cursor)
	end)

	it("respects healing roles and highlights both duplicate button assignments", function()
		w.role = "HEALER"
		w.actions[1], w.actions[3] = { kind = "spell", id = 20271 }, { kind = "spell", id = 20271 }
		ns.OpenAssistant()
		assert.matches("1 duplicate$", panel("Review duplicate").Path.text)
		click("General abilities")
		assert.matches("Friendly.*Frequent", row("Divine Shield").Detail.text)
		press("PAD2")
		click("Review duplicate")
		assert.equal("Base + X", row("spell:20271").Detail.text)
		press("PAD1")
		assert.equal("X", ns.window.Editor.Strip.Key.text)
		assert.same({}, w.placed)
	end)

	it("locates every directly assigned spell including those outside the visible spellbook", function()
		w.actions[1] = { kind = "spell", id = 20271 }
		w.actions[3] = { kind = "spell", id = 12345 }
		w.actions[4] = { kind = "macro", id = 3 }
		ns.OpenAssistant()
		assert.matches("2 assigned.*2 unassigned", panel("Find assigned").Path.text)
		click("Find assigned")
		assert.equal("LT + B", row("spell:12345").Detail.text)
		assert.matches("LT.*spell:12345", LeanPadMenu.desk.compare[2].text)
		assert.equal("Base + X", row("spell:20271").Detail.text)
		press("PAD1")
		assert.equal("B", ns.window.Editor.Strip.Key.text)
		assert.is_true(ns.window.Editor.Callouts.PAD2.mark:IsShown())
		assert.same({}, w.pickups)
		assert.same({}, w.saved)
	end)

	it("filters assignments by spell or button, clears misses and keeps duplicates selectable", function()
		w.actions[1], w.actions[3], w.actions[4] = { kind = "spell", id = 642 }, { kind = "spell", id = 642 }, { kind = "spell", id = 99 }
		ns.OpenAssistant()
		click("Find assigned")
		local list = panel("spell:642")
		assert.matches("3 mappings", list.Path.text)
		list.Search:SetText("  SPELL:642 ")
		assert.matches("2 of 3", list.Path.text)
		list.Search:SetText("nothing")
		assert.is_truthy(row("No spells found"))
		list.Search:SetText("")
		assert.matches("3 mappings", list.Path.text)
		list.Search:SetText("LT + b")
		assert.matches("1 of 3", list.Path.text)
		press("PAD2")
		click("Review duplicate")
		assert.is_false(list.Search:IsShown())
		press("PAD2")
		click("Find assigned")
		assert.equal("", list.Search.text)
		list.Search:SetText("d-pad left")
		press("PAD1")
		assert.is_true(ns.window.Editor.Callouts.PADDLEFT.mark:IsShown())
		assert.same({}, w.pickups)
	end)

	it("cycles exact layers, preserves typed filters and resets on reopening", function()
		w.actions[1], w.actions[3], w.actions[4] = { kind = "spell", id = 642 }, { kind = "spell", id = 642 }, { kind = "spell", id = 99 }
		ns.OpenAssistant()
		click("Find assigned")
		local list = panel("spell:642")
		assert.matches("All layers", list.Path.text)
		press("PAD3")
		assert.matches("LT %+ RT.*1 of 3", list.Path.text)
		assert.equal("LT + RT + D-pad Left", row("spell:99").Detail.text)
		press("PAD4", "PAD4")
		assert.matches("Base.*1 of 3", list.Path.text)
		list.Search:SetText("642")
		press("PAD4")
		assert.equal("LT + B", row("spell:642").Detail.text)
		assert.equal("642", list.Search.text)
		press("PAD4")
		assert.matches("RT.*0 of 3", list.Path.text)
		assert.is_truthy(row("No matches"))
		press("PAD1", "PAD4", "PAD4")
		assert.matches("All layers.*2 of 3", list.Path.text)
		press("PAD3", "PAD2")
		click("Find assigned")
		assert.matches("All layers.*3 mappings", list.Path.text)
		press("PAD3", "PAD1")
		assert.is_true(ns.window.Editor.Callouts.PADDLEFT.mark:IsShown())
		assert.same({}, w.pickups)
	end)

	it("finds empty buttons by layer and slot without touching actions", function()
		w.actions[1] = { kind = "macro", id = 42 }
		w.bindings.PAD4 = "ACTIONBUTTON2"
		ns.OpenAssistant()
		click("Find empty buttons")
		local list = panel("LT + B")
		assert.matches("2 open", list.Path.text)
		assert.equal("Action Bar 1, slot 3", row("LT + B").Detail.text)
		assert.has_error(function() row("Base") end)
		list.Search:SetText("slot 5")
		assert.is_truthy(row("No empty buttons match"))
		list.Search:SetText("slot 4")
		press("PAD3")
		assert.matches("LT %+ RT.*1 of 2 open", list.Path.text)
		press("PAD1")
		assert.is_true(ns.window.Editor.Callouts.PADDLEFT.mark:IsShown())
		assert.same({}, w.pickups)
		assert.same({}, w.saved)
	end)

	local function guideSlot()
		ns.OpenGuide()
		ns.window.Guide.Review:Fire("OnClick")
		for _, entry in ipairs(w.menu.root.entries) do
			if entry.text:find("Empty slot   /   LT + B", 1, true) then return entry.callback end
		end
		error("Missing guide slot")
	end

	it("goes straight from the guide to a specific empty slot, then cancels back to Review buttons", function()
		local bindings = CopyTable(w.bindings)
		guideSlot()()
		local list = panel("Judgment")
		assert.equal("LT + B", list.Heading.text)
		assert.equal("Setup", list.Back.text)
		assert.matches("Judgment.*LT %+ B.*slot 3", location())
		list.Search:SetText("nothing here")
		assert.matches("LT %+ B.*slot 3", location())
		list.Search:SetText("trav")
		press("PAD1")
		assert.matches("Travel.*LT %+ B.*slot 3", row("Add Travel").Text.text)
		assert.is_true(row("Cancel").Hover:IsShown())
		press("PAD1", "PAD2")
		assert.is_true(ns.window.Guide:IsShown())
		assert.is_true(ns.window.Guide.Review.pointer:IsShown())
		assert.same(bindings, w.bindings)
		assert.same({}, w.pickups)
	end)

	it("pages through long lists, keeps the selection visible and resets paging after search", function()
		w.skillLines[2].numSpellBookItems = 40
		for i = 7, 42 do
			w.spellBook[i] = { name = "Spell " .. i, iconID = 7, itemType = 1, spellID = 3000 + i }
		end
		guideSlot()()
		local list, desk = panel("Judgment"), LeanPadMenu.desk
		assert.matches("LB / RB  Page       Row 2 of 40", desk.help.text)
		press("PADRSHOULDER")
		assert.equal(16, list.index)
		local offset = list.Scroll:GetVerticalScroll()
		assert.is_true(offset > 0)
		press("PADDUP")
		assert.equal(offset, list.Scroll:GetVerticalScroll())
		press("PADRSHOULDER", "PADRSHOULDER", "PADRSHOULDER")
		assert.equal(40, list.index)
		assert.matches("Row 40 of 40", desk.help.text)
		press("PAD1", "PADLSHOULDER")
		assert.is_true(row("Cancel").Hover:IsShown())
		press("PAD2", "PADLSHOULDER")
		assert.equal(26, list.index)
		press("PADLSHOULDER", "PADLSHOULDER")
		assert.equal(1, list.index)
		assert.equal(0, list.Scroll:GetVerticalScroll())
		list.Search:SetText("judg")
		assert.is_nil(desk.help.text:find("Page"))
		press("PADRSHOULDER")
		assert.matches("Judgment", desk.name.text)
		assert.same({}, w.pickups)
	end)

	it("returns to the guide after practicing a new placement", function()
		guideSlot()()
		press("PAD1", "PADDDOWN", "PAD1")
		click("Finish and practice")
		press("PAD3", "PADFORWARD")
		assert.is_true(ns.window.Guide:IsShown())
		assert.is_true(ns.window.Guide.Review.pointer:IsShown())
		assert.equal(1, #w.placed)
	end)

	it("places only after confirmation and offers undo on the guide's original layer", function()
		guideSlot()()
		press("PAD1", "PADDDOWN", "PAD1")
		assert.equal(20271, w.actions[3].id)
		assert.is_nil(w.actions[1])
		click("Undo Judgment")
		click("Undo placement")
		assert.is_nil(w.actions[3])
		press("PAD2")
		assert.is_true(ns.window.Guide:IsShown())
		assert.same({}, w.saved)
	end)

	for reason, change in pairs({
		shared = function() w.bindings.PAD4 = "ACTIONBUTTON3" end,
		reassigned = function() w.bindings["SHIFT-PAD2"] = "ACTIONBUTTON6" end,
		occupied = function() w.actions[3] = { kind = "macro", id = 42 } end,
		temporary = function() w.bar.vehicle = 12 end,
		unavailable = function() w.skillLines = {} end,
	}) do
		it("uses the editor when a reviewed slot becomes " .. reason, function()
			local selectSlot = guideSlot()
			change()
			selectSlot()
			assert.is_true(ns.window.Editor:IsShown())
			assert.is_false(LeanPadMenu:IsShown())
			assert.same({}, w.pickups)
		end)
	end

	it("ignores a guide review callback after the guide closes", function()
		local selectSlot = guideSlot()
		ns.window:Hide()
		selectSlot()
		assert.is_false(ns.window:IsShown())
		assert.is_false(LeanPadMenu:IsShown())
	end)

	it("selects a slot first, preserves both searches on Back and places only after confirmation", function()
		local bindings = CopyTable(w.bindings)
		ns.OpenAssistant()
		click("Find empty buttons")
		local slots = panel("LT + B")
		slots.Search:SetText("slot 3")
		press("PADDRIGHT")
		local spells = panel("Judgment")
		assert.matches("LT %+ B", spells.Heading.text)
		assert.matches("Judgment.*LT %+ B.*Action Bar 1, slot 3", location())
		assert.is_true(row("Travel"):IsShown())
		spells.Search:SetText("unavailable")
		assert.matches("LT %+ B.*slot 3", location())
		assert.is_true(spells.Path:IsShown())
		spells.Search:SetText("judg")
		press("PAD1")
		assert.matches("Judgment.*LT %+ B.*slot 3", row("Add Judgment").Text.text)
		assert.is_true(row("Cancel").Hover:IsShown())
		press("PAD1")
		assert.equal("judg", spells.Search.text)
		press("PAD2")
		assert.equal("slot 3", slots.Search.text)
		assert.matches("LT %+ B", location())
		assert.same({}, w.pickups)
		press("PAD1", "PAD1", "PADDDOWN", "PAD1")
		assert.equal(20271, w.actions[3].id)
		assert.is_nil(w.actions[1])
		assert.same(bindings, w.bindings)
		assert.same({}, w.saved)
		click("Undo Judgment")
		click("Undo placement")
		assert.is_nil(w.actions[3])
	end)

	it("ignores repeated unchanged search events when returning from a placement preview", function()
		ns.OpenAssistant()
		click("Find empty buttons")
		local slots = panel("LT + B")
		click("LT + B")
		local spells = panel("Judgment")
		press("PADDDOWN", "PADDRIGHT")
		local name = LeanPadMenu.desk.name.text
		spells.Search:Fire("OnTextChanged")
		assert.is_true(row("Add spell"):IsShown())
		press("PAD2")
		assert.equal(name, LeanPadMenu.desk.name.text)
		press("PAD2")
		slots.Search:Fire("OnTextChanged")
		assert.matches("LT %+ B.*slot 3", location())
		assert.same({}, w.pickups)
	end)

	it("keeps the clicked chord fixed and refuses a stale destination", function()
		ns.OpenAssistant()
		click("Find empty buttons")
		click("LT + RT + D-pad Left")
		click("Travel")
		assert.matches("Travel.*LT %+ RT.*D%-pad Left.*slot 4", location())
		w.actions[4] = { kind = "macro", id = 2 }
		click("Add spell")
		assert.equal("macro", w.actions[4].kind)
		assert.same({}, w.pickups)
		assert.same({}, w.saved)
	end)

	it("can inspect the selected empty slot in the editor without assigning a spell", function()
		ns.OpenAssistant()
		click("Find empty buttons")
		click("LT + B")
		click("Inspect in editor")
		assert.is_false(LeanPadMenu:IsShown())
		assert.is_true(ns.window.Editor.Callouts.PAD2.mark:IsShown())
		assert.same({}, w.pickups)
	end)

	it("excludes disabled, shared, occupied and modifier slots", function()
		w.bindings.PAD4 = "ACTIONBUTTON1"
		w.bindings.PAD2 = "MULTIACTIONBAR1BUTTON1"
		w.actions[61], w.barsShown[1] = nil, false
		for i = 2, 4 do w.actions[i] = { kind = "macro", id = 642 } end
		ns.OpenAssistant()
		assert.matches("0 open", panel("Disabled bars").Path.text)
		assert.has_error(function() row("Find empty buttons") end)
		click("No safe empty")
		assert.is_true(ns.window.Guide:IsShown())
	end)

	it("handles no spells, temporary bars and combat", function()
		w.combat = true
		ns.OpenAssistant()
		assert.is_nil(ns.window)
		w.combat, w.bar.vehicle = false, 12
		ns.OpenAssistant()
		assert.is_truthy(row("temporary action bar"))
		w.bar.vehicle, w.skillLines = nil, {}
		ns.OpenAssistant()
		assert.is_truthy(row("No unassigned"))
	end)

	for reason, change in pairs({
		occupied = function() w.actions[1] = { kind = "item", id = 8 } end,
		duplicate = function() w.actions[4] = { kind = "spell", id = 20271 } end,
		shared = function() w.bindings.PAD4 = "ACTIONBUTTON1" end,
		binding = function() w.bindings.PAD3 = "JUMP" end,
		page = function() w.bar.page = 2 end,
		spec = function() w.specID = 270 end,
		scope = function() w.bindingSet = 2 end,
		spell = function() w.spellBook[3].spellID = 123 end,
		cursor = function() w.cursor = "item" end,
		combat = function() w.combat = true end,
	}) do
		it("rejects a stale review after a change to " .. reason, function()
			review()
			change()
			local actions, cursor = CopyTable(w.actions), w.cursor
			click("Add spell")
			assert.same({}, w.pickups)
			assert.same(actions, w.actions)
			assert.equal(cursor, w.cursor)
		end)
	end

	it("refuses to undo another action and does not claim a failed placement", function()
		w.refusePlace = true
		review()
		click("Add spell")
		assert.matches("did not confirm", w.printed[#w.printed])
		w.refusePlace = false
		review()
		click("Add spell")
		click("Undo Judgment")
		w.actions[1] = { kind = "spell", id = 99 }
		click("Undo placement")
		assert.equal(99, w.actions[1].id)
		ns.OpenAssistant()
		assert.has_error(function() row("Undo Judgment") end)
	end)

	it("previews native Forever bar positions without editing reserved commands", function()
		ns, w = wow.bootForever()
		book()
		ns.OpenAssistant()
		click("Judgment")
		assert.matches("Gamepad bar", location())
		assert.same({}, w.placed)
	end)
end)
