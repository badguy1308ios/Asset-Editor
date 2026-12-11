extends Node2D
const ROOT = "res://assets/planets/desert/"
var entries: Array = []
var data: Dictionary = {}
var textures: Dictionary = {}
var tiles: Dictionary = {}
var props: Array = []
var frames: Array = []
var idx := 0
var polygon_idx := 0
var pts := PackedVector2Array()
var history: Array = []
var picker: OptionButton
var info: Label
var panel: VBoxContainer
var world: Node2D
var actor: CharacterBody2D
var sprite: Sprite2D
var mode := "polygon"
var edit := "move"
var selected := -1
var dragging := false
var motion := Vector2.ZERO
var facing := "S"
var elapsed := 0.0
var origin := Vector2(300,70)
var zoom := 1.0
var sheet: Image
var original_sheet: Image
var tolerance: HSlider
var tolerance_label: Label
var background_color: ColorPickerButton
var sheet_texture: Texture2D
var sheet_tool := "none"
var sheet_undo: Array = []
var sheet_redo: Array = []
var sheet_stroke_active := false
var last_sheet_pixel := Vector2i(-1,-1)
var sheet_zoom := 1.0
var sheet_brush_size: SpinBox
var selection_brush_size: SpinBox
var wand_tolerance: HSlider
var wand_tolerance_label: Label
var wand_mode_button: Button
var selection_mask := PackedByteArray()
var selection_active := false
var selection_texture: ImageTexture
var selection_undo: Array = []
var selection_redo: Array = []
var selection_mode := "add"
var wand_contiguous := true
var sheet_shape := "free"
var shape_start := Vector2i(-1,-1)
var shape_end := Vector2i(-1,-1)
var checkerboard_enabled := true
var compare_preview := false
var original_sheet_texture: Texture2D
var selection_drag_active := false
var cw: SpinBox
var ch: SpinBox
var fps: SpinBox
var camera_offset := Vector2.ZERO
const AREA = Rect2(280,55,660,470)
func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	entries = []
	data = {}
	DirAccess.make_dir_recursive_absolute("user://sprites")
	panel = VBoxContainer.new()
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8,8)
	scroll.size = Vector2(260,524)
	add_child(scroll)
	panel.custom_minimum_size.x = 240
	scroll.add_child(panel)
	picker = OptionButton.new()
	picker.fit_to_longest_item = false
	panel.add_child(picker)
	picker.item_selected.connect(select_item)
	info = Label.new()
	info.position = Vector2(280,10)
	add_child(info)
	button("Nhập ảnh PNG", import_sheet)
	background_color = ColorPickerButton.new()
	background_color.text = "Màu nền cần xóa"
	panel.add_child(background_color)
	tolerance_label = Label.new()
	tolerance_label.text = "Mức xóa nền: 12%"
	panel.add_child(tolerance_label)
	tolerance = HSlider.new()
	tolerance.min_value = 0
	tolerance.max_value = 100
	tolerance.step = 1
	tolerance.value = 12
	tolerance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(tolerance)
	tolerance.value_changed.connect(_on_tolerance_changed)
	button("Xóa nền theo màu", remove_background)
	button("Khôi phục ảnh gốc", reset_sheet)
	var edit_title := Label.new()
	edit_title.text = "CHỈNH SỬA ẢNH"
	panel.add_child(edit_title)
	button("Bút phục hồi", func(): set_sheet_tool("restore"))
	button("Cục tẩy nền", func(): set_sheet_tool("erase"))
	sheet_brush_size = number("Kích thước bút / tẩy",1,1,64)
	button("Vẽ tự do", func(): set_sheet_shape("free"))
	button("Vẽ đường thẳng", func(): set_sheet_shape("line"))
	button("Vẽ hình chữ nhật", func(): set_sheet_shape("rect"))
	button("Undo ảnh", undo_sheet)
	button("Redo ảnh", redo_sheet)
	button("Phóng to ảnh", func(): set_sheet_zoom(sheet_zoom * 1.25))
	button("Thu nhỏ ảnh", func(): set_sheet_zoom(sheet_zoom / 1.25))
	button("Căn vừa khung", func(): set_sheet_zoom(1.0))
	var checker := CheckButton.new()
	checker.text = "Nền caro trong suốt"
	checker.button_pressed = true
	panel.add_child(checker)
	checker.toggled.connect(func(v): checkerboard_enabled = v; queue_redraw())
	button("Lấy mẫu màu nền", func(): set_sheet_tool("eyedropper"))
	hold_button("Giữ để xem ảnh gốc", func(): compare_preview = true; queue_redraw(), func(): compare_preview = false; queue_redraw())
	var select_title := Label.new()
	select_title.text = "CHỌN VÙNG — MAGIC WAND"
	panel.add_child(select_title)
	wand_mode_button = Button.new()
	wand_mode_button.text = "Đũa thần: Liền kề"
	wand_mode_button.custom_minimum_size.y = 40
	panel.add_child(wand_mode_button)
	wand_mode_button.pressed.connect(toggle_wand_contiguous)
	wand_tolerance_label = Label.new()
	wand_tolerance_label.text = "Dung sai đũa thần: 12%"
	panel.add_child(wand_tolerance_label)
	wand_tolerance = HSlider.new()
	wand_tolerance.min_value = 0
	wand_tolerance.max_value = 100
	wand_tolerance.step = 1
	wand_tolerance.value = 12
	wand_tolerance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(wand_tolerance)
	wand_tolerance.value_changed.connect(func(v): wand_tolerance_label.text = "Dung sai đũa thần: %d%%" % int(v))
	button("Đũa thần", func(): set_sheet_tool("wand"))
	button("Thêm vùng chọn bằng tay", func(): set_sheet_tool("select_add"))
	button("Bớt vùng chọn bằng tay", func(): set_sheet_tool("select_subtract"))
	selection_brush_size = number("Kích thước cọ vùng chọn",8,1,128)
	button("Đảo vùng chọn", invert_selection)
	button("Bỏ chọn tất cả", clear_selection)
	button("Undo vùng chọn", undo_selection)
	button("Redo vùng chọn", redo_selection)
	button("Xóa vùng đã chọn", func(): apply_selection_action("erase"))
	button("Phục hồi vùng đã chọn", func(): apply_selection_action("restore"))
	button("Tách sprite tự động", auto_slice)
	button("Lưu nguyên ảnh thành sprite", import_whole)
	cw = number("Rộng ô",32,1,2048)
	ch = number("Cao ô",32,1,2048)
	button("Cắt lưới thành sprite", slice_sheet)
	button("Chỉnh polygon", func(): change_mode("polygon"))
	button("Kéo / thêm / xóa điểm", func(): edit = {"move":"add","add":"delete","delete":"move"}[edit]; refresh())
	button("Polygon tiếp theo", next_polygon)
	button("Thêm polygon", new_polygon)
	button("Xóa polygon", delete_polygon)
	button("Hoàn tác điểm", undo)
	button("Vẽ nền", func(): change_mode("tile"))
	button("Đổ nền vùng nhìn", fill_ground)
	button("Đặt vật thể", func(): change_mode("prop"))
	button("Xóa ô / vật thể", func(): change_mode("erase"))
	button("Dịch bản đồ →", func(): pan(Vector2(320,0)))
	button("Dịch bản đồ ←", func(): pan(Vector2(-320,0)))
	button("Dịch bản đồ ↓", func(): pan(Vector2(0,320)))
	button("Dịch bản đồ ↑", func(): pan(Vector2(0,-320)))
	button("Thêm sprite vào hoạt ảnh", add_frame)
	button("Xóa danh sách frame", func(): frames.clear(); refresh())
	fps = number("Frame/giây",10,1,30)
	button("Chơi thử / dừng", toggle_test)
	button("Lưu dự án", save_project)
	button("Mở dự án đã lưu", restore_project)
	button("Xuất ZIP", export_zip)
	var pad := GridContainer.new()
	pad.columns = 3
	pad.position = Vector2(290,365)
	add_child(pad)
	pad.name = "Pad"
	for d in [Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1),Vector2(-1,0),Vector2.ZERO,Vector2(1,0),Vector2(-1,1),Vector2(0,1),Vector2(1,1)]:
		var b := Button.new()
		b.text = ["↖","↑","↗","←","•","→","↙","↓","↘"][pad.get_child_count()]
		b.custom_minimum_size = Vector2(45,45)
		pad.add_child(b)
		var v: Vector2 = d
		b.button_down.connect(func(): motion = v)
		b.button_up.connect(func(): motion = Vector2.ZERO)
	pad.hide()
	if OS.get_name() == "Android" and Engine.has_singleton("AssetPicker"):
		var android_picker = Engine.get_singleton("AssetPicker")
		android_picker.image_selected.connect(_on_android_png_selected)
		android_picker.picker_error.connect(_on_android_picker_error)
	rebuild_picker()
	select_item(0)
