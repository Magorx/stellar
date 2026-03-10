class_name DebugPanel
extends PanelContainer

const HEADER_COLOR := Color(0.4, 0.95, 0.75, 1.0)
const TEXT_COLOR := Color(0.5, 0.85, 0.7, 0.85)
const DIM_COLOR := Color(0.4, 0.6, 0.55, 0.6)
const GOOD_COLOR := Color(0.3, 1.0, 0.5, 1.0)
const WARN_COLOR := Color(1.0, 0.85, 0.3, 0.9)
const BAD_COLOR := Color(1.0, 0.3, 0.3, 0.7)

var _tabs: Array[Dictionary] = []  # [{name, builder: Callable}]
var _tab_bar: HBoxContainer
var _content: VBoxContainer
var _scroll: ScrollContainer
var _current_tab: int = 0

# Turn navigation
var _viewed_turn: int = -1  # -1 = current turn
var _turn_nav: HBoxContainer
var _turn_label: Label

func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.08, 0.92)
	style.border_color = Color(0.1, 0.6, 0.5, 0.4)
	style.border_width_top = 1
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	var title := Label.new()
	title.text = "DEBUG"
	title.add_theme_color_override("font_color", HEADER_COLOR)
	title.add_theme_font_size_override("font_size", 15)
	vbox.add_child(title)

	# Tab bar
	_tab_bar = HBoxContainer.new()
	_tab_bar.add_theme_constant_override("separation", 2)
	vbox.add_child(_tab_bar)

	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", StyleBoxLine.new())
	vbox.add_child(sep)

	# Scrollable content area
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_scroll)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 4)
	_scroll.add_child(_content)

	# Turn navigation bar (at bottom)
	var sep2 := HSeparator.new()
	sep2.add_theme_stylebox_override("separator", StyleBoxLine.new())
	vbox.add_child(sep2)

	_turn_nav = HBoxContainer.new()
	_turn_nav.add_theme_constant_override("separation", 4)
	_turn_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_turn_nav)

	var btn_prev_10 := Button.new()
	btn_prev_10.text = "<<"
	btn_prev_10.add_theme_font_size_override("font_size", 12)
	btn_prev_10.pressed.connect(_nav_prev_10)
	_style_nav_button(btn_prev_10)
	btn_prev_10.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_turn_nav.add_child(btn_prev_10)

	var btn_prev := Button.new()
	btn_prev.text = "<"
	btn_prev.add_theme_font_size_override("font_size", 12)
	btn_prev.pressed.connect(_nav_prev)
	_style_nav_button(btn_prev)
	btn_prev.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_turn_nav.add_child(btn_prev)

	_turn_label = Label.new()
	_turn_label.add_theme_color_override("font_color", DIM_COLOR)
	_turn_label.add_theme_font_size_override("font_size", 11)
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_label.custom_minimum_size.x = 80
	_turn_nav.add_child(_turn_label)

	var btn_next := Button.new()
	btn_next.text = ">"
	btn_next.add_theme_font_size_override("font_size", 12)
	btn_next.pressed.connect(_nav_next)
	_style_nav_button(btn_next)
	btn_next.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_turn_nav.add_child(btn_next)

	var btn_next_10 := Button.new()
	btn_next_10.text = ">>"
	btn_next_10.add_theme_font_size_override("font_size", 12)
	btn_next_10.pressed.connect(_nav_next_10)
	_style_nav_button(btn_next_10)
	btn_next_10.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_turn_nav.add_child(btn_next_10)

	# Register built-in tabs
	register_tab("STATUS", _build_status_tab)
	register_tab("TRADE", _build_trade_tab)
	register_tab("PROD", _build_converter_tab)
	register_tab("GOV", _build_governor_tab)
	register_tab("ROUTES", _build_routes_tab)

	_refresh_tab_bar()

## Register a new tab. Call this to extend the debug panel with new views.
func register_tab(tab_name: String, builder: Callable) -> void:
	_tabs.append({"name": tab_name, "builder": builder})
	_refresh_tab_bar()

var _last_planet: Planet
var _galaxy: Galaxy

