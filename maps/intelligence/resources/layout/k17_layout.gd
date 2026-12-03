extends RefCounted
## Shared coordinates for authoring, mission tooling and integration checks.
const SIZE := Vector2(96,108)
const SPAWN := Vector3(-36,.05,51)
const PASS := Vector3(-36,.84,4)
const CODE := Vector3(5.9,1.34,11.5)
const FILE := preload("res://maps/intelligence/resources/layout/k17_projection.gd").FILE
const PREP := Vector3(8,.05,-20)
const LATCH := Vector3(42.9,1.2,5)
const EXITS := [Vector3(-36,1,51),Vector3(36,1,51)]
const GATES := [Vector3(-36,1.1,46),Vector3(36,1.1,46)]
const COURTYARD_BYPASS := [Vector3(4,0,7), Vector3(16,0,7), Vector3(16,0,18), Vector3(16,0,44),
	Vector3(-24,0,44), Vector3(-36,0,44), Vector3(-36,0,51)]
const SENSORS := [Vector3(4,-2.8,-38),Vector3(4,-2.8,-42.4)]
const RADIO_PATROL := [
	Vector3(1,0,3), Vector3(9,0,3), Vector3(4,0,3), Vector3(4,0,6),
	Vector3(0,0,8), Vector3(0,0,10.3), Vector3(8.6,0,10.3), Vector3(1,0,10.3),
	Vector3(0,0,10.3), Vector3(0,0,8), Vector3(4,0,6), Vector3(4,0,3),
]
const RADIO_LOOKOUTS := [0,1,6,7]
const PATROLS := [
	[Vector3(-30,0,41.2),Vector3(-22,0,22),Vector3(-22,0,38),Vector3(-26,0,38)],
	[Vector3(-36,0,10.5),Vector3(-32,0,1),Vector3(-32,0,10),Vector3(-40,0,10)],
	RADIO_PATROL,
	[preload("res://maps/intelligence/resources/layout/k17_projection.gd").ENTRY_GUARD],
	[Vector3(-15,0,-19),Vector3(-15,0,-5),Vector3(-1,0,-5),Vector3(-1,0,-19)],
	[preload("res://maps/intelligence/resources/layout/k17_projection.gd").POST],
]
const REINFORCEMENT_ROUTES := [
	[Vector3(-18,0,39.5),Vector3(-18,0,18),Vector3(-12,0,18),Vector3(-12,0,11),Vector3(-12,0,7)],
	[Vector3(22,0,-18),Vector3(22,0,18),Vector3(16,0,18),Vector3(16,0,7),Vector3(4,0,7),Vector3(4,-4,-35),Vector3(7,-4,-45)],
	[Vector3(-42,0,42),Vector3(-36,0,42),Vector3(-24,0,42),Vector3(-24,0,24)],
	[Vector3(44,0,-18),Vector3(36,0,-18),Vector3(36,0,-6),Vector3(26,0,-6),Vector3(26,0,24),Vector3(36,0,40)],
]
const EXPOSURE_ROUTES := [
	[Vector3(-24,0,42), Vector3(-24,0,26), Vector3(-30,0,22), Vector3(-36,0,18)],
	[Vector3(36,0,40), Vector3(26,0,28), Vector3(26,0,21), Vector3(16,0,18)],
	[Vector3(-42,0,-19), Vector3(-26,0,-18), Vector3(-24,0,-5), Vector3(-16,0,7)],
	[Vector3(22,0,-24.5), Vector3(22,0,-18), Vector3(22,0,-3), Vector3(16,0,7), Vector3(4,0,7), Vector3(4,0,1)],
]
