--!strict
-- The one place the interface talks to the outside world: the player's
-- attributes and the server's remotes. In the game this is just the local
-- player and ReplicatedStorage.Remotes. The cloud layout test swaps in a
-- fake player and fake answers, so every screen can be built and measured
-- on a Roblox server without anyone joining.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Ctx = {}

-- Anything with attributes: the local player, or a stand-in during tests.
Ctx.player = (Players.LocalPlayer :: any) :: Instance
Ctx.userId = if Players.LocalPlayer then Players.LocalPlayer.UserId else 0
Ctx.live = RunService:IsClient() -- false inside the layout test
Ctx.touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

-- Test hooks: handlers registered with Ctx.on, and canned replies for invoke.
Ctx.handlers = {} :: { [string]: { (...any) -> () } }
Ctx.replies = {} :: { [string]: (...any) -> any }
Ctx.sent = {} :: { { any } }

local function remote(name: string): Instance?
	local folder = ReplicatedStorage:WaitForChild("Remotes", if Ctx.live then 30 else 1)
	return folder and folder:WaitForChild(name, if Ctx.live then 30 else 1)
end

function Ctx.attr(name: string): any
	return Ctx.player:GetAttribute(name)
end

function Ctx.number(name: string): number
	local v = Ctx.player:GetAttribute(name)
	return if type(v) == "number" then v else 0
end

function Ctx.watch(names: { string }, fn: () -> ())
	for _, n in names do
		Ctx.player:GetAttributeChangedSignal(n):Connect(fn)
	end
end

-- Listen for a server -> client event.
function Ctx.on(name: string, fn: (...any) -> ())
	Ctx.handlers[name] = Ctx.handlers[name] or {}
	table.insert(Ctx.handlers[name], fn)
	if Ctx.live then
		local r = remote(name)
		if r and r:IsA("RemoteEvent") then
			r.OnClientEvent:Connect(fn)
		end
	end
end

-- Pretend the server sent an event (tests only).
function Ctx.fire(name: string, ...: any)
	for _, fn in Ctx.handlers[name] or {} do
		fn(...)
	end
end

-- Tell the server something.
function Ctx.send(name: string, ...: any)
	if Ctx.live then
		local r = remote(name)
		if r and r:IsA("RemoteEvent") then
			r:FireServer(...)
		end
	else
		table.insert(Ctx.sent, { name, ... })
	end
end

-- Ask the server something. Returns (ok, answer).
function Ctx.invoke(name: string, ...: any): (boolean, any)
	if not Ctx.live then
		local reply = Ctx.replies[name]
		return reply ~= nil, if reply then reply(...) else nil
	end
	local r = remote(name)
	if not r or not r:IsA("RemoteFunction") then
		return false, nil
	end
	local args = table.pack(...)
	return pcall(function()
		return (r :: RemoteFunction):InvokeServer(table.unpack(args, 1, args.n))
	end)
end

return Ctx
