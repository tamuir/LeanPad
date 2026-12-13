local wow = require("spec.wow")

describe("Ready to play", function()
	local ns, w, guide
	local function press(...)
		for _, key in ipairs({ ... }) do ns.window:Fire("OnGamePadButtonDown", key) end
	end
	local function selectFix(label, button)
		(button or guide.Next):Fire("OnClick")
		return assert(wow.entry(w.menu.root, label)).callback
	end
	before_each(function()
		ns, w = wow.boot()
		w.class, w.specList[1] = "Death Knight", { 250, "Blood" }
		w.cvars.GamePadEnable, w.padState = "1", { name = "DualSense" }
		w.bindings = { PAD1 = "MULTIACTIONBAR2BUTTON1", PAD2 = "MULTIACTIONBAR3BUTTON1", PAD3 = "ACTIONBUTTON1" }
		w.actions[1] = { kind = "spell", id = 123 }
		w.barsShown[2], w.barsShown[3], w.barsShown[5] = false, false, false
		ns.OpenGuide()
		guide = ns.window.Guide
	end)
	after_each(wow.restore)

	it("previews only required bars, defaults to cancel and restores just those bars", function()
		local bars, bindings, actions = CopyTable(w.barsShown), CopyTable(w.bindings), CopyTable(w.actions)
		assert.equal("Blood Death Knight", guide.Title.text)
		assert.equal("Review fix", guide.Next.text)
		press("PADDDOWN", "PAD1", "PAD1")
		assert.same(bars, w.barsShown)
		press("PAD1", "PADDDOWN", "PAD1")
		assert.same({ true, true, true, true, false, true, true }, w.barsShown)
		assert.matches("Checking", guide.Bars.text)
		wow.tick()
		assert.same({ 3, 4 }, ns.char.barUndo)
		assert.equal("Ready to play", guide.Bars.text)
		assert.equal("Try your controls", guide.Next.text)
		selectFix("Disable Action Bars 3 and 4", guide.OpenBars)()
		wow.tick()
		assert.same(bars, w.barsShown)
		assert.is_nil(ns.char.barUndo)
		assert.same(bindings, w.bindings)
		assert.same(actions, w.actions)
		assert.same({}, w.saved)
	end)

	it("rejects stale approvals after a binding change, in combat or after close", function()
		local approve = selectFix("Enable Action Bars 3 and 4")
		w.bindings.PAD1 = "JUMP"
		approve()
		assert.matches("bar settings changed", w.printed[1])
		approve = selectFix("Enable Action Bar 4")
		w.combat = true
		approve()
		w.combat = false
		ns.window:Hide()
		approve()
		assert.is_false(w.barsShown[2])
		assert.is_false(w.barsShown[3])
	end)

	it("keeps partial success reversible and preserves later manual changes", function()
		w.refuseBar = 4
		selectFix("Enable Action Bars 3 and 4")()
		wow.tick()
		assert.matches("did not apply", w.printed[1])
		assert.same({ 3 }, ns.char.barUndo)
		w.refuseBar = nil
		selectFix("Enable Action Bar 4")()
		wow.tick()
		assert.same({ 3, 4 }, ns.char.barUndo)
		Settings.SetValue("PROXY_SHOW_ACTIONBAR_3", false)
		Settings.SetValue("PROXY_SHOW_ACTIONBAR_3", true)
		selectFix("Disable Action Bar 4", guide.OpenBars)()
		wow.tick()
		assert.is_true(w.barsShown[2])
		assert.is_false(w.barsShown[3])
	end)

	it("respects forced visibility, missing settings and addon-managed bars", function()
		w.forcedBars = true
		ns.RefreshController()
		assert.equal("Open Action Bars", guide.Next.text)
		guide.Next:Fire("OnClick")
		assert.same({ Settings.ACTION_BAR_CATEGORY_ID }, w.opened)
		w.forcedBars = false
		local approve = selectFix("Enable Action Bars 3 and 4")
		Settings.GetValue = function() return nil end
		approve()
		assert.is_false(w.barsShown[2])
		w.addons.Dominos = true
		ns.RefreshController()
		assert.is_false(guide.Next:IsShown())
		assert.is_false(guide.OpenBars:IsShown())
	end)

	it("returns to the same setup control after settings and safe spell previews", function()
		w.bindings = { PAD1 = "ACTIONBUTTON4" }
		w.spellBook[3].spellID = 20271
		ns.RefreshController()
		assert.equal("Binding assistant", guide.Next.text)
		local actions, bindings = CopyTable(w.actions), CopyTable(w.bindings)
		guide.Next:Fire("OnClick")
		assert.is_true(LeanPadMenu.desk:IsShown())
		press("PAD2")
		assert.is_true(guide:IsShown() and guide.Next.pointer:IsShown())
		guide.Assistant:Fire("OnClick")
		press("PAD2")
		assert.is_true(guide.Assistant.pointer:IsShown())
		guide.Cursor:Fire("OnClick")
		assert.equal("Setup guide", ns.window.Options.back.text)
		ns.window.Options.back:Fire("OnClick")
		assert.is_true(guide.Cursor.pointer:IsShown())
		assert.same(actions, w.actions)
		assert.same(bindings, w.bindings)
		w.bindings.PAD2 = "ACTIONBUTTON4"
		ns.RefreshController()
		assert.equal("Review buttons", guide.Next.text)
	end)

	it("guides input, bindings, missing spells and practice without requiring full layers", function()
		w.cvars.GamePadEnable, w.bindings = "0", {}
		ns.RefreshController()
		guide.Next:Fire("OnClick")
		assert.is_true(ns.window.Options.Controls:IsShown())
		w.cvars.GamePadEnable = "1"
		ns.OpenGuide()
		assert.equal("Choose your bindings", guide.Bars.text)
		guide.Next:Fire("OnClick")
		assert.is_true(ns.window.Editor:IsShown())
		w.bindings.PAD1 = "ACTIONBUTTON4"
		ns.OpenGuide()
		assert.equal("Add your first action", guide.Bars.text)
		w.bindings.PAD2 = "ACTIONBUTTON1"
		local spell = C_Spell.GetSpellName
		C_Spell.GetSpellName = function() return nil end
		ns.RefreshController()
		assert.equal("Check unknown spells", guide.Bars.text)
		guide.Next:Fire("OnClick")
		assert.matches("Unknown spell", w.menu.root.entries[1].text)
		C_Spell.GetSpellName = spell
		ns.RefreshController()
		assert.equal("Ready to play", guide.Bars.text)
		guide.Next:Fire("OnClick")
		assert.is_true(ns.window.Editor.Shield:IsShown())
	end)
end)
