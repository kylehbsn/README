--!strict
-- Gold "[Golden Chippy]" tag in chat for Golden Chippy pass owners.
-- (Roblox skips this hook when its platform chat is on; then there's no tag.)

local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local ChatTag = {}

function ChatTag.start()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
		local source = message.TextSource
		if not source then
			return nil
		end
		local speaker = Players:GetPlayerByUserId(source.UserId)
		if not speaker or speaker:GetAttribute("GoldenChippy") ~= true then
			return nil
		end
		local props = Instance.new("TextChatMessageProperties")
		props.PrefixText = '<font color="#FFC83C">[Golden Chippy]</font> ' .. message.PrefixText
		return props
	end
end

return ChatTag
