Add QueueSim and WorkerSim so job traffic flows end to end: the queue
acks in ~2 ms, buffers a 100k backlog (lag), emits at 20k msg/s and
drops when full; workers run each job's work at 400 writes/s.
Router gains the job tier (queue ranks before workers); numbers are
hand-computed against NodeModel per docs/03 §5 and §9.