## Main update method — called from game_manager._refresh_ui().
func update_panel(planet: Planet, galaxy: Galaxy = null) -> void:
	_last_planet = planet
	if galaxy:
		_galaxy = galaxy
	# Reset to current turn when game state updates
	_viewed_turn = -1
	_rebuild_content()

func _get_viewed_turn() -> int:
	if _viewed_turn < 0:
		return DebugLog.current_turn
	return _viewed_turn

func _rebuild_content() -> void:
	_clear_content()
	_update_turn_label()
	if _last_planet and _current_tab < _tabs.size():
		_tabs[_current_tab]["builder"].call(_last_planet)

func _update_turn_label() -> void:
	var t := _get_viewed_turn()
	if _viewed_turn < 0:
		_turn_label.text = "Turn %d" % t
		_turn_label.add_theme_color_override("font_color", HEADER_COLOR)
	else:
		_turn_label.text = "Turn %d" % t
		_turn_label.add_theme_color_override("font_color", DIM_COLOR)

func _nav_prev_10() -> void:
	var turns := DebugLog.get_turn_list()
	if turns.is_empty():
		return
	var current := _get_viewed_turn()
	var target := current - 10
	# Find closest turn <= target
	for i in range(turns.size() - 1, -1, -1):
		if turns[i] <= target:
			_viewed_turn = turns[i]
			_rebuild_content()
			return
	# If nothing found, go to earliest
	if turns[0] < current:
		_viewed_turn = turns[0]
		_rebuild_content()

func _nav_next_10() -> void:
	var turns := DebugLog.get_turn_list()
	if turns.is_empty():
		return
	var current := _get_viewed_turn()
	var target := current + 10
	if target >= DebugLog.current_turn:
		_viewed_turn = -1
		_rebuild_content()
		return
	# Find closest turn >= target
	for i in turns.size():
		if turns[i] >= target:
			_viewed_turn = turns[i]
			_rebuild_content()
			return
	_viewed_turn = -1
	_rebuild_content()

func _nav_prev() -> void:
	var turns := DebugLog.get_turn_list()
	if turns.is_empty():
		return
	var current := _get_viewed_turn()
	# Find the turn before current
	for i in range(turns.size() - 1, -1, -1):
		if turns[i] < current:
			_viewed_turn = turns[i]
			_rebuild_content()
			return

func _nav_next() -> void:
	var turns := DebugLog.get_turn_list()
	if turns.is_empty():
		return
	var current := _get_viewed_turn()
	# Find the turn after current
	for i in turns.size():
		if turns[i] > current:
			if turns[i] == DebugLog.current_turn:
				_viewed_turn = -1  # back to live
			else:
				_viewed_turn = turns[i]
			_rebuild_content()
			return
	# Already at latest — snap to live
	_viewed_turn = -1
	_rebuild_content()

func _refresh_tab_bar() -> void:
	for child in _tab_bar.get_children():
		child.queue_free()
	for i in _tabs.size():
		var btn := Button.new()
		btn.text = _tabs[i]["name"]
		btn.add_theme_font_size_override("font_size", 11)
		var idx := i
		btn.pressed.connect(func() -> void: _select_tab(idx))
		_style_tab_button(btn, i == _current_tab)
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		_tab_bar.add_child(btn)

func _select_tab(idx: int) -> void:
	_current_tab = idx
	_refresh_tab_bar()
	_rebuild_content()

func _clear_content() -> void:
	for child in _content.get_children():
		child.queue_free()

func _style_tab_button(btn: Button, active: bool) -> void:
	var style := StyleBoxFlat.new()
	style.set_content_margin_all(4)
	style.set_border_width_all(1)
	if active:
		style.bg_color = Color(0.08, 0.25, 0.18, 0.9)
		style.border_color = Color(0.1, 0.6, 0.5, 0.6)
		btn.add_theme_color_override("font_color", HEADER_COLOR)
	else:
		style.bg_color = Color(0.03, 0.08, 0.06, 0.6)
		style.border_color = Color(0.1, 0.3, 0.25, 0.3)
		btn.add_theme_color_override("font_color", DIM_COLOR)
	btn.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.bg_color = Color(0.1, 0.3, 0.22, 0.9)
	btn.add_theme_stylebox_override("hover", hover)

