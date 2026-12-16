extends Node3D
## الميكروباص — نظام القيادة: أوتوماتيك أو مانوال + عجلة قيادة أنالوج + لمس

# --- إعدادات المحرك ---
const IDLE_RPM := 850.0
const MAX_RPM := 4200.0
const GEARS_TOP := [12.0, 20.0, 28.0, 36.0, 46.0]   # سرعة أقصى لكل عَلوبة (م/ث)
const ENGINE_POWER := 6.5
const BRAKE_FORCE := 14.0
const ROLL_FRICTION := 1.6
const STEER_MAX := 0.5            # أقصى زاوية للعجلات (راديان)
const STEER_RATE := 5.0           # سرعة لف العجلة

# --- حالة العربية ---
var speed := 0.0                  # م/ث (سالب = رجوع لورا)
var steer := 0.0                  # -1 شمال .. 1 يمين
var gear := 1                     # العَلوبة الحالية
var rpm := IDLE_RPM
var reverse := false
var offroad := false

# --- لمس (من الـ HUD) ---
var touch_steer := 0.0
var touch_throttle := 0.0
var touch_brake := 0.0

# --- مراجع ---
var wheel_fl: Node3D
var wheel_fr: Node3D
var tire_meshes: Array[MeshInstance3D] = []
var horn_player: AudioStreamPlayer


func _ready() -> void:
        ModelsBuilder.build_microbus(self)
        wheel_fl = get_node("Microbus/wheel_FL")
        wheel_fr = get_node("Microbus/wheel_FR")
        for wname in ["wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"]:
                var piv := get_node("Microbus/" + wname) as Node3D
                tire_meshes.append(piv.get_node("tire"))

        horn_player = AudioStreamPlayer.new()
        horn_player.stream = load("res://assets/sfx/horn.wav")
        horn_player.volume_db = -6.0
        add_child(horn_player)


func _physics_process(dt: float) -> void:
        if get_tree().paused:
                return
        _process_input(dt)
        _process_engine(dt)
        _process_movement(dt)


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

        if DisplayServer.is_touchscreen_available() and absf(touch_steer) > 0.02:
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
                        gear = mini(gear + 1, 5)
                if Input.is_action_just_pressed("gear_down"):
                        gear = maxi(gear - 1, 1)

        # --- الرجوع لورا ---
        if not reverse and speed < 0.5 and brake_in > 0.6 and throttle_in < 0.1:
                reverse = true
        elif reverse and throttle_in > 0.6:
                reverse = false


func _process_engine(dt: float) -> void:
        # --- اختيار العَلوبة أوتوماتيك ---
        if Settings.transmission == "auto":
                var target_gear := 5
                for i in range(GEARS_TOP.size()):
                        if speed <= GEARS_TOP[i] - 2.0:
                                target_gear = i + 1
                                break
                gear = target_gear

        # --- محاكاة الـ RPM ---
        var top: float = GEARS_TOP[gear - 1]
        var ratio := clampf(absf(speed) / maxf(top, 1.0), 0.0, 1.0)
        var throttle_now := Input.get_action_strength("forward") + touch_throttle
        rpm = lerp(rpm, IDLE_RPM + ratio * (MAX_RPM - IDLE_RPM) + clampf(throttle_now, 0.0, 1.0) * 350.0, clampf(dt * 4.0, 0.0, 1.0))
        rpm = clampf(rpm, IDLE_RPM * 0.6, MAX_RPM)


func _process_movement(dt: float) -> void:
        var throttle_in := Input.get_action_strength("forward") + touch_throttle
        var brake_in := Input.get_action_strength("backward") + touch_brake
        throttle_in = clampf(throttle_in, 0.0, 1.0)
        brake_in = clampf(brake_in, 0.0, 1.0)

        # --- عزم المحرك: في المانوال لو العَلوبة عالية والسرعة قليلة = تقيل ---
        var top: float = GEARS_TOP[gear - 1]
        var torque := 1.0
        if Settings.transmission == "manual":
                torque = clampf(absf(speed) / (top * 0.4), 0.22, 1.0)

        # --- بره الطريق؟ ---
        offroad = absf(position.x) > 7.5

        # --- التسارع ---
        var accel := 0.0
        if reverse:
                accel = -brake_in * ENGINE_POWER * 0.45
        else:
                accel = throttle_in * ENGINE_POWER * torque

        speed += accel * dt

        # --- الفرامل ---
        if not reverse and brake_in > 0.0 and speed > 0.2:
                speed = move_toward(speed, 0.0, brake_in * BRAKE_FORCE * dt)
        if reverse and throttle_in > 0.0 and speed < -0.2:
                speed = move_toward(speed, 0.0, throttle_in * BRAKE_FORCE * 0.5 * dt)

        # --- مقاومة الجر + التراب بره الطريق ---
        var friction := ROLL_FRICTION + (7.0 if offroad else 0.0)
        speed = move_toward(speed, 0.0, friction * dt)
        speed -= speed * speed * 0.0006 * (3.0 if offroad else 1.0)
        speed = clampf(speed, -8.0, 52.0)

        # --- الحركة + اللف ---
        var forward := transform.basis * Vector3(0, 0, -1)
        position += forward * speed * dt

        var steer_angle := steer * STEER_MAX
        # اللف بيزيد لحد سرعة معقولة وبعدين بيقل عشان ما تقلبش على السرعة العالية
        var grip := clampf(absf(speed) / 8.0, 0.0, 1.0) / (1.0 + absf(speed) * 0.03)
        rotation.y -= steer_angle * grip * 10.0 * dt * signf(speed)

        # --- شكل العجلات ---
        wheel_fl.rotation.y = steer_angle
        wheel_fr.rotation.y = steer_angle
        for tire in tire_meshes:
                tire.rotate_object_local(Vector3(0, 1, 0), speed * dt / 0.36)


## سرعة للعرض بالكيلومتر
func kmh() -> float:
        return absf(speed) * 3.6


## اسم العَلوبة للعرض
func gear_label() -> String:
        if reverse:
                return "R"
        if Settings.transmission == "auto":
                return "D" + str(gear)
        return str(gear)
