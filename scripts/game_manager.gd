extends Control

signal turn_started(turn: int)
signal turn_ended(turn: int)
signal player_moved(planet_id: int)
signal trade_completed(item_id: StringName, amount: float, is_buy: bool, total_price: float)
signal action_failed(action: String, result: ActionHandler.ActionResult)

var galaxy: Galaxy
var player: Player
var _moving := false
var _advancing := false
var _debug_planet_id: int = -1  # Planet shown in debug panel; -1 = player's current planet

@onready var galaxy_map: GalaxyMap = get_node_or_null(^"%GalaxyMap")
@onready var hud: HUD = get_node_or_null(^"%HUD")
@onready var planet_panel: PlanetPanel = get_node_or_null(^"%PlanetPanel")
@onready var player_panel: PlayerPanel = get_node_or_null(^"%PlayerPanel")
@onready var trade_dialog: TradeDialog = get_node_or_null(^"%TradeDialog")
@onready var turn_overlay: TurnOverlay = get_node_or_null(^"%TurnOverlay")
@onready var notification_log: NotificationLog = get_node_or_null(^"%NotificationLog")
@onready var start_screen: StartScreen = get_node_or_null(^"%StartScreen")
@onready var settings_screen: SettingsScreen = get_node_or_null(^"%SettingsScreen")
@onready var debug_panel: DebugPanel = get_node_or_null(^"%DebugPanel")

func _ready() -> void:
	GameData.load_all()
	Settings.load_settings()

	if settings_screen:
		settings_screen.back_pressed.connect(_on_settings_back)

	if start_screen:
		start_screen.new_game_pressed.connect(_on_new_game)
		start_screen.continue_pressed.connect(_on_continue)
		start_screen.settings_pressed.connect(_on_settings)
		start_screen.set_continue_visible(SaveManager.has_save())
		start_screen.visible = true
		_set_game_ui_visible(false)
	else:
		start_new_game()

func _set_game_ui_visible(vis: bool) -> void:
	if hud: hud.visible = vis
	if planet_panel: planet_panel.visible = vis
	if player_panel: player_panel.visible = vis
	if galaxy_map: galaxy_map.visible = vis
	if debug_panel: debug_panel.visible = vis
	if notification_log: notification_log.visible = vis

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_handle_escape()
			get_viewport().set_input_as_handled()

func _handle_escape() -> void:
	# Settings open → back to menu
	if settings_screen and settings_screen.visible:
		_on_settings_back()
		return
	# Menu open with a running game → resume game
	if start_screen and start_screen.visible and galaxy and player:
		_resume_game()
		return
	# In-game → open menu
	_return_to_menu()

func _resume_game() -> void:
	if not start_screen:
		return
	start_screen.visible = false
	_set_game_ui_visible(true)

func _on_settings() -> void:
	if start_screen:
		start_screen.visible = false
	if settings_screen:
		settings_screen.visible = true

func _on_settings_back() -> void:
	if settings_screen:
		settings_screen.visible = false
	if start_screen:
		start_screen.visible = true

func _return_to_menu() -> void:
	if not start_screen or _moving:
		return
	if start_screen.visible:
		return
	if hud:
		hud.stop_auto_play()
	# Save current game before going to menu
	if galaxy and player:
		SaveManager.save_game(galaxy, player, notification_log.export_log() if notification_log else [])
	_set_game_ui_visible(false)
	start_screen.set_continue_visible(SaveManager.has_save())
	start_screen.visible = true

func _on_new_game(pre_sim_turns: int = 0) -> void:
	SaveManager.delete_save()
	start_new_game(pre_sim_turns)
	if start_screen:
		start_screen.visible = false
	_set_game_ui_visible(true)

func _on_continue() -> void:
	var data := SaveManager.load_game()
	if data.is_empty():
		_on_new_game()
		return
	galaxy = data["galaxy"]
	player = data["player"]
	_setup_ui()
	if notification_log and data.has("event_log"):
		notification_log.import_log(data["event_log"])
	if start_screen:
		start_screen.visible = false
	_set_game_ui_visible(true)
	_refresh_ui()
	_print_state("=== GAME LOADED (Turn %d) ===" % galaxy.current_turn)

func start_new_game(pre_sim_turns: int = 0) -> void:
	galaxy = GalaxyGenerator.generate()
	player = Player.new()
	player.inventory.add(&"gold", 15.0)

	# Run silent pre-simulation turns before placing the player
	var presim_events: Array = []
	for i in pre_sim_turns:
		var turn := TurnManager.execute_turn(galaxy)
		for planet: Planet in galaxy.get_all_planets():
			DebugLog.record_inventory(planet.id, planet.inventory._items)
		for msg: String in galaxy.last_event_messages:
			presim_events.append({"text": msg, "turn": turn})

	var first_planet: Planet = galaxy.get_all_planets()[0]
	player.current_planet_id = first_planet.id

	if notification_log:
		notification_log.clear_log()
		for evt: Dictionary in presim_events:
			notification_log.add_notification(evt["text"], evt["turn"])
	_setup_ui()
	_refresh_ui()
	_print_state("=== GAME START (after %d pre-sim turns) ===" % pre_sim_turns)

