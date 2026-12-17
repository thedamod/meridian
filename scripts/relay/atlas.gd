extends RefCounted
## A continuous east / west / east route through three elevations.
const DATA := preload("res://scripts/relay/rooms.gd").ROOMS
const STRIDE := 2080.0
const RISE := 1200.0
const WIDTH := 1280.0
const RIGHT := 9600.0
const STOPS := [
	[Vector2(3760,548),Vector2(3760,-790),1,8],
	[Vector2(9840,380),Vector2(9840,-655),4,5],
	[Vector2(-240,-1000),Vector2(-240,-1852),9,10],
	[Vector2(5840,-816),Vector2(5840,-2010),6,13],
]
static func facing(n: int) -> int:
	return -1 if n >= 5 and n < 10 else 1

static func origin(n: int) -> Vector2:
	var column := n%5 if facing(n)>0 else 4-n%5
	return Vector2(column*STRIDE+(WIDTH if facing(n)<0 else 0.0),-RISE*int(n/5))

static func point(n: int,p: Vector2) -> Vector2:
	return origin(n)+Vector2(p.x*facing(n),p.y)

static func local(n: int,p: Vector2) -> Vector2:
	return (p-origin(n))*Vector2(facing(n),1)

static func site(n: int) -> Dictionary:
	var room: Dictionary = DATA[n].duplicate(true)
	for key in ["start","exit","plate","cell","spark","pad_at"]:
		if key in room: room[key] = point(n,room[key])
	for key in ["anchors","hooks","spikes","walls"]:
		for spec in room.get(key,[]):
			var p := point(n,Vector2(spec[0],spec[1]))
			spec[0] = p.x - (spec[2] if key=="walls" and facing(n)<0 else 0)
			spec[1] = p.y
	if "flow" in room:
		for i in room.flow.size(): room.flow[i] = point(n,room.flow[i])
	if "lift" in room: room.lift.position += origin(n)
	return room

static func nearest(p: Vector2,tier: int) -> int:
	var col := clampi(roundi((p.x-WIDTH*.5)/STRIDE),0,4)
	return tier*5+(4-col if tier==1 else col)
