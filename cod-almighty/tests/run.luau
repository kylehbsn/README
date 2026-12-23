--!strict
-- Run with:  lune run tests/run
local process = require("@lune/process")
local Test = require("./Test")
require("./economy.spec")
require("./save.spec")
require("./purchases.spec")
require("./features.spec")
if not Test.finish() then
	process.exit(1)
end
