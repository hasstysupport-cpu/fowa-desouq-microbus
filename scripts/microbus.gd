extends Node3D
## الميكروباص — نظام القيادة: أوتوماتيك أو مانوال + عجلة قيادة أنالوج + لمس

# --- إعدادات المحرك ---
const IDLE_RPM := 850.0
const MAX_RPM := 4200.0
const GEARS_TOP := [12.0, 20.0, 28.0, 36.0, 46.0]   # سرعة أقصى لكل عَلوبة (م/ث)
var power_base:float=[4.15,4.5,3.45][Settings.vehicle]
var decel:float=[8.6,8.15,6.7][Settings.vehicle]
const SHIFT_DURATION := .32
var shift_time := 0.0
var throttle := 0.0
var engaged_gear := 1

const STEER_RATE := 5.0           # سرعة لف العجلة

# --- حالة العربية ---
var speed := 0.0                  # م/ث (سالب = رجوع لورا)
var steer := 0.0                  # -1 شمال .. 1 يمين
var gear := 1                     # العَلوبة الحالية
var rpm := IDLE_RPM
var reverse := false
var selector := "D"
var door_open := false

func slot() -> String:
        if selector=="D" and Settings.transmission=="manual":
                return str(gear)
        return selector

func select_slot(value:String) -> bool:
        if door_open or (manual_clutch() and value!="N" and value!=slot() and clutch_input()<.5):
                return false
        var next := "D" if value.is_valid_int() else value
        if next!=selector and next!="N" and absf(speed)>.08 and (next!="D" or speed<0 or selector=="R"):
                return false
        if value.is_valid_int():
                var requested := value.to_int()
                if requested<1 or requested>5 or speed>GEARS_TOP[requested-1]*gear_scale*1.08:
                        return false
                gear=requested
        if next!=selector:
                shift.play()
                shift_time=SHIFT_DURATION
        selector=next
        reverse=next=="R"
        return true

var hand := false
var pitch := 0.0
var offroad := false

# --- لمس (من الـ HUD) ---
var touch_steer := 0.0
var touch_throttle := 0.0
var touch_brake := 0.0

# --- مراجع ---
var clutch:=0.
var touch_clutch:=0.
var drift:=0.
var bounce:=0.
var bounce_speed:=0.
var suspension_angle:=0.
var exhaust:=AudioStreamPlayer.new()

func manual_clutch()->bool:
        return Career.pedal and Settings.transmission=="manual"

func clutch_input()->float:
        return maxf(touch_clutch,1. if Input.is_physical_key_pressed(KEY_C) else 0.)

var braking:=0.0
var lock_angle:float=[.54,.59,.64][Settings.vehicle]
var lean:=0.0
var impact:=0.0
var mass:float=[2060.,940.,345.][Settings.vehicle]
var kick:=0.
var impact_delay:=0.
var horn_player: AudioStreamPlayer
var engine := AudioStreamPlayer.new()
var road_sound:=AudioStreamPlayer.new()
var knock:=AudioStreamPlayer.new()
var shift:=AudioStreamPlayer.new()
var yaw_rate:=0.0
var brake_pressure:=0.0
var half:Vector2=[Vector2(.89,2.39),Vector2(.7,1.62),Vector2(.66,1.34)][Settings.vehicle]
var gear_scale:float=[1.0,.8,.5][Settings.vehicle]


var body
var load_ratio := 0.0
var limit: float = [31.0,25.0,14.0][Settings.vehicle]
var wheelbase: float = [2.59,1.84,2.0][Settings.vehicle]

func _ready() -> void:
        body=preload("res://scripts/fleet.gd").new().build(self,Settings.vehicle)
        horn_player = AudioStreamPlayer.new()
        horn_player.stream = load("res://assets/sfx/horn.wav")
        horn_player.volume_db = -6.0
        add_child(horn_player)
        engine.stream = load("res://assets/sfx/%s.wav"%["diesel","carry","rickshaw"][Settings.vehicle])
        road_sound.stream=preload("res://assets/sfx/rolling.wav")
        knock.stream=preload("res://assets/sfx/knock.wav")
        shift.stream=preload("res://assets/sfx/shift.wav")
        for sound in [road_sound,knock,shift]:
                add_child(sound)
        shift.volume_db=-17
        road_sound.volume_db=-65
        road_sound.play()
        engine.volume_db = -20
        add_child(engine)
        engine.play()
        exhaust.stream=preload("res://assets/sfx/exhaust.ogg") if Settings.vehicle==2 else preload("res://assets/sfx/car_motor.ogg")
        add_child(exhaust)
        exhaust.volume_db=-28
        exhaust.play()


