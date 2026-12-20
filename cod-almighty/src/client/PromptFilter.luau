--!strict
-- Shows only the prompts that make sense for you: "Drop basket" on your own
-- fryers, "Like" on other people's chippies. (The server checks too; this
-- just keeps other plots' buttons off your screen.)

local Players = game:GetService("Players")

local PromptFilter = {}

local player = Players.LocalPlayer

local function plotOf(inst: Instance): Instance?
	local node: Instance? = inst
	while node and node ~= workspace do
		if node:GetAttribute("OwnerUserId") ~= nil or (node:IsA("Model") and string.sub(node.Name, 1, 4) == "Plot") then
			return node
		end
		node = node.Parent
	end
	return nil
end

local function update(prompt: ProximityPrompt)
	local kind = prompt:GetAttribute("PromptKind")
	if kind ~= "cook" and kind ~= "like" then
		return
	end
	local plot = plotOf(prompt)
	local mine = plot ~= nil and plot:GetAttribute("OwnerUserId") == player.UserId
	local want = if kind == "cook" then mine else not mine
	-- the server turns a like prompt off on free plots; keep that
	if prompt:GetAttribute("ServerEnabled") == nil then
		prompt:SetAttribute("ServerEnabled", prompt.Enabled)
	end
	prompt.Enabled = want and prompt:GetAttribute("ServerEnabled") == true
end

local tracked: { [ProximityPrompt]: boolean } = {}

local function track(inst: Instance)
	if not inst:IsA("ProximityPrompt") or tracked[inst] then
		return
	end
	local prompt = inst :: ProximityPrompt
	tracked[prompt] = true
	prompt:GetPropertyChangedSignal("Enabled"):Connect(function()
		-- a change we didn't make came from the server
		if prompt:GetAttribute("Filtering") then
			return
		end
		prompt:SetAttribute("ServerEnabled", prompt.Enabled)
		prompt:SetAttribute("Filtering", true)
		update(prompt)
		prompt:SetAttribute("Filtering", nil)
	end)
	prompt.Destroying:Connect(function()
		tracked[prompt] = nil
	end)
	prompt:SetAttribute("Filtering", true)
	update(prompt)
	prompt:SetAttribute("Filtering", nil)
end

local function refreshAll()
	for prompt in tracked do
		prompt:SetAttribute("Filtering", true)
		update(prompt)
		prompt:SetAttribute("Filtering", nil)
	end
end

function PromptFilter.start()
	workspace.DescendantAdded:Connect(track)
	for _, d in workspace:GetDescendants() do
		track(d)
	end
	-- plots change hands as people come and go
	for _, d in workspace:GetDescendants() do
		if d:IsA("Model") and string.sub(d.Name, 1, 4) == "Plot" then
			d:GetAttributeChangedSignal("OwnerUserId"):Connect(refreshAll)
		end
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Model") and string.sub(d.Name, 1, 4) == "Plot" then
			d:GetAttributeChangedSignal("OwnerUserId"):Connect(refreshAll)
		end
	end)
end

return PromptFilter
