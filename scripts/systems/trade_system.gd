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

			# Bandwidth check
			var bw_key := "%d-%d-%s" % [buy.planet_id, sell.planet_id, buy.item_id]
			var used: float = bandwidth_used.get(bw_key, 0.0)
			var bw_left: float = TRADE_BANDWIDTH - used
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

			buy_remaining[bi] -= amount
			sell_remaining[si] -= amount
			bandwidth_used[bw_key] = used + amount
