extends Node

var samples := {}
var voices := []
var cursor := 0
var quiet := false

func _ready():
	for i in 10:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for row in [["swing",220,.21,.46],["hit",114,.27,.61],["bell",660,1.2,.01],["guard",1180,.72,.14],["roll",88,.28,.34],["quake",73,.61,.47],["hurt",134,.36,.35],["step",51,.17,.42],["low",55,2.9,0],["high",82,2.6,0],["chime",440,1.6,0]]:
		var data := PackedByteArray()
		var phase := 0.0
		var n := int(row[2]*22050)
		data.resize(n*2)
		var tonal: bool = row[2] > .65
		var wind := 0.0
		for i in n:
			var t := float(i)/n
			phase += TAU*row[1]/22050.0*(1.0 if tonal else 1.0-.84*t)
			wind = lerpf(wind,rng.randf_range(-1,1),.23 if row[0]=="swing" else .64)
			var tone := sin(phase)*.5 + sin(phase*2.01)*.19 + sin(phase*3.04)*.12
			var a := minf(t*(8 if row[2]>2 else 60),1.0)*pow(1-t,2.5)
			var sample := lerpf(tone,wind,row[3])*a
			data.encode_s16(i*2,int(sample*30000))
		var wav := AudioStreamWAV.new()
		wav.mix_rate = 22050
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.data = data
		samples[row[0]] = wav

func play(key, pitch = 1.0, volume = -6):
	if quiet: return
	var v = voices[cursor]
	cursor = (cursor+1)%voices.size()
	v.stream = samples[key]
	v.pitch_scale = pitch
	v.volume_db = volume
	v.play()
