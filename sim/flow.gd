class_name Flow
extends RefCounted

## Traffic flow: class name -> PackedFloat32Array of size K (req/s per bucket),
## docs/03-simulation-model.md §"A Flow". Every op costs O(classes × K).
## Values pulled out of a Dictionary alias the stored array, so every op
## duplicates before mutating.


const K: int = 16

var rates: Dictionary = {}


func sum() -> float:
	var total: float = 0.0
	for cls: String in rates:
		var arr: PackedFloat32Array = rates[cls]
		for i in arr.size():
			total += arr[i]
	return total


func scale(factor: float) -> void:
	for cls: String in rates:
		var arr: PackedFloat32Array = rates[cls]
		for i in arr.size():
			arr[i] *= factor
		rates[cls] = arr


func add(other: Flow) -> void:
	for cls: String in other.rates:
		var src: PackedFloat32Array = other.rates[cls]
		if rates.has(cls):
			var dst: PackedFloat32Array = rates[cls]
			for i in dst.size():
				dst[i] += src[i]
			rates[cls] = dst
		else:
			rates[cls] = src.duplicate()


func split(shares: PackedFloat32Array) -> Array[Flow]:
	var out: Array[Flow] = []
	for s: float in shares:
		var part := Flow.new()
		for cls: String in rates:
			var arr: PackedFloat32Array = (rates[cls] as PackedFloat32Array).duplicate()
			for i in arr.size():
				arr[i] *= s
			part.rates[cls] = arr
		out.append(part)
	return out


func filter_classes(classes: Array) -> Flow:
	var kept := Flow.new()
	for cls: String in classes:
		if rates.has(cls):
			kept.rates[cls] = (rates[cls] as PackedFloat32Array).duplicate()
	return kept


func filter_bucket(bucket: int) -> Flow:
	var kept := Flow.new()
	for cls: String in rates:
		var arr: PackedFloat32Array = (rates[cls] as PackedFloat32Array).duplicate()
		for i in arr.size():
			if i != bucket:
				arr[i] = 0.0
		kept.rates[cls] = arr
	return kept
