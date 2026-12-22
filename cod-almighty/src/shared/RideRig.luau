--!strict
-- How people sit on the hire vehicles: where the saddle, handlebars and
-- pedals are on each kind, how big to make the vehicle for a rider's legs,
-- and the body pose (hips on the saddle, hands on the grips, feet on the
-- pedals) worked out with simple two-joint IK.
--
-- Shared so the server can size and place the vehicle, every screen can pose
-- every rider (players and townsfolk) the same way, and the tests can check
-- exactly where hands and feet end up. Positions are in the vehicle's own
-- space before scaling: ground at y = 0, front is -Z, right is +X.

local RideRig = {}

export type Spot = { left: Vector3, right: Vector3 }
export type Crank = { centre: Vector3, x: number, arm: number }
export type Place = {
	seat: Vector3, -- top of the saddle, under the middle of the hips
	grips: Spot, -- where the hands hold
	crank: Crank?, -- pedals turning round a crank...
	feet: Spot?, -- ...or somewhere to rest the feet
	lean: number, -- degrees the body leans forward (negative leans back)
	-- a narrow saddle the thighs go either side of (bikes), rather than a
	-- wide seat they rest on
	straddle: boolean?,
}
export type Kind = {
	rider: Place,
	passenger: Place?, -- the back seat of a tandem
	-- the rider's leg nearly straight at the bottom of the pedal stroke
	-- sets the size (bikes); otherwise the vehicle just scales with the legs
	fitToPedals: boolean,
}

-- the leg length of Roblox's standard body (hip joint to sole), in studs
RideRig.REF_LEG = 2.19

local function crank(centre: Vector3): Crank
	-- pedal centres sit 0.48 out and 0.62 round from the crank's centre
	return { centre = centre, x = 0.48, arm = 0.62 }
end

-- Bike geometry (the server builds the frames from these too).
RideRig.BIKE = {
	wheel = 2.2,
	front = Vector3.new(0, 1.1, -1.75),
	back = Vector3.new(0, 1.1, 1.75),
	crank = Vector3.new(0, 0.85, 0.1),
	seat = Vector3.new(0, 2.05, 0.5), -- top of the seat post
	head = Vector3.new(0, 2.25, -1.25),
	bar = Vector3.new(0, 3.05, -1.45),
}
RideRig.TANDEM = {
	front = Vector3.new(0, 1.1, -3.0),
	back = Vector3.new(0, 1.1, 2.6),
	seat = Vector3.new(0, 2.05, -0.9),
	seat2 = Vector3.new(0, 2.05, 1.2),
	crank = Vector3.new(0, 0.85, -1.5),
	crank2 = Vector3.new(0, 0.85, 0.8),
	head = Vector3.new(0, 2.25, -2.55),
	bar = Vector3.new(0, 3.05, -2.75),
	stoker = Vector3.new(0, 2.75, -0.15), -- the back rider's bars
}
RideRig.SCOOTER = {
	seat = Vector3.new(0, 1.9, 0.6),
	tiller = Vector3.new(0, 2.85, -0.95), -- top of the tiller
}
RideRig.PEDALO = {
	seat = Vector3.new(0, 1.0, 0.4),
	crank = Vector3.new(0, 0.75, -0.95),
	lever = Vector3.new(0.85, 1.58, -0.31),
}

local B, T, S, P = RideRig.BIKE, RideRig.TANDEM, RideRig.SCOOTER, RideRig.PEDALO
-- saddle tops: the saddle block sits 0.1 above the post and is 0.18 thick
local SADDLE = Vector3.new(0, 0.19, 0.05)

RideRig.KINDS = {
	bike = {
		rider = {
			seat = B.seat + SADDLE,
			grips = { left = B.bar + Vector3.new(-0.85, 0.05, 0.25), right = B.bar + Vector3.new(0.85, 0.05, 0.25) },
			crank = crank(B.crank),
			lean = 16,
			straddle = true,
		},
		fitToPedals = true,
	},
	tandem = {
		rider = {
			seat = T.seat + SADDLE,
			grips = { left = T.bar + Vector3.new(-0.85, 0.05, 0.25), right = T.bar + Vector3.new(0.85, 0.05, 0.25) },
			crank = crank(T.crank),
			lean = 16,
			straddle = true,
		},
		passenger = {
			seat = T.seat2 + SADDLE,
			grips = { left = T.stoker + Vector3.new(-0.47, 0, 0.1), right = T.stoker + Vector3.new(0.47, 0, 0.1) },
			crank = crank(T.crank2),
			lean = 18,
			straddle = true,
		},
		fitToPedals = true,
	},
	scooter = {
		rider = {
			seat = S.seat + Vector3.new(0, 0.04, 0), -- a thick cushion
			grips = { left = S.tiller + Vector3.new(-0.59, 0.05, 0.1), right = S.tiller + Vector3.new(0.59, 0.05, 0.1) },
			feet = { left = Vector3.new(-0.38, 0.845, -0.45), right = Vector3.new(0.38, 0.845, -0.45) },
			lean = 6,
		},
		fitToPedals = false,
	},
	pedalo = {
		rider = {
			seat = P.seat + Vector3.new(0, 0.005, 0),
			-- one hand on the steering lever, the other on the swan's wing
			grips = { left = Vector3.new(-1.15, 1.5, 0.3), right = P.lever + Vector3.new(0, 0.02, 0.05) },
			crank = { centre = P.crank, x = 0.45, arm = 0.5 },
			lean = -8,
		},
		fitToPedals = false,
	},
} :: { [string]: Kind }