func _physics_process(dt: float) -> void:
        if get_tree().paused:
                return
        impact_delay=maxf(0.,impact_delay-dt)
        body.deform(Career.dents[Settings.vehicle],half)
        _process_input(dt)
        _process_engine(dt)
        _process_movement(dt)
        _suspension(dt)

func _suspension(dt:float):
        var delta_pos:=basis.z*wheelbase*.5
        var front:float=get_parent().city.bump_height(position-delta_pos)
        var back:float=get_parent().city.bump_height(position+delta_pos)
        var target:float=(front+back)*.5
        var omega:=13.0/(1.+.15*load_ratio)
        var step:=minf(dt,.04)
        bounce_speed+=((target-bounce)*omega*omega-1.18*omega*bounce_speed)*step
        bounce=clampf(bounce+bounce_speed*step,-.055,.175)
        suspension_angle=lerpf(suspension_angle,atan2(front-back,wheelbase),1.-exp(-step*12.))
        body.position.y=bounce
        body.rotation.x=suspension_angle-.014*pitch
        kick=move_toward(kick,0.,dt*.32)
        body.rotation.z=-lean*.65+kick
        for key in ["Steer_FL","Steer_FR","Steer_Front","Wheel_RL","Wheel_RR"]:
                if body.parts.has(key):
                        var axle:float=wheelbase*(.5 if key.begins_with("Steer") else -.5)
                        var lift:float=front if axle>0 else back
                        body.parts[key].position.y=body.rest[key].origin.y+lift-bounce-body.rotation.x*axle


func _process_input(dt: float) -> void:
        # --- البنزين والفرامل (كيبورد + زنادات الجويباد + لمس) ---
        var throttle_in := Input.get_action_strength("forward") + touch_throttle
        var brake_in := Input.get_action_strength("backward") + touch_brake
        throttle_in = clampf(throttle_in, 0.0, 1.0)
        brake_in = clampf(brake_in, 0.0, 1.0)

        # --- عجلة القيادة: الجويباد/العجلة الحقيقية بياخدوا أولوية ---
        var steer_target := 0.0
        var pads := Input.get_connected_joypads()
        var analog := 0.0
        for pad in pads:
                analog += Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
        analog = clampf(analog, -1.0, 1.0)

        if absf(touch_steer) > 0.02:
                steer_target = touch_steer
        elif pads.size() > 0 and absf(analog) > 0.06:
                steer_target = analog
        else:
                steer_target = Input.get_axis("left", "right")

        if Settings.invert_steer:
                steer_target = -steer_target
        steer_target = clampf(steer_target * Settings.steer_sensitivity, -1.0, 1.0)

        # مساعدة الثبات: تقليل اللف على السرعات العالية
        if Settings.steer_assist:
                steer_target /= 1.0 + absf(speed) * 0.015

        steer = lerpf(steer, steer_target, clampf(dt * STEER_RATE, 0.0, 1.0))

        # --- البوري ---
        if Input.is_action_just_pressed("horn"):
                horn_player.play()

        # --- العَلوبات (مانوال) ---
        if Settings.transmission == "manual":
                if Input.is_action_just_pressed("gear_up"):
                        select_slot(str(mini(gear + 1, 5)))
                if Input.is_action_just_pressed("gear_down"):
                        select_slot(str(maxi(gear - 1, 1)))

        # --- الرجوع لورا ---
        if Input.is_physical_key_pressed(KEY_R) and absf(speed)<.5:
                select_slot("R")
        elif Input.is_physical_key_pressed(KEY_F) and absf(speed)<.5:
                select_slot("D")


func _process_engine(dt: float) -> void:
        # --- اختيار العَلوبة أوتوماتيك ---
        if Settings.transmission == "auto" and shift_time<=0 and selector not in ["P","N"]:
                if reverse:
                        gear = 1
                elif gear<5 and speed>GEARS_TOP[gear-1]*gear_scale*.78:
                        gear += 1
                elif gear>1 and speed<GEARS_TOP[gear-2]*gear_scale*.56:
                        gear -= 1
        if engaged_gear!=gear:
                engaged_gear=gear
                shift.play()
                shift_time=SHIFT_DURATION
        shift_time=maxf(0,shift_time-dt)

        # --- محاكاة الـ RPM ---
        var top: float = 5.0 if reverse else GEARS_TOP[gear - 1]*gear_scale
        var ratio := clampf(absf(speed) / maxf(top, 1.0), 0.0, 1.0)
        var throttle_now := clampf(Input.get_action_strength("forward")+touch_throttle,0,1)
        var requested:=clampf(clutch_input() if manual_clutch() else sin(PI*shift_time/SHIFT_DURATION),0.,1.)
        clutch=move_toward(clutch,requested,dt*(12 if requested>clutch else 4.5))
        ratio=lerpf(ratio,throttle_now*.91,1. if selector in ["P","N"] else clutch)
        rpm = lerp(rpm, IDLE_RPM + ratio * (MAX_RPM - IDLE_RPM) + clampf(throttle_now, 0.0, 1.0) * 350.0, clampf(dt * 4.0, 0.0, 1.0))
        rpm = clampf(rpm, IDLE_RPM * 0.6, MAX_RPM)
        engine.pitch_scale = .38 + rpm / 1500.0
        road_sound.pitch_scale=.7+absf(speed)*.042
        road_sound.volume_db=linear_to_db(maxf(.0005,minf(absf(speed)/22,1)*(.29 if offroad else .14)))
        impact=move_toward(impact,0,dt*3)
        engine.volume_db = -21 + 6 * throttle_now
        exhaust.pitch_scale=clampf(rpm/1800.+.28,.65,2.6)*[.85,1.03,1.][Settings.vehicle]
        exhaust.volume_db=(-22 if Settings.vehicle==2 else -17)+5*throttle_now
        engine.stream_paused=Career.fuel[Settings.vehicle]<=0
        exhaust.stream_paused=engine.stream_paused


