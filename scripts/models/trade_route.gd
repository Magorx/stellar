class_name TradeRoute
extends RefCounted

## A persistent multi-hop trade route between two planets.

var id: int
var seller_planet_id: int
var buyer_planet_id: int
var item_id: StringName
var amount_per_turn: float
var agreed_price: float  # per ton, at seller's ask
var path: Array[int] = []  # ordered planet IDs: seller first, buyer last
var hop_taxes: Dictionary = {}  # planet_id -> tax_per_ton for intermediaries
var active: bool = true
var cargo_in_transit: Dictionary = {}  # planet_id -> float (goods at each waypoint)
var turns_active: int = 0
var turns_unprofitable: int = 0  # consecutive turns where route lost money
var theft_log: Array[Dictionary] = []  # [{turn: int, planet_id: int, amount: float}]
var moved_cargo_this_turn: bool = false  # set by execute_routes, read by evaluate_routes
