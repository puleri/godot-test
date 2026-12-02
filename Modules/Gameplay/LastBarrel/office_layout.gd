extends RefCounted

const WEST := -12.6
const WING_WEST := -30.7
const UPPER_WEST := -17.1
const KITCHEN_WEST := WEST
const KITCHEN_EAST := -7.45
const KITCHEN_REAR := -8.0
const WING_ROOF_PEAK := 3.95
const EAST := -3.55
const REAR := -4.4
const FRONT := 4.5
const UPPER_HEIGHT := 2.8
const UPPER_CAMERA_ENTRY_HEIGHT := 2.93
const STAIR_FOOT := Vector3(-6.03, 0, 1.60)
const STAIR_HEAD := Vector3(-6.03, UPPER_HEIGHT, -2.72)
const STAIR_TOP := Vector3(-6.03, UPPER_HEIGHT, -3.18)
const STAIR_WIDTH := 1.92
const COAT_RACK := Vector3(-4.90, 0, 2.92)
const COAT_RACK_YAW := deg_to_rad(40.0)
const ROOF_PEAK := 6.49


static func contains(at: Vector3) -> bool:
	return at.y < ROOF_PEAK and ((at.x > UPPER_WEST and at.x <= WEST and at.z > REAR and at.z < FRONT and at.y >= UPPER_HEIGHT) or (at.x > WING_WEST and at.x <= WEST and at.z > REAR and at.z < FRONT and at.y < UPPER_HEIGHT) or ((at.x > WEST and at.x < EAST and at.z > REAR and at.z < FRONT) or (at.x > WEST and at.x < KITCHEN_EAST and at.z > KITCHEN_REAR and at.z <= REAR and at.y < UPPER_HEIGHT)))


static func same_watch_level(observer: Vector3, target: Vector3) -> bool:
	if observer.y >= UPPER_HEIGHT and target.y < UPPER_CAMERA_ENTRY_HEIGHT:
		return false
	return absf(target.y - observer.y - 0.49) < 0.95


static func stair_peek_weight(at: Vector3) -> float:
	if absf(at.x - STAIR_HEAD.x) >= STAIR_WIDTH * 0.5 or at.z < STAIR_HEAD.z or at.y >= UPPER_CAMERA_ENTRY_HEIGHT:
		return 0.0
	return smoothstep(0.0, 0.75, STAIR_HEAD.z + 1.55 - at.z) * smoothstep(1.75, 2.12, at.y)
