extends RefCounted
## Map each colour grade to two local panoramas captured by tools/capture_probes.gd.
## Switching light rebinds shared textures without sampling three skies per pixel.
const Grade = preload("res://coast/colour_grade.gd")
const QUAY := {
    Grade.Light.SUNSET: preload("res://art/vehicles/quay.res"),
    Grade.Light.NOON: preload("res://art/vehicles/quay_noon.res"),
    Grade.Light.NIGHT: preload("res://art/vehicles/quay_night.res"),
}
const AVENUE := {
    Grade.Light.SUNSET: preload("res://art/vehicles/avenue.res"),
    Grade.Light.NOON: preload("res://art/vehicles/avenue_noon.res"),
    Grade.Light.NIGHT: preload("res://art/vehicles/avenue_night.res"),
}
