extends Node
const PATH:="user://career.cfg"
const COST:=[1450,850,400]
const TANK:=[55.,35.,8.]
const NAMES:=["ميكروباص","تمناية","توك توك"]
var balance:=250
var owned:=[false,false,false]
var fuel:=TANK.duplicate()
var dents:=[Vector4.ZERO,Vector4.ZERO,Vector4.ZERO]
var health:=[100.,100.,100.]
var earnings:=0
var expenses:=0
var mileage:=0.
var sky:=0
var rain:=false
var pedal:=false
var mirror:=true
var dirty:=false
var elapsed:=0.
const KEYS:=["dents","balance","owned","fuel","health","earnings","expenses","mileage","sky","rain","pedal","mirror"]

func _ready():
	var file:=ConfigFile.new()
	if file.load(PATH)==OK:
		for key in KEYS: set(key,file.get_value("profile",key,get(key)))

func save():
	var file:=ConfigFile.new()
	for key in KEYS: file.set_value("profile",key,get(key))
	dirty=file.save(PATH)!=OK
	elapsed=0.

func _process(dt):
	elapsed+=dt
	if dirty and elapsed>12: save()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST] and dirty: save()

func drive(meters:float,load_factor:float,throttle:float):
	var v:=Settings.vehicle
	mileage+=meters
	fuel[v]=maxf(0,fuel[v]-meters*[.000147,.000106,.000037][v]*(.78+.38*throttle+.2*load_factor))
	health[v]=maxf(0,health[v]-meters*.00028)
	dirty=true

func collect(fare:int)->int:
	var hire:=0 if owned[Settings.vehicle] else ceili(fare*.2)
	earnings+=fare
	balance+=fare-hire
	expenses+=hire
	save()
	return fare-hire

func price(index:int)->int:
	var v:=Settings.vehicle
	match index:
		0: return COST[v] if not owned[v] else 0
		1: return ceili((TANK[v]-fuel[v])*12.)
		_: return ceili((100.-health[v])*1.5)

func pay(index:int)->bool:
	var v:=Settings.vehicle
	var amount:=price(index)
	if amount<=0: return false
	if amount>balance:
		if index!=1: return false
		# An emergency litre avoids stranding a driver with no earnings.
		if balance<12 and fuel[v]<.1:
			fuel[v]=1.
			save()
			return true
		if balance<12: return false
		amount=balance
		fuel[v]+=amount/12.
	else:
		match index:
			0: owned[v]=true
			1: fuel[v]=TANK[v]
			2:
				health[v]=100.
				dents[v]=Vector4.ZERO
	expenses+=amount
	balance-=amount
	save()
	return true