-- The body --------------------------------------------------------------------

-- A body joint: a Motor6D, or the AnimationConstraint newer Roblox bodies
-- use. Either way the child part sits at part0 * c0 * Transform * c1:Inverse().
export type Joint = { inst: Instance, c0: CFrame, c1: CFrame }

export type Body = {
	model: Model,
	root: BasePart,
	m: { [string]: Joint }, -- joints by name
	sizes: { [string]: Vector3 }, -- part sizes by name
	hip: Vector3, -- middle of the hip joints, in the root's space
	leg: number, -- hip joint to sole
	thigh: number, -- half the thickness of a thigh
}

-- `name` on `part` (the child part of the joint), as a Joint.
function RideRig.joint(part: Instance, name: string): Joint?
	local j = part:FindFirstChild(name)
	if j and j:IsA("Motor6D") then
		return { inst = j, c0 = j.C0, c1 = j.C1 }
	elseif j and j:IsA("AnimationConstraint") then
		local a0, a1 = j.Attachment0, j.Attachment1
		if a0 and a1 then
			return { inst = j, c0 = a0.CFrame, c1 = a1.CFrame }
		end
	end
	return nil
end

-- Sets a joint's animated turn (both kinds have Transform).
function RideRig.set(inst: Instance, cf: CFrame)
	if inst:IsA("Motor6D") or inst:IsA("AnimationConstraint") then
		(inst :: any).Transform = cf
	end
end

local JOINTS: { [string]: string } = {
	Root = "LowerTorso",
	Waist = "UpperTorso",
	Neck = "Head",
	LeftHip = "LeftUpperLeg",
	LeftKnee = "LeftLowerLeg",
	LeftAnkle = "LeftFoot",
	RightHip = "RightUpperLeg",
	RightKnee = "RightLowerLeg",
	RightAnkle = "RightFoot",
	LeftShoulder = "LeftUpperArm",
	LeftElbow = "LeftLowerArm",
	LeftWrist = "LeftHand",
	RightShoulder = "RightUpperArm",
	RightElbow = "RightLowerArm",
	RightWrist = "RightHand",
}

-- The joints and sizes of an R15 body, or nil if it isn't one.
function RideRig.measure(model: Model): Body?
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local m: { [string]: Joint } = {}
	local sizes: { [string]: Vector3 } = {}
	for joint, partName in JOINTS do
		local p = model:FindFirstChild(partName)
		local j = if p then RideRig.joint(p, joint) else nil
		if not p or not p:IsA("BasePart") or not j then
			return nil
		end
		m[joint] = j
		sizes[partName] = p.Size
	end
	-- the rest pose, from the joints (whatever the body is doing just now)
	local lower = m.Root.c0 * m.Root.c1:Inverse()
	local l = (lower * m.LeftHip.c0).Position
	local r = (lower * m.RightHip.c0).Position
	local hip = (l + r) / 2
	local thighLen = (m.RightHip.c1:Inverse() * m.RightKnee.c0).Position.Magnitude
	local shinLen = (m.RightKnee.c1:Inverse() * m.RightAnkle.c0).Position.Magnitude
	local foot = sizes.RightFoot
	local ankleToSole = m.RightAnkle.c1.Position.Y + foot.Y / 2
	return {
		model = model,
		root = root,
		m = m,
		sizes = sizes,
		hip = hip,
		leg = thighLen + shinLen + ankleToSole,
		thigh = math.min(sizes.RightUpperLeg.Z, sizes.RightUpperLeg.X) / 2,
	}
end

-- How far the hip joints sit above the saddle: just above a narrow bike
-- saddle (the thighs go either side), or a thigh's thickness up on a seat.
function RideRig.lift(body: Body, place: Place): number
	return if place.straddle then 0.12 else body.thigh + 0.03
end