func button(label: String, action: Callable):
	var b := Button.new()
	b.text = label
	b.custom_minimum_size.y = 36
	panel.add_child(b)
	b.pressed.connect(action)
func number(label: String, value: int, low: int, high: int) -> SpinBox:
	var l := Label.new()
	l.text = label
	panel.add_child(l)
	var s := SpinBox.new()
	s.min_value = low
	s.max_value = high
	s.value = value
	panel.add_child(s)
	return s
func hold_button(label: String, down_action: Callable, up_action: Callable):
	var b := Button.new()
	b.text = label
	b.custom_minimum_size.y = 40
	panel.add_child(b)
	b.button_down.connect(down_action)
	b.button_up.connect(up_action)
func key() -> String: return entries[idx].file if not entries.is_empty() else ""
func texture_for(k: String) -> Texture2D:
	if k.is_empty(): return null
	if not textures.has(k):
		if k.begins_with("user://"):
			var im := Image.load_from_file(k)
			if im != null: textures[k] = ImageTexture.create_from_image(im)
		else: textures[k] = load(ROOT+k)
	return textures.get(k)
func rebuild_picker():
	picker.clear()
	for e in entries: picker.add_item(e.file.get_file()+" | "+e.file.get_base_dir().get_file())
func select_item(i: int):
	if i < 0 or i >= entries.size():
		refresh()
		return
	mode = "polygon"
	if actor != null: stop_test()
	if not store():
		picker.select(idx)
		return
	idx = i
	picker.select(i)
	polygon_idx = 0
	load_polygon()
