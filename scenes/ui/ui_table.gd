class_name UITable
extends VBoxContainer

const ROW_HEIGHT := 32
const HEADER_COLOR := Color(0.4, 0.6, 0.55, 0.6)
const COL_SEPARATION := 4
const ICON_SIZE := 32

var _columns: Array[Dictionary] = []  # {id, header, width, align, expand}
var _col_index: Dictionary = {}       # id -> int
var _header_row: HBoxContainer
var _scroll: SnappingScroll
var _rows_container: VBoxContainer
var _finalized := false
var _visible_rows := 6

# ---- Column Definition ----

func add_column(id: StringName, header: String, width: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, expand: bool = false) -> void:
	_col_index[id] = _columns.size()
	_columns.append({&"id": id, &"header": header, &"width": width, &"align": align, &"expand": expand})

func add_icon_column(id: StringName, width: float = ICON_SIZE) -> void:
	add_column(id, "", width, HORIZONTAL_ALIGNMENT_CENTER, false)

func add_text_column(id: StringName, header: String, width: float = 0, expand: bool = false) -> void:
	add_column(id, header, width, HORIZONTAL_ALIGNMENT_LEFT, expand)

func add_number_column(id: StringName, header: String, width: float = 50) -> void:
	add_column(id, header, width, HORIZONTAL_ALIGNMENT_LEFT, false)

func set_visible_rows(count: int) -> void:
	_visible_rows = count

# ---- Build ----

func finalize() -> void:
	if _finalized:
		return
	_finalized = true

	# Header row
	var header_wrapper := _make_wrapper()
	add_child(header_wrapper)
	_header_row = _make_hbox()
	header_wrapper.add_child(_header_row)
	_header_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	for col: Dictionary in _columns:
		var container := _make_col_container(col)
		_header_row.add_child(container)
		if col[&"header"] != "":
			var lbl := Label.new()
			lbl.text = col[&"header"]
			lbl.add_theme_color_override("font_color", HEADER_COLOR)
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.horizontal_alignment = col[&"align"]
			container.add_child(lbl)

	# Scroll + rows container
	_scroll = SnappingScroll.new(ROW_HEIGHT, _visible_rows)
	add_child(_scroll)

	_rows_container = VBoxContainer.new()
	_rows_container.add_theme_constant_override("separation", 0)
	_rows_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows_container)

# ---- Row Management ----

func clear_rows() -> void:
	if not _finalized:
		finalize()
	for child in _rows_container.get_children():
		child.queue_free()

func add_row() -> HBoxContainer:
	if not _finalized:
		finalize()
	var wrapper := _make_wrapper()
	_rows_container.add_child(wrapper)
	var row := _make_hbox()
	wrapper.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	for col: Dictionary in _columns:
		var container := _make_col_container(col)
		row.add_child(container)

	return row

# ---- Cell Setters ----

func set_cell_text(row: HBoxContainer, col_id: StringName, text: String, color: Color, font_size: int = 12) -> Label:
	var container := _get_cell_container(row, col_id)
	var col: Dictionary = _columns[_col_index[col_id]]
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.horizontal_alignment = col[&"align"]
	container.add_child(lbl)
	return lbl

func set_cell_icon(row: HBoxContainer, col_id: StringName, texture: Texture2D) -> TextureRect:
	var container := _get_cell_container(row, col_id)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	if texture:
		icon.texture = texture
	container.add_child(icon)
	return icon

func set_cell_button(row: HBoxContainer, col_id: StringName, text: String, color: Color, font_size: int = 12) -> Button:
	var container := _get_cell_container(row, col_id)
	var col: Dictionary = _columns[_col_index[col_id]]
	var btn := Button.new()
	btn.text = text
	btn.flat = true
	btn.alignment = col[&"align"]
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	btn.add_theme_font_size_override("font_size", font_size)
	container.add_child(btn)
	return btn

# ---- Internals ----

func _make_wrapper() -> Control:
	var wrapper := Control.new()
	wrapper.custom_minimum_size.y = ROW_HEIGHT
	wrapper.clip_contents = true
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return wrapper

func _make_hbox() -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", COL_SEPARATION)
	hbox.custom_minimum_size.y = ROW_HEIGHT
	hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return hbox

func _make_col_container(col: Dictionary) -> HBoxContainer:
	var c := HBoxContainer.new()
	if col[&"expand"]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		c.custom_minimum_size.x = col[&"width"]
		c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.custom_minimum_size.y = ROW_HEIGHT
	match col[&"align"]:
		HORIZONTAL_ALIGNMENT_CENTER:
			c.alignment = BoxContainer.ALIGNMENT_CENTER
		HORIZONTAL_ALIGNMENT_RIGHT:
			c.alignment = BoxContainer.ALIGNMENT_END
		_:
			c.alignment = BoxContainer.ALIGNMENT_BEGIN
	return c

func _get_cell_container(row: HBoxContainer, col_id: StringName) -> HBoxContainer:
	return row.get_child(_col_index[col_id])