func _style_nav_button(btn: Button) -> void:
	var style := StyleBoxFlat.new()
	style.set_content_margin_all(2)
	style.bg_color = Color(0.05, 0.12, 0.1, 0.8)
	style.set_border_width_all(1)
	style.border_color = Color(0.1, 0.4, 0.35, 0.4)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_color_override("font_color", HEADER_COLOR)
	btn.custom_minimum_size = Vector2(24, 0)
	var hover := style.duplicate()
	hover.bg_color = Color(0.1, 0.25, 0.2, 0.9)
	btn.add_theme_stylebox_override("hover", hover)

# ---- Tab 0: Planet Status ----

func _build_status_tab(planet: Planet) -> void:
	var turn := _get_viewed_turn()
	var snap := DebugLog.get_planet_snapshot(planet.id, turn)

	_add_label("%s" % planet.planet_name, HEADER_COLOR, 13)
	_add_label("Gold: %.1f$" % planet.inventory.get_amount(&"gold"), TEXT_COLOR, 12)
	_add_separator()

	var pop_new: float = snap.get("pop_new", planet.population)
	var pop_old: float = snap.get("pop_old", planet.population)
	var pop_delta: float = pop_new - pop_old
	var delta_str := "+%.1f" % pop_delta if pop_delta >= 0 else "%.1f" % pop_delta
	var delta_color := GOOD_COLOR if pop_delta >= 0 else BAD_COLOR
	_add_label("POP  %.1f / %.1f" % [planet.population, planet.max_population], TEXT_COLOR, 12)
	_add_label("     (%s last turn)" % delta_str, delta_color, 11)

	var sat: float = snap.get("satisfaction", planet.satisfaction)
	var sat_color := GOOD_COLOR if sat >= 0.7 else (WARN_COLOR if sat >= 0.4 else BAD_COLOR)
	_add_label("SAT  %.0f%%" % (sat * 100.0), sat_color, 12)
	_add_separator()

	_add_label("NEEDS", DIM_COLOR, 11)
	var fulfillments: Array = snap.get("fulfillments", [])
	if fulfillments.is_empty():
		for wish_entry: Dictionary in planet.civ_wishes:
			var wish_name := _wish_name(wish_entry["wish_id"])
			var req: float = snapped(wish_entry["amount_per_pop"] * planet.population, 0.1)
			_add_label("  %-14s %.1f/turn" % [wish_name, req], TEXT_COLOR, 11)
	else:
		for f: Dictionary in fulfillments:
			var wish_name := _wish_name(f["wish_id"])
			var consumed: float = f["consumed"]
			var required: float = f["required"]
			var pct: float = consumed / required * 100.0 if required > 0 else 100.0
			var color := GOOD_COLOR if pct >= 90.0 else (WARN_COLOR if pct >= 50.0 else BAD_COLOR)
			var tier_str := _consumed_tiers_str(f.get("consumed_items", []))
			_add_label("  %-11s %.1f/%.1f  %.0f%%" % [wish_name, consumed, required, pct], color, 11)
			if not tier_str.is_empty():
				_add_label("    (%s)" % tier_str, DIM_COLOR, 10)
	_add_separator()

	var tax: float = snap.get("tax_income", 0.0)
	_add_label("TAX  +%.1f$/turn" % tax, TEXT_COLOR, 12)

# ---- Tab 1: Trade Log ----

