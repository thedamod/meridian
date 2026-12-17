extends RefCounted
## Animation is sampled after movement. No pose writes to the physics body.
enum State { IDLE, RUN, JUMP, FALL, DASH, LAND, HOOK, ORBIT, CLIMB, RIDE }
const COUNT := [32,16,8,8,7,6,6,8,16,32]
const RATE := [7.,60.,23.,27.,55.,45.,28.,15.,60.,7.]
# One full stride. The opposite leg samples the same track half a cycle later.
# Each key gives fore/aft position and sole clearance in art pixels.
const STEP := [
	Vector2(7,0),Vector2(5,0),Vector2(3,0),Vector2(1,0),
	Vector2(-1,0),Vector2(-3,0),Vector2(-5,0),Vector2(-7,0),
	Vector2(-8,1),Vector2(-8,3),Vector2(-6,5),Vector2(-4,6),
	Vector2(-1,6),Vector2(2,5),Vector2(5,3),Vector2(7,1)
]
const BOB := [1,2,2,1,0,0,0,1]
# Idle hand tracks include a weight shift, a two-handed stretch and recovery.
const REST := [
	Vector2(-2,6),Vector2(-2,6),Vector2(-2,6),Vector2(-2,6),
	Vector2(-2,6),Vector2(-1,6),Vector2(-1,6),Vector2(-1,6),
	Vector2(-2,6),Vector2(-2,6),Vector2(-2,6),Vector2(-2,6),
	Vector2(-2,5),Vector2(-3,4),Vector2(-4,2),Vector2(-5,0),
	Vector2(-5,-3),Vector2(-4,-5),Vector2(-3,-7),Vector2(-2,-8),
	Vector2(-1,-8),Vector2(-2,-8),Vector2(-3,-8),Vector2(-4,-7),
	Vector2(-4,-6),Vector2(-5,-4),Vector2(-6,-2),Vector2(-5,1),
	Vector2(-4,4),Vector2(-3,5),Vector2(-2,6),Vector2(-2,6)
]
# Paired foot coordinates relative to the pelvis. Takeoff extends into a
# knee tuck, the fall opens into a split stance, the dash trails both boots.
const JUMP := [
	Vector4(-4,10,4,9),Vector4(-6,9,4,7),Vector4(-7,8,4,5),Vector4(-8,6,3,4),
	Vector4(-7,5,2,4),Vector4(-6,5,3,5),Vector4(-5,6,4,5),Vector4(-4,7,4,6)
]
const FALL := [
	Vector4(-4,7,4,6),Vector4(-5,7,4,7),Vector4(-6,7,4,8),Vector4(-7,7,3,9),
	Vector4(-7,8,3,10),Vector4(-6,8,3,10),Vector4(-5,9,2,10),Vector4(-4,9,2,11)
]
const DASH := [
	Vector4(-4,8,4,6),Vector4(-7,6,2,6),Vector4(-9,3,-2,6),Vector4(-10,1,-5,5),
	Vector4(-10,2,-6,5),Vector4(-9,3,-4,6),Vector4(-7,5,0,7)
]
const LAND := [1,3,4,3,2,1]
var state := State.FALL
var frame := 0
var elapsed := 0.
var stride := 0.
# One step per physics tick at full speed. Scales down with actual travel.
const RUN_FRAME_DISTANCE := 3.125

func _next(body, grounded: bool, riding: bool, speed: float) -> State:
	if riding: return State.RIDE
	if body.state == body.State.DASH: return State.DASH
	if body.state == body.State.HOOK_PULL: return State.HOOK
	if body.engaged_anchor: return State.ORBIT
	if not grounded:
		return State.JUMP if body.velocity.dot(body.gravity_down)<-30 else State.FALL
	if state in [State.JUMP,State.FALL,State.HOOK,State.ORBIT]: return State.LAND
	if state == State.LAND and elapsed < COUNT[state]/RATE[state]: return State.LAND
	if speed < .04: return State.IDLE
	return State.CLIMB if body.on_walkable_surface else State.RUN

func advance(body, grounded: bool, riding: bool, speed: float, distance: float, delta: float, reset: bool) -> void:
	elapsed += delta
	var next := _next(body,grounded,riding,speed)
	if next != state or reset:
		elapsed = 0.
		if next in [State.RUN,State.CLIMB] and state not in [State.RUN,State.CLIMB]: stride = 0.
		state = next
	if state in [State.RUN,State.CLIMB]:
		stride = fposmod(stride+absf(distance)/RUN_FRAME_DISTANCE,COUNT[state])
		frame = int(stride)
	elif state in [State.IDLE,State.RIDE,State.ORBIT]:
		frame = int(elapsed*RATE[state]) % COUNT[state]
	else:
		frame = mini(COUNT[state]-1,int(elapsed*RATE[state]))

func dash_tilt() -> float:
	return [0.,.32,.75,1.,1.,.78,.34][frame] if state == State.DASH else 0.

func foot(i: int) -> Vector2:
	if state in [State.RUN,State.CLIMB]: return STEP[(frame+8*i)%16]
	if state == State.DASH: return Vector2((-1 if i==0 else 1)*[3,4,5,6,6,5,4][frame],0)
	return Vector2(-2 if i == 0 else 2,0)

func air_feet() -> Vector4:
	match state:
		State.JUMP: return JUMP[frame]
		State.DASH: return DASH[frame]
		State.HOOK: return DASH[mini(frame+1,4)]
		State.ORBIT: return FALL[[2,3,4,5,6,5,4,3][frame]]
	return FALL[frame]

func compression() -> float:
	match state:
		State.RUN,State.CLIMB: return BOB[frame%8]+1.
		State.LAND: return LAND[frame]
		State.DASH: return [2,3,4,5,5,4,3][frame]
		State.IDLE,State.RIDE: return 1. if frame in [5,6,7,13,14,27,28] else 0.
	return 0.

func lean() -> float:
	match state:
		State.IDLE,State.RIDE: return -1. if frame in range(18,25) else 0.
		State.RUN,State.CLIMB: return 1.
		State.JUMP: return [2,2,1,1,1,0,0,0][frame]
		State.DASH: return [2,4,5,6,6,5,3][frame]
		State.LAND: return [1,2,3,2,1,0][frame]
		State.HOOK: return 3.
	return 1.

func hand(i: int) -> Vector2:
	var side := -1 if i==0 else 1
	match state:
		State.IDLE,State.RIDE:
			var p: Vector2 = REST[frame]
			return p if i==1 else Vector2(-p.x,p.y)
		State.RUN,State.CLIMB:
			var k := (frame+(1-i)*8)%16
			var x: float = [5,5,4,2,0,-2,-3,-4,-5,-5,-4,-3,-1,1,3,4][k]
			return Vector2(x,6.-absf(x)*.96)
		State.DASH: return Vector2(-[2,4,6,7,7,6,5][frame],side*2+1)
		State.JUMP: return Vector2(-side*[3,4,5,5,4,4,3,3][frame],2+side*[0,2,3,4,4,3,2,1][frame])
		State.FALL,State.ORBIT: return Vector2(side*[3,4,5,6,6,5,4,4][frame],[3,2,1,0,-1,-2,-2,-1][frame])
		State.LAND: return Vector2(side*[4,5,5,4,3,2][frame],frame+1)
	return Vector2(-4,4)