-- How big to make `kind` for this body (1 = as built).
function RideRig.scale(body: Body, kindName: string): number
	local kind = RideRig.KINDS[kindName]
	if not kind then
		return 1
	end
	if not kind.fitToPedals then
		return math.clamp(body.leg / RideRig.REF_LEG, 0.75, 1.35)
	end
	local place = kind.rider
	local c = place.crank :: Crank
	-- hip to the lowest pedal's top should be about 96% of the leg
	local want = body.leg * 0.96
	local function reach(f: number): number
		local hip = place.seat * f + Vector3.new(0, RideRig.lift(body, place), 0)
		local pedal = (c.centre + Vector3.new(0, -c.arm + 0.04, 0)) * f
		return (hip - pedal).Magnitude
	end
	local lo, hi = 0.55, 1.5
	for _ = 1, 24 do
		local mid = (lo + hi) / 2
		if reach(mid) > want then
			hi = mid
		else
			lo = mid
		end
	end
	return (lo + hi) / 2
end

-- Where the root goes in the (scaled) vehicle's space so the hips sit on
-- the saddle, facing forward.
function RideRig.rootIn(body: Body, place: Place, f: number): CFrame
	local hipAt = place.seat * f + Vector3.new(0, RideRig.lift(body, place), 0)
	return CFrame.new(hipAt - body.hip)
end

-- Two-joint IK ---------------------------------------------------------------

-- a frame whose Y axis is `dir` and whose Z axis leans towards `pole`
local function basis(dir: Vector3, pole: Vector3): CFrame
	local y = dir.Unit
	local z = pole - y * y:Dot(pole)
	if z.Magnitude < 1e-4 then
		z = if math.abs(y.Z) < 0.9 then Vector3.new(0, 0, 1) else Vector3.new(1, 0, 0)
		z -= y * y:Dot(z)
	end
	z = z.Unit
	local x = y:Cross(z)
	return CFrame.fromMatrix(Vector3.zero, x, y, z)
end

-- the smallest turn taking `a` onto `b`
local function turn(a: Vector3, b: Vector3): CFrame
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-6 then
		return CFrame.identity
	end
	local cos = math.clamp(a.Unit:Dot(b.Unit), -1, 1)
	return CFrame.fromAxisAngle(axis.Unit, math.acos(cos))
end

