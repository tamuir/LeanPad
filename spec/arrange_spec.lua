local wow = require("spec.wow")

describe("Arrange actions", function()
	local ns, w, strip, original
	local function row(text)
		for _, r in ipairs(w.widgets) do
			if r.entry and r:IsShown() and r.parent.parent.parent:IsShown() and r.entry.text and r.entry.text:find(text, 1, true) then return r end
		end
		error("No visible row for " .. text)
	end
	local function click(text) row(text):Fire("OnClick") end
	local function press(key) ns.window:Fire("OnGamePadButtonDown", key) end
	local function open() strip.Hint:Fire("OnClick") end
	local function preview(op)
		open()
		click(op)
		click(op == "Swap" and "LT + B" or "Base + Y")
	end
	before_each(function()
		ns, w = wow.boot()
		ns.Apply()
		w.simulateBars = true
		w.bindings = { PAD3 = "ACTIONBUTTON1", PAD4 = "ACTIONBUTTON2", ["SHIFT-PAD2"] = "ACTIONBUTTON3" }
		w.actions = { [1] = { kind = "spell", id = 42 }, [3] = { kind = "macro", id = 1, text = "Mount up" } }
		original, w.saved = CopyTable(w.actions), {}
		ns.ToggleController()
		strip = ns.window.Editor.Strip
		press("PAD3")
	end)
	after_each(wow.restore)

	it("previews both sides from the controller and defaults to cancel", function()
		press("PADBACK")
		click("Arrange actions")
		click("Swap")
		click("LT + B")
		assert.is_truthy(row("spell:42  >  Mount up"))
		assert.is_truthy(row("Mount up  >  spell:42"))
		press("PAD1")
		assert.same({}, w.pickups)
		assert.same(original, w.actions)
	end)
	for _, op in ipairs({"Move", "Swap", "Copy"}) do
		it("confirms then undoes " .. op, function()
			local bindings = CopyTable(w.bindings)
			preview(op)
			click("Confirm " .. op:lower())
			assert.equal(42, w.actions[op == "Swap" and 3 or 2].id)
			if op == "Move" then assert.is_nil(w.actions[1])
			elseif op == "Swap" then assert.same(original[3], w.actions[1])
			else assert.same(original[1], w.actions[1]) end
			open()
			click("Undo " .. op:lower())
			click("Confirm undo")
			assert.same(original, w.actions)
			assert.is_nil(w.cursor)
			assert.same(bindings, w.bindings)
			assert.same({}, w.saved)
			open()
			assert.has_error(function() row("Undo ") end)
		end)
	end
	for reason, change in pairs({
		combat = function() w.combat = true end,
		cursor = function() w.cursor = "item" end,
		scope = function() w.specID = 777 end,
		temporary = function() w.bar.vehicle = 12 end,
		alias = function() w.bindings.PAD1 = "ACTIONBUTTON2" end,
		occupied = function() w.actions[2] = { kind = "item", id = 11 } end,
		source = function() w.actions[1].id = 125 end,
	}) do
		it("rejects a change to " .. reason .. " after preview", function()
			preview("Move")
			change()
			local snapshot, cursor = CopyTable(w.actions), w.cursor
			click("Confirm move")
			assert.same(snapshot, w.actions)
			assert.same({}, w.pickups)
			assert.equal(cursor, w.cursor)
		end)
	end
	it("does not undo over an external edit or a renamed macro", function()
		preview("Swap")
		click("Confirm swap")
		open()
		click("Undo swap")
		w.actions[1].text = "Different"
		click("Confirm undo")
		assert.equal("Different", w.actions[1].text)
		open()
		assert.has_error(function() row("Undo swap") end)
	end)
	it("handles invalid and unavailable destinations", function()
		w.actions[1] = { kind = "item", id = 17 }
		w.actions[2], w.actions[3] = {kind = "flyout", id = 4}, {kind = "item", id = 17}
		open()
		assert.is_truthy(row("No other eligible"))
		w.actions[1] = nil
		open()
		assert.is_truthy(row("Select a spell"))
		w.bar.vehicle = 12
		open()
		assert.is_truthy(row("Leave the temporary"))
	end)
	for _, failure in ipairs({"refusePickup", "refusePlace", "refusedSlot", "refuseRemoval", "ignoreKeep"}) do
		it("keeps both slots intact on " .. failure, function()
			w[failure] = 1
			local op = failure == "refusedSlot" and "Swap" or "Move"
			preview(op)
			click("Confirm " .. op:lower())
			assert.same(original, w.actions)
			assert.is_nil(w.cursor)
			assert.matches("did not confirm", w.printed[#w.printed])
		end)
	end
end)