func _process_movement(dt: float) -> void:
        var throttle_in := Input.get_action_strength("forward") + touch_throttle
        var brake_in := Input.get_action_strength("backward") + touch_brake
        throttle_in = clampf(throttle_in, 0.0, 1.0)
        brake_in = clampf(brake_in, 0.0, 1.0)

        throttle=move_toward(throttle,throttle_in,dt*(4.8 if throttle_in>throttle else 10.0))
        if brake_in>.01 or door_open or selector in ["P","N"] or hand:
                throttle=0
        throttle_in=throttle
        # --- عزم المحرك: في المانوال لو العَلوبة عالية والسرعة قليلة = تقيل ---
        var top: float = 5.0 if reverse else GEARS_TOP[gear - 1]*gear_scale
        var torque := 1.0
        if Settings.transmission == "manual" and gear>1:
                torque = clampf(absf(speed)/(top*.4),.24,1.0)
        var parking:=hand or Input.is_action_pressed("handbrake")
        if parking: throttle_in=0
        brake_pressure=move_toward(brake_pressure,brake_in,dt*(7 if brake_in>brake_pressure else 12))
        braking=maxf(brake_pressure,.68 if parking else 0.)
        var brake:=braking*(.76 if Career.rain else 1.)
        var condition:float=Career.health[Settings.vehicle]*.01
        brake*=.8+.2*condition
        # The available contact patch is shared by turning and braking.
        var lateral:=absf(speed*yaw_rate)
        brake*=sqrt(maxf(.36,1.-pow(lateral/(7.8 if not Career.rain else 5.6),2)))
        pitch = lerpf(pitch, (brake - .4*throttle_in)*minf(absf(speed),1),1-exp(-dt*6))
        var power := power_base*(1.0-.22*pow(absf(speed)/limit,2))
        # Smooth torque transfer as the clutch disengages and catches.
        var phase := shift_time/SHIFT_DURATION
        power *= (1.-clutch) if manual_clutch() else 1.0-.86*pow(sin(PI*phase),2)
        power*=.65+.0035*Career.health[Settings.vehicle]
        if Career.fuel[Settings.vehicle]<=0: power=0
        if not reverse:
                power *= 1.0-.075*(gear-1)
        if door_open or selector=="P":
                speed=0
                drift=0
                yaw_rate=0
                return
        if brake > .01:
                speed = move_toward(speed,0.0,brake*decel*dt/(1.0+.2*load_ratio))
        elif selector=="N":
                power=0
        elif reverse:
                speed = move_toward(speed,-5.0 if throttle_in>0 else 0.0,throttle_in*power*.65*dt)
        elif speed < minf(limit,top):
                speed += throttle_in*power*torque*dt/(1.0+.3*load_ratio)
        elif speed > top:
                speed = move_toward(speed,top,dt*3)
        speed = move_toward(speed,0.0,((.17 if selector=="N" else .4)+speed*speed*.0024+(.95 if offroad else 0.))*dt)
        speed = clampf(speed,-5,limit)

        var angle:=steer*lock_angle
        var grip:float=[7.4,7.0,5.3][Settings.vehicle]
        grip*= (.65 if parking or offroad else 1.)/(1+.12*load_ratio)
        grip*=.68 if Career.rain else 1.
        grip*=(.85+.15*condition)*sqrt(1.-.58*braking*braking)
        var max_yaw:=minf(1.18,grip/maxf(absf(speed),1))
        var desired:=clampf(speed*tan(angle)/wheelbase,-max_yaw,max_yaw)
        yaw_rate=lerpf(yaw_rate,desired,1-exp(-dt*11))
        if absf(speed)<.04: yaw_rate=0
        lean=lerpf(lean,-speed*yaw_rate*.0045,1-exp(-dt*5))
        var step_angle:=yaw_rate*dt
        var slip:=clampf(speed*desired/grip,-1,1)*(.25 if parking else .13 if Career.rain else .052)
        drift=lerpf(drift,slip,1.-exp(-dt*(4. if parking else 7.)))
        var next:=position-transform.basis.z.rotated(Vector3.UP,drift*signf(speed)-step_angle*.5)*speed*dt
        var clearance:float=get_parent().road_distance(next)
        offroad=clearance > -.85
        if speed==0: return
        var edge_normal:Vector3=get_parent().city.edge_normal
        var verge:bool=clearance>-.35 and clearance>get_parent().road_distance(position)
        # A shallow brush sheds the normal component and scrubs along the curb.
        if verge:
                var travel:=next-position
                var approach:=travel.normalized().dot(edge_normal)
                if approach>0. and approach<.52:
                        var slide:=position+travel.slide(edge_normal)
                        if not get_parent().blocked(slide,rotation.y-step_angle):
                                if impact_delay<=0 and absf(speed)*approach>.8:
                                        _impact(minf(3.5,absf(speed)*approach*.6),basis.inverse()*edge_normal)
                                speed*=exp(-dt*(.45+approach*3.))
                                position=slide
                                rotation.y-=step_angle
                                body.roll(speed*dt)
                                Career.drive(travel.slide(edge_normal).length(),load_ratio,throttle)
                                return
        if verge or get_parent().blocked(next,rotation.y-step_angle):
                var traffic=get_parent().traffic
                if not verge and traffic.contact_kind=="pedestrian":
                        if absf(speed)>1.:
                                get_parent()._flash("خلي بالك من المشاة")
                                var nearest=null
                                var near_dist:=INF
                                for person in get_tree().get_nodes_in_group("pedestrians"):
                                        var dist:float=person.position.distance_to(traffic.contact_point)
                                        if dist<near_dist: near_dist=dist;nearest=person
                                if nearest: get_parent()._player_contact("pedestrian",nearest,traffic.contact_point)
                elif absf(speed)>1.15 and impact_delay<=0:
                        var local_point:Vector3=basis.inverse()*edge_normal if verge else to_local(traffic.contact_point)
                        var relative:Vector3=-basis.z*speed
                        var transfer:=1.
                        if not verge and traffic.contact_mass>0:
                                relative-=traffic.contact_velocity
                                transfer=traffic.contact_mass/(traffic.contact_mass+mass+get_parent().passengers*75.)
                        var normal:=basis*local_point.normalized()
                        var closing:=maxf(0.,relative.dot(normal))
                        var severity:float=closing*transfer
                        if verge: severity=minf(4.,closing*.36)
                        _impact(severity,local_point)
                speed=0
                yaw_rate=0
                throttle=0
                drift=0.
                return
        position=next
        rotation.y-=step_angle
        body.roll(speed*dt)
        Career.drive(absf(speed)*dt,load_ratio,throttle)