func polys() -> Array: return data.get(key(),{}).get("polygons",[])
func load_polygon():
	pts.clear()
	var p := polys()
	if polygon_idx < p.size():
		for xy in p[polygon_idx]: pts.append(Vector2(xy[0],xy[1]))
	history.clear()
	selected = -1
	var t := texture_for(key())
	if t != null:
		zoom = minf(12,minf(620.0/t.get_width(),420.0/t.get_height()))
		origin = AREA.get_center()-t.get_size()*zoom/2
	refresh()
func store() -> bool:
	if entries.is_empty(): return true
	if pts.size()>0 and (pts.size()<3 or Geometry2D.triangulate_polygon(pts).is_empty()):
		info.text = "Polygon lỗi: cần ít nhất 3 điểm, không tự cắt."
		return false
	var p := polys()
	if pts.is_empty(): return true
	var arr := []
	for v in pts: arr.append([v.x,v.y])
	if polygon_idx < p.size(): p[polygon_idx] = arr
	else: p.append(arr)
	data[key()] = {"type":"polygon","polygons":p,"space":"image_pixels","origin":"top_left"}
	return true
func next_polygon():
	if store() and not polys().is_empty():
		polygon_idx = (polygon_idx+1)%polys().size()
		load_polygon()
func new_polygon():
	if entries.is_empty(): return
	if not store(): return
	polygon_idx = polys().size()
	pts.clear()
	var s := texture_for(key()).get_size()
	pts = PackedVector2Array([Vector2(0,s.y*0.65),Vector2(s.x-1,s.y*0.65),s-Vector2.ONE,Vector2(0,s.y-1)])
	refresh()
func delete_polygon():
	if entries.is_empty(): return
	var p := polys()
	if polygon_idx < p.size(): p.remove_at(polygon_idx)
	if p.is_empty(): data.erase(key())
	polygon_idx = 0
	load_polygon()
func undo():
	if not history.is_empty(): pts = history.pop_back(); refresh()
func refresh():
	info.text = "%s | %s | Polygon %d | Frame %d" % [mode,edit,polygon_idx+1,frames.size()]
	queue_redraw()
func change_mode(m: String):
	if actor != null: stop_test()
	if store(): mode = m; refresh()
func import_sheet():
	if actor != null: stop_test()
	if not store(): return
	if OS.get_name() == "Android":
		if not Engine.has_singleton("AssetPicker"):
			info.text = "Thiếu Android Asset Picker. Hãy cập nhật APK mới."
			return
		Engine.get_singleton("AssetPicker").openPngPicker()
		info.text = "Đang mở trình chọn ảnh PNG của Android..."
		return
	var d := FileDialog.new()
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	d.filters = PackedStringArray(["*.png ; PNG"])
	d.file_selected.connect(load_selected_png)
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered_ratio(0.85)
func load_selected_png(path: String):
	var loaded := Image.load_from_file(path)
	if loaded == null or loaded.is_empty():
		info.text = "Không đọc được ảnh PNG"
	elif loaded.get_width()*loaded.get_height() > 4194304:
		info.text = "Ảnh quá lớn (giới hạn 4 triệu pixel)."
	else:
		loaded.convert(Image.FORMAT_RGBA8)
		original_sheet = loaded
		original_sheet_texture = ImageTexture.create_from_image(original_sheet)
		sheet = loaded.duplicate()
		clear_sheet_history()
		clear_selection_history()
		sheet_zoom = 1.0
		background_color.color = sheet.get_pixel(0,0)
		preview_sheet()
func _on_android_png_selected(path: String):
	load_selected_png(path)
func _on_android_picker_error(message: String):
	info.text = "Không thể mở ảnh: " + message
func preview_sheet():
	mode = "sheet"
	sheet_texture = ImageTexture.create_from_image(sheet)
	if original_sheet != null:
		original_sheet_texture = ImageTexture.create_from_image(original_sheet)
	update_selection_texture()
	info.text = "Ảnh %d × %d | Chọn xóa nền hoặc tách sprite" % [sheet.get_width(), sheet.get_height()]
	queue_redraw()
func reset_sheet():
	if original_sheet == null: return
	sheet = original_sheet.duplicate()
	clear_sheet_history()
	clear_selection_history()
	preview_sheet()
func clear_sheet_history():
	sheet_undo.clear()
	sheet_redo.clear()
	sheet_stroke_active = false
	last_sheet_pixel = Vector2i(-1,-1)
func clear_selection_history():
	selection_mask.clear()
	selection_active=false
	selection_drag_active=false
	selection_undo.clear()
	selection_redo.clear()
	selection_texture=null
func push_selection_history():
	selection_undo.append({"mask":selection_mask.duplicate(),"active":selection_active})
	if selection_undo.size()>30: selection_undo.pop_front()
	selection_redo.clear()
