-- Run with lua5.1 spec/bench.lua from the repository root. No live client writes.
local wow = require("spec.wow")
local ns, w = wow.boot()
ns.Apply()
w.skillLines[2].numSpellBookItems = 160
for i = 3, 162 do
	w.spellBook[i] = { name = "Ability " .. i, iconID = 7, itemType = 1, spellID = 3000 + i }
end
local function timed(label, runs, fn)
	local start = os.clock()
	for i = 1, runs do fn() end
	io.write(("%s (%d runs) %.3f ms per operation\n"):format(label, runs, 1000 * (os.clock() - start) / runs))
end
local function move() ns.window:Fire("OnGamePadButtonDown", "PADDDOWN") end
timed("Cold open", 1, ns.OpenAssistant)
assert(LeanPadMenu.desk.health.text:find("160 unassigned", 1, true))
timed("Reopen", 20, ns.OpenAssistant)
for i = 1, 170 do move() end
collectgarbage()
local widgets, heap = #w.widgets, collectgarbage("count")
timed("D-pad", 1000, move)
collectgarbage()
io.write(("Widget growth %d, retained heap change %.1f KiB\n"):format(#w.widgets - widgets, collectgarbage("count") - heap))
assert(#w.widgets == widgets and #w.pickups == 0 and #w.placed == 0)
wow.restore()
