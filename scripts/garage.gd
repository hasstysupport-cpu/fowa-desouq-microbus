extends ColorRect
var actions:=[]
var summary:=Label.new()
var notice:=Label.new()
var callback:Callable

func open(layer:CanvasLayer,done:Callable):
	callback=done
	layer.add_child(self)
	process_mode=PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color=Color("#081520fa")
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var box:=VBoxContainer.new()
	center.add_child(box)
	box.add_theme_constant_override("separation",13)
	for label in [summary,notice]:
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",24)
		label.modulate=Color("#f6d390") if label==summary else Color("#8ae3ce")
	box.add_child(summary)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",10)
	box.add_child(grid)
	for i in 8:
		var b:=Button.new()
		grid.add_child(b)
		var icons:=["key","fuel","repair","time","weather","clutch","mirror","back"]
		preload("res://scripts/icon_button.gd").decorate(b,icons[i])
		b.custom_minimum_size=Vector2(365,68)
		b.add_theme_font_size_override("font_size",23)
		b.pressed.connect(choose.bind(i))
		actions.append(b)
	box.add_child(notice)
	notice.text="الأسعار بالجنيه داخل اللعبة • إيجار العربية ٢٠٪ من الأجرة"
	refresh()

func refresh():
	var v:=Settings.vehicle
	summary.text="%s   •   الرصيد %d ج   •   %.1f كم\nدخل %d ج   |   مصاريف %d ج   |   صافي %d ج\nالوقود %.1f / %d لتر   •   الحالة %d%%"%[Career.NAMES[v],Career.balance,Career.mileage/1000,Career.earnings,Career.expenses,Career.earnings-Career.expenses,Career.fuel[v],Career.TANK[v],Career.health[v]]
	var fill:=Career.price(1)
	var texts:=[
		"العربية ملكك" if Career.owned[v] else "شراء العربية • %d ج"%Career.price(0),
		"لتر طوارئ مجاني" if Career.balance<12 and Career.fuel[v]<.1 else "تموين • %d ج"%mini(fill,Career.balance),
		"صيانة • %d ج"%Career.price(2),
		"الوقت • "+["نهار","غروب","ليل","دورة يوم"][Career.sky],
		"الجو • "+("مطر" if Career.rain else "صحو"),
		"دبرياج المانيوال • "+("بالدواسة" if Career.pedal else "مساعد"),
		"المرايات • "+("شغالة" if Career.mirror else "مقفولة"),
		"رجوع"]
	for i in actions.size():
		actions[i].text=texts[i]
		actions[i].disabled=i<3 and Career.price(i)==0

func choose(i:int):
	if i<3:
		notice.text="تمت العملية" if Career.pay(i) else "الرصيد مش كفاية"
	elif i==7:
		queue_free()
		callback.call()
		return
	else:
		match i:
			3: Career.sky=(Career.sky+1)%4
			4: Career.rain=not Career.rain
			5: Career.pedal=not Career.pedal
			6: Career.mirror=not Career.mirror
		notice.text="اضغط الدبرياج أثناء نقل الغيار" if i==5 and Career.pedal else "تم حفظ الاختيار"
		Career.save()
	refresh()
