local wow = require("spec.wow")

describe("Binding picker", function()
	local ns, w, strip
	local function row(label)
		for _, widget in ipairs(w.widgets) do
			if widget.entry and widget.entry.text == label and widget:IsShown() and widget.parent.parent.parent:IsShown() then return widget end
		end
		error("Missing row " .. label)
	end
	local function click(label) row(label):Fire("OnClick") end
	local function spells()
		strip.Change:Fire("OnClick")
		click("Spells")
		click("|T1:16|t General   (" .. (w.spellBook[2].isPassive and 1 or 2) .. ")")
	end
	local function press(...)
		for _, key in ipairs({ ... }) do ns.window:Fire("OnGamePadButtonDown", key) end
	end
	before_each(function()
		ns, w = wow.boot()
		ns.Apply()
		w.bindings.PAD3 = "MULTIACTIONBAR1BUTTON1"
		ns.ToggleController()
		strip = ns.window.Editor.Strip
		press("PAD3")
	end)
	after_each(wow.restore)

	local function browse()
		strip.Change:Fire("OnClick")
		click("Spells")
		return row("|T1:16|t General   (1)").parent.parent.parent
	end

	it("searches across tabs, ignores passive and off-spec entries and preserves results on Back", function()
		local panel = browse()
		local search = panel.Search
		assert.equal("", search.text)
		for _, query in ipairs({ "plate", "beacon", "holy shock", "[", ".*", "135959" }) do
			search:SetText(query)
			assert.equal(1, panel.count)
			assert.matches("No spells found", panel.rows[1].Text.text)
			assert.matches("0 of 2", panel.Path.text)
			press("PAD1")
			assert.is_true(panel:IsShown())
		end
		search:SetText("  JuDg  ")
		assert.equal(1, panel.count)
		assert.equal("|T135959:16|t Judgment", panel.rows[1].Text.text)
		assert.matches("1 of 2", panel.Path.text)
		press("PAD1")
		assert.is_truthy(row("Apply change"))
		press("PAD2")
		assert.equal("  JuDg  ", search.text)
		search:Fire("OnEscapePressed")
		assert.equal("", search.text)
		assert.is_truthy(row("Unassigned   (2)"))
		search:SetText("judgment")
		press("PAD2")
		click("Macros")
		assert.is_false(search:IsShown())
		press("PAD2")
		click("Spells")
		assert.equal("", search.text)
		assert.same({}, w.pickups)
	end)

	it("labels current and other bindings by spell ID, including spell overrides", function()
		w.spellBook[1].spellID = 1953
		w.spellBook[3].actionID, w.spellBook[3].spellID = 10, 20
		w.bindings.PADRSHOULDER = nil
		w.bindings["SHIFT-PAD1"] = "ACTIONBUTTON4"
		w.actions[4] = { kind = "spell", id = 10 }
		local panel = browse()
		click("Assigned   (2)")
		assert.equal("Current", row("|T135896:16|t Divine Shield").Detail.text)
		assert.equal("LT + A", row("|T135959:16|t Judgment").Detail.text)
		press("PAD2")
		panel.Search:SetText("judg")
		press("PAD1")
		w.spellBook[3].spellID = 21
		click("Apply change")
		assert.matches("spellbook changed", w.printed[#w.printed])
		assert.same({}, w.pickups)
	end)

	it("does not count macros, masked modifiers or passive spells as direct assignments", function()
		w.spellBook[1].spellID = 55
		w.spellBook[3].actionID = 42
		w.bindings.PADLTRIGGER = "ACTIONBUTTON9"
		w.actions[9] = { kind = "spell", id = 42 }
		w.actions[61] = { kind = "macro", id = 55 }
		local panel = browse()
		click("Unassigned   (2)")
		assert.equal("", row("|T135959:16|t Judgment").Detail.text)
		assert.equal("", row("|T135896:16|t Divine Shield").Detail.text)
		press("PAD2")
		panel.Search:SetText("  ")
		assert.is_truthy(row("Unassigned   (2)"))
		press("PAD2", "PAD2")
		w.skillLines = {}
		strip.Change:Fire("OnClick")
		click("Spells")
		assert.is_truthy(row("No active spells available"))
		press("PAD2", "PAD2")
		assert.same({}, w.placed)
	end)

	it("keeps the current spell first when both a base ID and an override are assigned", function()
		w.spellBook[1].actionID, w.spellBook[1].spellID = 1953, 42
		w.actions[3] = { kind = "spell", id = 42 }
		local panel = browse()
		panel.Search:SetText("shield")
		assert.equal("Current", panel.rows[1].Detail.text)
		panel.Search:SetText("judg")
		assert.equal("", panel.rows[1].Detail.text)
		press("PAD1", "PAD2")
		assert.equal("judg", panel.Search.text)
		assert.same({}, w.pickups)
	end)

	it("keeps search results behind the usual cancel-first review", function()
		local panel = browse()
		panel.Search:SetText("judg")
		press("PAD1", "PAD1")
		assert.same({}, w.pickups)
		panel = browse()
		panel.Search:SetText("judg")
		press("PAD1", "PADDDOWN", "PAD1")
		assert.same({ { "spell", 3, Enum.SpellBookSpellBank.Player } }, w.pickups)
		assert.same({ 61 }, w.placed)
	end)

	it("sorts active spells, pins the button, previews a shared slot and supports mouse back", function()
		w.spellBook[2] = { name = "Aegis", itemType = 1 }
		spells()
		local first = row("Aegis")
		local panel = first.parent.parent.parent
		assert.matches("Base.*X.*spell:1953", panel.Heading.text)
		assert.equal(1, first.index)
		local second = row("|T135896:16|t Divine Shield")
		second:Fire("OnEnter")
		second:Fire("OnLeave")
		second:Fire("OnClick")
		assert.is_truthy(row("Action Bar 2, slot 1   /   Replaces the action on this shared slot."))
		assert.same({}, w.placed)
		row(CANCEL).parent.parent.parent.Back:Fire("OnClick")
		assert.is_true(panel:IsShown())
		click("Aegis")
		click(CANCEL)
		assert.is_false(LeanPadMenu:IsShown())
		assert.same({}, w.pickups)
	end)

	it("applies a reviewed spell once and refuses changed destinations", function()
		spells()
		press("PAD1", "PADDDOWN", "PAD1")
		assert.same({ 61 }, w.placed)
		spells()
		press("PAD1")
		w.actions[61].id = 42
		click("Apply change")
		assert.matches("button changed", w.printed[#w.printed])
		assert.same({ 61 }, w.placed)
	end)

	it("never uses a stale spellbook or macro index", function()
		spells()
		press("PAD1")
		w.spellBook[1].name = "Changed"
		click("Apply change")
		assert.matches("spellbook changed", w.printed[#w.printed])
		strip.Change:Fire("OnClick")
		click("Macros")
		click("|T9:16|t Mount up")
		w.macros[1].name = "Changed"
		click("Apply change")
		assert.matches("macro changed", w.printed[#w.printed])
		assert.same({}, w.pickups)
	end)

	it("lets the player inspect a different layer without firing or rebinding it", function()
		local before = CopyTable(w.bindings)
		press("PADBACK", "PADDDOWN", "PAD1", "PADDDOWN", "PAD1")
		assert.is_true(ns.window.Editor.Tabs[2].Underline:IsShown())
		assert.same(before, w.bindings)
		assert.same({}, w.placed)
		strip.Clear:Fire("OnClick")
		click(CANCEL)
		assert.same(before, w.bindings)
	end)

	it("switches from the preview, refocuses the active layer and returns to Base without editing", function()
		local before = CopyTable(w.bindings)
		local first = strip.Others[1]
		assert.is_true(first.mouse)
		assert.is_true(first.Arrow:IsShown())
		w.cursor = "spell"
		first:Fire("OnClick")
		assert.equal("Base layer", strip.Layer.text)
		w.cursor = nil
		first:Fire("OnClick")
		assert.is_true(ns.window.Editor.Tabs[2].Underline:IsShown())
		assert.equal("Base", first.Layer.text)
		assert.equal("X", strip.Key.text)
		press("PADBACK", "PADDDOWN", "PAD1", "PAD1")
		assert.is_true(ns.window.Editor.Tabs[2].Underline:IsShown())
		first:Fire("OnClick")
		assert.equal("Base layer", strip.Layer.text)
		assert.same(before, w.bindings)
		assert.same({}, w.placed)
		ns.OpenPractice()
		press("PAD3")
		assert.is_false(first.mouse)
		assert.is_false(first.Arrow:IsShown())
		first:Fire("OnClick")
		assert.equal("Base layer", strip.Layer.text)
	end)

	it("checks the proposed free slot again before replacing a command", function()
		w.bindings = { PAD3 = "JUMP" }
		spells()
		press("PAD1")
		assert.is_truthy(row("Action Bar 1, slot 1   /   Adds the action to this slot."))
		w.actions[1] = { kind = "spell", id = 99 }
		click("Apply change")
		assert.equal("JUMP", w.bindings.PAD3)
		assert.same({}, w.placed)
	end)
end)
