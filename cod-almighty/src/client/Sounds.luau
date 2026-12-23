--!strict
-- Plays sounds and music. Anything with ID 0 in Config.Sounds stays silent.
-- Honours the player's Sound and Music settings (saved on the server).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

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

-- A sound from somewhere in the world (heard louder the closer you are).
function Sounds.at(key: string, part: BasePart, range: number, volume: number?)
	local id = (Config.Sounds :: any)[key]
	if not enabled("sound") or type(id) ~= "number" or id == 0 then
		return
	end
	local s = part:FindFirstChild("Cod_" .. key)
	if not s then
		local created = Instance.new("Sound")
		created.Name = "Cod_" .. key
		created.SoundId = "rbxassetid://" .. id
		created.RollOffMode = Enum.RollOffMode.InverseTapered
		created.RollOffMinDistance = range * 0.15
		created.RollOffMaxDistance = range
		created.Volume = volume or 0.6
		created.Parent = part
		s = created
	end
	(s :: Sound):Play()
end

-- Two music tracks: the seaside tune, and the fairground waltz while you're
-- out on a pier. They crossfade as you walk on and off.
local pierMusic: Sound? = nil
local onPier = false
local MUSIC_VOLUME = 0.3

local function fadeTo(sound: Sound?, volume: number)
	if not sound then
		return
	end
	if volume > 0 and not sound.IsPlaying then
		sound.Volume = 0
		sound:Play()
	end
	local tween = TweenService:Create(sound, TweenInfo.new(1.5), { Volume = volume })
	tween:Play()
	if volume == 0 then
		tween.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and sound.Volume == 0 then
				sound:Pause()
			end
		end)
	end
end

local function updateMusic()
	if enabled("music") then
		music = music or make("Music", true)
		pierMusic = pierMusic or make("PierMusic", true)
		local pierOn = onPier and pierMusic ~= nil
		fadeTo(music, if pierOn then 0 else MUSIC_VOLUME)
		fadeTo(pierMusic, if pierOn then MUSIC_VOLUME else 0)
	else
		for _, m in { music, pierMusic } do
			if m then
				m:Stop()
			end
		end
	end
end

-- Hot oil sizzling at every fryer (a 3D sound, so you hear the ones nearby).
local sizzles: { [Instance]: Sound } = {}
local function addSizzle(fryer: Instance)
	local id = (Config.Sounds :: any).Sizzle
	if sizzles[fryer] or not fryer:IsA("BasePart") or type(id) ~= "number" or id == 0 then
		return
	end
	local s = Instance.new("Sound")
	s.Name = "Sizzle"
	s.SoundId = "rbxassetid://" .. id
	s.Looped = true
	s.Volume = 0.35
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 4
	s.RollOffMaxDistance = 24
	s.PlaybackSpeed = 0.9 + math.random() * 0.2
	s.Parent = fryer
	sizzles[fryer] = s
	if enabled("sound") then
		s.TimePosition = math.random() * 3
		s:Play()
	end
end

local waves: Sound? = nil
-- Background sound for where you are: birdsong by the houses and parks,
-- water and rigging at the harbour, bleeps inside the arcades.
local ZONES = { "TownLoop", "HarbourLoop", "ArcadeLoop", "RainLoop", "StormLoop" }
local zoneSounds: { [string]: Sound } = {}
local function updateSounds()
	local on = enabled("sound")
	for fryer, s in sizzles do
		if not fryer:IsDescendantOf(workspace) then
			sizzles[fryer] = nil
		elseif on and not s.IsPlaying then
			s:Play()
		elseif not on and s.IsPlaying then
			s:Stop()
		end
	end
	for _, key in ZONES do
		local z = zoneSounds[key] or make(key, true)
		if z then
			zoneSounds[key] = z
			if on and not z.IsPlaying then
				z.Volume = 0
				z:Play()
			elseif not on then
				z:Stop()
			end
		end
	end
	waves = waves or make("Waves", true)
	if waves then
		if on and not waves.IsPlaying then
			waves.Volume = 0
			waves:Play()
		elseif not on then
			waves:Stop()
		end
	end
end

-- Where you are: out on a pier (deck height, past the promenade) and how
-- close to the sea (the surf gets louder towards the water).
local function watchPosition()
	while true do
		task.wait(0.5)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local p = root.Position
			-- the fairground waltz plays out on a pier and at the funfair
			local atFair = p.X < -326 and p.Z > 17 and p.Z < 70
			local nowOnPier = (p.Z > 25 and p.Y > 5.5 and p.Y < 30) or atFair
			if nowOnPier ~= onPier then
				onPier = nowOnPier
				updateMusic()
			end
			local w = waves
			if w and w.IsPlaying then
				local near = math.clamp((p.Z + 20) / 80, 0.1, 1)
				-- the surf crashes harder in a storm
				local rough = if workspace:GetAttribute("Weather") == "storm" then 1.6 else 1
				TweenService:Create(w, TweenInfo.new(0.5), { Volume = 0.45 * near * rough }):Play()
			end
			local weather = workspace:GetAttribute("Weather")
			local inArcade = false
			for _, m in CollectionService:GetTagged("ArcadeMachine") do
				if m:IsA("BasePart") and (m.Position - p).Magnitude < 16 then
					inArcade = true
					break
				end
			end
			local want = {
				TownLoop = if p.Z < -36 or (math.abs(p.X) > 326 and p.Z < 18) then 0.5 else 0.08,
				HarbourLoop = if p.X > 326 and p.Z > 17 then 0.55 else 0,
				ArcadeLoop = if inArcade then 0.45 else 0,
				RainLoop = if weather == "drizzle" then 0.4 elseif weather == "storm" then 0.25 else 0,
				StormLoop = if weather == "storm" then 0.6 else 0,
			}
			for key, z in zoneSounds do
				if z.IsPlaying then
					TweenService:Create(z, TweenInfo.new(1.2), { Volume = want[key] or 0 }):Play()
				end
			end
		end
	end
end

function Sounds.start()
	player:GetAttributeChangedSignal("Setting_music"):Connect(updateMusic)
	player:GetAttributeChangedSignal("Setting_sound"):Connect(updateSounds)
	updateMusic()
	for _, fryer in CollectionService:GetTagged("Fryer") do
		addSizzle(fryer)
	end
	CollectionService:GetInstanceAddedSignal("Fryer"):Connect(addSizzle)
	CollectionService:GetInstanceRemovedSignal("Fryer"):Connect(function(fryer)
		local s = sizzles[fryer]
		if s then
			s:Destroy()
			sizzles[fryer] = nil
		end
	end)
	updateSounds()
	task.spawn(watchPosition)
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