func _build_trade_tab(planet: Planet) -> void:
	var turn := _get_viewed_turn()
	var trades: Array = DebugLog.get_trades_for(planet.id, turn)

	var buys: Array = []
	var sells: Array = []
	for t: Dictionary in trades:
		if t["is_buy"]:
			buys.append(t)
		else:
			sells.append(t)

	if not buys.is_empty():
		_add_label("BOUGHT", HEADER_COLOR, 12)
		for t: Dictionary in buys:
			var item_name := _item_name(t["item_id"])
			var partner := _planet_name(t["partner_id"])
			_add_label("  %.1ft %s  %.1f$" % [t["amount"], item_name, t["gold_cost"]], TEXT_COLOR, 11)
			_add_label("    from %s" % partner, DIM_COLOR, 10)

	if not sells.is_empty():
		if not buys.is_empty():
			_add_separator()
		_add_label("SOLD", HEADER_COLOR, 12)
		for t: Dictionary in sells:
			var item_name := _item_name(t["item_id"])
			var partner := _planet_name(t["partner_id"])
			_add_label("  %.1ft %s  %.1f$" % [t["amount"], item_name, t["gold_cost"]], TEXT_COLOR, 11)
			_add_label("    to %s" % partner, DIM_COLOR, 10)

	# Route cargo moves
	var route_moves: Array = DebugLog.get_route_moves_for(planet.id, turn)
	if not route_moves.is_empty():
		_add_separator()
		_add_label("ROUTE TRANSPORT", HEADER_COLOR, 12)
		for m: Dictionary in route_moves:
			var item_name := _item_name(m["item_id"])
			var from_name := _planet_name(m["from_id"])
			var to_name := _planet_name(m["to_id"])
			if m["is_delivery"]:
				if m["to_id"] == planet.id:
					_add_label("  %.1ft %s received  %.1f$" % [m["amount"], item_name, m["gold_cost"]], TEXT_COLOR, 11)
					_add_label("    from %s" % from_name, DIM_COLOR, 10)
				else:
					_add_label("  %.1ft %s delivered  %.1f$" % [m["amount"], item_name, m["gold_cost"]], TEXT_COLOR, 11)
					_add_label("    to %s" % to_name, DIM_COLOR, 10)
			else:
				if m["to_id"] == planet.id:
					_add_label("  %.1ft %s arrived" % [m["amount"], item_name], DIM_COLOR, 11)
					_add_label("    from %s (in transit)" % from_name, DIM_COLOR, 10)
				else:
					_add_label("  %.1ft %s forwarded" % [m["amount"], item_name], DIM_COLOR, 11)
					_add_label("    to %s (in transit)" % to_name, DIM_COLOR, 10)

	# Theft events
	var thefts: Array = DebugLog.get_thefts_for(planet.id, turn)
	if not thefts.is_empty():
		_add_separator()
		_add_label("THEFT", Color(1.0, 0.3, 0.3), 12)
		for th: Dictionary in thefts:
			var item_name := _item_name(th["item_id"])
			_add_label("  Stole %.1ft %s (route #%d)" % [th["amount"], item_name, th["route_id"]], Color(1.0, 0.4, 0.4), 11)

	if trades.is_empty() and route_moves.is_empty() and thefts.is_empty():
		_add_label("No trades this turn", DIM_COLOR, 12)

# ---- Tab 2: Converters ----

func _build_converter_tab(planet: Planet) -> void:
	var turn := _get_viewed_turn()
	var converters: Array = DebugLog.get_converters_for(planet.id, turn)

	if converters.is_empty():
		_add_label("No converters ran", DIM_COLOR, 12)
		return

	for c: Dictionary in converters:
		var name_color := WARN_COLOR if c["is_consumer"] else HEADER_COLOR
		_add_label(c["name"], name_color, 12)

		# Inputs consumed
		var inputs: Dictionary = c["inputs"]
		if not inputs.is_empty():
			var parts: Array[String] = []
			for item_id: StringName in inputs:
				parts.append("%.1f %s" % [inputs[item_id], _item_name(item_id)])
			_add_label("  in:  %s" % ", ".join(parts), TEXT_COLOR, 10)

		# Outputs produced
		var outputs: Dictionary = c["outputs"]
		if not outputs.is_empty():
			var parts: Array[String] = []
			for item_id: StringName in outputs:
				parts.append("%.1f %s" % [outputs[item_id], _item_name(item_id)])
			_add_label("  out: %s" % ", ".join(parts), GOOD_COLOR, 10)

		# Consumer bonuses
		if c["is_consumer"]:
			var bonuses: Dictionary = c["bonuses"]
			var parts: Array[String] = []
			for key: String in bonuses:
				parts.append("%s +%.1f" % [key, bonuses[key]])
			if not parts.is_empty():
				_add_label("  bonus: %s" % ", ".join(parts), WARN_COLOR, 10)

		_add_separator()

