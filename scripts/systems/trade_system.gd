class_name TradeSystem
extends RefCounted

# Max tons transferred per item per route per turn
const TRADE_BANDWIDTH := 3.0

static var last_cargo_moves: Array[Dictionary] = []

## Run order-based auto-trade for the entire galaxy.
## Collects buy/sell orders from governor plans, matches between adjacent planets.
static func run_trade(galaxy: Galaxy) -> void:
	last_cargo_moves.clear()
	# Collect all orders from planet turn plans
	var buy_orders: Array[TradeOrder] = []
	var sell_orders: Array[TradeOrder] = []
	for planet: Planet in galaxy.get_all_planets():
		if planet.turn_plan == null:
			continue
		buy_orders.append_array(planet.turn_plan.buy_orders)
		sell_orders.append_array(planet.turn_plan.sell_orders)

	# Sort buy orders by price descending (highest bidder gets matched first)
	buy_orders.sort_custom(func(a: TradeOrder, b: TradeOrder) -> bool: return a.price > b.price)

	# Track remaining amounts on each order
	var buy_remaining: Dictionary = {}  # order index -> float
	var sell_remaining: Dictionary = {}
	for i in buy_orders.size():
		buy_remaining[i] = buy_orders[i].amount
	for i in sell_orders.size():
		sell_remaining[i] = sell_orders[i].amount

	# Track bandwidth used per item per planet-pair per turn
	var bandwidth_used: Dictionary = {}  # "buyer_id-seller_id-item_id" -> float

	for bi in buy_orders.size():
		var buy: TradeOrder = buy_orders[bi]
		if buy_remaining[bi] < 0.1:
			continue

		var buyer: Planet = galaxy.get_planet(buy.planet_id)
		if not buyer:
			continue

		for si in sell_orders.size():
			if buy_remaining[bi] < 0.1:
				break

			var sell: TradeOrder = sell_orders[si]
			if sell_remaining[si] < 0.1:
				continue
			if sell.item_id != buy.item_id:
				continue
			if sell.planet_id == buy.planet_id:
				continue

			# Must be adjacent
			if sell.planet_id not in buyer.adjacent_ids:
				continue

			# Buy price must meet sell price (buyer willing to pay >= seller's ask)
			if buy.price < sell.price:
				continue

			var seller: Planet = galaxy.get_planet(sell.planet_id)
			if not seller:
				continue

			# Reputation-based trade blocking
			if _is_reputation_blocked(buyer, seller, sell.item_id):
				continue

			# Bandwidth check
			var bw_key := "%d-%d-%s" % [buy.planet_id, sell.planet_id, buy.item_id]
			var used: float = bandwidth_used.get(bw_key, 0.0)
			var effective_bw: float = TRADE_BANDWIDTH * galaxy.economy.trade_bandwidth_multiplier
			var bw_left: float = effective_bw - used
			if bw_left < 0.1:
				continue

			# How much can trade?
			var amount: float = minf(buy_remaining[bi], sell_remaining[si])
			amount = minf(amount, bw_left)
			# Seller must have the stock
			var seller_stock := seller.inventory.get_amount(sell.item_id)
			amount = minf(amount, seller_stock)
			amount = snapped(amount, 0.1)
			if amount < 0.1:
				continue

			# Trade at sell price (seller's ask)
			var total_cost: float = snapped(amount * sell.price, 0.1)
			var buyer_gold := buyer.inventory.get_amount(&"gold")
			if buyer_gold < total_cost:
				if buyer_gold < 0.1:
					continue
				amount = snapped(buyer_gold / sell.price, 0.1)
				if amount < 0.1:
					continue
				total_cost = snapped(amount * sell.price, 0.1)

			# Execute trade
			buyer.inventory.remove(&"gold", total_cost)
			seller.inventory.add(&"gold", total_cost)
			seller.inventory.remove(sell.item_id, amount)
			buyer.inventory.add(sell.item_id, amount)

			DebugLog.record_trade(buy.planet_id, sell.planet_id, sell.item_id, amount, total_cost)
			last_cargo_moves.append({from_id = sell.planet_id, to_id = buy.planet_id, item_id = sell.item_id, amount = amount})

			# Record all trades for reputation tracking (partner bonus + illegal penalty)
			var item_def: ItemDef = GameData.items.get(sell.item_id)
			var is_dark_item := item_def != null and item_def.is_illegal
			ReputationSystem.record_dark_trade(buy.planet_id, true, sell.planet_id, is_dark_item)
			ReputationSystem.record_dark_trade(sell.planet_id, false, buy.planet_id, is_dark_item)

			buy_remaining[bi] -= amount
			sell_remaining[si] -= amount
			bandwidth_used[bw_key] = used + amount

## Spectrum-based trade reluctance. Returns true to block this specific trade.
## Uses probabilistic blocking scaled by alignment mismatch.
static func _is_reputation_blocked(buyer: Planet, seller: Planet, item_id: StringName) -> bool:
	var item_def: ItemDef = GameData.items.get(item_id)
	var is_illegal := item_def != null and item_def.is_illegal
	# Desired illegal items always pass
	if is_illegal and buyer.desires_item(item_id):
		return false
	# Illegal items: block chance = buyer lightness * seller darkness
	if is_illegal:
		var block_chance: float = ReputationSystem.lightness(buyer) * ReputationSystem.darkness(seller)
		if randf() < block_chance:
			return true
	# Any item at extreme alignment mismatch: light seller reluctant to sell to dark buyer
	var alignment_gap: float = ReputationSystem.lightness(seller) * ReputationSystem.darkness(buyer)
	if alignment_gap > 0.5:
		var block_chance: float = (alignment_gap - 0.5) * 2.0
		if randf() < block_chance:
			return true
	return false
