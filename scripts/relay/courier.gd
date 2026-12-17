extends Node2D
## Pose in art pixels. The runner owns motion, this rig only reads its contacts.
const UNIT := 2.0
const Motion = preload("res://scripts/relay/courier_motion.gd")
var motion := Motion.new()
const INK := Color("101012")
const HAIR := Color("211e23")
const HAIR_EDGE := Color("503832")
const SKIN := Color("f2b77e")
const SHADE := Color("ad6347")
const COLLAR := Color("57575a")
const LINEN := Color("222225")
const FOLD := Color("353539")
const DENIM := Color("202023")
const LIGHT := Color("dbdbd9")
const SOLE := Color("4b4b4e")

@onready var runner = get_parent()
var on_rail := false
var grounded := false
var soles: Array[Vector2] = [Vector2(-2,9.5),Vector2(2,9.5)]
var tilts: Array[float] = [0.0,0.0]
var planted: Array[bool] = [false,false]
var hip := Vector2(0,-1)
var speed := 0.0
var angle := 0.0
var previous := Vector2.ZERO
var dust: Array[Dictionary] = []
var down := Vector2.DOWN
var forward := Vector2.RIGHT

func _physics_process(delta: float) -> void:
	var was_grounded := grounded
	grounded = on_rail or (runner.contacts_valid and runner.is_on_floor()
		and runner.state != runner.State.HOOK_PULL and runner.engaged_anchor == null)
	down = runner.gravity_down
	forward = runner._right()*runner.facing
	var target := down.angle()-PI*.5
	var travel: Vector2 = runner.global_position-previous
	var reset := travel.length_squared()>4900
	angle = target if grounded or reset else lerp_angle(angle,target,1.-exp(-18.*delta))
	var movement := travel.dot(forward)/UNIT
	speed = 0. if on_rail else clampf(absf(runner.velocity.dot(forward))/runner.movement.max_speed,0.,1.)
	var support := _support() if grounded else {}
	grounded = not support.is_empty()
	motion.advance(runner,grounded,on_rail,speed,movement,delta,reset)
	# Turn the pose toward the dash only during flight. Both the contact
	# solver and the gravity frame remain independent of this rotation.
	var pose_angle := angle
	if motion.state == Motion.State.DASH and not grounded:
		pose_angle += forward.angle_to(runner.dash_direction)*motion.dash_tilt()
	transform = Transform2D(Vector2.from_angle(pose_angle)*runner.facing*UNIT,Vector2.DOWN.rotated(pose_angle)*UNIT,Vector2.ZERO)
	if grounded:
		_stance(support)
		if not was_grounded and not reset and not on_rail:
			for i in 2:
				if planted[i]: _puff(soles[i])
	else:
		_airborne()
	previous = runner.global_position
	for mote in dust:
		mote.p += mote.v*delta
		mote.life -= delta
	while not dust.is_empty() and dust[0].life <= 0: dust.pop_front()
	queue_redraw()