# ---- Tab 3: Governor Decisions ----

func _build_governor_tab(planet: Planet) -> void:
	var turn := _get_viewed_turn()
	var gov: Dictionary = DebugLog.get_governor_for(planet.id, turn)

	if gov.is_empty():
		_add_label("No governor data", DIM_COLOR, 12)
		return

	# Extraction
	var ext_ids: Array = gov.get("extraction_ids", [])
	_add_label("EXTRACTION (%d)" % ext_ids.size(), HEADER_COLOR, 12)
	if ext_ids.is_empty():
		_add_label("  (none)", DIM_COLOR, 11)
	else:
		for cid in ext_ids:
			var cname: String = str(cid)
			if GameData.converters.has(StringName(cid)):
				cname = GameData.converters[StringName(cid)].name
			_add_label("  %s" % cname, TEXT_COLOR, 11)
	_add_separator()

	# Repairs
	var rep_ids: Array = gov.get("repair_ids", [])
	if not rep_ids.is_empty():
		_add_label("REPAIRS (%d)" % rep_ids.size(), WARN_COLOR, 12)
		for cid in rep_ids:
			var cname: String = str(cid)
			if GameData.converters.has(StringName(cid)):
				cname = GameData.converters[StringName(cid)].name
			_add_label("  %s" % cname, WARN_COLOR, 11)
		_add_separator()

	# Production
	var prod_ids: Array = gov.get("production_ids", [])
	_add_label("PRODUCTION (%d)" % prod_ids.size(), HEADER_COLOR, 12)
	if prod_ids.is_empty():
		_add_label("  (none)", DIM_COLOR, 11)
	else:
		for cid in prod_ids:
			var cname: String = str(cid)
			if GameData.converters.has(StringName(cid)):
				cname = GameData.converters[StringName(cid)].name
			_add_label("  %s" % cname, TEXT_COLOR, 11)
	_add_separator()

	# Buy orders
	var buys: Array = gov.get("buy_orders", [])
	_add_label("BUY ORDERS (%d)" % buys.size(), HEADER_COLOR, 12)
	for o: Dictionary in buys:
		_add_label("  %.1ft %s @ %.1f$" % [o["amount"], _item_name(o["item_id"]), o["price"]], WARN_COLOR, 11)
	if buys.is_empty():
		_add_label("  (none)", DIM_COLOR, 11)
	_add_separator()

	# Sell orders
	var sells: Array = gov.get("sell_orders", [])
	_add_label("SELL ORDERS (%d)" % sells.size(), HEADER_COLOR, 12)
	for o: Dictionary in sells:
		_add_label("  %.1ft %s @ %.1f$" % [o["amount"], _item_name(o["item_id"]), o["price"]], GOOD_COLOR, 11)
	if sells.is_empty():
		_add_label("  (none)", DIM_COLOR, 11)

# ---- Helpers ----

func _add_label(text: String, color: Color, size: int) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(lbl)
	return lbl

func _add_separator() -> void:
	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", StyleBoxLine.new())
	_content.add_child(sep)

func _item_name(item_id: StringName) -> String:
	if GameData.items.has(item_id):
		return GameData.items[item_id].name
	return str(item_id)

func _planet_name(planet_id: int) -> String:
	if _galaxy:
		var p: Planet = _galaxy.get_planet(planet_id)
		if p:
			return p.planet_name
	return "Planet %d" % planet_id

func _wish_name(wish_id: StringName) -> String:
	if GameData.wishes.has(wish_id):
		return GameData.wishes[wish_id].name
	return str(wish_id)

func _consumed_tiers_str(consumed_items: Array) -> String:
	var parts: Array[String] = []
	for ci: Dictionary in consumed_items:
		parts.append(_item_name(ci["item_id"]))
	return "+".join(parts)

# ---- Tab 4: Trade Routes ----

