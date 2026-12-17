class_name KeyBuckets
extends RefCounted

## Zipf-like popularity weights over K = 16 key buckets
## (docs/03-simulation-model.md §2 "Key buckets"). Bucket 0 is the hottest;
## skew 0 is uniform, skew 1 typical web traffic, skew 2+ a hot key.

const K: int = 16


static func weights(skew: float) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(K)
	var total: float = 0.0
	for i in range(K):
		w[i] = pow(float(i + 1), -skew)
		total += w[i]
	for i in range(K):
		w[i] /= total
	return w
