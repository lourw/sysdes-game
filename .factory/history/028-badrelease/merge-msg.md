Give levels scripted bad releases and security patches. Releases now carry
an error_rate and an optional patch tag; the pool model fails served *
error_rate requests on the new version only (errored requests still burn
capacity, never go downstream), canary blends the rate by stage weight, and
rollback restores the pre-release error rate. A level "patches" array tracks
deadlines: a release tagged with the patch satisfies it when it lands on or
before the deadline, otherwise a one-time penalty plus a Snapshot.incidents
record fires on the deadline tick. docs/03 updated to match.
