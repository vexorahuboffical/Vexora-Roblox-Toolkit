-- Minimal dependency-free test helper.
local TestKit = { passed = 0, failed = 0 }

function TestKit.test(name: string, body: () -> ())
	local ok, err = pcall(body)
	if ok then
		TestKit.passed += 1
	else
		TestKit.failed += 1
		print(`FAIL {name}: {err}`)
	end
end

function TestKit.equal(actual: any, expected: any)
	if actual ~= expected then
		error(`expected {tostring(expected)}, got {tostring(actual)}`, 2)
	end
end

function TestKit.clock(start: number?)
	local state = { now = start or 0 }
	return state, function()
		return state.now
	end
end

return TestKit