## سرعة للعرض بالكيلومتر
func kmh() -> float:
        return absf(speed) * 3.6


## اسم العَلوبة للعرض
func gear_label() -> String:
        if selector=="P":
                return "تثبيت"
        if selector=="N":
                return "محايد"
        if reverse:
                return "رجوع"
        if Settings.transmission == "auto":
                return "تلقائي " + str(gear)
        return str(gear)

func _impact(severity:float,point:Vector3):
        impact_delay=.44
        impact=clampf(severity/10.,.14,1.)
        kick=signf(point.x)*impact*.05
        bounce_speed-=impact*1.25
        knock.volume_db=linear_to_db(impact*.78)
        knock.pitch_scale=1.24-.48*impact
        knock.play()
        if OS.has_feature("android"): Input.vibrate_handheld(roundi(85*impact))
        if severity<1.1: return
        var zone:=0 if point.z<0 else 1
        if absf(point.x)*half.y>absf(point.z)*half.x: zone=2 if point.x<0 else 3
        var loss:=clampf(.112*severity*severity,.3,35.)
        var v:=Settings.vehicle
        var panels:Vector4=Career.dents[v]
        panels[zone]=minf(1.,panels[zone]+loss*.043)
        Career.dents[v]=panels
        Career.health[v]=maxf(0.,Career.health[v]-loss)
        Career.dirty=true
        body.deform(panels,half)
        var where:String=["قدّام","ورا","شمال","يمين"][zone]
        get_parent()._flash("خبطة "+where+" • الحالة %d%%"%roundi(Career.health[v]))