func undo_selection():
	if selection_undo.is_empty(): return
	selection_redo.append({"mask":selection_mask.duplicate(),"active":selection_active})
	var state: Dictionary=selection_undo.pop_back()
	selection_mask=state.mask
	selection_active=state.active
	update_selection_texture()
func redo_selection():
	if selection_redo.is_empty(): return
	selection_undo.append({"mask":selection_mask.duplicate(),"active":selection_active})
	var state: Dictionary=selection_redo.pop_back()
	selection_mask=state.mask
	selection_active=state.active
	update_selection_texture()
func update_selection_texture():
	if sheet==null or not selection_active or selection_mask.size()!=sheet.get_width()*sheet.get_height():
		selection_texture=null
		return
	var overlay:=Image.create(sheet.get_width(),sheet.get_height(),false,Image.FORMAT_RGBA8)
	for y in sheet.get_height():
		for x in sheet.get_width():
			if selection_mask[y*sheet.get_width()+x]!=0:
				overlay.set_pixel(x,y,Color(0.05,0.55,1.0,0.30))
	selection_texture=ImageTexture.create_from_image(overlay)
	queue_redraw()
func set_sheet_tool(tool: String):
	if sheet==null: return
	sheet_tool=tool
	if tool=="wand": selection_mode="add"
	mode="sheet"
	var names: Dictionary={"restore":"Bút phục hồi","erase":"Cục tẩy nền","eyedropper":"Lấy mẫu màu","wand":"Đũa thần","select_add":"Thêm vùng chọn","select_subtract":"Bớt vùng chọn"}
	info.text="Đang dùng: %s"%names.get(tool,"Công cụ")
	queue_redraw()
func set_sheet_shape(shape: String):
	sheet_shape=shape
	info.text="Kiểu nét: %s"%{"free":"Tự do","line":"Đường thẳng","rect":"Hình chữ nhật"}[shape]
	queue_redraw()
func toggle_wand_contiguous():
	wand_contiguous=not wand_contiguous
	wand_mode_button.text="Đũa thần: %s"%("Liền kề" if wand_contiguous else "Toàn ảnh")
	info.text="Đũa thần: %s"%("Liền kề" if wand_contiguous else "Toàn ảnh")
func color_matches(a: Color,b: Color,limit: float)->bool:
	return maxf(maxf(absf(a.r-b.r),absf(a.g-b.g)),maxf(absf(a.b-b.b),absf(a.a-b.a)))<=limit
func apply_wand_selection(start: Vector2i):
	if sheet==null or start.x<0: return
	push_selection_history()
	var w:=sheet.get_width()
	var h:=sheet.get_height()
	var total:=w*h
	if selection_mask.size()!=total:
		selection_mask.resize(total)
		selection_mask.fill(0)
	var target:=sheet.get_pixel(start.x,start.y)
	var matched:=PackedByteArray()
	matched.resize(total)
	var limit:=wand_tolerance.value/100.0
	if wand_contiguous:
		var pending:=PackedInt32Array([start.y*w+start.x])
		matched[start.y*w+start.x]=1
		var cursor:=0
		while cursor<pending.size():
			var index:=pending[cursor]
			cursor+=1
			var x:=index%w
			var y:=int(index/w)
			for offset in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]:
				var q: Vector2i=Vector2i(x,y)+offset
				if q.x<0 or q.y<0 or q.x>=w or q.y>=h: continue
				var qi:=q.y*w+q.x
				if matched[qi]!=0: continue
				if color_matches(sheet.get_pixel(q.x,q.y),target,limit):
					matched[qi]=1
					pending.append(qi)
	else:
		for y in h:
			for x in w:
				var i:=y*w+x
				if color_matches(sheet.get_pixel(x,y),target,limit): matched[i]=1
	for i in total:
		if matched[i]!=0: selection_mask[i]=1 if selection_mode=="add" else 0
	selection_active=true
	update_selection_texture()
	info.text="Đã chọn vùng. Có thể thêm/bớt bằng tay."
func apply_selection_brush(pixel: Vector2i):
	if sheet==null or pixel.x<0: return
	var w:=sheet.get_width()
	var h:=sheet.get_height()
	var size:=int(selection_brush_size.value)
	var left:=int(floor(float(size-1)/2.0))
	var right:=size-left-1
	for y in range(maxi(0,pixel.y-left),mini(h,pixel.y+right+1)):
		for x in range(maxi(0,pixel.x-left),mini(w,pixel.x+right+1)):
			selection_mask[y*w+x]=1 if selection_mode=="add" else 0
	selection_active=true
func invert_selection():
	if sheet==null: return
	push_selection_history()
	var total:=sheet.get_width()*sheet.get_height()
	if selection_mask.size()!=total:
		selection_mask.resize(total)
		selection_mask.fill(0)
	for i in total: selection_mask[i]=0 if selection_mask[i]!=0 else 1
	selection_active=true
	update_selection_texture()
func clear_selection():
	if not selection_active: return
	push_selection_history()
	selection_mask.clear()
	selection_active=false
	update_selection_texture()
