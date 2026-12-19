# Multiplayer architecture

**Supabase is not the game server.** Authentication, profiles and stored results fit Supabase. Real-time movement and combat do not: database round trips and Realtime channels cannot carry a 20-30 Hz authoritative simulation. Nothing in this repository implements multiplayer gameplay.

## Recommended design

| Concern | Approach |
|---|---|
| Authority | A dedicated **headless Godot server** owns the simulation. Clients send inputs, never positions, hits or damage. |
| Transport | `ENetMultiplayerPeer` (UDP) to start; WebSocket or WebRTC only if a platform needs it. |
| Identity | Client sends its Supabase JWT on connect. The server verifies the signature and expiry, then trusts only the `sub` claim. |
| Tick and snapshots | Fixed server tick (for example 30 Hz), snapshots at 20-30 Hz, delta-compressed. Tune on real devices. |
| Local player | Client-side prediction with server reconciliation. |
| Remote players | Snapshot interpolation about 100 ms behind. |
| Hit detection | Server-side, with lag compensation (rewind to the shooter's view time). |
| Matchmaking and lobbies | A small service owned by the server fleet (queue, rooms, ready check). Supabase may store history; it does not run the queue. |
| Spawns | Server chooses a spawn from `MapContract.get_spawn_points(team)` and tells clients. |
| Results | The server calls `apply_match_result()` with `service_role` when a match ends. |
| Disconnects | Hold the slot 30-60 s with a reconnect token. The UI already has `connection` and `reconnect` overlays. |
| Errors | Surface through `NetworkSessionBase.report_connection()`; the UI shows ONLINE only when the network layer says so. |

## Anti-cheat baseline

Server-authoritative movement with speed and acceleration limits, input rate limiting, server-side ammo and cooldowns, no client-reported damage, per-IP and per-account connection limits, JWT expiry checks, signed or encrypted session tokens, and logging for review. Treat client code as public.

## Latency note

Players in Nigeria will be far from many cloud regions. Measure round-trip time from target networks to candidate regions before choosing hosting, and budget for mobile jitter.

## Status

| Piece | State |
|---|---|
| UI states for queue, lobby, loading, HUD, results, reconnect | Implemented, mock-driven only |
| `NetworkSessionBase` interface and UI wiring | Implemented, no transport |
| Server, protocol, prediction, lag compensation, matchmaking | **Not implemented** |
| Result recording (`apply_match_result`) | SQL written, untested |
