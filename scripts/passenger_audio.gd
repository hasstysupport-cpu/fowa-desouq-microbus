extends AudioStreamPlayer

var clips:={}
var cooldown:=0.
var warned:=-1
var paid:=-1
var drive
var last:=""
var hail_timer:=0.
var hail_count:=0
var voice_enabled:=true

func setup(scene):
	drive=scene
	for key in ["hello","seat","move","fare","side","stop","thanks","slow","station","hail","hail2","window","sure","sit","go","careful"]:
		clips[key]=load("res://assets/sfx/rider_"+key+".ogg")
	volume_db=-5

func say(key:String,priority:=false):
	if not voice_enabled or not clips.has(key): return
	if not priority and (playing or cooldown>0.): return
	if playing and priority: stop()
	stream=clips[key]
	last=key
	play()
	cooldown=stream.get_length()+1.5

func _process(dt:float):
	cooldown-=dt
	var n:int=drive.next_stop_idx
	if drive.ride_done or drive.bus.door_open or drive.passengers<=0 or n>=drive.stops.size(): return
	var distance:float=drive.bus.position.distance_to(drive.stops[n])
	if warned!=n and distance<54 and distance>14:
		warned=n
		say("station" if "محطة" in drive.names[n] else "side" if n%2 else "stop",true)
	elif paid!=n and cooldown<=0 and distance>85 and absf(drive.bus.speed)>4.:
		paid=n
		say("fare")
	elif drive.bus.impact>.36 and cooldown<=0:
		say("slow")