func pixel_is_selected(p: Vector2i)->bool:
	if not selection_active: return true
	if p.x<0 or p.y<0 or p.x>=sheet.get_width() or p.y>=sheet.get_height(): return false
	return selection_mask[p.y*sheet.get_width()+p.x]!=0
func apply_sheet_pixel(p: Vector2i):
	if sheet==null or p.x<0 or not pixel_is_selected(p): return
	if sheet_tool=="restore": sheet.set_pixel(p.x,p.y,original_sheet.get_pixel(p.x,p.y))
	elif sheet_tool=="erase": sheet.set_pixel(p.x,p.y,Color(0,0,0,0))
func apply_selection_action(action: String):
	if sheet==null or not selection_active: return
	sheet_undo.append(sheet.duplicate())
	if sheet_undo.size()>30: sheet_undo.pop_front()
	sheet_redo.clear()
	var previous:=sheet_tool
	sheet_tool=action
	for y in sheet.get_height():
		for x in sheet.get_width():
			if selection_mask[y*sheet.get_width()+x]!=0: apply_sheet_pixel(Vector2i(x,y))
	sheet_tool=previous
	sheet_texture=ImageTexture.create_from_image(sheet)
	queue_redraw()
	info.text="Đã %s vùng chọn"%("xóa" if action=="erase" else "phục hồi")
func set_sheet_zoom(value: float):
	sheet_zoom = clampf(value, 0.25, 8.0)
	queue_redraw()
func sheet_draw_rect() -> Rect2:
	if sheet == null: return Rect2()
	var size := sheet.get_size()
	var fit := minf(AREA.size.x / size.x, AREA.size.y / size.y)
	var scale_factor := fit * sheet_zoom
	var draw_size := size * scale_factor
	return Rect2(AREA.get_center() - draw_size / 2.0, draw_size)
func sheet_pixel_at(pos: Vector2) -> Vector2i:
	var rect := sheet_draw_rect()
	if not rect.has_point(pos): return Vector2i(-1,-1)
	var local := (pos - rect.position) / rect.size * Vector2(sheet.get_width(), sheet.get_height())
	return Vector2i(int(local.x), int(local.y)).clamp(Vector2i.ZERO, Vector2i(sheet.get_width()-1, sheet.get_height()-1))
func begin_sheet_stroke(pixel: Vector2i):
	if pixel.x<0: return
	if sheet_tool=="wand":
		apply_wand_selection(pixel)
		return
	if sheet_tool=="eyedropper":
		background_color.color=sheet.get_pixel(pixel.x,pixel.y)
		set_sheet_tool("restore")
		return
	if sheet_tool=="select_add" or sheet_tool=="select_subtract":
		if selection_mask.size()!=sheet.get_width()*sheet.get_height():
			selection_mask.resize(sheet.get_width()*sheet.get_height())
			selection_mask.fill(0)
		push_selection_history()
		selection_mode="add" if sheet_tool=="select_add" else "subtract"
		selection_drag_active=true
		apply_selection_brush(pixel)
		return
	if sheet_tool!="restore" and sheet_tool!="erase": return
	sheet_undo.append(sheet.duplicate())
	if sheet_undo.size()>30: sheet_undo.pop_front()
	sheet_redo.clear()
	sheet_stroke_active=true
	shape_start=pixel
	shape_end=pixel
	last_sheet_pixel=pixel
	if sheet_shape=="free": apply_sheet_brush(pixel)
func apply_sheet_brush(pixel: Vector2i):
	if sheet==null or pixel.x<0: return
	var size:=int(sheet_brush_size.value)
	var left:=int(floor(float(size-1)/2.0))
	var right:=size-left-1
	for y in range(maxi(0,pixel.y-left),mini(sheet.get_height(),pixel.y+right+1)):
		for x in range(maxi(0,pixel.x-left),mini(sheet.get_width(),pixel.x+right+1)):
			apply_sheet_pixel(Vector2i(x,y))
	if sheet_texture!=null: sheet_texture.update(sheet)
	queue_redraw()
func draw_sheet_line(a: Vector2i,b: Vector2i):
	var delta:=b-a
	var steps:=maxi(absi(delta.x),absi(delta.y))
	if steps==0:
		apply_sheet_brush(a)
		return
	for i in range(steps+1):
		var p:=Vector2(a).lerp(Vector2(b),float(i)/steps).round()
		apply_sheet_brush(Vector2i(p))
func draw_sheet_shape(a: Vector2i,b: Vector2i):
	if sheet_shape=="line":
		draw_sheet_line(a,b)
	elif sheet_shape=="rect":
		var l:=mini(a.x,b.x)
		var r:=maxi(a.x,b.x)
		var t:=mini(a.y,b.y)
		var bot:=maxi(a.y,b.y)
		draw_sheet_line(Vector2i(l,t),Vector2i(r,t))
		draw_sheet_line(Vector2i(r,t),Vector2i(r,bot))
		draw_sheet_line(Vector2i(r,bot),Vector2i(l,bot))
		draw_sheet_line(Vector2i(l,bot),Vector2i(l,t))
