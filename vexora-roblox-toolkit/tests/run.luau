-- Run from the repository root: luau tests/run.luau
local T = require("./TestKit")
require("./shared.spec")
require("./admin.spec")
require("./data.spec")

print(`{T.passed} passed, {T.failed} failed`)
if T.failed > 0 then
	error("tests failed")
end
