class_name TradeSystem
extends RefCounted

# Max tons transferred per item per route per turn
const TRADE_BANDWIDTH := 3.0

## Run auto-trade for the entire galaxy.
## For each route, items flow from surplus to deficit based on price differential.
static func run_trade(galaxy: Galaxy) -> void:
	var processed_pairs := {}  # avoid double-processing A->B and B->A

	for planet: Planet in galaxy.get_all_planets():
		for adj_id in planet.adjacent_ids:
			var pair_key := _pair_key(planet.id, adj_id)
			if processed_pairs.has(pair_key):
				continue
			processed_pairs[pair_key] = true

			var neighbor: Planet = galaxy.get_planet(adj_id)
			if not neighbor:
				continue
			_trade_between(planet, neighbor)

static func _trade_between(a: Planet, b: Planet) -> void:
	# Collect all item ids present on either planet
	var all_items := {}
	for id in a.inventory.get_all_items():
		all_items[id] = true
	for id in b.inventory.get_all_items():
		all_items[id] = true

	for item_id: StringName in all_items:
		if item_id == &"gold":
			continue  # gold doesn't auto-trade
		var stock_a := a.inventory.get_amount(item_id)
		var stock_b := b.inventory.get_amount(item_id)
		var diff := stock_a - stock_b
		if absf(diff) < 0.2:
			continue

		# Transfer from surplus to deficit
		var amount: float = snapped(minf(absf(diff) * 0.3, TRADE_BANDWIDTH), 0.1)
		if amount < 0.1:
			continue

		if diff > 0:
			# A has more, send to B
			a.inventory.transfer_to(b.inventory, item_id, amount)
		else:
			# B has more, send to A
			b.inventory.transfer_to(a.inventory, item_id, amount)

static func _pair_key(a_id: int, b_id: int) -> int:
	return mini(a_id, b_id) * 10000 + maxi(a_id, b_id)
