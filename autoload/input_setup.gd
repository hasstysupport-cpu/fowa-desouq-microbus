extends Node
## إعداد أزرار التحكم: كيبورد + جويباد/عجلة قيادة + إعادة ربط المفاتيح
## العجلة أو الاستيك بيشتغلوا أنالوج (محور 0) تلقائيًا

const DEFAULT_KEYS := {
        "forward": [KEY_W, KEY_UP],
        "backward": [KEY_S, KEY_DOWN],
        "left": [KEY_A, KEY_LEFT],
        "right": [KEY_D, KEY_RIGHT],
        "gear_up": [KEY_E],
        "gear_down": [KEY_Q],
        "horn": [KEY_H],
        "handbrake": [KEY_SPACE],
        "camera": [KEY_C],
        "pause": [KEY_ESCAPE],
}

const ACTION_LABELS := {
        "forward": "بنزين (قدام)",
        "backward": "فرامل (ورا)",
        "left": "لفّ شمال",
        "right": "لفّ يمين",
        "gear_up": "عَلُّوبة أعلى",
        "gear_down": "عَلُّوبة تحت",
        "horn": "البوري",
        "handbrake": "فرامل اليد",
        "camera": "الكاميرا",
        "pause": "إيقاف مؤقت",
}

const KEYMAP_PATH := "user://keymap.cfg"


func _ready() -> void:
        _build_defaults()
        load_keymap()


func _build_defaults() -> void:
        for action in DEFAULT_KEYS:
                if not InputMap.has_action(action):
                        InputMap.add_action(action)
                InputMap.action_erase_events(action)
                InputMap.action_set_deadzone(action, 0.2)
                for k in DEFAULT_KEYS[action]:
                        var ev := InputEventKey.new()
                        ev.physical_keycode = k
                        InputMap.action_add_event(action, ev)

        # --- أزرار الجويباد/عجلة القيادة ---
        _add_pad_button("forward", JOY_BUTTON_A)
        _add_pad_button("backward", JOY_BUTTON_B)
        _add_pad_button("horn", JOY_BUTTON_X)
        _add_pad_button("handbrake", JOY_BUTTON_Y)
        _add_pad_button("pause", JOY_BUTTON_START)
        _add_pad_button("gear_up", JOY_BUTTON_RIGHT_SHOULDER)
        _add_pad_button("gear_down", JOY_BUTTON_LEFT_SHOULDER)

        # --- محاور أنالوج: زنادات البنزين والفرامل + الاستيك للف ---
        _add_pad_axis("forward", JOY_AXIS_TRIGGER_RIGHT, 1.0)
        _add_pad_axis("backward", JOY_AXIS_TRIGGER_LEFT, 1.0)
        _add_pad_axis("left", JOY_AXIS_LEFT_X, -1.0)
        _add_pad_axis("right", JOY_AXIS_LEFT_X, 1.0)


func _add_pad_button(action: String, btn: JoyButton) -> void:
        var ev := InputEventJoypadButton.new()
        ev.button_index = btn
        InputMap.action_add_event(action, ev)


func _add_pad_axis(action: String, axis: JoyAxis, value: float) -> void:
        var ev := InputEventJoypadMotion.new()
        ev.axis = axis
        ev.axis_value = value
        InputMap.action_add_event(action, ev)


## يربط مفتاح جديد بالأكشن (مفاتيح الكيبورد بس)
func set_action_key(action: String, keycode: Key) -> void:
        # امسح مفاتيح الكيبورد القديمة وخلي الجويباد زي ما هو
        for ev in InputMap.action_get_events(action):
                if ev is InputEventKey:
                        InputMap.action_erase_event(action, ev)
        var key_ev := InputEventKey.new()
        key_ev.physical_keycode = keycode
        InputMap.action_add_event(action, key_ev)
        save_keymap()


## اسم المفتاح الحالي للعرض في واجهة الإعدادات
func get_action_key_name(action: String) -> String:
        var keycodes: Array = DEFAULT_KEYS.get(action, [])
        var current := keycodes
        # لو المستخدم ربط مفتاح خاص، اعرضه
        var cfg := ConfigFile.new()
        if cfg.load(KEYMAP_PATH) == OK:
                var saved: Array = cfg.get_value("keys", action, [])
                if saved.size() > 0:
                        current = saved
        if current.is_empty():
                return "—"
        var ev := InputEventKey.new()
        ev.keycode = int(current[0])
        var s := ev.as_text()
        s = s.replace(" (Physical)", "").replace("+", " + ")
        return s


func save_keymap() -> void:
        var cfg := ConfigFile.new()
        for action in DEFAULT_KEYS:
                var keys: Array = []
                for ev in InputMap.action_get_events(action):
                        if ev is InputEventKey:
                                keys.append(int(ev.physical_keycode))
                cfg.set_value("keys", action, keys)
        cfg.save(KEYMAP_PATH)


func load_keymap() -> void:
        var cfg := ConfigFile.new()
        if cfg.load(KEYMAP_PATH) != OK:
                return
        for action in DEFAULT_KEYS:
                var saved: Array = cfg.get_value("keys", action, [])
                if saved.is_empty():
                        continue
                for ev in InputMap.action_get_events(action):
                        if ev is InputEventKey:
                                InputMap.action_erase_event(action, ev)
                for k in saved:
                        var key_ev := InputEventKey.new()
                        key_ev.physical_keycode = k
                        InputMap.action_add_event(action, key_ev)


func reset_keymap() -> void:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(KEYMAP_PATH))
        _build_defaults()
