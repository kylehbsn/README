--!strict
-- Keeps the most recent server errors and warnings so the owner can read
-- them from the test menu on a phone or tablet.

local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local ErrorLog = {}

local entries: { string } = {}

local function add(kind: string, message: string)
	for _, ignored in Config.IgnoredErrors do
		if string.find(message, ignored, 1, true) then
			return
		end
	end
	local line = DateTime.now():FormatUniversalTime("HH:mm:ss", "en-gb") .. " " .. kind .. ": " .. message
	table.insert(entries, line)
	while #entries > Config.TestMenu.MaxErrors do
		table.remove(entries, 1)
	end
end

function ErrorLog.start()
	-- Errors from any server script (with the line they came from) and warnings.
	LogService.MessageOut:Connect(function(message, messageType)
		if messageType == Enum.MessageType.MessageError then
			add("ERROR", message)
		elseif messageType == Enum.MessageType.MessageWarning then
			add("WARN", message)
		end
	end)
end

-- Newest first.
function ErrorLog.recent(): { string }
	local out = {}
	for i = #entries, 1, -1 do
		table.insert(out, entries[i])
	end
	return out
end

return ErrorLog
