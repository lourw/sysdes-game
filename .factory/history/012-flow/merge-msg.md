Model traffic as a Flow: class name -> per-bucket req/s over K=16 buckets,
with add, scale, split and filter ops used by the sim pipeline (docs/03).

Every op duplicates before mutating so values pulled from the Dictionary
never alias the stored array; conservation tests cover all four ops.

Also add KeyBuckets.weights(skew): normalized Zipf weights over K=16 that
are uniform at skew 0 and concentrate on bucket 0 as skew grows.
