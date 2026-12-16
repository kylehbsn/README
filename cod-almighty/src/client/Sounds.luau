--!strict
-- Plays sounds and music. Anything with ID 0 in Config.Sounds stays silent.
-- Honours the player's Sound and Music settings (saved on the server).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)

local Sounds = {}

local player = Players.LocalPlayer
local cache: { [string]: Sound } = {}
local music: Sound? = nil

local function enabled(name: string): boolean
	return player:GetAttribute("Setting_" .. name) ~= false
end

local function make(key: string, looped: boolean): Sound?
	local id = (Config.Sounds :: any)[key]
	if type(id) ~= "number" or id == 0 then
		return nil
	end
	local s = cache[key]
	if not s then
		local created = Instance.new("Sound")
		created.Name = "Cod_" .. key
		created.SoundId = "rbxassetid://" .. id
		created.Looped = looped
		created.Volume = if looped then 0.3 else 0.6
		created.Parent = SoundService
		cache[key] = created
		s = created
	end
	return s
end

function Sounds.play(key: string)
	if not enabled("sound") then
		return
	end
	local s = make(key, false)
	if s then
		s:Play()
	end
end

local function updateMusic()
	if enabled("music") then
		music = music or make("Music", true)
		if music and not music.IsPlaying then
			music:Play()
		end
	elseif music then
		music:Stop()
	end
end

function Sounds.start()
	player:GetAttributeChangedSignal("Setting_music"):Connect(updateMusic)
	updateMusic()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local notify = remotes:WaitForChild("Notify") :: RemoteEvent
	notify.OnClientEvent:Connect(function(kind: unknown)
		if kind == "buy" then
			Sounds.play("Purchase")
		elseif kind == "cash" then
			Sounds.play("CashCollect")
		elseif kind == "rush" then
			Sounds.play("Rush")
		end
	end)
	local warning = remotes:WaitForChild("GullWarning") :: RemoteEvent
	warning.OnClientEvent:Connect(function()
		Sounds.play("Squawk")
	end)
end

return Sounds