func continue_sheet_stroke(pixel: Vector2i):
	if selection_drag_active and pixel.x>=0:
		apply_selection_brush(pixel)
		return
	if not sheet_stroke_active or pixel.x<0: return
	if sheet_shape!="free":
		shape_end=pixel
		queue_redraw()
		return
	var delta:=pixel-last_sheet_pixel
	var steps:=maxi(absi(delta.x),absi(delta.y))
	if steps==0: return
	for i in range(1,steps+1):
		var p:=Vector2(last_sheet_pixel).lerp(Vector2(pixel),float(i)/steps).round()
		apply_sheet_brush(Vector2i(p))
	last_sheet_pixel=pixel
func finish_sheet_stroke():
	if selection_drag_active:
		selection_drag_active=false
		update_selection_texture()
	if sheet_stroke_active and sheet_shape!="free":
		draw_sheet_shape(shape_start,shape_end)
		if sheet_texture!=null: sheet_texture.update(sheet)
	sheet_stroke_active=false
	last_sheet_pixel=Vector2i(-1,-1)
	queue_redraw()
func undo_sheet():
	if sheet == null or sheet_undo.is_empty(): return
	sheet_redo.append(sheet.duplicate())
	sheet = sheet_undo.pop_back()
	sheet_texture = ImageTexture.create_from_image(sheet)
	queue_redraw()
func redo_sheet():
	if sheet == null or sheet_redo.is_empty(): return
	sheet_undo.append(sheet.duplicate())
	sheet = sheet_redo.pop_back()
	sheet_texture = ImageTexture.create_from_image(sheet)
	queue_redraw()
func handle_sheet_input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			if AREA.has_point(e.position): begin_sheet_stroke(sheet_pixel_at(e.position))
		else:
			finish_sheet_stroke()
	elif e is InputEventMouseMotion and (sheet_stroke_active or selection_drag_active):
		continue_sheet_stroke(sheet_pixel_at(e.position))
func _on_tolerance_changed(value: float):
	tolerance_label.text = "Mức xóa nền: %d%%" % int(value)
	if original_sheet != null:
		remove_background()
func remove_background():
	if original_sheet == null: return
	sheet = original_sheet.duplicate()
	clear_sheet_history()
	clear_selection_history()
	var target := background_color.color
	var limit := tolerance.value / 100.0
	for y in sheet.get_height():
		for x in sheet.get_width():
			var c := sheet.get_pixel(x,y)
			if maxf(absf(c.r-target.r),maxf(absf(c.g-target.g),absf(c.b-target.b))) <= limit:
				sheet.set_pixel(x,y,Color(0,0,0,0))
	preview_sheet()
func append_image(im: Image):
	if im.is_empty() or im.is_invisible(): return
	var path := "user://sprites/%s_%d.png" % [Time.get_ticks_usec(),entries.size()]
	if im.save_png(path)==OK:
		entries.append({"file":path,"size":[im.get_width(),im.get_height()],"anchor":[im.get_width()/2.0,im.get_height()-1]})
func finish_import(first: int):
	rebuild_picker()
	if entries.size()>first:
		select_item(first)
		info.text = "Đã nhập %d sprite" % (entries.size()-first)
	else: info.text = "Không tìm thấy sprite hoặc không lưu được ảnh"
func import_whole():
	if sheet == null or not store(): return
	var first := entries.size()
	append_image(sheet)
	finish_import(first)
func auto_slice():
	if sheet == null or not store(): return
	var w := sheet.get_width()
	var h := sheet.get_height()
	var seen := PackedByteArray()
	seen.resize(w*h)
	var regions: Array[Rect2i] = []
	for y in h:
		for x in w:
			var start := y*w+x
			if seen[start] or sheet.get_pixel(x,y).a <= 0.01: continue
			var pending := PackedInt32Array([start])
			seen[start] = 1
			var bounds := Rect2i(x,y,1,1)
			var cursor := 0
			while cursor < pending.size():
				var i := pending[cursor]
				cursor += 1
				var pos := Vector2i(i%w, int(i/w))
				bounds = bounds.merge(Rect2i(pos,Vector2i.ONE))
				for dy in range(-1,2):
					for dx in range(-1,2):
						var q := pos+Vector2i(dx,dy)
						if q.x<0 or q.y<0 or q.x>=w or q.y>=h: continue
						var j := q.y*w+q.x
						if seen[j] or sheet.get_pixel(q.x,q.y).a<=0.01: continue
						seen[j]=1
						pending.append(j)
			regions.append(bounds)
			if regions.size()>2048:
				info.text = "Quá nhiều vùng; hãy chỉnh nền hoặc cắt lưới."
				return
	var first := entries.size()
	for r in regions: append_image(sheet.get_region(r))
	finish_import(first)
func slice_sheet():
	if sheet == null or not store(): return
	var w := int(cw.value)
	var h := int(ch.value)
	var cols := int(sheet.get_width()/w)
	var rows := int(sheet.get_height()/h)
	if cols*rows>2048 or cols*rows==0:
		info.text = "Kích thước ô không hợp lệ hoặc quá 2048 ô."
		return
	var first := entries.size()
	for y in rows:
		for x in cols:
			var im := sheet.get_region(Rect2i(x*w,y*h,w,h))
			if im.is_invisible(): continue
			var path := "user://sprites/%s_%d.png" % [Time.get_ticks_usec(),entries.size()]
			if im.save_png(path)==OK: entries.append({"file":path,"size":[w,h],"anchor":[w/2,h-1]})
	rebuild_picker()
	if entries.size()>first: select_item(first)
