# Benchmarks

Benchee-based scripts for measuring persistence and ring-update performance.

> Benchee is a dev-only dependency. Benchmarks are not part of the Hex package or CI.

## Run

```bash
mix deps.get              # first time only
mix bench                 # all suites
mix bench.persistence     # codec / file / ETS / RingServer
mix bench.scale           # 1..5 node scaling
mix bench.mixed           # 60% reads / 40% writes over 100K items
mix bench.sync            # add/remove latency, in-memory vs persisted
```

Quick verification run (short warmup and measurement):

```bash
BENCH_SMOKE=1 mix bench
```

## Suites

| Suite | Scenarios |
|---|---|
| `persistence.exs` | codec `encode`/`decode`, file `save`/`load`, ETS `put_ring`/`get_ring`, `RingServer.add_node` with synchronous and async persistence |
| `scale.exs` | `ring.add_node`, `find_node`, `collect_nodes(3)`, and `RingServer.add_node + persist` for inputs `static_1`…`static_5` and `dynamic_1`…`dynamic_5` |
| `mixed.exs` | One `mixed 60/40` scenario per 1–5 node input: 3 of every 5 operations are reads over a 100K-item pool, 2 are add+remove of a fixture node |
| `sync.exs` | `add_node` and `remove_node` latency: in-memory ring, `RingServer` with sync `persist_path`, and `RingServer` with `persist_async` |

## Implementation notes

- `support.exs` builds unique temp directories, node/ring fixtures, a 100K-item key tuple, and Benchee options.
- Every scenario creates its own temp path (and server where needed) in `before_each` and removes it in `after_each`, so runs leave no artifacts.
- The scaling suite starts each iteration from the input ring; nodes do not accumulate across measurements.
- In `mixed.exs`, a write step adds and then removes the same node, so the ring size stays constant and the reported write cost covers both mutations.
- In `sync.exs`, the async number is the latency until the `RingServer` call returns — it does **not** include completion of the background file write.
- Ring size `N` in the scale and mixed suites means N physical nodes; virtual node count stays at the default 256.

## Interpreting results

Compare relative numbers, not absolute ones — results depend on disk speed and machine load. The key questions these suites answer:

- How does each implementation behave under a 60/40 read/write mix with 100K distinct keys?
- How much latency does persistence add to add/remove operations?
- Does synchronous persistence cost significantly more than `:persist_async`?
- How does operation cost grow as the ring grows from 1 to 5 nodes?
- Does `:static` or `:dynamic` win for your workload mix?
