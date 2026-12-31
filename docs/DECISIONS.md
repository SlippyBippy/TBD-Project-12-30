# Decisions

Newest first.

## Swarm: packed arrays with staggered thinking (Milestone 1)
**Chosen:** approach C. Enemies are rows in packed arrays, follow one shared flow field, find neighbors through a spatial hash, and re-plan every 3 to 12 ticks depending on distance. Movement still runs every tick.

Simulation time per tick in milliseconds, cloud CPU (Intel Xeon 2.10 GHz), 15 simulated seconds per case with a moving target:

| Enemies | A: node per enemy, mean / p95 | B: arrays, mean / p95 | C: arrays + staggered, mean / p95 |
|---|---|---|---|
| 100 | 2.70 / 3.47 | 1.92 / 2.05 | 1.12 / 1.31 |
| 200 | 5.62 / 6.98 | 2.66 / 3.23 | 1.79 / 2.17 |
| 300 | 8.95 / 10.90 | 4.71 / 5.16 | 2.23 / 2.50 |
| 500 | 15.70 / 18.34 | 7.46 / 8.38 | 3.90 / 4.33 |

After this table was made, enemies gained a minimum distance to their target. C was then repeated three times at 300 enemies, doing identical work: mean 2.76, 2.75, 3.58 and p95 2.99, 3.32, 5.04 ms. The spread is noise from the shared cloud machine.

C meets the 4 ms budget in most runs but not all, with roughly half the cost of B and a third of A. **No native code for now.** Confirm on the PC, and profile before adding heavier enemy behavior.

Limits of this result:
- CPU simulation only. Drawing cost and real frame rate are unknown until the PC run.
- The table shows whole-frame time without drawing. Raw data: `benchmarks/m1_cloud_cpu.csv`.
- A was a straightforward version, not a heavily tuned one. Its crowd also trailed the target by 13 to 17 m, against 4 to 7 m for B and C, so it did a somewhat different job.
- Milestone 2 adds enemy types and behavior, which will cost more.

## Enemies climb obstacles up to 2.5 m
Otherwise a player standing on a crate would be untouchable. Climbing is slow and costs extra in pathfinding.

## Bullets test every enemy instead of using the spatial hash
Changed from the plan. A plain loop over the swarm runs only once per shot and is simpler than walking the hash along a ray. Revisit for the shotgun and machine gun.

## Look input is sent as change, not as an absolute angle
The simulation owns the aim direction, so recoil moves it directly. Pulling down against recoil counts as recovery, so the view does not sink after a controlled burst.

## Same seed and commands give the same result, on the same build only
Good for tests. Physics is not promised to match across machines, so later networking should have one machine in charge.

## Test framework: GUT 9.7.1
Works on Godot 4.8. Each test file runs in its own process, faster than real time.