func pan(v: Vector2):
	if actor == null: camera_offset += v; queue_redraw()
func cell(p: Vector2) -> Vector2i: return Vector2i((p/32).floor())
func cell_key(c: Vector2i) -> String: return "%d,%d" % [c.x,c.y]
func fill_ground():
	if entries.is_empty(): return
	if actor != null or not store(): return
	for y in range(0,15):
		for x in range(0,21): tiles[cell_key(cell(camera_offset)+Vector2i(x,y))] = key()
	change_mode("tile")
func add_frame():
	if not entries.is_empty(): frames.append(key()); refresh()
func _unhandled_input(e):
	if actor != null: return
	if mode == "sheet" and sheet != null and sheet_tool != "none":
		handle_sheet_input(e)
		return
	if entries.is_empty() or mode == "sheet": return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed: dragging = false; return
		if not AREA.has_point(e.position): return
		if mode != "polygon": paint(e.position); dragging = mode=="tile" or mode=="erase"; return
		var t := texture_for(key())
		if not Rect2(origin,t.get_size()*zoom).grow(10).has_point(e.position): return
		var p: Vector2 = ((e.position-origin)/zoom).round().clamp(Vector2.ZERO,t.get_size()-Vector2.ONE)
		selected = -1
		var best := 18.0
		for i in pts.size():
			var dist: float = e.position.distance_to(origin+pts[i]*zoom)
			if dist<best: best=dist; selected=i
		history.append(pts.duplicate())
		if edit=="delete" and selected>=0: pts.remove_at(selected)
		elif edit=="add":
			var edge := pts.size()-1
			best = INF
			for i in pts.size():
				var dist: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p,pts[i],pts[(i+1)%pts.size()]))
				if dist<best: best=dist; edge=i
			pts.insert(edge+1,p)
		elif selected>=0: dragging=true
		refresh()
	elif e is InputEventMouseMotion and dragging:
		if mode=="polygon" and selected>=0: pts[selected]=((e.position-origin)/zoom).round().clamp(Vector2.ZERO,texture_for(key()).get_size()-Vector2.ONE); queue_redraw()
		elif AREA.has_point(e.position): paint(e.position)
func paint(p: Vector2):
	var pos := p-AREA.position+camera_offset
	var c := cell_key(cell(pos))
	if mode=="tile": tiles[c]=key()
	elif mode=="prop": props.append({"file":key(),"pos":[pos.x,pos.y]})
	elif mode=="erase":
		for i in range(props.size()-1,-1,-1):
			var a: Array = props[i].pos
			if pos.distance_to(Vector2(a[0],a[1]))<24: props.remove_at(i); queue_redraw(); return
		tiles.erase(c)
	queue_redraw()
func _draw():
	draw_rect(AREA,Color("bca17c"))
	if mode=="sheet" and sheet_texture!=null:
		if checkerboard_enabled:
			var cell_size:=16.0
			for y in range(int(AREA.position.y/cell_size),int(ceil(AREA.end.y/cell_size))):
				for x in range(int(AREA.position.x/cell_size),int(ceil(AREA.end.x/cell_size))):
					var shade:=Color(0.78,0.78,0.78) if (x+y)%2==0 else Color(0.92,0.92,0.92)
					draw_rect(Rect2(Vector2(x,y)*cell_size,Vector2.ONE*cell_size),shade)
		var image_rect:=sheet_draw_rect()
		var shown_texture:=original_sheet_texture if compare_preview and original_sheet_texture!=null else sheet_texture
		draw_texture_rect(shown_texture,image_rect,false)
		if selection_texture!=null: draw_texture_rect(selection_texture,image_rect,false)
		if sheet_stroke_active and sheet_shape!="free" and shape_start.x>=0 and shape_end.x>=0:
			var a:=image_rect.position+Vector2(shape_start)*image_rect.size/Vector2(sheet.get_width(),sheet.get_height())
			var b:=image_rect.position+Vector2(shape_end)*image_rect.size/Vector2(sheet.get_width(),sheet.get_height())
			var c:=Color(0.1,0.85,1.0,0.9)
			if sheet_shape=="line": draw_line(a,b,c,2.0)
			else: draw_rect(Rect2(a,b-a).abs(),c,false,2.0)
		return
	if entries.is_empty(): return
	if mode=="polygon" and actor==null:
		var t := texture_for(key())
		if t==null: return
		draw_texture_rect(t,Rect2(origin,t.get_size()*zoom),false)
		var poly := PackedVector2Array()
		for p in pts: poly.append(origin+p*zoom)
		if poly.size()>=3 and not Geometry2D.triangulate_polygon(poly).is_empty(): draw_colored_polygon(poly,Color(1,0,0,0.25))
		if poly.size()>=2: poly.append(poly[0]); draw_polyline(poly,Color.RED,2)
		for p in pts: draw_circle(origin+p*zoom,5,Color.WHITE)
		return
	for k in tiles:
		var xy: PackedStringArray = k.split(",")
		var p := Vector2(float(xy[0]),float(xy[1]))*32-camera_offset+AREA.position
		if AREA.intersects(Rect2(p,Vector2(32,32))):
			var t := texture_for(tiles[k])
			if t!=null: draw_texture_rect(t,Rect2(p,Vector2(32,32)),false)
	if actor==null:
		for item in props:
			var p := Vector2(item.pos[0],item.pos[1])-camera_offset+AREA.position
			var t := texture_for(item.file)
			if t!=null and AREA.has_point(p): draw_texture(t,p-Vector2(t.get_width()/2.0,t.get_height()))