func _build_routes_tab(planet: Planet) -> void:
	var turn := _get_viewed_turn()
	var routes: Array = DebugLog.get_routes_for(planet.id, turn)

	if routes.is_empty():
		# Fallback: if viewing current turn and no recorded data yet, show live
		if _viewed_turn < 0 and _galaxy:
			var live: Array = []
			for route in _galaxy.trade_routes:
				if route.active and planet.id in route.path:
					live.append(route)
			if live.is_empty():
				_add_label("No active routes", DIM_COLOR, 12)
				return
			for route in live:
				_build_live_route_entry(planet, route)
			return
		_add_label("No route data this turn", DIM_COLOR, 12)
		return

	for r: Dictionary in routes:
		var item_name := _item_name(r["item_id"])
		var seller_name := _planet_name(r["seller_id"])
		var buyer_name := _planet_name(r["buyer_id"])
		var role := "RELAY"
		if r["seller_id"] == planet.id:
			role = "SELLER"
		elif r["buyer_id"] == planet.id:
			role = "BUYER"
		_add_label("#%d %s [%s]" % [r["route_id"], item_name, role], HEADER_COLOR, 12)
		_add_label("  %s → %s" % [seller_name, buyer_name], TEXT_COLOR, 11)
		# Path with cargo positions
		var path_parts: Array[String] = []
		var r_path: Array = r.get("path", [])
		var r_cargo: Dictionary = r.get("cargo_in_transit", {})
		for pid in r_path:
			var pname := _planet_name(pid)
			var cargo: float = r_cargo.get(pid, 0.0)
			if cargo >= 0.1:
				path_parts.append("%s(%.1ft)" % [pname, cargo])
			else:
				path_parts.append(pname)
		_add_label("  path: %s" % " → ".join(path_parts), DIM_COLOR, 10)
		_add_label("  %.1ft/turn @ %.1f$/t  T%d" % [r["amount_per_turn"], r["agreed_price"], r["turns_active"]], TEXT_COLOR, 10)
		# Taxes
		var r_taxes: Dictionary = r.get("hop_taxes", {})
		if not r_taxes.is_empty():
			var tax_parts: Array[String] = []
			for tid in r_taxes:
				tax_parts.append("%s:%.2f$/t" % [_planet_name(tid), r_taxes[tid]])
			_add_label("  tax: %s" % ", ".join(tax_parts), WARN_COLOR, 10)
		# Fuel
		var fuel_needed: float = r.get("fuel_needed", 0.0)
		var fuel_used: float = r.get("fuel_used", 0.0)
		var fuel_short := fuel_needed > 0.0 and fuel_used < fuel_needed - 0.001
		var fuel_color := Color(1.0, 0.35, 0.3, 0.6) if fuel_short else DIM_COLOR
		_add_label("  fuel: %.1f / %.1f" % [fuel_used, fuel_needed], fuel_color, 10)
		_add_separator()

func _build_live_route_entry(planet: Planet, route: TradeRoute) -> void:
	var item_name := _item_name(route.item_id)
	var seller_name := _planet_name(route.seller_planet_id)
	var buyer_name := _planet_name(route.buyer_planet_id)
	var role := "RELAY"
	if route.seller_planet_id == planet.id:
		role = "SELLER"
	elif route.buyer_planet_id == planet.id:
		role = "BUYER"
	_add_label("#%d %s [%s]" % [route.id, item_name, role], HEADER_COLOR, 12)
	_add_label("  %s → %s" % [seller_name, buyer_name], TEXT_COLOR, 11)
	var path_parts: Array[String] = []
	for pid in route.path:
		var pname := _planet_name(pid)
		var cargo: float = route.cargo_in_transit.get(pid, 0.0)
		if cargo >= 0.1:
			path_parts.append("%s(%.1ft)" % [pname, cargo])
		else:
			path_parts.append(pname)
	_add_label("  path: %s" % " → ".join(path_parts), DIM_COLOR, 10)
	_add_label("  %.1ft/turn @ %.1f$/t  T%d" % [route.amount_per_turn, route.agreed_price, route.turns_active], TEXT_COLOR, 10)
	if not route.hop_taxes.is_empty():
		var tax_parts: Array[String] = []
		for tid in route.hop_taxes:
			tax_parts.append("%s:%.2f$/t" % [_planet_name(tid), route.hop_taxes[tid]])
		_add_label("  tax: %s" % ", ".join(tax_parts), WARN_COLOR, 10)
	_add_separator()