func _setup_ui() -> void:
	if galaxy_map:
		galaxy_map.setup(galaxy, player.current_planet_id)
		if not galaxy_map.planet_clicked.is_connected(_on_map_planet_clicked):
			galaxy_map.planet_clicked.connect(_on_map_planet_clicked)
		if not galaxy_map.planet_inspected.is_connected(_on_map_planet_inspected):
			galaxy_map.planet_inspected.connect(_on_map_planet_inspected)
		if not galaxy_map.travel_finished.is_connected(_on_travel_finished):
			galaxy_map.travel_finished.connect(_on_travel_finished)
	if hud and not hud.end_turn_pressed.is_connected(_on_end_turn):
		hud.end_turn_pressed.connect(_on_end_turn)
	if planet_panel:
		if not planet_panel.item_buy_requested.is_connected(_on_buy_requested):
			planet_panel.item_buy_requested.connect(_on_buy_requested)
		if not planet_panel.item_sell_requested.is_connected(_on_sell_requested):
			planet_panel.item_sell_requested.connect(_on_sell_requested)
	if trade_dialog and not trade_dialog.trade_confirmed.is_connected(_on_trade_confirmed):
		trade_dialog.trade_confirmed.connect(_on_trade_confirmed)

## Advance one full turn: Extraction → Production → Trade, then player acts.
func advance_turn() -> void:
	_advancing = true
	var old_prices := _snapshot_prices()

	var turn := TurnManager.execute_turn(galaxy)
	# Record inventory snapshots for graphing
	for planet: Planet in galaxy.get_all_planets():
		DebugLog.record_inventory(planet.id, planet.inventory._items)
	turn_started.emit(turn)

	# Animate cargo movements
	if Settings.show_cargo_animations and galaxy_map:
		var moves: Array[Dictionary] = []
		moves.append_array(TradeSystem.last_cargo_moves)
		moves.append_array(TradeRouteManager.last_cargo_moves)
		if not moves.is_empty():
			var spd := float(hud._speed_multiplier) if hud else 1.0
			await galaxy_map.animate_cargo(moves, spd)

	turn_ended.emit(turn)
	# Show random event notifications
	if notification_log:
		for msg: String in galaxy.last_event_messages:
			notification_log.add_notification(msg, turn)
	_check_price_changes(old_prices)
	_refresh_ui()
	_print_state("Turn %d" % turn)

	SaveManager.save_game(galaxy, player, notification_log.export_log() if notification_log else [])
	_advancing = false

func buy_item(item_id: StringName, amount: float) -> bool:
	var result: Array = ActionHandler.buy(player, galaxy, item_id, amount)
	var status: ActionHandler.ActionResult = result[0]
	if status != ActionHandler.ActionResult.OK:
		action_failed.emit("buy", status)
		return false
	trade_completed.emit(item_id, amount, true, result[1])
	_refresh_ui()
	return true

func sell_item(item_id: StringName, amount: float) -> bool:
	var result: Array = ActionHandler.sell(player, galaxy, item_id, amount)
	var status: ActionHandler.ActionResult = result[0]
	if status != ActionHandler.ActionResult.OK:
		action_failed.emit("sell", status)
		return false
	trade_completed.emit(item_id, amount, false, result[1])
	_refresh_ui()
	return true

var _pending_move_planet_id: int = -1

func move_to_planet(planet_id: int) -> bool:
	if _moving:
		return false
	if hud:
		hud.stop_auto_play()
	var old_planet_id := player.current_planet_id
	var result := ActionHandler.move(player, galaxy, planet_id)
	if result != ActionHandler.ActionResult.OK:
		action_failed.emit("move", result)
		return false
	player_moved.emit(planet_id)

	if galaxy_map:
		_moving = true
		_pending_move_planet_id = planet_id
		galaxy_map.animate_travel(old_planet_id, planet_id)
	else:
		_finish_move(planet_id)
	return true

func _on_travel_finished() -> void:
	_moving = false
	_finish_move(_pending_move_planet_id)

func _finish_move(planet_id: int) -> void:
	_debug_planet_id = planet_id
	if galaxy_map:
		galaxy_map.update_player_position(planet_id)
	advance_turn()