-- One limb: `upper` joint (hip/shoulder), `middle` (knee/elbow), `lower`
-- (ankle/wrist). `frame` is the world frame of the upper joint before it
-- turns. Puts the lower joint at `target`, bending towards `pole` (world),
-- from a rest pose that bends towards `restPole` (in the joint's frame).
-- Writes the upper and middle transforms into `out` and returns the world
-- frame of the lower joint (before it turns).
local function limb(out: { [Instance]: CFrame }, frame: CFrame, upper: Joint, middle: Joint, lower: Joint, target: Vector3, pole: Vector3, restPole: Vector3): CFrame
	local k0 = (upper.c1:Inverse() * middle.c0).Position
	local e0 = (middle.c1:Inverse() * lower.c0).Position
	local a, b = k0.Magnitude, e0.Magnitude
	local origin = frame.Position
	local toward = target - origin
	local d = math.clamp(toward.Magnitude, math.abs(a - b) + 1e-3, a + b - 1e-3)
	local dir = if toward.Magnitude > 1e-4 then toward.Unit else Vector3.new(0, -1, 0)
	local side = pole - dir * dir:Dot(pole)
	side = if side.Magnitude > 1e-4 then side.Unit else Vector3.new(0, 0, -1)
	local x = (a * a - b * b + d * d) / (2 * d)
	local y = math.sqrt(math.max(a * a - x * x, 0))
	local knee = origin + dir * x + side * y
	local finish = origin + dir * d
	-- upper joint: rest limb (k0, bending to restPole) onto the new one
	local kd = frame:VectorToObjectSpace(knee - origin)
	local poleLocal = frame:VectorToObjectSpace(side)
	local t1 = basis(kd, poleLocal) * basis(k0, restPole):Inverse()
	out[upper.inst] = t1
	local upperPart = frame * t1 * upper.c1:Inverse()
	-- middle joint: a plain hinge onto the lower half
	local f2 = upperPart * middle.c0
	local ed = f2:VectorToObjectSpace(finish - knee)
	local t2 = turn(e0, ed)
	out[middle.inst] = t2
	local lowerPart = f2 * t2 * middle.c1:Inverse()
	return lowerPart * lower.c0
end

export type Pose = {
	transforms: { [Instance]: CFrame },
	-- where things ended up (world), for checking
	hands: Spot,
	feet: Spot,
	hips: Vector3,
}

local function rot(deg: number): CFrame
	return CFrame.Angles(math.rad(deg), 0, 0)
end

-- The pose for `body` (its root at `rootCF`) sitting on a vehicle at
-- `vehicle` (already scaled by `f`), turning its pedals to `crankAngle`.
function RideRig.pose(body: Body, rootCF: CFrame, vehicle: CFrame, place: Place, f: number, crankAngle: number): Pose
	local m = body.m
	local out: { [Instance]: CFrame } = {}
	local spin = CFrame.Angles(-crankAngle, 0, 0)
	local vrot = vehicle.Rotation
	-- torso: lean forward from the waist, head up to look ahead
	out[m.Root.inst] = CFrame.identity
	local waist = rot(-place.lean)
	out[m.Waist.inst] = waist
	out[m.Neck.inst] = rot(place.lean * 0.75)
	local lower = rootCF * m.Root.c0 * m.Root.c1:Inverse()
	local upper = lower * m.Waist.c0 * waist * m.Waist.c1:Inverse()
	local forward = vrot:VectorToWorldSpace(Vector3.new(0, 0, -1))
	local up = vrot:VectorToWorldSpace(Vector3.new(0, 1, 0))
	local result: Pose = {
		transforms = out,
		hands = { left = Vector3.zero, right = Vector3.zero },
		feet = { left = Vector3.zero, right = Vector3.zero },
		hips = (rootCF * CFrame.new(body.hip)).Position,
	}
	for _, sideName in { "Left", "Right" } do
		local s = if sideName == "Left" then -1 else 1
		-- legs: the sole on the pedal (or the footrest), knee forward
		local hipJ, kneeJ, ankleJ = m[sideName .. "Hip"], m[sideName .. "Knee"], m[sideName .. "Ankle"]
		local footSize = body.sizes[sideName .. "Foot"]
		local sole: Vector3
		local c = place.crank
		if c then
			local offset = spin:VectorToWorldSpace(Vector3.new(0, s * c.arm, 0))
			local pedal = c.centre + Vector3.new(s * c.x, 0, 0) + offset
			sole = vehicle:PointToWorldSpace((pedal + Vector3.new(0, 0.04, 0)) * f)
		else
			local feet = place.feet :: Spot
			local spot = if s < 0 then feet.left else feet.right
			sole = vehicle:PointToWorldSpace(spot * f)
		end
		-- the foot flat on it, the ankle above
		local ankleIn = ankleJ.c1.Position + Vector3.new(0, footSize.Y / 2, 0)
		local ankleTarget = sole + vrot:VectorToWorldSpace(ankleIn)
		local legFrame = lower * hipJ.c0
		local kneePole = forward + vrot:VectorToWorldSpace(Vector3.new(s * 0.12, 0, 0))
		local ankleFrame = limb(out, legFrame, hipJ, kneeJ, ankleJ, ankleTarget, kneePole, legFrame.Rotation:VectorToObjectSpace(forward))
		local ankleT = ankleFrame.Rotation:Inverse() * vrot * ankleJ.c1.Rotation
		out[ankleJ.inst] = ankleT
		local foot = ankleFrame * ankleT * ankleJ.c1:Inverse()
		local sole2 = (foot * CFrame.new(0, -footSize.Y / 2, 0)).Position
		if s < 0 then
			result.feet.left = sole2
		else
			result.feet.right = sole2
		end
		-- arms: the hand round the grip, elbows out and down
		local shoulderJ, elbowJ, wristJ = m[sideName .. "Shoulder"], m[sideName .. "Elbow"], m[sideName .. "Wrist"]
		local grip = vehicle:PointToWorldSpace((if s < 0 then place.grips.left else place.grips.right) * f)
		local armFrame = upper * shoulderJ.c0
		local reach = wristJ.c1.Position.Magnitude
		local back = armFrame.Position - grip
		local wristTarget = grip + (if back.Magnitude > 1e-4 then back.Unit else up) * reach
		local elbowPole = vrot:VectorToWorldSpace(Vector3.new(s * 0.45, -0.35, 0.8))
		local wristFrame = limb(out, armFrame, shoulderJ, elbowJ, wristJ, wristTarget, elbowPole, armFrame.Rotation:VectorToObjectSpace(-forward))
		out[wristJ.inst] = CFrame.identity
		local hand = wristFrame * wristJ.c1:Inverse()
		if s < 0 then
			result.hands.left = hand.Position
		else
			result.hands.right = hand.Position
		end
	end
	return result
end

-- Every joint a pose touches, to put back afterwards.
function RideRig.joints(body: Body): { Instance }
	local list = {}
	for _, j in body.m do
		table.insert(list, j.inst)
	end
	return list
end

return RideRig
