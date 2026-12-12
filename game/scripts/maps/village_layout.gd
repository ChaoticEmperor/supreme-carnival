class_name VillageLayout
extends RefCounted
## Where everything in the village stands. The houses, yards and landmarks are
## placed by hand along one road; trees, rocks and grass are scattered by a seed, so
## the same seed always gives the same village. It only works out places; VillageWorld
## puts the models there.

## Houses: x, z, and turn in degrees. Six north of the road facing south, four south of it.
const HOUSES: Array[Vector3] = [
	Vector3(-31.0, -10.0, 0.0), Vector3(-19.0, -11.0, 0.0), Vector3(-7.0, -10.0, 0.0),
	Vector3(8.0, -11.0, 0.0), Vector3(20.0, -10.0, 0.0), Vector3(32.0, -11.0, 0.0),
	Vector3(-25.0, 10.0, 180.0), Vector3(-11.0, 11.0, 180.0), Vector3(14.0, 10.0, 180.0), Vector3(27.0, 11.0, 180.0),
]
## Which house model stands at each of those places.
const HOUSE_KINDS: PackedStringArray = [
	"bld_house_small_a", "bld_house_small_b", "bld_house_long_a",
	"bld_house_small_a", "bld_house_small_b", "bld_house_small_a",
	"bld_house_long_a", "bld_house_small_a", "bld_house_small_b", "bld_house_long_a",
]
## Half the width of the road (along X) and of the lane that crosses it (along Z).
const ROAD_HALF: float = 2.2
const ROAD_LENGTH: float = 41.0
const LANE_LENGTH: float = 30.0
## A house keeps this much ground round its middle free of scattered things.
const HOUSE_CLEAR: float = 6.5

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _taken: Array[Vector3] = []      # x, z, and radius kept free


func _init(seed_value: int) -> void:
	_rng.seed = seed_value
	for house: Vector3 in HOUSES:
		_taken.append(Vector3(house.x, house.y, HOUSE_CLEAR))
	_taken.append(Vector3(0.0, 0.0, 5.0))       # where the player starts


static func place(x: float, z: float, turn_degrees: float, scale: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn_degrees)).scaled(Vector3.ONE * scale), Vector3(x, 0.0, z))


## Where the houses of one kind (a model name from HOUSE_KINDS) stand.
func houses(kind: String) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for index: int in HOUSES.size():
		if HOUSE_KINDS[index] == kind:
			places.append(place(HOUSES[index].x, HOUSES[index].y, HOUSES[index].z))
	return places


## A fence along the road in front of every second house, with a gap at the door.
func fences() -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for index: int in range(0, HOUSES.size(), 2):
		var house: Vector3 = HOUSES[index]
		var z: float = house.y + (5.2 if house.y < 0.0 else -5.2)
		for x: float in [-4.0, -2.0, 2.0, 4.0]:
			places.append(place(house.x + x, z, 0.0))
		for side: float in [-5.0, 5.0]:
			places.append(place(house.x + side, z + (-1.0 if house.y < 0.0 else 1.0), 90.0))
	return places


## A woodpile against the east wall of every second house, starting with the second.
func woodpiles() -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for index: int in range(1, HOUSES.size(), 2):
		places.append(place(HOUSES[index].x + 4.6, HOUSES[index].y, 90.0))
	return places


static func on_road(x: float, z: float, margin: float = 0.0) -> bool:
	var along_road: bool = absf(z) < ROAD_HALF + margin and absf(x) < ROAD_LENGTH + margin
	var along_lane: bool = absf(x) < ROAD_HALF + margin and absf(z) < LANE_LENGTH + margin
	return along_road or along_lane


## Scatters `count` things in the ring between two distances from the middle (measured
## along the longer axis, so the ring is square like the map). Each keeps `room` free
## round itself and stays off the road. `claim` false lets later things stand close by.
func scatter(count: int, inner: float, outer: float, room: float, claim: bool = true) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	var tries: int = 0
	while places.size() < count and tries < count * 30:
		tries += 1
		var x: float = _rng.randf_range(-outer, outer)
		var z: float = _rng.randf_range(-outer, outer)
		if maxf(absf(x), absf(z)) < inner or on_road(x, z, room):
			continue
		if _taken.any(func(spot: Vector3) -> bool: return Vector2(x - spot.x, z - spot.y).length() < spot.z + room):
			continue
		if claim:
			_taken.append(Vector3(x, z, room))
		places.append(place(x, z, _rng.randf_range(0.0, 360.0), _rng.randf_range(0.85, 1.2)))
	return places