func _on_map_planet_inspected(planet_id: int) -> void:
	var planet := galaxy.get_planet(planet_id)
	if planet:
		_debug_planet_id = planet_id
		if debug_panel:
			debug_panel.update_panel(planet, galaxy)
		if notification_log:
			notification_log.update_context(planet, galaxy)

func _on_map_planet_clicked(planet_id: int) -> void:
	if _moving:
		return
	if planet_id == player.current_planet_id:
		return
	if planet_id in galaxy.get_planet(player.current_planet_id).adjacent_ids:
		move_to_planet(planet_id)

func _on_end_turn() -> void:
	if _moving or _advancing:
		return
	advance_turn()

func _on_buy_requested(item_id: StringName) -> void:
	if not trade_dialog or _moving:
		return
	var planet := get_current_planet()
	var unit_price := PriceCalculator.get_buy_price(planet, item_id, player.salesman)
	var max_amt := ActionHandler.max_buyable(player, galaxy, item_id)
	if max_amt < 0.1:
		return
	trade_dialog.open_buy(item_id, unit_price, max_amt)

func _on_sell_requested(item_id: StringName) -> void:
	if not trade_dialog or _moving:
		return
	var planet := get_current_planet()
	var unit_price := PriceCalculator.get_sell_price(planet, item_id, player.salesman, galaxy.mean_gold)
	var max_amt := ActionHandler.max_sellable(player, galaxy, item_id)
	if max_amt < 0.1:
		return
	trade_dialog.open_sell(item_id, unit_price, max_amt)

func _on_trade_confirmed(item_id: StringName, amount: float, is_buy: bool) -> void:
	if is_buy:
		buy_item(item_id, amount)
	else:
		sell_item(item_id, amount)

func _on_upgrade_ship() -> void:
	var result := ActionHandler.upgrade_ship(player)
	if result == ActionHandler.ActionResult.OK:
		if notification_log:
			notification_log.add_notification("Ship upgraded to %s!" % player.ship.tier_name, galaxy.current_turn)
		_refresh_ui()
	else:
		action_failed.emit("upgrade_ship", result)

func _on_upgrade_salesman() -> void:
	var result := ActionHandler.upgrade_salesman(player)
	if result == ActionHandler.ActionResult.OK:
		if notification_log:
			notification_log.add_notification("Trade skill upgraded to %s!" % player.salesman.tier_name, galaxy.current_turn)
		_refresh_ui()
	else:
		action_failed.emit("upgrade_salesman", result)

func get_current_planet() -> Planet:
	return galaxy.get_planet(player.current_planet_id)

func _refresh_ui() -> void:
	if hud:
		hud.update_hud(
			galaxy.current_turn,
			player.get_gold(),
			player.inventory.get_total_weight(),
			player.inventory.capacity
		)
	if galaxy_map:
		galaxy_map.refresh_planet_stats()
	if planet_panel:
		planet_panel.update_panel(get_current_planet(), player, galaxy)
	if player_panel:
		player_panel.update_panel(player)
	var debug_planet := galaxy.get_planet(_debug_planet_id) if _debug_planet_id >= 0 else get_current_planet()
	if not debug_planet:
		debug_planet = get_current_planet()
	if debug_panel:
		debug_panel.update_panel(debug_planet, galaxy)
	if notification_log:
		notification_log.update_context(debug_planet, galaxy)

func _snapshot_prices() -> Dictionary:
	var snapshot := {}
	var planet := get_current_planet()
	if not planet:
		return snapshot
	for item_id: StringName in GameData.items:
		snapshot[item_id] = PriceCalculator.get_buy_price(planet, item_id, player.salesman)
	return snapshot

func _check_price_changes(old_prices: Dictionary) -> void:
	if not notification_log:
		return
	var planet := get_current_planet()
	if not planet:
		return
	for item_id: StringName in old_prices:
		var old_price: float = old_prices[item_id]
		if old_price < 0.01:
			continue
		var new_price := PriceCalculator.get_buy_price(planet, item_id, player.salesman)
		var change: float = (new_price - old_price) / old_price
		if absf(change) > 0.2:
			var item_name: String = GameData.items[item_id].name
			if change > 0:
				notification_log.add_surge("%s price surged +%.0f%% on %s" % [item_name, change * 100, planet.planet_name], galaxy.current_turn)
			else:
				notification_log.add_drop("%s price dropped %.0f%% on %s" % [item_name, change * 100, planet.planet_name], galaxy.current_turn)

func _print_state(header: String) -> void:
	print("\n" + header)
	print(player)
	var planet := get_current_planet()
	print("  On: %s | Stock: %s" % [planet.planet_name, planet.inventory])
	print("  Neighbors: %s" % str(planet.adjacent_ids))
