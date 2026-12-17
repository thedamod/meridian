extends Node

const TRACKS := [preload("res://assets/relay/water.ogg"),preload("res://assets/relay/brass.ogg"),preload("res://assets/relay/sky.ogg")]
var recording := false
var music := AudioStreamPlayer.new()
var muted := false:
	set(value):
		muted = value
		music.stream_paused = muted
		if muted:
			for voice in voices: voice.stop()
var clips := {}
var voices: Array[AudioStreamPlayer] = []
var next := 0
const NOTES := {
	"jump":[330,510,0.11], "dash":[440,85,0.15], "hook":[560,880,0.13],
	"release":[392,784,0.25], "lock":[247,494,0.32], "power":[493,988,0.65],
	"shard":[880,1320,0.36], "retry":[220,82,0.26], "door":[523,784,0.65],
	"cell":[350,262,0.17]
}
func set_zone(zone: int) -> void:
	if (not recording and AudioServer.get_driver_name() == "Dummy") or music.stream == TRACKS[zone]: return
	music.stream = TRACKS[zone]
	music.volume_db = -16
	music.play()
	music.stream_paused = muted

func _ready() -> void:
	add_child(music)
	for i in 6:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	for key in NOTES:
		var note: Array = NOTES[key]
		var clip := AudioStreamWAV.new()
		clip.mix_rate = 22050
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		var data := PackedByteArray()
		var count := int(note[2]*clip.mix_rate)
		data.resize(2*count)
		var phase := 0.0
		for i in count:
			var f := float(i)/count
			var freq := lerpf(note[0],note[1],smoothstep(0,0.45,f))
			phase += TAU * freq / clip.mix_rate
			var envelope := minf(1,f*36) * pow(1-f,2)
			var sample := sin(phase) + 0.31*sin(phase*2.005) + 0.18*sin(phase*3)
			data.encode_s16(2*i,int(sample*envelope*5200))
		clip.data = data
		clips[key] = clip

func play(key: String) -> void:
	if muted or (not recording and AudioServer.get_driver_name() == "Dummy"): return
	voices[next].stream = clips[key]
	voices[next].play()
	next = (next + 1) % voices.size()

func stop_all() -> void:
	music.stop()
	for voice in voices: voice.stop()
