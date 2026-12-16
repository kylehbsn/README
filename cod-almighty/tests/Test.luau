--!strict
-- Tiny test helper for Lune.
local Test = {}
local passed, failed = 0, 0
local failures: { string } = {}

function Test.it(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		failed += 1
		table.insert(failures, name .. "\n    " .. tostring(err))
	end
end

function Test.eq(actual: any, expected: any, what: string?)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", what or "value", tostring(expected), tostring(actual)), 2)
	end
end

function Test.ok(cond: any, what: string?)
	if not cond then
		error(what or "expected true", 2)
	end
end

function Test.finish(): boolean
	for _, f in failures do
		print("FAIL " .. f)
	end
	print(string.format("%d passed, %d failed", passed, failed))
	return failed == 0
end

return Test