# The rectangular collider touches a hill at its uphill corner. Probe the actual
# sole positions in the local gravity frame, including when walking up a wall.
func _surface(x: float) -> Dictionary:
	if on_rail: return {"position":global_position+forward*x*UNIT+down*17,"normal":-down}
	var start := global_position+forward*x*UNIT
	var query := PhysicsRayQueryParameters2D.create(start,start+down*58,runner.collision_mask,[runner.get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.dot(-down)<.35: return {}
	return hit

func _support() -> Dictionary:
	var support := _surface(0)
	# At a lip the body can still stand with its centre past the end of the bank.
	if support.is_empty():
		var half := 13.99 if absf(down.y)>.5 else 18.99
		for edge in [-half,half]:
			support = _surface(edge/UNIT)
			if not support.is_empty():
				break
	return support

func _stance(support: Dictionary) -> void:
	var centre: float = (support.position-global_position).dot(forward)/UNIT
	var mid_y := 0.
	for i in 2:
		var pose := motion.foot(i)
		var x := centre+pose.x
		var lift := pose.y
		var hit := _surface(x)
		# Pull the foot inward at an unsupported edge instead of planting in air.
		if hit.is_empty():
			var outer := x
			x = centre
			hit = support
			for j in 4:
				var test := (outer+x)*.5
				var nearer := _surface(test)
				if nearer.is_empty(): outer = test
				else:
					x = test
					hit = nearer
		var y: float = (hit.position-global_position).dot(down)/UNIT
		tilts[i] = atan2(hit.normal.dot(forward),-hit.normal.dot(down))
		soles[i] = Vector2(x,y-lift)
		planted[i] = lift < .01
		mid_y += y*.5
	hip = Vector2(centre*.72,mid_y-11.+motion.compression())

func _airborne() -> void:
	hip = Vector2(0,-1)
	var pair := motion.air_feet()
	soles[0] = hip+Vector2(pair.x,pair.y)
	soles[1] = hip+Vector2(pair.z,pair.w)
	for i in 2: tilts[i] = clampf(-soles[i].x*.12,-.32,1.1)
	planted.fill(false)

func _puff(foot: Vector2) -> void:
	for i in 4:
		dust.append({"p":to_global(foot),"v":forward*(i-1.5)*26-down*(17+i%2*21),"life":.22})

func _box(p: Vector2,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(p.round(),Vector2(w,h)),c)

func _stroke(a: Vector2,b: Vector2,width: int,c: Color) -> void:
	var d := b-a
	var count := maxi(1,ceili(maxf(absf(d.x),absf(d.y))))
	for i in count+1:
		_box(a.lerp(b,float(i)/count)-Vector2.ONE*floorf(width*.5),width,width,c)

# Bend the knee forwards between the hip and the ankle. Landing compresses
# the legs while the boot stays in the same world-space contact.
func _leg(i: int) -> void:
	var start := hip+Vector2(.5 if i==1 else -.5,0)
	var ankle: Vector2 = soles[i]+Vector2(0,-1.5).rotated(tilts[i])
	var v := ankle-start
	var bend := minf(4.2,sqrt(maxf(0.,24.-v.length_squared()*.25)))
	var knee := start.lerp(ankle,.5)+v.orthogonal().normalized()*bend
	var shade := DENIM if i==1 else INK
	_stroke(start,knee,2,shade)
	_stroke(knee,ankle,2,shade)
	_box(ankle-Vector2(1,1),2,1,INK)
	draw_set_transform(soles[i],tilts[i])
	if planted[i]:
		draw_rect(Rect2(-2,0,5,1),Color("090e13bb"))
	draw_rect(Rect2(-1,-2,2,2),INK)
	draw_rect(Rect2(-1,-1,3,1),INK)
	draw_rect(Rect2(1,-1,1,1),SOLE)
	draw_set_transform(Vector2.ZERO)

func _head(p: Vector2) -> void:
	# Five-pixel profile with a clipped nape and a swept forelock.
	_box(p+Vector2(-2,-3),5,3,HAIR)
	_box(p+Vector2(-1,-4),3,1,HAIR)
	_box(p+Vector2(-1,-4),1,1,HAIR_EDGE)
	_box(p+Vector2(2,-3),2,1,HAIR)
	_box(p+Vector2(-2,0),2,1,INK)
	_box(p+Vector2(-1,-1),1,1,SHADE)
	_box(p+Vector2(0,-1),3,2,SKIN)
	_box(p+Vector2(0,1),2,1,SHADE)
	_box(p+Vector2(0,0),1,1,HAIR_EDGE)

func _draw() -> void:
	for mote in dust:
		_box(to_local(mote.p),1,1,Color(LIGHT,mote.life*2.5))
	var lean := motion.lean()
	var shoulder := hip+Vector2(lean,-sqrt(maxf(1.,29.-lean*lean)))
	var neck := shoulder+Vector2(lean*.17,-.2)
	_leg(0)
	_arm(0,shoulder)
	_leg(1)
	_stroke(hip,shoulder,3,INK)
	_box(hip-Vector2(2,0),4,1,DENIM)
	_box(shoulder+Vector2(1,1),1,1,LIGHT if runner.dash_available else DENIM)
	_head(neck+Vector2(lean*.32,-3+maxf(0,lean-2)*.45))
	_box(neck+Vector2(-1,-1),3,1,COLLAR)
	_arm(1,shoulder)

func _arm(i: int,shoulder: Vector2) -> void:
	var base := shoulder+Vector2(-1 if i else 1,0)
	var hand := shoulder+motion.hand(i)
	if i and runner.state == runner.State.HOOK_PULL and is_instance_valid(runner.hook_target):
		hand = shoulder+to_local(runner.hook_target.global_position).normalized()*7
	elif runner.carried:
		hand = shoulder+Vector2(3 if i else -3,-5)
	var v := hand-base
	var bend := minf(2.5,sqrt(maxf(0.,11.-v.length_squared()*.25)))
	var elbow := base.lerp(hand,.5)-v.orthogonal().normalized()*bend
	_stroke(base,elbow,1,FOLD if i else INK)
	_stroke(elbow,hand,1,LINEN)
	_box(hand,1,1,SKIN if i else SHADE)
