class_name TradeOrder
extends RefCounted

## A buy or sell order posted by a PlanetGovernor.
## Used for local trade matching now, global route matching in Part 2.

var item_id: StringName
var amount: float
var price: float  # max buy price or min sell price
var planet_id: int
var is_buy: bool
var is_global: bool = false  # true if no adjacent planet can fill this order

static func create(p_item_id: StringName, p_amount: float, p_price: float, p_planet_id: int, p_is_buy: bool) -> TradeOrder:
	var order := TradeOrder.new()
	order.item_id = p_item_id
	order.amount = p_amount
	order.price = p_price
	order.planet_id = p_planet_id
	order.is_buy = p_is_buy
	return order