func toggle_test():
	if entries.is_empty(): return
	if actor!=null: stop_test(); return
	if not store(): return
	mode="tile"
	world=Node2D.new()
	world.y_sort_enabled=true
	world.position=AREA.position-camera_offset
	add_child(world)
	for item in props:
		var t := texture_for(item.file)
		if t==null: continue
		var body := StaticBody2D.new()
		body.position=Vector2(item.pos[0],item.pos[1])
		world.add_child(body)
		var s := Sprite2D.new()
		s.texture=t
		s.centered=false
		s.position=-Vector2(t.get_width()/2.0,t.get_height())
		body.add_child(s)
		for raw in data.get(item.file,{}).get("polygons",[]):
			var poly := PackedVector2Array()
			for xy in raw: poly.append(Vector2(xy[0],xy[1])+s.position)
			if poly.size()>=3 and not Geometry2D.triangulate_polygon(poly).is_empty():
				var c := CollisionPolygon2D.new()
				c.polygon=poly
				body.add_child(c)
	actor=CharacterBody2D.new()
	actor.motion_mode=CharacterBody2D.MOTION_MODE_FLOATING
	actor.position=camera_offset+Vector2(330,235)
	world.add_child(actor)
	var c := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius=5
	c.shape=circle
	actor.add_child(c)
	sprite=Sprite2D.new()
	sprite.position.y=-12
	actor.add_child(sprite)
	get_node("Pad").show()
	get_node("Pad").z_index=10
	refresh()
func stop_test():
	world.queue_free()
	actor=null
	motion=Vector2.ZERO
	get_node("Pad").hide()
	refresh()
func _physics_process(delta):
	if actor==null: return
	var v := motion if motion!=Vector2.ZERO else Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	actor.velocity=v.normalized()*100
	actor.move_and_slide()
	actor.position=actor.position.clamp(camera_offset+Vector2(6,6),camera_offset+AREA.size-Vector2(6,6))
	if v.length()>0.1:
		elapsed+=delta
		facing=["E","SE","S","SW","W","NW","N","NE"][posmod(roundi(v.angle()/(PI/4)),8)]
	var n := int(elapsed*fps.value) if v.length()>0.1 else 0
	if not frames.is_empty(): sprite.texture=texture_for(frames[n%frames.size()])
	else: sprite.texture=texture_for(key())
func project_data() -> Dictionary:
	return {"entries":entries,"polygons":data,"tiles":tiles,"props":props,"frames":frames,"fps":fps.value}
func save_project():
	if not store(): return
	var f := FileAccess.open("user://project.json",FileAccess.WRITE)
	if f!=null: f.store_string(JSON.stringify(project_data())); info.text="Đã lưu nội bộ"
func restore_project():
	if actor!=null: stop_test()
	if not FileAccess.file_exists("user://project.json"): return
	var p = JSON.parse_string(FileAccess.get_file_as_string("user://project.json"))
	if not p is Dictionary: return
	entries=p.entries; data=p.polygons; tiles=p.tiles; props=p.props; frames=p.frames; fps.value=p.fps
	pts.clear(); idx=0; rebuild_picker(); select_item(0)
func export_zip():
	if not store(): return
	var d := FileDialog.new()
	d.access=FileDialog.ACCESS_FILESYSTEM
	d.file_mode=FileDialog.FILE_MODE_SAVE_FILE
	d.current_file="lktk_project.zip"
	d.file_selected.connect(func(path): write_zip(path); d.queue_free())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered_ratio(0.85)
func write_zip(path: String):
	var z := ZIPPacker.new()
	if z.open(path)!=OK: info.text="Không mở được nơi lưu ZIP"; return
	var p := project_data()
	var mapping := {}
	for e in entries:
		var k: String=e.file
		var name := "sprites/"+k.trim_prefix("user://sprites/") if k.begins_with("user://") else "assets/"+k
		mapping[k]=name
		var t := texture_for(k)
		if t!=null:
			z.start_file(name); z.write_file(t.get_image().save_png_to_buffer()); z.close_file()
	p["file_mapping"]=mapping
	z.start_file("project.json"); z.write_file(JSON.stringify(p,"  ").to_utf8_buffer()); z.close_file()
	z.start_file("polygons.json"); z.write_file(JSON.stringify(data,"  ").to_utf8_buffer()); z.close_file()
	var result := z.close()
	info.text="Đã xuất ZIP" if result==OK else "Lỗi đóng ZIP"
