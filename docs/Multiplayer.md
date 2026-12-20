# Release B · multiplayer roadmap

The current app is offline. The simulation has no rendering, input hardware or network dependencies. Its single-player controller can be replaced at the order boundary. Complete the Android checks in [Known issues](Known-issues.md) and preserve the offline regression suite before starting online implementation.

## 1. Define the simulation contract

- Wrap movement, navigation, manual focus, basic attacks, skill slots and item orders in versioned commands. Include match ID, player slot, sequence and client tick. Convert the current local controller and bots to emit the same commands.
- Keep the 30 Hz simulation clock on a dedicated headless Godot process. The server owns spawn points, random choices, movement, cooldowns, targeting, damage, gold, items, score and core destruction.
- Assign stable entity IDs and include a generation when reusing pooled objects. Capture a seed, versioned content digest, accepted command stream and result for reproducible investigations. Use the offline matches as regression fixtures.

## 2. Evaluate ENet on real links

Start with Godot ENet for the Godot-to-Godot match connection. Prototype separate reliable traffic for joins, purchases and match results, and sequenced transient updates for motion and world snapshots. Start with 10–15 snapshots per second and measure bandwidth, dropped updates and interpolation delay. Compare against a second transport if UDP availability or mobile network transitions make it necessary.

Use the server's clock, acknowledge the last input, interpolate remote transforms and reconcile predicted local movement. Test jitter, burst loss, packet reordering, 50–250 ms round trips, backgrounding and Wi-Fi to cellular handoff. Treat every snapshot as authoritative. Filter hidden units on the server.

## 3. Add identity, lobbies and matchmaking

- Use a separate authenticated service for accounts, sessions, invitations, party leadership, readiness and queue state. Issue short-lived match tickets scoped to one player, slot and match.
- Store users, parties, memberships, queue tickets, matches, participants and final statistics in PostgreSQL. Keep per-tick simulation in memory. Use transactions to reserve slots and prevent double assignment.
- Match full parties and solo players using team size, region, measured latency and rating. Keep 3v3 and 5v5 configurations independent. Support cancellation, acceptance timeout, capacity limits and backfill policy.

## 4. Recover sessions and protect match integrity

Bind input to the authenticated slot. Reject invalid coordinates, impossible movement, expired sequences, excessive input rates, forbidden targets, unavailable abilities and unaffordable items. Never accept client-reported damage, inventory, currency, cooldowns or victories. Keep server identifiers and database credentials out of shipped clients.

On disconnect, hold the slot for a measured grace period. A bot can take over using the same controller contract. Reconnection rotates the ticket, sends a full snapshot including cooldowns and inventory, then resumes deltas after acknowledgement. Online menus must leave the server clock running.

## 5. Record results and qualify the release

Write one final result per match ID and one participant row per player. Use idempotent persistence, retryable delivery and duplicate detection. Track kills, deaths, assists, objectives, disconnects and match duration. Audit abandoned or disputed sessions with a privacy-conscious retention policy.

Before rollout, test multiple real mobile clients, simulated 3v3 and 5v5 load, rejected commands, matchmaking races, expired tickets, reconnect takeover, duplicate results, worker crashes and database outages. Keep the offline mode independently playable.
