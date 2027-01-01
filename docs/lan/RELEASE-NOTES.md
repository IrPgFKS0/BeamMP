# BeamMP LAN Fork — Release

**Build:** mod `4.23.2-LAN p13h128` · combined host exe `p13h51` · **for BeamNG 0.41.0** (and 0.40.x)

**`BeamMP.zip` from the server (exe p13h51):** `start-server.bat` lists the host's `BeamMP.zip` with its mods. A launcher
started with `--server <host>` installs it before the game starts and needs no copy of its own. Without `--server` the
launcher ignores it and uses the copy beside it, as before. Give every player p13h51: an older launcher without `--server`
would replace the zip while its game runs.

p13h128 + exe p13h50 fix three things found while testing p13h127 (below):

- The first connect sometimes ended at once ("Connection Terminated"): a menu refresh ended the join that was starting.
- A player sometimes joined as "Player_xxxx" instead of their own name.
- A Linux launcher started again within a minute no longer waits for its port (`bind failed with error: 98`).

p13h127 + exe p13h49 (2027-01-01) needed BOTH the new `BeamMP.zip` and the new exe on every machine:

- **Mods install before the game starts.** The host (`--combined`) takes them from its own `Resources/Client`; a client
  started with `--server <host[:port]>` downloads them from that server. No game restart or reload for an updated mod.
  Without `--server` a client installs them at the join, as before.
- **BeamNG.Earth:** the copy its app keeps in `mods/unpacked/beamng_earth` stays on in multiplayer, so the server does
  not need to send `beamng_earth.zip`. Every player needs the same Earth version. The unused port 47621 code is gone.
- **Upstream:** mod v4.23.2 (BeamNG 0.41) and its chat formatting codes; launcher v2.8.1 (`--user-path` on Linux), and
  Steam installed as a Snap is found (upstream #282).
- Verified: smoke gate 17/17 on BeamNG 0.41; the mod transfer test on the Windows and the Linux launcher; two-player
  Earth sessions, the last two with p13h128 + exe p13h51 on both machines (Windows host, Linux client with `--server`).
  Not run yet: a Linux host, and a long or fast drive with two players.

The notes of the earlier releases follow.


p13h124 + exe p13h48 is the release after p13h123 (below): a way for client mods to keep vehicles on one PC, and
three exe fixes, so it needs BOTH the new `BeamMP.zip` and the new exe (p13h48) on every machine. The smoke gate and a
two-player session (Windows host, Linux client, both on this zip and exe) passed on BeamNG 0.40.5. p13h123 was the release after p13h120: four fixes from open upstream pull requests in the mod AND the exe
(p13h121: whole packets from the game, faster mod downloads from a Windows host, shorter mod sync, the mod list
from memory), other players' vehicles spawning one per frame plus seatless cars and the BeamMP page surviving a
UI-mod reload (p13h122), and three fixes from an independent review of that (p13h123). It needs BOTH the new
`BeamMP.zip` and the new exe (p13h47) on every machine. The 17-check smoke gate and a two-player session (Windows
host, Linux client, both on this zip and exe p13h47) passed on BeamNG 0.40.5 (see Verification). p13h120 is p13h119 plus one change: the map-marker option now switches gas stations and the other map
markers both ways (below). The 17-check smoke gate and a check at a gas station in a real session passed on
this exact zip on BeamNG 0.40.5; no two-player session has been run on it (the last one ran on p13h117).
p13h119 is p13h117 plus two fixes found while adapting third-party mods (p13h118 and p13h119 below). p13h117 adds a faster join that skips mods which are already loaded: an
option, on by default (p13h115 built it off by default, p13h116 turned it on); off is upstream's join.
p13h117 also fixes a join that hung on both machines after a served mod was updated; the smoke gate and a
two-player session (Windows host, Linux client, the client joining twice) passed on the p13h117 zip. The
host exe was unchanged from p13h112 (p13h46) until p13h121's p13h47, whose banner now names BeamNG 0.40.5.

A LAN-focused fork of [BeamMP](https://beammp.com) for BeamNG.drive. It runs the
server and your game together in **one process** ("combined host"), tunes position
sync for low-latency LAN play, and is hardened to keep running even when a player
loads a broken third-party mod. It also works point-to-point over the internet with
a little tuning (see `LAN-TUNING.md`).

> Built on and fully compatible with the upstream BeamMP project — all credit to the
> BeamMP team. This fork only changes/adds the items below.

---

## Highlights — what's different from stock BeamMP

- **Combined host mode (`--combined`).** One executable runs the dedicated server
  *and* bridges your own game over an in-memory channel — no separate server install,
  no loopback. Others join over your network as normal. `--server-only` still runs a
  plain dedicated server.
- **LAN-tuned position sync.** Physics-rate sending is decoupled from your frame rate,
  with a **Position send rate** selector (60 / 30 / 10 Hz, default **30**). It rides the
  **stock BeamMP predictor** — testing showed stock tracks tighter than extra corrective
  "hold"/snap logic, so the fork keeps the predictor pure and just feeds it a clean rate.
  Clients also coalesce a backed-up receive queue **latest-wins**, so a brief frame
  hitch doesn't replay stale positions afterward. A narrowly-guarded **self-heal
  watchdog** recovers a ghost that genuinely *stalls* (the engine stops applying received
  positions, e.g. during a load hitch) — it only fires when fresh positions are arriving
  but the ghost isn't moving, so it can never fight the predictor on a normally-drifting car.
- **Sync-stats overlay.** Live ghost-drift, apply rate and FPS, with red warnings and a
  one-line hint of which lever to pull while tuning — and the hints distinguish a **relay**
  problem (positions not arriving) from a **local FPS hitch** (the game can't apply them),
  so you fix the right thing. Draggable; `/synclog` mirrors it to the log for after-the-fact
  diagnosis, and an opt-in **apply-stall log** names the exact cause of a freeze.
- **Seamless map switching.** The server `map <path>` command swaps levels in place —
  no reconnect, no Lua reload, no mod re-sync.
- **Networked weapons & AI chase.** Synced weapon fire/explosions with **per-shot-accurate
  fire rate** (remotes replay exactly the rounds the source fired, not one per key-press),
  opt-in "let other players' AI chase me," and adaptive remote projectiles.
- **Broken-mod resilience.** A faulty or version-mismatched third-party mod degrades
  gracefully instead of desyncing a player or crashing the session.
- **Host tooling.** `start-server.bat` + `pin-cores.ps1` (pins BeamNG to dedicated CPU
  cores so the relay/bridge keep up), and in-game **Save all logs (zip)** for support.

## This release

**p13h124 + exe p13h48 (2026-11-16).**

- **Client mods can keep vehicles on one PC** (mod p13h124). BeamMP sends every vehicle a mod spawns to the server.
  A weather mod's debris or a pedestrian mod's bodies are made by every PC for itself, so this only cost a round
  trip: in a 3-minute session the weather mod's debris planks were sent and dropped again 18 times, and the other PC
  built 10 of them. A mod now wraps such spawns in `MPVehicleGE.runLocalOnly(function() ... end)`: those vehicles,
  their later edits and their removal are never sent; `MPVehicleGE.isLocalOnly(id)` tells them apart. The scope is
  counted and restored even when the mod's function errors, so it cannot stay switched on (the private
  `nextSpawnIsRemote` flag a mod could otherwise poke stays set when a spawn fails early, and the player's NEXT car
  is then never sent). An own car edited inside the call still syncs. The mod has to call it; nothing changes for
  mods that don't.
- **The crash warning counts only new crash reports** (exe). The launcher warned "BeamNG CRASHED during your last
  session" whenever anything in `temp/crashReports` was newer than its last start, and the game writes into that
  folder on its own, so the Linux client warned at every start after clean sessions. It now remembers the entries'
  names and warns only for a new one, naming it.
- **A combined host started outside its folder uses its own folder** (exe). Started from a shortcut with another
  "Start in" or a terminal elsewhere, the embedded server wrote a fresh default ServerConfig.toml there and served no
  mods. If the working folder has no ServerConfig.toml and the exe's folder does, the host now switches to the exe's
  folder and says so in Launcher.log; otherwise nothing changes.
- **A clashing name from another machine is refused** (exe, server). With no accounts the name is the identity, and
  a newcomer with a name already in use kicked the player who was in. Now a newcomer from a different address is
  refused with a message to pick another name; from the same address (a game that crashed and reconnects) it still
  replaces the old connection, as before.
- Build scripts pass the core count explicitly (all cores on Windows and in Docker).

**p13h123: p13h122 after an independent review (2026-11-16).** A remote car whose spawn raised an error inside the
new per-frame step would have cost that frame's other pre-render hooks and could leave an edit stuck in the queue
count; the error is now logged, the next car still spawns, and a pending edit is tried again. A paint change for a
car that is only waiting for its frame no longer switches on the spawn-queue display (progress bar, free camera
when on foot) with the queue setting off. The VE comment about blocked "Message" hooks now says what it blocks.
Known and left as upstream has it: with the queue off the "spawns queued" counter can flash during a big join; with
`queueSkipUnicycle` a car edit for a unicycle that is still waiting is applied with its spawn.

**p13h122: other players' vehicles, seatless cars, the BeamMP page (2026-11-16).** From open upstream pull
requests, adapted to this fork.

- **A full server's cars spawn one per frame** (upstream BeamMP #997). A vehicle received from the server was
  spawned inside the packet handler, so joining a server with many cars spawned them all in one frame (one long
  freeze). Each is now spawned in a later frame, one per frame, in arrival order; the same when you release the
  spawn queue. An edit that arrives before its car is spawned waits behind the spawn (fork addition).
- **Other players' cars no longer feed your own statistics** (#997): the game added their burnouts and distance
  to yours. Their recovery-point recording is off (their resets come from the server; this fork's in-place
  recovery of an unstable remote car does not use those points), and their "engine stalled" UI message, sent
  every frame, no longer reaches you. NOT taken from #997: switching off engine-failure limits on other players'
  engines.
- **Your key bindings are not reloaded from disk for every remote spawn** (#997); your own spawns still reload them.
- **Simplified traffic for the sunburst2** (#997). The option to show remote cars as simplified traffic models
  still had a rule for the old sunburst, which BeamNG 0.40 no longer ships; the sunburst2 (sedan and wagon, four
  trims) now gets its simplified model.
- **Your own car without a driver seat can be driven** (upstream #1012). BeamNG 0.40's seat system treated you as a
  passenger in your own seatless car in a session. Other players' cars and passenger seats are unchanged.
- **The BeamMP page survives a UI-mod reload during a join** (upstream #1022). When a server mod with a Vue UI is
  mounted, the game reloads every UI mod; the BeamMP page lost its styles, the player was sent back to the main
  menu, and the connection state was reset. None of this host's current served mods has a Vue UI, so this only
  matters when such a mod is added (BeamNG.Earth had one).

**p13h121: four fixes from open upstream pull requests (2026-11-16).** Each is taken as upstream wrote it,
so a later upstream merge brings no conflict, and each was checked against this fork's code first.

- **The launcher reads whole packets from the game** (upstream BeamMP-Launcher #273). Every packet from the
  game is a 4-byte length and then that many bytes; the launcher asked for it in one read and took whatever
  arrived as the whole packet. A read may return early (common under Wine, possible natively): the server
  then got a packet with a tail of zero bytes, and the launcher read the next length from the middle of the
  old packet. Upstream saw it kick a player on every trailer attach (vehicle data over ~8 KB). The launcher
  already read the server side this way; now the game side too.
- **Faster mod downloads from a Windows host** (upstream BeamMP-Server #507, its download part). Without
  Linux's `sendfile`, the server read each mod into one buffer of up to 125 MB and seeked to every piece;
  it now reads 4 MB pieces in order, with a 4 MB socket send buffer, and stops cleanly if the file cannot be
  read. Upstream measured LAN downloads from a Windows server going from ~220 to ~4950 Mbit/s. This is what a
  Linux client downloading from this Windows host uses. The fork's own send lock still covers the whole file.
  Not taken from #507: its decompression rewrite (the fork fixed the same growth bug differently in p13h29).
- **Shorter mod sync at join** (upstream BeamMP #1028). The launcher places one mod, then waits for the game
  to ask for the loading status, which it did every 0.1 s; it now asks about once a frame. Upstream measured
  62 s to 55 s for 407 cached mods. With this fork's faster join (p13h117) most mods are already skipped, so
  the gain here is mainly for mods that are actually added.
- **The mod list is read from the game's memory** (upstream BeamMP #1027, its first half). BeamMP re-read and
  parsed `mods/db.json` (2.6 MB with this host's ~100 mods) at each join and leave; it now uses the mod
  manager's own list once that is ready, and `db.json` only before. A missing `db.json` no longer raises an
  error. Not taken from #1027: holding the game's `db.json` writes and UI updates during a join (it replaces
  two global functions for the duration; higher risk, measured gain not yet known here).

**p13h120: gas stations and map markers in a session are an option that works (2026-11-14).** In a
session there were no gas stations, no refuel prompt and no points on the big map, on any map. Two things
caused it: the fork's performance option *Optimize map markers* (on by default) replaces the game's marker
update with a no-op, and the game itself keeps these markers only in the Freeroam and Career game states
and clears them every frame in any other (a session runs in the state `multiplayer`). So switching the
option off changed nothing. The option is now *Map markers off in sessions -- performance* (Options >
BeamMP > LAN fork) and works both ways: **on** (default) is as before, no markers and none of their
per-frame work; **off** brings the game's markers back as in Freeroam, by also adding the session's game
state to the game's own list of states with markers (`gameplay_playmodeMarkers.validPlaymodeMarkersStates`,
which the game provides for this). It applies at once, without a rejoin, is a setting of each player's own
game, and is undone when you leave. Which kinds of marker show is the game's own Gameplay options; starting
a single-player mission during a session is not supported, so keep the game's mission markers off if you
only want gas stations.

**p13h119: a mod's event handler is no longer kept twice (2026-11-13).** Mods receive server events through
`AddEventHandler`, and a mod that registers again (each time its script loads, each session) is meant to
replace its previous handler. When it was the only handler of that event, the old one was kept beside the
new one, so every such event ran twice: a weather mod started two storms per request. With two or more
handlers on an event the replacement already worked. Upstream has the same line; it is now unconditional,
as in `RemoveEventHandler` (one line in `MPGameNetwork.lua`).

**p13h118: a deleted vehicle record forgets its game id (2026-11-13).** BeamMP keeps a table from game
object id to server vehicle id. Deleting a vehicle's record left its entry behind, and the server hands a
freed vehicle number to the next spawn. One of your own vehicles that is inactive when the server
acknowledges its spawn is unregistered while its game object lives on (upstream's rule; mods that park
helper vehicles hit it, e.g. pedestrian bodies). After your next spawn got the same number, the old
object's id resolved to the NEW vehicle: `isOwn` and `getServerVehicleID` answered for the wrong car, and
deleting the old object removed the new, live vehicle from the session. Upstream has the same gap. The
entry is now removed together with the record (one hunk in `Vehicle:delete`).

**p13h117: a join can no longer hang on one mod (2026-11-12).** After BeamNG.Earth's zip was updated on
the server, the launcher replaced the copy in `mods/multiplayer` while the game still had the old one
mounted. The game then lists the new version's files but keeps reading the old archive (it mounts a
zip only when it is not mounted): Earth's new HUD app could not be read, the game raised an error
inside BeamMP's mod-loading job, the job ended, the map was never requested and the join hung on both
machines. Upstream's loop has the same unprotected call. Now an error while adding one mod is logged
and the join continues (with the option on or off), and with the faster join on, a zip that changed on
disk while mounted is unmounted first so the game mounts the new file.

**p13h115 / p13h116: faster join (option, on by default), BeamNG 0.40.5 (2026-11-12).** This build keeps the
server's mods loaded between sessions, yet every join re-added every zip in `mods/multiplayer`
(BeamMP's own join code, unchanged from upstream): for each one the game reads the zip, raises
change events for all its files and rewrites its 3 MB mod database. With 100 mods that took 30 s,
and re-adding `BeamMP.zip` itself (or any mod with a menu page, such as BeamNG.Earth's) made the
game reload every mod's menu code under the server browser, which then showed without its styling
until the loading screen. New option *Faster join -- skip mods already loaded (LAN)* (Options >
BeamMP > LAN fork; a setting of each player's own game, not of the server), on by default: a zip that is already mounted, active and unchanged on disk is left
alone; new, updated, switched-off or unmounted mods are added exactly as before. Off, the join is
upstream's. Also: upstream #1004 (one Chinese translation line) merged. BeamNG 0.40.5 needed no
change: none of the game files the mod overrides changed, the version gate reports compatible and
the API self-check finds all 14.

**p13h114: BeamNG 0.40.4 and BeamNG.Earth 1.7.1 (2026-10-29).** The game updated to 0.40.4: the
fork's options page and conditions overrides match the 0.40.4 files (the layout check passes, the
conditions file equals the game's apart from the mod's own entries), the API self-check finds all 14
APIs and the version gate reports compatible, so nothing in the mod changed for it. BeamNG.Earth
went from 1.6.1 to 1.7.1 in four releases and changed how it uses BeamMP for dents: it no longer
calls BeamMP's `nodesVE.getNodes` (which raises on 0.40 in upstream BeamMP) but sends its own compact
damage state (only broken or bent beams) through BeamMP's `nodesGE.sendNodes`, and wraps
`nodesGE.handle` the way it wraps `positionGE.handle`, applying and repairing damage itself. Both
reach Earth's code through the fork's dispatch (new guard checks D6-D8 run Earth's real command and
wrap against the fork's real modules). Earth also fixed, on its side, the three problems the fork's
sessions had measured: the host's 9-50 s collision rebuilds (ground under far cars now comes in
128 m pieces, two per frame), the car-hold flicker (a held car keeps its physics, gravity off) and
the held car vanishing; its shared world building is switched off for now (the 47621 port is gone).
Earth's app now starts a BeamMP launcher itself by default: see README-LAN, "BeamNG.Earth".

**p13h113: the position watchdog after a game-wide freeze.** The watchdog healed a remote car on the
first check after a frozen frame: it counted the frozen frame as a sustained stall and snapped a car
14.7 km in the 2026-10-23 Earth lockup. It now reads the raw frame time, and a check that comes more
than two intervals late starts its observation over, so a heal needs a full second of on-time checks
(guard W4; the released p13h112 fails it). The minimap arrow toward other players is light green.

**BeamNG.Earth 1.6.0 multiplayer on the LAN fork, and BeamNG 0.40.3.** BeamNG.Earth 1.6.0-beta
added native BeamMP support: a server package (a server plugin plus the Earth client mod the
server sends to every player) and code inside the Earth mod that converts each player's
position from that player's own world origin into yours. This update makes the fork work with
it. Replace `BeamMP.zip` on both machines and the launcher on every machine (the combined host
exe on the host, `linux/BeamMP-Combined` on a Linux client), all while the game and launcher
are closed. How to set up an Earth session: README-LAN, "BeamNG.Earth".

Mod p13h114 (p13h109's Earth support, p13h110's session-bar fix, p13h111's return to BeamMP's
own dents code, p13h112's map switcher icon, p13h113's watchdog fix and light-green arrow, p13h114's
0.40.4 / Earth 1.7.1 verification):

- **Dents sync between Earth players.** Earth asks BeamMP for a full-damage snapshot of your
  car when another player comes within 2 km and after a crash settles. The fork had removed that
  message together with the old periodic deformation sync. It is back, on demand only, and
  p13h111 runs it on BeamMP's own snapshot code with only the fixes BeamNG 0.40 needs: a
  replacement for a rounding helper the game no longer has, one damage callback the game no
  longer exports skipped, the explicit commit 0.40 needs after loading node positions, and
  BeamMP's own node and beam count check (it had been left commented out), so a snapshot of an
  edited car never lands on the old shape. Nothing is sent on a timer, so sessions without
  Earth are unchanged. Because the code stays BeamMP's, fixes from BeamMP and from Earth merge
  straight in. (p13h109 and p13h110 used a rewrite of this message; p13h111 drops it, with its
  once-per-second limit and the `applyRemoteDamageSnapshots` option.)
- **Cars Earth hides stay where Earth left them.** Earth switches a remote car off while it does
  not yet know where that player's world is, or while the car is beyond your world. The
  position watchdog no longer snaps such a car to positions Earth has not converted.
- **Your own Earth mod comes back after a session.** BeamMP switches off a mod you installed
  yourself when the server sends its own copy of the same mod: the Earth app installs one, an
  Earth server sends another. When you leave, the fork now switches your copy back on and the
  server's copy off, so single player never mounts two Earth versions after an Earth update.
- **The map switcher has its icon.** The Maps button in the pause menu, and the tiles of maps
  without a preview picture, showed the game's red NO ICON box: they asked for "map", which in
  BeamNG 0.40 is a group of icons rather than an icon. They now use the game's own Change Level
  icon.
- **The session bar no longer throws an error every second.** After Earth switched the UI
  layout, LAN2's copy of the BeamMP session bar kept updating a display that was gone and
  logged an error each second. Its updates now skip a missing display. Upstream BeamMP has the
  same code.

Combined host p13h46 (it also carries the p13h45 late-join fix for edited cars):

- **The host's address for Earth's shared world building.** Earth's plugin tells each player
  where the other players' world servers are, using the address the BeamMP server sees for each
  player. The host's own player joins over an in-memory link and showed as 127.0.0.1, so LAN2
  was pointed at its own machine for the host's share of the landscape. The host's player now
  shows as this PC's LAN address, detected automatically or set with `[General] HostAddress` in
  ServerConfig.toml. If players reach the host at a different address, the host logs one
  warning naming the setting. The two Earth world servers have not yet been seen sharing work
  in a session (see Verification); that exchange is between the two Earth apps.

Unchanged: the position path. Earth's conversion hooks the same receive function the fork
uses, and the guard shows h108 already passed converted positions through correctly.

### Verification

- p13h124 + exe p13h48: `remote_spawn_guard.py` 38 checks (+Q13 runLocalOnly: nothing sent for the spawn, its later
  edit or its removal; results returned; an error re-raised with nothing left switched on; an own car edited inside
  still syncs). All 14 guards pass. Smoke gate 17 of 17 twice on zip `C1C560AA…` (the second on the final exe
  `273FE668…`), with the updated gate: it left another agent's running game alone and put settings.json back byte
  for byte. Live check of the exe: started from an empty folder, the host switched to its own folder (Launcher.log
  says so), the server loaded its 91 mods, nothing was written to the other folder; a fake new entry in
  temp/crashReports was named in the warning and an existing `Logs` entry was not. Two-player session 2026-11-16
  11:55-11:59 (Utah, Windows host and Linux client, both on zip `C1C560AA…` and exe p13h48): no fork error on either
  machine, no rejected position, no watchdog correction; both found 92 of 92 mods already loaded; each side's car
  spawned on the other; the Linux client's p13h48 launcher started without the false crash warning (its first start
  on the new marker, which never warns, so its next starts are the real check). Not tested live: the same-name rule
  (needs a second machine using a name already in the session); runLocalOnly in a real mod (the weather mod adopts it
  in its MP7).
- p13h123: `remote_spawn_guard.py` now 32 checks (+Q12, and Q7 now expects the logged error); each new check fails
  with its fix reverted. The rest as p13h122 below.
  Smoke gate 17 of 17 on zip `3EBE9EA8…` + exe `2D7CF804…`. Two-player session 2026-11-16 10:47-10:50 (Utah, Windows
  host and Linux client, BOTH on this zip and exe p13h47, so the whole-packet read ran on both sides): no fork error
  on either machine, no rejected position, no watchdog correction; the client found 92 of 92 mods already loaded;
  the client's T-80UD spawned on the host and the host's vivace on the client through the one-per-frame path (the
  vivace 18.7 m off for the first seconds after spawning, then within 4 m). The weather mod (AWS 1.7.0-dev1-MP6)
  spawned debris planks as the host's own vehicles and switched them off, so they were synced and dropped again 18
  times (also seen on p13h121); on the client 8 of the 18 were removed before their frame came and never built.
  Not exercised: a seatless car, a UI-mod reload, several cars joining at once.
- p13h122 (candidate): new guard `tools/ge-guard/remote_spawn_guard.py`, 29 checks on the real MPVehicleGE /
  MPVehicleVE (one spawn per frame and in order, edit behind its spawn, removed or disconnected while waiting,
  isRemote during the spawn's own hooks and after a raise, bindings reload skipped only for remote spawns, seat
  presence, the sunburst2 model, the VE remote-only switches); the released p13h120 fails 15. The shared spawn
  sandbox now lets frames pass after each packet (spawn_guard, idmap_guard, latejoin_edit_guard and
  gameplay040_guard pass on p13h122 and still pass on p13h120). All 14 guards pass; Lua parse; `node --check` on
  index.js, beammpState.js and BeamMPMain.vue's script. onPreRender 26 / onPreRenderHousekeeping 13 upvalues (limit
  60). Smoke gate 17 of 17 on zip `8D502AD8…` + exe p13h47, and the Linux client joined that gate session
  (2026-11-16 10:34, ~1 min, both on this zip, client launcher still p13h46): each side's remote car went through the
  new one-per-frame path without error (host: Caden's wendover; client: the host's car, spawned 3.8 s after its
  packet), the host's edit reached the client queued and was applied 1 s later, the ghost then tracked within 1 m.
  Its only larger offsets: 46 m just after it spawned while the host's AI car was driving (gone within 10 s, no
  heal needed) and two 1 s pauses while the host reloaded its car. PENDING: a real two-player session with several
  cars, a seatless car, a UI-mod reload.
- p13h121 (candidate): `modload_guard.py` now has 20 checks; the new four (the mod list from the game's memory,
  no `db.json` read during a whole join, `db.json` before the mod manager is ready, an empty list instead of an
  error without `db.json`) — the released p13h120 fails 3. The BeamNG.Earth twin-mod checks pass with the list
  coming from memory. Every other guard passes. Exe p13h47 built (Windows); smoke gate 17 of 17 on mod zip
  `C0FAEE72…` + exe `2D7CF804…` (BeamNG 0.40.5). Two-player session 2026-11-16 10:20-10:23 (Utah, Windows host on
  this zip + exe, Linux client on this zip but still the p13h46 launcher): no fork error and no rejected position on
  either machine, no watchdog heal; the host found 92 of 92 mods already loaded (0.3 s), the client re-added the two
  mods updated on the server and remounted both; the client downloaded them from the host at 71.1 MB in 253 ms
  (~2.2 Gbit/s; no measurement on the old server code to compare). Not exercised: the launcher fix on the Linux
  client (it ran p13h46), a long session, large vehicles.
- p13h120 `783F3EA8…` (468 entries, verified against the source tree). New guard
  `tools/ge-guard/markers_guard.py`, 22 checks running the real `beammp/multiplayer.lua` against a stub of
  the game's two marker modules (modelled on BeamNG 0.40.5): on = no-op and no marker state; off = the
  game's marker code runs in the `multiplayer` state; switching either way during a session; leaving
  restores the stock update and the stock state list; an unrelated settings change or a change outside a
  session touches nothing; a game without these modules raises no error. The released p13h119 fails 8.
  Every other guard passes; smoke gate 17 of 17 on the exact zip (BeamNG 0.40.5). Live check in a session
  on Utah (2026-11-14, one player): joined with the option on, no marker state and no prompt; switched off
  without a rejoin, both Utah gas stations are in the marker list and the prompt "Gas Station / Canyon
  Fuel / Refuel Vehicle" opens at the pump; Refuel answers "Your vehicle has been completely refuelled";
  switched on, the prompt closes; off again, it is back; after leaving, the game's state list and marker
  update are stock again. No error in the game log. Not run: a two-player session.
- p13h119 `D9A44DAB…` (468 entries, verified against the source tree). New guard
  `tools/ge-guard/event_guard.py`, 13 checks on the real MPGameNetwork: a sole handler registered again
  (by name, and by file as mods do) leaves one entry and one delivery of the new function, also through a
  server `E` packet; removing it leaves nothing; with several sources each keeps one; the released
  p13h117 fails 8. Every other guard passes; smoke gate 17 of 17 on the exact zip (BeamNG 0.40.5). Not yet
  run: a two-player session, the weather mod itself.
- p13h118 `3EA7FDF4…` (468 entries, verified against the source tree). New guard
  `tools/ge-guard/idmap_guard.py`, 15 checks on the real MPVehicleGE: the case above end to end (the old
  id is unknown, no `Od` for the live vehicle, it stays registered), a normal local delete, a server
  removal and id reuse; the released p13h117 fails 6. Every other guard passes; smoke gate 17 of 17 on the
  exact zip (BeamNG 0.40.5). Superseded by p13h119, which contains it.
- p13h117 `D9DAC075…` (468 entries, verified against the source tree). Live probe in BeamNG 0.40.5 with
  a throwaway mod: after its zip is replaced while mounted, a file new in that version is unreadable,
  still unreadable after another re-add (upstream's loop), and readable after unmount + re-add.
  `modload_guard.py` now has 16 checks (a re-add or checkAllMods that raises: logged, the other zips
  still added, the map still requested; a zip changed while mounted is unmounted first); the code
  before p13h115 fails 11. Smoke gate on the exact p13h117 zip: 17 of 17, with the remount taken for
  real (`beamng_earth.zip changed on disk while mounted, mounting the new file`, 99 of 100 loaded).
- Two-player session on the exact p13h117 zip (2026-11-12 12:57-13:04, Utah, BeamNG 0.40.5, Windows host
  and Linux client, the client leaving and joining again): no fork error, no watchdog heal, no rejected
  position; the host found 100 of 100 mods already loaded (map requested 0.3 s after mod loading began),
  the client 99 of 100 (0.45 s). Not exercised in that session: the BeamNG.Earth map, and a server mod
  updated during a real join (covered by the live probe and the guard). New guard
  `tools/ge-guard/modload_guard.py`, 9 checks running the real MPModManager against a stub of the
  game's mod database: option off re-adds every zip in order; on, it skips only zips that are active,
  mounted and unchanged (and BeamMP.zip), still re-adds changed, inactive, unmounted, unknown and
  moved ones, and records a re-added zip's file stat so the next join skips it. The released p13h114
  fails 5 of the 9.
- Smoke gate on BeamNG 0.40.5 (2026-11-12) with the p13h46 host. p13h115, 101 zips in
  `mods/multiplayer`: option off 17 of 17, mod loading 30.0 s (101 re-added); option on 17 of 17, mod
  loading 3.0 s (95 skipped; the 6 re-added had out-of-date records in the game's database). Exact
  p13h116 zip, default settings: 17 of 17, 102 of 102 already loaded, 0.35 s. Not yet run: a
  two-player session.
- The smoke harness now polls again when the game does not answer within its 15 s request timeout
  while the game is still running: one frame at the end of the Utah load with 100 mods outlasted it
  and failed the first run (the session came up in that same second).
- `tools/ge-guard/earth_guard.py`: 37 checks running the real Earth client code from the 1.7.1
  server package (30 with the 1.6.0 and 1.6.1 packages, whose damage contract differs) with the real
  fork modules: position seam, watchdog (W4 = the p13h113 case), BeamMP's own dents path, Earth 1.7's
  dents path through the fork's sender and real dispatch, upstream shape of the two dents files, mod
  manager. h108 fails the watchdog, damage, upstream-shape and mod-manager checks; the released
  p13h112 fails W4; a mutation that caches the receive functions fails the position checks and D7;
  undoing any one of the six LAN hunks in the dents code fails at least one check.
- p13h114 `EC272B49…` (468 entries) differs from p13h113 only in the version string, and p13h113
  from p13h112 in the watchdog change and one colour. Lua parse 42/42; every other guard passes.
- Single-player BeamNG.Earth 1.7.1 run on BeamNG 0.40.4 with p13h113 (2026-10-29): the fork logged
  no error, the API self-check found 14 of 14, the version gate reported compatible, and the map
  switch into Earth worked. The one 41 s collision build was the ranch_3_2025 level's own load (2.5 M
  triangles), not Earth. Earth's own perf log recorded a 12.6 s Lua hitch during its teleport load and
  four road-worker stack dumps ("the road workers may be stuck"): Earth's, for its author.
- Smoke gate on BeamNG 0.40.4 (2026-10-29): 17 of 17 on the exact p13h114 zip and p13h46 host,
  BeamNG.Earth 1.7.1's server plugin loaded. A single-player run on 0.40.4 with the same zip logged
  no fork error (API self-check 14 of 14, version gate compatible).
- Two-player BeamNG.Earth sessions with p13h113 (Windows host, Linux client, BeamNG 0.40.3,
  2026-10-23): Earth 1.6.0 at 17:30 and Earth 1.6.1 at 18:49; the host's watchdog healed no car in
  either. A two-player session on Earth 1.7.1 and 0.40.4 has not been run yet.
- Mod zip p13h111 `95FDA6D1…` (468 entries), verified against the source tree. 17-assert smoke
  gate on BeamNG 0.40.3: 17 of 17 on the exact p13h111 zip and p13h46 host, Earth's plugin
  loaded. The two-player session on p13h112 is the third one below.
- p13h112 `5C4B65A0…` (468 entries) differs from p13h111 only in the three icon names and the
  version string. `tools/ge-guard/vue_check.py` now checks every icon the menu names against the
  game's icon registry: it fails on p13h111 (three times "map") and passes on p13h112. Smoke gate:
  17 of 17 on the exact p13h112 zip and p13h46 host.
- Every other mod guard passes, and the options and conditions overrides match BeamNG 0.40.4.
- Server unit tests and builds: both server builds and the combined host compiled; server unit tests 34 of 34 pass (the four
  socket-timeout cases that hang on Windows excluded), including the new address-choice test.
- 17-assert smoke gate on BeamNG 0.40.3: 17 of 17 on the exact p13h109 zip and p13h46 host, with Earth's server plugin loaded:
  Server.log shows `[BeamNG.Earth] plugin loaded`, the host's own player at the auto-detected LAN
  address and `LAN auth: 'Dad' joined from` that address instead of 127.0.0.1; the client's errors
  match the h108 gate source for source. (Run on a temporary cold deploy, then rolled back.)
- Two-player Earth session, 2026-10-23, Windows host and Linux client on p13h109 with host
  p13h46: the plugin sent the client to the host's place, both machines shared one world origin
  (the plugin also grouped them for shared world building; whether the two world servers then
  exchanged work was not recorded), each saw the other's car where it belonged (the host's watchdog
  measured the remote car within 0.2 m of its converted position), dents went both ways with the
  rate limit engaging during a crash, a live car edit applied on the client, and neither machine
  logged an error from the fork's code. The p13h110 session-bar fix came from that session's
  client log; `tools/ge-guard/session_app_guard.js` fails on the old app with the same errors.
  A second two-player Earth session ran on the exact p13h110 zip and p13h46 host: the host
  switched the running session from Utah to Earth with the map switcher, the client joined
  straight into Earth, each tracked the other's car within 0.2-0.4 m, and neither machine logged
  a session-bar error (46 before the fix) or any error from the fork's code. The plugin grouped
  both players for shared world building, but the two world servers never exchanged work: the
  host's world server reported no group and 0 tiles from or for peers for the whole session.
  While both cars were present the host fell to 10-25 fps whenever its window was in the
  background: its physics step took 50-100 ms a frame, with a Linux build running in Docker on
  the same PC (Caden's machine, same two parked cars, stayed at 60 fps). A retest without the
  build is pending; details in BEAMNG-EARTH.md.
- Third two-player Earth session, 2026-10-23 12:01-12:14, on the exact p13h112 zip with host
  p13h46 and the Linux client on the p13h46 launcher: dents went both ways on BeamMP's own
  snapshot code (the host applied 3 snapshots of the client's car, the client 9 of the host's;
  none rejected, none raised, each within one normal frame), the map switch from Utah to Earth
  worked, 0 self-heals and 0 rejected packets, and neither machine logged an error from the
  fork's code. No build ran this time; the two-car background case was not repeated (the
  client's car only spawned at 12:09:48). New: five host freezes while the client's car sat
  about 3 km away. BeamNG's collision rebuild, which Earth requests whenever its collision
  changes, took 9-18.7 s each instead of the usual 2 ms, and stopped once the cars were
  together; the client's mirror-image rebuilds stayed under 33 ms. See BEAMNG-EARTH.md.
  Not exercised yet: a player joining AFTER a car was edited (the p13h45 late-join fix; covered
  by the server's unit test and a guard).

## Previous diagnostic update (p13h108)

**Mod-only diagnostic update over h107.** The Windows h44 and existing Linux h43
launchers are unchanged. Replace `BeamMP.zip` on both machines while the game and
launcher are closed. This build measures the reported high-speed stalls; it does
not claim to fix their underlying cause.

- Frame accounting uses BeamNG's raw frame delta, rather than its smoothed delta.
  Full logging intervals retain spike counts and their maximum, including short
  25–49 ms stalls that the previous 50 ms counter missed.
- Optional detailed hitch records include speed/vehicle/session context and the
  game's available CPU/GPU, rendering-phase and texture-streaming measurements.
  Detailed records are rate-limited; aggregate counters still include every frame
  and explicitly report coalesced details. A frame that sets a new maximum for its
  interval always gets its context record, rate limit or not — in a live check a
  43 ms frame had taken the one-second slot and the 268 ms stall right after it was
  left with timing only. Native metrics are the latest available readings, not
  proof that a particular subsystem caused the spike.
- `/savelogs` flushes pending frame summaries and preserves the latest summary, the
  latest detailed hitch, the session's worst detailed hitch and, for each of the last
  eight 15 s intervals (two minutes), the interval summary with its worst detailed hitch
  in `mp_state.txt`, even while BeamNG's main log is buffered. At 30 fps a 33 ms frame
  qualifies every second, so the latest record alone would displace the stall the save
  was taken for, and the session worst is normally a 1000 ms load frame (level load,
  vehicle spawn or reload) — the per-interval records are where a driving hitch lands.
  Both archive paths include the state snapshot. Capture also works in single-player.
  Invalid raw-clock input is labelled explicitly; inactive capture time is excluded.

Verification of the exact h108 zip (SHA256 `528123E3…`): the 17-assert real-game smoke gate
passed on BeamNG 0.40.1 (join, spawn, driving, direct transport, vehicle reload), and a
controlled 250 ms stall injected into the game-engine Lua thread of that live session was
recorded as its interval's worst frame with vehicle context and the CPU/GPU snapshot, while
the smoothed delta the old counter used read 33 ms for the same frame. The record survived
`/savelogs` beside the session's 1000 ms load frames (level load, spawn and reload), which
is exactly the case the per-interval records exist for. A two-player session with h108 is
still pending; h106 remains the published release.

### LAN2 hitch retest

Enable **Options → Multiplayer → LAN → DEBUG: Log sync health to file**, or type
`/synclog` in multiplayer chat once to turn capture ON. In single-player, use the
GE console:

```lua
settings.setValue("logSyncStats", true)
```

Drive the same road at the speed that causes the hitch. Capture roughly a minute
around a reproduction, then use `/savelogs` (multiplayer) or this GE console call:

```lua
MPConfig.saveLogs()
```

Turn logging off afterward with `/synclog` or
`settings.setValue("logSyncStats", false)`. Send the fresh LAN2 bundle; look for
`mpFrameHitch`, `mpFrameSummary`, and `mpFrameClock` alongside `mpSyncHealth`.

## Previous compatibility candidate (p13h107)

The upstream baseline is BeamMP **v4.23.1** (`d8823214`), integrated with the LAN
fork's own position predictor, direct socket, 12 Hz traffic scheduling, reliable
weapons, map switching, and recovery policy preserved.

- Rebuilt the complete stock options page and conditions from installed BeamNG
  0.40.1, retaining the LAN settings. New game graphics, display and gameplay
  options remain available while BeamMP is mounted.
- Updated walking cleanup for the game's per-player unicycle state and config-save
  wrappers for the new save APIs. Vehicle ownership comes from the authoritative
  server vehicle ID; lost-spawn recovery remains enabled.
- Adopted upstream's replacement for the removed vehicle key polling API, independent
  electrics caches for each owned vehicle, hydraulic beam smoothing, safer mod filename
  parsing, and chat input/escaping fixes. LAN names, favorite renaming, Direct Connect,
  and Maps remain available.
- Fixed a logged single-player mapping error in direct-socket setup. Fixed marker
  restoration after repeated map switches. Retained the traffic-AI shim from h106:
  the underlying game issue still exists in installed 0.40.1.
- Windows launcher p13h44 serializes complete TCP messages across simultaneous senders,
  including partial socket writes (upstream #271). The combined host's in-memory queue
  retains its existing behavior; server protocol and standalone server are unchanged.
- Chat and disconnect messages render as literal text, including Vue expressions,
  while retaining the supported chat formatting. Connection arguments use the existing
  Lua serializer.
- Fixed native icon loading by changing archive compression: BeamNG 0.40 returned
  compressed bytes for 17 PNG entries whose compressed and original sizes were equal.
  The packager now stores entries that do not shrink and validates every source byte.

### Verification

Offline compatibility and gameplay guards pass and fail on the relevant h106 code.
The launcher concurrency guard detects interleaved packets in p13h43 and passes on
p13h44. The unchanged predictor matches the established guard; traffic scheduling,
spawn handling, map switching and the traffic-AI shim retain their existing checks.
Final runtime and package receipts are recorded in `BEAMNG-0.40-UPGRADE.md` in the
mod's `docs/lan/` directory.

The exact h107 mod and h44 Windows host passed **17/17 real-game smoke checks** on
BeamNG 0.40.1: join, spawn, driving, direct position/input transport, vehicle reload,
socket re-registration and live VE modules. All 468 archive entries were compared
against the live game: 467 matched exactly; the remaining HUD layout correctly came
from the user's custom layout. All 17 affected images now match their original PNGs.
CEF fetched both options overrides exactly as packaged, including all seven BeamMP
categories. The test restored its diagnostic settings and left the permanent server
configuration unchanged. A real two-player session is still pending.

The original logs did not contain a multiplayer gameplay session on 0.40. Most
reported errors were third-party vehicle metadata or graphics shutdown errors,
including runs without BeamMP loaded. The configured Egypt map was unavailable, so
the smoke test used Gridmap through a temporary copied server config. Third-party
vehicle assets and the user's permanent map selection were left intact.

The existing smoke harness also required a 0.40 update: its legacy `-tcom` flag
crashes the stock game before mod loading because `tech_techCore` is absent. It now
uses the game's shipped local MCP API to run the same assertions. BeamNGpy remains
available via `--bridge beamngpy` for older game versions.

## Previous release (p13h106)

> **Mod-only drop-in over p13h104 (or p13h101 / p13h99)** — the exe is unchanged (`p13h43`). Verified in a
> two-player session on both machines with AI traffic running and a missile turret firing; see "Verification".

- **AI traffic no longer floods the other players (p13h105).** When the host turns on BeamNG traffic,
  every traffic car is a remote car for everyone else. Their positions were already sent at a reduced
  12 updates per second, but their steering/throttle, lights and powertrain still went out at full
  rate — up to 60 per second per car — and made up most of what the other player received. Now
  everything about a car you are not driving (traffic, parked cars, a towed trailer) goes out together
  at 12 per second; the car you drive keeps its full rates. The packet format is unchanged, so players
  on the previous build are unaffected.
- **Traffic no longer crashes around missiles and bombs (p13h106).** With the third-party turrets mod,
  a traffic car whose AI noticed an in-flight missile or bomb could crash and stop driving: the mod
  registers its munitions through a BeamNG function that leaves out a field the traffic AI expects.
  During a multiplayer session the mod now fills that field in. It logs under `tempObjectDataShim` —
  when it installs, the first few objects it fixes, and a total when you leave — and if a BeamNG update
  fixes the function itself, the patch steps aside.

### Verification

The combined-host exe is unchanged (`p13h43`); this is a drop-in mod update. Offline, two new sandbox
checks run the real code. The traffic-rate check drives the update loop frame by frame: traffic cars at
12 per second on every stream, while the driven car and every car's positions stay identical to
p13h104 (81 checks; the p13h104 code fails 41). The crash-guard check runs BeamNG's own `map.lua`: it
first reproduces the crash condition, then shows the fix, including a mod that wraps the same function
and a map switch re-installing the patch (25 checks; the p13h105 code fails 7). Lua parse sweep 41/41,
smoke gate 17/17 for both builds. (The smoke gate's no-errors check briefly failed on p13h106's own
patch note, which quoted the crash text; the note no longer quotes it, and the check now ignores the
mod's own patch-note line while still catching real mod errors.)

**Two-player session (Windows host + Linux client, 2026-10-10):** the host ran 7 traffic cars (2 of
them police) while the client drove a missile turret. The crash guard fixed two missile entries while
traffic was active and no traffic car crashed — the session earlier that day had 7 such crashes in 15
minutes. On the client, each traffic car's positions arrived exactly 12 times a second and the host's own
car's 29 times; no forced resyncs were needed while traffic ran, and the host's car tracked as well as it
did in a session without traffic (on average about 2 m off at the worst moment of each 5 seconds, against
3 m with traffic on p13h104). The client received 190–420 messages a second with 8 of the host's cars,
about a quarter fewer than that morning's traffic session (on a different map). Traffic cars still jump
visibly when BeamNG's traffic system relocates one far ahead of the host — that is the traffic system
moving them, not a sync fault.

## Previous release (p13h104)

> **Mod-only drop-in over p13h101 (or p13h99)** — the exe is unchanged (`p13h43`). p13h104 is p13h103
> plus one fix found when p13h103 was played: its new Maps page bounced back to the server list the
> first time it was opened from the pause menu or chat. Verified in two two-player sessions on both
> machines; see "Verification" for exactly what they exercised.

- **Map switching has a proper page in the BeamMP menu.** The seamless map switch (the server's
  `map` command, a LAN feature since June) used to be driven from a bare pop-up opened by typing
  `/maps` in chat. It is now a page of the mod's menu: open it from the pause menu's **BeamMP** tab
  (**Maps**), from the BeamMP menu's sidebar while you are in a session, or still with `/maps` in
  chat. It lists every map your game can load — stock and the mods the server synced to you — with
  previews, marks the current one and lets you search. Pick one, confirm, and the page follows the
  switch live: requested → switching (with the game's own loading text) → done. It also says so
  clearly when the server refuses (only the host can switch; the page tells non-hosts up front) or
  when the load fails. The request still travels as the same host-only `/map <name>` chat line, so
  the server and both exes are untouched and a session mixing this build with the previous one
  keeps working.
- **One fix on the way:** the old pop-up marked every *stock* map as a mod (it keyed on a field
  BeamNG sets on every level); the page uses the game's own "official" flag.
- **p13h104: the page no longer bounces on a cold open.** In p13h103, opening Maps from the pause menu
  or with `/maps` showed the page for a moment and then jumped back to the server list (Favorites);
  only the sidebar button stayed. The BeamMP menu keeps a list of the pages it may open straight into,
  and the new page was not on it. It is now, and a build check makes sure every future page is too.
  Also carried: the legacy chat HUD app no longer throws when `/maps` unloads the HUD while the mouse
  is over the chat (harmless upstream glitch, one-line guard).
- **Sync-stats overlay: frame-hitch row** (the p13h102 diagnostic build, carried in this one). The
  overlay (Options → Multiplayer → Show sync stats overlay) now shows the longest frame of the last
  second and counts frames of 50 ms or more — per second, in total, the worst one and how far apart
  they come — turning red at 100 ms; `/synclog` writes the same fields to the log. It separates "the
  game's main thread stalled" from "positions did not arrive" when a session feels like it pauses.
  The same change fixes an old flaw in the overlay's bookkeeping: after any stall the per-second
  rates (packets, applies, FPS) were inflated for the following second, and a frame of a second or
  more produced a bogus "FPS 1" window.

### Verification

The combined-host exe is unchanged (`p13h43`); this is a drop-in mod update. Offline: Lua parse sweep
41 / 41; a new sandbox harness for the map page's Lua side (`tools/ge-guard/mapswitch_guard.py`, 27
checks on the real module text: the level list including the stock/mod marker fix, request validation
and the exact chat line, the host/client hint, the denied / switching / failed transitions, all 39
exports); `tools/ge-guard/vue_check.py` — `node --check` on all 27 script blocks plus a real Vue
single-file-component compile of all 20 `.vue` files; and the overlay fix's own harness
(`tools/ge-guard/overlay_guard.py`, 23 checks; the p13h101 text fails 14). The p13h104 fix has its own
check (`vue_check.py`'s third layer: every page the menu declares must be on the layout's open-into
list; the p13h103 text fails it, the fixed text passes). Smoke gate: **17 / 17** on the deployed host,
first run, for p13h103 and again for p13h104.

**Two two-player sessions (Windows host + Linux client, 2026-10-08).** Session 1 (13 minutes):
ordinary play with two remote vehicles including an aircraft — zero heals, zero rejected position
packets, zero spawn failures on either machine. Session 2 (40 minutes): the host opened the Maps page
from chat and again from the pause menu, and switched the running session from LakeFaroe to Salada
from the page — the server applied it for both clients, the level loaded in 31 s, both players' cars
came back and position sync resumed (the client's new car synced 66 s later, after its own load), and
the session continued until the host left. No Lua errors from the mod in either session. The one error
logged when the page first opened came from the legacy chat HUD app's fade loop touching its message
list after the HUD had been unloaded underneath it — harmless (the app was going away) and
pre-existing upstream code; p13h104 carries the one-line guard. The bounce described above was seen
by the host on both cold opens in session 2 (the log shows the server list mounting 0.3–0.5 s after
the Maps route each time) and is what p13h104 fixes; the switch itself was done from the sidebar's
Maps button, which was never affected. With p13h104 the host re-checked the cold open on the Linux client:
the page opens from the pause menu and stays. A short two-player run on p13h104 (host + client, 4 minutes)
was clean as well.

**Frame-hitch row, host, both sessions:** every frame of 50 ms or more fell inside a load — boot, the
join, a level load, the first spawn of a screen-heavy third-party car and its first reload — and
**none while driving**: 5.5 minutes with two remote cars in session 1 and both driving stretches of
session 2. The host saw no visible pauses in either session, which agrees with the instrument. The
~0.2 s main-thread stalls every 2–3 s suspected in the p13h102 notes had been inferred from a
third-party car's screen log; measured directly, they did not occur.

## Previous release (p13h101)

> **Mod-only drop-in over p13h99** — the exe is unchanged (`p13h43`). Verified in a two-player
> session on both machines; see "Verification" for exactly what that session exercised.

- **A remote car BeamNG cannot find a clear spot for is no longer deleted (mod-only; no wire
  change).** When another player spawns, BeamNG's safe-spawn search looks for free space around the
  spawn point; in 0.39.4 its default when it finds none is to *remove* the vehicle. Until now that
  path also left the mod with no car to register — it tripped over the missing vehicle with a Lua
  error — so that player's car was simply missing for you until they respawned. The car is now kept
  where it was placed, and normal position sync moves it to its real place a few frames later. The
  upstream project made this change for first spawns (commit 10c7518c); this build also applies it
  to the two other places the mod places a remote car — a car swapped for another model, and the
  rarely-used reuse path — which upstream left on the deleting default while still writing to the
  deleted car. All three placements now log a warning if BeamNG cannot place the car at all, instead
  of silently carrying on.
- **What you may notice.** In a genuinely packed spot — a pile-up, a crowded meet, a spawn inside a
  building — the arriving car can appear overlapping another car or a wall for a moment and get
  briefly crumpled or flung (nudging whatever it overlapped, possibly your car) before it snaps to
  its synced position. Before, the same situation left the car invisible to you with an error in the
  log. Spawns in open space are unaffected: only the first few frames' placement changes.
- **Hardened after an adversarial review** (this is why it ships as p13h101; the never-published
  p13h100 is superseded). If BeamNG cannot set another player's car up *at all*, the mod used to leave
  a flag behind that made your own *next* spawn count as someone else's — it was never sent to the
  server, so nobody saw it. That flag is now cleared. The failed car is shown as a deleted blob and
  can be retried from the player list's **Restore**, instead of staying invisible until its owner
  edited it. And a car's first placement now uses the right reference point for where its position
  came from (the spawn message vs. live position data), so it lands where the owner's car is rather
  than up to a car-length off for its first frames.
- **Two small upstream fixes carried along:** the passenger camera no longer keeps running on a car
  that has no driver data after it has handed off (it was using a missing node), and a player who
  arrives with a role this client doesn't know is no longer skipped — they appear with the default
  role instead of not being created at all.

### Verification

The combined-host exe is unchanged (`p13h43`); this is a drop-in mod update. The spawn change was
exercised offline against the real module text with a new sandbox harness
(`tools/ge-guard/spawn_guard.py`): nine scenarios covering a fresh spawn (with and without live
position data), a model swap and the reuse path, each with "no clear spot" and "BeamNG could not set
the car up at all", plus the next local spawn and a Restore after a failure. The p13h99 text fails
eight of them and the unhardened p13h100 text fails four, each on exactly the lines changed. Smoke
gate: **17 / 17** on the deployed host, first run. (On p13h100 a first gate run failed on the host's *own* car: BeamNG was
re-indexing three third-party mods that had been repacked that morning and could not read their
shared parts during the spawn; the previous build's zip and a rerun both passed 17 / 17, so that
failure was the environment, not the mod.)

**Two-player session (Windows host + Linux client, about 20 minutes): clean.** A remote car spawned
in each direction — one placed straight from its spawn message, one after 86 s in the spawn queue
from live position data, so both of the new placement rules ran for real — and the other player's car
was swapped for a different model three times (helicopter → supercar → SUV → supercar). Zero heals and
zero rejected position packets all session on both machines, median drift 0.8 m, a steady 30
updates/s. The one Lua error in the logs came from a third-party SUV mod's lighting script, which
addresses its car by object id: a model swap keeps the id, so its last queued update landed on the
new model. It was contained and the new car came up normally; BeamNG's own vehicle replace does the
same thing.

**Not exercised in that session:** a car arriving in a spot with genuinely no room (BeamNG never had
to give up its search for a clear spot), the "could not set the car up at all" case, and the Restore
retry. Those are covered by the offline harness only. If you see a remote car appear overlapping
something, that is the expected trade-off described above.

## Previous release (p13h99)

> **Linux clients: this is the one to take.** Windows is unaffected by the main fix.

- **The Linux launcher could fail to find BeamNG and quit with a confusing error.** It reported
  "The game directory was not found" and then, misleadingly, `cannot get file size: integrity.json`
  — the second message is only a side effect of the first, but it is the one that looks like the
  bug. Three separate causes, all fixed:
  - It searched only the **first** Steam installation it found. A machine with both a native and a
    Flatpak Steam never looked in the second, so if the game was registered there it was never
    found. Every Steam installation is now searched.
  - It crashed on a Steam library folder that contains no games (it read a missing entry as if it
    were present).
  - Two common Steam locations were missing from the search: a native install without the
    `~/.steam` symlinks, and Flatpak's real data directory.

  A failure now says what was looked for instead of burying the cause. Reported upstream as
  [BeamMP-Launcher#251](https://github.com/BeamMP/BeamMP-Launcher/issues/251); the same fix is
  offered back to the upstream project as
  [PR #274](https://github.com/BeamMP/BeamMP-Launcher/pull/274).

- **Mod side is a one-word fix.** The position code created a global variable in every seated
  vehicle's Lua VM instead of a local one, which the game logged with a stack traceback several
  times a session. Harmless, but noisy in exactly the logs you read when something else goes wrong.

### Verification

The Linux binaries were rebuilt and confirmed to actually contain the fix. The mod change is
cosmetic and carries the p13h98 verification forward — that build was 2-player verified on both
machines with zero findings. **The Linux game-detection fix has not been confirmed on a failing
machine yet**; if you have a Linux box where the previous build could not find BeamNG, this is the
build to test.

## Previous release (p13h98)

> **Verified in a two-player session after it was first packaged** (both machines, about 20 minutes,
> zero findings). The ghost predictor below only runs when a second player is streaming in, so
> nothing on one machine could exercise it — see "How this was checked".

- **The remote-car predictor stopped churning memory (mod-only; no wire change).** Every frame, for
  every other player's car on your screen, the code that smooths and predicts their motion was
  building about fifty throwaway vectors — roughly **2.8 KB of garbage per frame per remote car**,
  and unlike the earlier send-path work this cost *grows with how many people are in the session*.
  It now computes into one reusable working set. The arithmetic is unchanged: the new code was run
  against a verbatim copy of the old, over 15 adversarial input streams × 25,000 frames × 5 seeds
  — **258.7 million bit-for-bit comparisons, zero differences**. The check was itself tested by
  deliberately breaking the code 20 different ways; all 20 were caught.
- **Server shutdown no longer wrecks your terminal (Linux, standalone server only).** Shutting the
  dedicated server down with Ctrl+C or SIGTERM left the shell with no echo and no line editing
  until you ran `reset`. The fast-exit path added last release skips the cleanup that normally
  restores the terminal; it now restores it first. The same path also skipped flushing open files,
  so a Lua plugin writing its own log could lose its last few lines — also fixed. **The combined
  host was never affected** by either.
- **The server's own test suite runs to completion again.** That same fast exit was terminating the
  test binary a third of the way through: 13 of 36 cases had silently not been running since last
  release, while the run still reported success. Now 32 of 36 pass (the remaining 4 are a
  pre-existing upstream socket hang on Windows; they pass on Linux).

### How this was checked

A full bug-and-regression sweep over everything built since p13h92 — nine independent reviewers by
subject area, every candidate defect then re-checked by three more who each tried to disprove it.
The predictor rework and the turret-aim fix came back clean; the two shutdown defects above are what
it found. Ten further issues it surfaced were confirmed to **pre-date** p13h92 and are listed in the
project's upstream ledger rather than fixed here, to keep this release to one concern.

The offline equivalence harness that proves the predictor rework is in `tools/predictor-guard/`, and
it is re-runnable after any future upstream merge that touches those files.

## Previous release (p13h96)

- **Much less garbage on the physics step (mod-only update; the exe is unchanged).** The velocity
  smoother allocated three vectors every call and runs twice per physics step in *every* vehicle,
  so a busy session was handing the Lua collector hundreds of kilobytes a second per car for
  nothing. Measured in a real session: **220 bytes per physics step down to 21, about 90% less**,
  roughly 400 KB/s of allocation removed per vehicle. You should notice it as fewer collector
  hitches rather than as a frame-rate number. Adapted by hand from a community optimisation by
  stefan750 (upstream PR #952) — with one of its changes corrected, because as written it dropped a
  frame rotation and could mis-correct a tilted car by several rad/s.
- **...and on the send path too.** Building each outgoing position packet allocated about fifteen
  vectors; it now reuses one working set. End to end the physics step went from **220 bytes of
  garbage per call to 12, about 94% less**. Every value that goes on the wire was verified
  unchanged, to the bit. Confirmed in a real two-player session on both machines: the *receiving*
  car's physics step allocates **exactly zero** bytes now, and what little remains on the sending
  side is the packet encoding itself.

## Previous release (p13h94)

- **Upstream sync: mod 4.22.2, launcher #269, server 3.9.4.** The mod bump is version-only. The
  launcher's ten-packet UDP registration burst now runs on its own thread, so joining is no longer
  held up by it. The server gains upstream's "time ping" handler and `MP.GetServerTime` — the server
  half of their upcoming TimeSync work; it is dormant until the mod half ships upstream.
- **A remote player's missile or bomb launch could hijack your camera and kill your car's sync.**
  Weapon-cam launches (turrets mod, semi-auto/manual) replayed into every other player's machine:
  the observer's camera switched, and a command was queued into the observer's *own* vehicle that
  referenced a controller it doesn't have — the class of error that silently kills that vehicle's
  multiplayer sync until rejoin. Ghosts now always receive the launch with the camera flag off.
- **Turret target sync no longer floods the position lane.** The CIWS/RAM turrets update their aim
  target every frame, and each update sent a controller packet — 60–140 packets per second per
  locked turret, on the same UDP relay lane as everyone's positions. Now sent on change plus a
  half-second keepalive.
- **Two p13h90 defects fixed.** A remote car deleted locally (engine instability delete, or you
  deleting it from the player list) left bookkeeping that threw every frame in the nametag loop and
  made the server's later removal of that car error out, so it could never be cleaned up; and a car
  you deleted yourself could not be brought back with **Restore**. Both corrected — Restore works, the
  stock deleted blob shows until the car returns.
- **Smaller fixes:** your licence plate no longer turns random after another player edits their car;
  a vehicle reloaded mid slow-motion/pause now sends correctly scaled velocities; the settings
  refill backstop now also reads the game's cloud settings file (where the nametag options live);
  two more vehicle-side pushes are guarded against a VM still loading; the launcher's direct
  vehicle socket registries are now thread-safe (a rare unexplained launcher crash); the
  mod-filename security abort shows an in-game error instead of a stuck "Loading…"; the combined
  host no longer holds a dead pointer if its embedded server exits.
- **Two thread-safety/behaviour fixes on top (p13h93 / exe p13h40).** The direct vehicle socket sent
  through a single shared address struct, so with two receive threads a position or input packet
  could leave for the wrong vehicle's port — it now stamps a per-call copy. And the new turret
  aim-rate limiter kept one de-duplication state per vehicle rather than per controller, so a
  platform carrying both a gun and a missile turret had one turret's aim updates suppressed by the
  other's; that turret then never re-aimed on anyone else's screen.
- **Host note — check `disableInstabilityPausing`.** The protection against BeamNG 0.39.4 deleting a
  twice-unstable remote car (the permanent "grey ball") is gated on this setting, and **`true` means
  the fork handles instabilities**. With it off, the stock engine flow runs instead and the grey ball
  can come back.
- **Two upstream server fixes taken (exe p13h41).** `Util.JsonEncode` treated *any* numeric key as
  an array index, so a server-plugin table like `{[0]="a",[1]=true}` was written out as `["a",true]`
  — the `0` key silently disappeared, and zero, negative and fractional keys all hit the same hole;
  a table is now only an array when every key is an integer ≥ 1 (upstream #454). And the server
  could finish shutting every subsystem down and then hang forever on a lingering thread, so it now
  exits once the handlers have run — guarded so it never fires in combined-host mode, where exiting
  would take the launcher and your game session with it (upstream #501).
- **Both files need updating** (exe p13h38 → p13h41).

## Previous release (p13h91)

- **Security: the launcher now validates the mod filenames a server sends (exe p13h38).** Upstream
  fixed this quietly inside a commit titled just "Bump version to v2.8.1": the mod-sync handshake
  accepted any `file_name` the server supplied, so a malicious or compromised server could use
  path separators or `../` to make the launcher write a downloaded file *outside* the mods folder
  — an arbitrary-file-write against every connecting client. Any name that is not a bare `*.zip`
  now aborts the sync with a clear error. Verified against this fork's own 89-mod server list
  (including names with spaces and parentheses) with zero false positives.
- **Two crash guards silently lost in the big upstream merge are restored.** The 4.22.1 merge
  kept *both* copies of two GE→VE helpers the fork had guarded and upstream had also edited —
  and in Lua the later definition wins, so upstream's unguarded copy was the one running. A
  hydraulic-equipment vehicle (WL-40 loader etc.) whose remote VM was still loading could have
  its sync killed by the unguarded `applyHydroBeams`; the unguarded `setGameSpeed` push fired
  into every vehicle VM on any pause or slow-motion change. Both are guarded again, and the
  merge checklist now greps for this both-copies-kept revert class.
- **Both files need updating this time** (the exe changed p13h37 → p13h38). Also carried:
  upstream #266's reserved reliable-packet route (inert until upstream's TimeSync work ships).

## Older release (p13h90)

- **BeamNG 0.39.4 can no longer delete remote players' unstable vehicles (p13h90).** 0.39.4's
  instability handling escalates to *deleting* a vehicle that goes unstable twice in quick
  succession — which turned one player's physics-glitched prop into a permanent grey ball on
  everyone else's screen (the object died locally; nothing could bring it back). The fork now
  claims instabilities through the game's own extension hook — the old interception point
  stopped working in 0.39.4 — and recovers *remote* vehicles in place too, so the engine's
  ghost/teleport/delete ladder never engages in a session.
- **Lost vehicles resurrect themselves.** If a remote car's object still dies locally for any
  reason, the stale bookkeeping is cleared instead of wedging: the car comes back automatically
  on its owner's next edit, at its live streamed position. This also revives the lost-spawn
  self-heal from p13h81, which had silently stopped firing after the big upstream sync.
- Mod-only update: the exe is unchanged from p13h88/p13h89 — an existing host drops in just the
  new `BeamMP.zip`.

## Older release (p13h89)

- **The sync overlay can no longer lie (p13h89).** Its "Pos applied" counter used to count
  packets *before* validation — so a broken receive path (the exact p13h82 class of failure)
  still showed a healthy apply rate. It now counts only packets that actually applied, and
  rejected packets get their own red **"Pos REJECTED"** row with a persistent total, a
  mismatched-builds hint, and a field in the `/synclog` health line. Had this existed earlier,
  the frozen-remote-cars regression would have been one red line on screen.
- **The overlay tells the truth about the send path.** The header shows the real send mode —
  `per-frame` when physics-rate send is off, `+direct` when the direct vehicle socket is on —
  and Net out now notes that direct-socket sends bypass those counters (they go straight from
  the vehicle to the launcher), so a near-zero "out" number finally explains itself.
- **The LAN options section has its own icon** (signal bars, from the game's icon set) instead
  of the generic gear.
- Mod-only update: the exe is unchanged from p13h88 — an existing host can drop in just the new
  `BeamMP.zip`.

## Older release (p13h88)

- **Upstream 0.39-cleanup sync (p13h87).** Merged upstream's #926 and the latest translations:
  a categorized BeamMP options tab (six sections, with the fork's own settings as a "LAN fork"
  section at the end), improved pause tab and player-list styling, Chat2 fixes, deduplicated UI
  assets, and a migration that renames a saved pre-0.39 HUD layout's apps to the new Vue ones.
- **Five upstream defects fixed before they could bite (p13h87).** An adversarial review of the
  merge caught issues shipped inside #926 itself: a stale rule that disabled the game's own
  Discord Rich Presence option game-wide while the mod is mounted; a case typo that grayed out
  the entire nametag options group; a gate referencing a condition that doesn't exist; Enter no
  longer sending in the new Chat 2 app; and the login view's logo 404ing every render. All fixed
  here (and catalogued for reporting upstream).
- **Nametag/blob settings finally registered (p13h88).** Six options-page settings (hide
  nametags, fade invert, don't-fully-hide, shorten names, spectator colors, fade vehicles) were
  never in any defaults registry — so the game's loader could silently drop your saved values at
  boot, and the new options tab kept the nametag section locked. Registered with proper defaults;
  the section is editable out of the box.
- **Launcher: paced connection handshake (exe p13h37).** Upstream #268: the ten UDP registration
  packets a network client fires at connect are now spaced 10 ms apart, so the server can't miss
  the whole volley (combined hosts are unaffected; this hardens real LAN clients).
- **Downloads moved to GitHub Releases.** Release zips are no longer committed to the repo;
  `dist/README.md` is the checksum ledger with links.

## Older release (p13h86)

- **Full upstream sync (p13h82).** The fork is now merged with upstream BeamMP `development`
  4.22.1 — a real 3-way merge (181 commits) instead of cherry-picks. What it brings: server-name
  color codes + hover marquee in the server list, a multiplayer entry in the in-game top bar's
  pause menu, the new Vue chat + player-list HUD apps alongside the classic ones, real French and
  Chinese translations plus new Turkish, the stock MP settings registered from
  `settings/mp_defaults.json` with proper defaults (nametag fade, hide-behind-objects,
  license-plate-shows-name, player IDs), string-buffer packet building, and per-player
  vehicle-object caches in the sync tick loops. Every LAN feature was preserved.
- **Critical 2-player sync fix (p13h86).** A seam in that merge made the client reject EVERY
  remote position packet as malformed on the default path — remote cars sat frozen for the whole
  session (13,963 rejected packets in one real log). The receive path now hands the decoded
  packet to the fork's apply function. If you run any p13h82–p13h85 build, update.
- **Nametag distance separator restored (p13h85).** Names rendered as `Caden42 m` after the
  merge (upstream's distance strings moved their separator); the space is back in all four unit
  branches (m / km / ft / mi).
- **Lost-spawn self-heal (p13h81).** A remote car whose spawn event never arrived used to become
  a permanent magenta ball; the next edit for it now synthesizes the missed spawn (same payload
  family), and both the husk and the fallback blob log loudly so a recurrence is attributable.
  Joining with no car no longer leaves the main-menu overlay up.
- **BeamNG 0.39.4 ready (p13h84).** The options-page override is rebuilt on 0.39.4's layout
  (the game retired its old apply-display button), verified against a real 0.39.4 boot + join:
  API self-check 14/14, zero MP errors. (0.39.4 itself also fixes the radial-menu spawn-police
  bug.) The combined host now always reports which mod build is installed, with hash + size
  (p13h83/exe p13h36).

## Older release (p13h80)

- **Version badge polish (p13h79-p13h80).** The bottom-bar BeamMP badge reappears
  near-instantly after opening the pause menu, and never shows a placeholder while the version
  loads.
- **One-shot environment sync (p13h69-p13h77).** `/syncenv` in chat — or the new **"Sync
  environment to players" button in the pause menu's Environment tab** — pushes YOUR time of day,
  clouds, fog, wind, precipitation, gravity and temperature (the game's own whole-environment
  snapshot) to everyone in the session; receivers blend over 2 seconds with a toast naming the
  sender. One-time adopt, no continuous sync; whoever runs it is the source of truth. A consent
  checkbox ("Allow environment sync from other players", default on) lets anyone opt out of
  receiving.
- **Default orbit-camera distance (p13h70-p13h74).** A Multiplayer-options slider that sets the
  orbit camera's own default distance — applied on vehicle switches and camera changes, and
  because it *is* the camera's default, vehicle resets restore it natively. (This is the lever
  the zoom keys actually move, so it works pulled out as well as in.)
- **Chat fixed on the HUD chat app — it was double-broken (p13h72-p13h78).** The default chat
  app never received messages (the mod stopped emitting the hook it listens for after the 0.39
  rename) and threw on rendering when messages did arrive (an unawaited sanitizer import). Both
  fixed; slash commands also now work typed into any chat surface, and **`/?`** lists them all
  locally.
- **Test-harness hygiene (tooling).** The automated smoke gate no longer leaks its debug settings
  (position profiler, sync log) into real sessions after each deploy.
- **Per-frame Lua garbage cleanup (p13h62).** Hand-port of the two self-contained pieces of
  upstream PR 838: nametag/spectator strings and their engine-string wrappers are now cached per
  vehicle and rebuilt only when an input changes (nick/role/name/settings/camera switches), the
  per-frame vector/quaternion allocations in the render loop and the position-receive path are
  pooled, blob colors parse once instead of three hex-parses per frame, and the imgui chat measures
  each message once at arrival instead of twice per text segment per frame. Fixes three bugs in the
  PR itself along the way (a dropped rotation negation, a nil-index on departed spectators, dead
  code not ported).
- **BeamMP settings on 0.39 (p13h63-p13h64).** 0.39 rebuilt the game Options screen on a Vue
  schema, which silently orphaned the old settings page. The fork now ships upstream 4.22's answer
  (a layout override adding a Multiplayer category) **plus all the LAN fork's own settings** with
  their original tooltips — auto-spawn on join, AI-chase consent, projectile/position/mailbox/
  marker tuning, direct vehicle socket, diagnostics, and the Save-all-logs button.
  `tools/inject_lan_options.py` re-applies the LAN items *and* the LAN prunes on every re-sync
  (notably: upstream's "refresh server list in-game" is removed — on a LAN build that request
  would terminate the running session).
- **Log-noise and polish fold-in (p13h68).** The benign-but-noisy "ResizeObserver loop" error
  lines from the server browser are silenced (the sidebar-sizing observer now defers a frame),
  and a latent init-order bug in the menu state meant the locally stored player name was never
  read at startup (masked by the launcher-name fallback; now reads correctly).
- **Settings persistence hardened (p13h67).** The game's settings loader drops any saved key it
  doesn't recognize at load time, and it loads seconds before the mod registers its keys — a
  boot-order race that could silently erase saved BeamMP settings. The mod now restores the user's
  saved values straight from the settings file at registration, verified end-to-end with a
  two-session automated probe.
- **"Playing as" reads the launcher's persisted name (p13h66).** The sidebar name, Direct
  Connect prefill and Change-name default now seed from the launcher's login response when the
  menu's own storage is empty — previously they showed "Player" on machines where the name had
  been set anywhere other than this menu's dialog.
- **In-session menu fixes (p13h63-p13h65).** The current-server view lists the server's mods
  again (`getServerMods` bridge), the "server browser" link lands on Favorites (the public list is
  empty by design on LAN), the disconnect dialog's **Continue offline / Return to menu buttons work
  again** (moved off the dead Angular dialog onto the game's native Vue dialog), and three LAN menu
  features lost in the Vue port are restored: **"Playing as" name display with a Change-name
  prompt**, the **Direct Connect name field**, and **favorite rename** (which now also survives
  list rebuilds — the 0.38 menu's rename had never stuck through one).
- **BeamNG 0.39 support (p13h58-p13h61).** Validated against 0.39.1.0 and upstream BeamMP 4.22:
  the mod version base now tracks upstream (`4.22.0-LAN`). The 0.39 blocker was stock BeamMP's own
  version gate silently deactivating the whole mod on any game update — the fork now **warns loudly
  but keeps loading** on unknown future game versions instead of bricking multiplayer. Also ported:
  the 0.39 imgui unconditional-End requirement (chat/options/player-list windows), the renamed
  unicycle/walking APIs (with 0.38 fallback), and chat keybinds on key-release.
- **New multiplayer menu (0.39's menu is Vue-only).** Upstream 4.22's rebuilt menu UI is ported and
  **trimmed for LAN**: a "BeamMP" main-menu button opens straight into your server list — no
  Rules/TOS screen, no login/account chrome, no Official/Featured/Partner categories, no
  Patreon/Discord links. Sidebar: Favorites (default) / Recent / Direct Connect, with the mod
  version shown. The bottom info-bar **version badge is back in the 0.38 style** (native font, right
  of the game version, orange divider) — upstream removed it; the fork keeps it.
- **Combined exe p13h35** — p13h34 code with an honest pairing banner (`pairs with mod
  4.22.0-LAN p13h60+; BeamNG 0.39`). If you stay on p13h34 everything still works.
- **Rollback:** the previous release bundle (`p13h57`, for BeamNG 0.38) is tagged
  `lan-0.38-last-good` on all three repos and kept in `dist/` — if a machine can't update the game,
  run that pairing.

- **Direct vehicle socket (p13h57, from BeamMP-Launcher#245 — experimental, default off).**
  Options → Multiplayer → advanced → "Direct vehicle socket": your own vehicles send
  **position + driver inputs** straight to the launcher over a dedicated per-vehicle UDP
  socket, bypassing the per-packet Lua-string compile through the game's single main-thread
  VM — the measured send-side bottleneck as vehicle counts climb (profiler-verified: the
  `GE sendVehiclePosRot` cost drops to zero when active). Only latest-wins data rides it;
  weapon fire, electrics, powertrain, break groups and controllers stay on the reliable path.
  **Safe to enable anywhere:** the mod keeps the normal path until the launcher (p13h34+)
  acknowledges the socket, and reverts with a log line if it never does — an old launcher or
  a blocked port can never silently eat a car. Vehicle edits/reloads re-register cleanly.
- **Combined exe p13h34.** Hosts the direct-vehicle socket (UDP, launcher port+2) with
  per-vehicle registration + source-port pinning, a registration ack/keepalive (what the
  safety above rides on), and reliable routing for complete-or-nothing packet families.
  The launcher banner now states its real build number.
- **Full-deformation sync removed (was experimental, default off).** Even with a fixed
  transport, serializing every node+beam (~100KB) at 2 Hz per vehicle in Lua — plus a full
  apply pass on every receiver — costs more CPU than the feature is worth. Break-group
  (parts falling off) and synced-controller sync are unchanged. Packets from old clients
  that still have it enabled are discarded silently; the old setting stays recognized so
  existing settings files don't warn.

- **Profiling + a sync-log checkbox (p13h56).** The position profiler now also times the
  GE-side send handler (`GE sendVehiclePosRot`) so a 2-player session shows the VE→GE
  send cost as vehicle count climbs. And `/synclog` is now also a checkbox under
  Options → Multiplayer → advanced → DEBUG (“Log sync health to file”) — same toggle.

- **Opt-in unreliable (UDP) events (p13h55, from upstream BeamMP#892/#253/#493).** Mods can
  now send events over UDP instead of TCP: `TriggerServerEventUnreliable(name, data)` on the
  client, `MP.TriggerClientEventUnreliable(...)` / `...JsonUnreliable(...)` on the server. On a
  LAN, loss is ~0, so these are near-reliable but avoid TCP retransmit and head-of-line
  blocking — lower latency for fire-and-forget/latest-wins data. (Weapon fire and damage stay
  reliable by design — see the note below.) Works over the combined host's in-memory bridge.
- **More vehicle sync (p13h55, cherry-picked upstream):** transbrake now syncs a released
  (`false`) state too (BeamMP#894); citybus destination signs sync (BeamMP#884); and
  hydraulic-cylinder arm/boom beams sync on construction equipment like the WL-40 (BeamMP#880) —
  inert on vehicles that don't have them.
- **Robustness (p13h55):** the server ignores an empty `mods.json` instead of erroring every
  startup (BeamMP-Server#455); the launcher's last direct mod-copy site now uses the same atomic
  write the fork uses elsewhere, so BeamNG never mounts a half-written zip (BeamMP-Launcher#250).
- **Deformation-sync & socket hardening (p13h52).** The experimental full-deformation
  sync now rejects a snapshot taken from a different vehicle configuration (a config
  edit racing the 2 Hz snapshot could feed out-of-range node ids into engine calls),
  and a partially-sent game→launcher packet now *completes or cleanly closes* the
  socket instead of being abandoned mid-frame — an abandoned half-frame permanently
  corrupted the stream framing (realistic with the ~100 KB deformation snapshots or
  large vehicle-config spawns). The "full weapon projectiles on remote cars" option
  was audited end-to-end and is correct as shipped.
- **Synced with upstream BeamMP (p13h51).** Merged upstream's *batch-based mod
  loading* (BeamMP#893): synced server mods now mount in batches of 5 with a yield
  between batches, fixing an upstream-reported BeamNG crash under many simultaneous
  mod updates and smoothing the join-time hitch — especially relevant to big synced
  mod sets like this fork's. Also merged the server's
  `BEAMMP_MAX_CONCURRENT_CONNECTIONS` env var (BeamMP-Server#496); inert unless set
  (combined exe `p13h32`, Windows + Linux).
- **Ghost freeze after a vehicle swap/edit — fixed (p13h50).** The long-standing
  intermittent "ghost stalled until someone resets it" bug is root-caused from a
  two-machine log pair: when a player **switches vehicle or changes their config**, the
  ghost's vehicle VM on every other machine is reloaded in place and silently loses all
  its sync flags — after which received positions pile up in a mailbox the fresh VM
  never polls. The ghost froze *permanently* (drifting hundreds of metres from its
  driver) until an unrelated settings change happened to re-push flags. Every vehicle
  VM now announces its (re)load and gets all flags re-pushed immediately. This also
  fixes a quiet own-car variant: after an edit, your own car reverted to a built-in
  100 Hz send rate (the relay-overload rate) until the next settings change.
- **Drift gauge / watchdog fixed for weapon-mod vehicles (p13h50).** Vehicles that fire
  node-based projectiles (turrets, tank guns) stretch their bounding box by hundreds of
  metres, which made the drift gauge read a perfectly-synced turret as "170 m off" and
  could make the self-heal *throw* a healthy ghost by that error (a visible warp). The
  gauge now measures against whichever anchor (body reference node or bounding-box
  centre) matches the received position — long vehicles keep their fix, weapon vehicles
  stop lying, genuinely frozen ghosts are still detected.
- **Ghosts no longer physics-sleep (p13h49, defense-in-depth).** A parked ghost could be
  put to sleep by the engine (its update loop stops, so it can't apply positions);
  remote vehicles now disable sleep the moment they're identified — the same engine API
  BeamNG's own walking mode uses.
- **Sender-clock robustness (p13h48).** The physics-rate send clock can no longer jump
  backwards after a game hitch (which made every other machine silently reject that
  car's positions — a remote-side ghost freeze); and a receiver now recovers from a
  sender whose clock restarted (vehicle Lua reload) instead of rejecting its packets
  until a manual reset. Also: the launcher's "no ping yet" sentinel no longer feeds a
  negative ping into the predictor's timing math.
- **Send-rate guidance: don't use 10 Hz for play.** 10 Hz packets arrive at exactly the
  predictor's 0.1 s timeout, so it regularly idles between packets and the ghost steps
  instead of gliding (confirmed in the same log). Run **30 Hz (the default) on every
  machine**; 10 Hz remains only for stock-parity testing.
- **Position sync — lower is better.** Default send rate is **30 Hz**; 100 Hz was
  removed because it oversubscribes the single-path relay with 2+ players and *degrades*
  tracking over a session. 30 Hz tracks smoother than stock's 10 Hz with no backlog.
- **Pure stock predictor + a narrowly-guarded watchdog.** The fork's earlier tracked-
  vehicle "stiffening" was removed — it fought the predictor (a skid-steer tank could
  spike tens of metres on the remote) — so every vehicle rides the stock predictor and a
  tank syncs the same as on stock. The self-heal watchdog stays, but **only** to recover a
  genuinely *stalled* ghost: it fires when fresh positions are arriving yet the ghost isn't
  moving, and only after a **sustained** stall (~1s) — brief between-apply freezes are left to
  the predictor to smooth out, so it can never snap a normally-moving car (even at high speed).
- **Freezes under heavy load are FPS hitches, not the network.** Pinned down with an opt-in
  per-vehicle apply-stall log: when a machine hitches for ~1s under a big mod set, its game
  engine stops applying received positions, so the remote ghosts it draws freeze until it
  catches up. The fix is **trimming the mod / vehicle / AI-traffic load** — and the overlay
  now says exactly that instead of blaming the relay.
- **Faster server relay.** The dedicated/embedded server finds a packet's sender with an
  **O(1)** id-indexed lookup and fans out over an immutable snapshot, instead of copying and
  scanning the whole client list on every packet — lower per-packet cost and more headroom
  as player count grows. *(in the combined exe since p13h31)*
- **Accurate remote weapon fire.** Gated/slow guns (howitzer/m242/50 cal) stream each
  real shot, so the remote cadence matches the source instead of free-running at the
  gun's max rate.
- **Client-side latest-wins receive drain.** On a frame hitch the client forwards only
  the newest position per vehicle from the backlog instead of replaying the stale ones.
- Removed the experimental "Low-GC predictor" (`fastPredict`): an audit found it correct
  but no faster under LuaJIT, so it was only a parallel code path to maintain — one
  predictor path now.
- Earlier in this line: a critical malformed-packet CPU-hang fix, broad broken-mod
  hardening, and overlay/GC polish.

## Install (combined host)

1. Put `BeamMP.zip` in your BeamNG `mods/` (or let the launcher mount it).
2. Run **`BeamMP-Combined.exe --combined`** (or use `start-server.bat`). Keep the window
   open — it's your server.
3. Other players use the normal BeamMP launcher and **Direct Connect** to your IP on
   port `30814`.

Full setup, build-from-source, and the dedicated-server option are in `README-LAN.md`.

## Tuning

- **Leave the send rate at 30** unless you have a specific reason — **lower is better**
  here (it never oversubscribes the relay). 60 is the ceiling, only worth it at a
  rock-steady 60 FPS on both machines.
- Keep the live **heavy-vehicle count low** and your **mod set trimmed** — many
  soft-body/large mods drag both machines' frame rate into hitches, which is the usual
  cause of big drift (and can even crash BeamNG's own engine), not the network.
- Internet point-to-point: see the remote/over-the-internet section in `LAN-TUNING.md`.

## Compatibility

Same protocol as the host's build — **everyone in a session should run the matching
`BeamMP.zip` *and* the matching combined/launcher exe.** Provided for Windows and Linux
(x86-64).

## Source & license (AGPL-3.0-or-later)

A fork of [BeamMP](https://beammp.com) — all credit to the upstream BeamMP team; this fork only
changes the items above. Under **AGPL-3.0**, the complete corresponding source for these binaries
is published (branch `lan`, tag `lan-release-p13h56`):

- **Mod + client Lua** — https://github.com/IrPgFKS0/BeamMP
- **Launcher / combined host** — https://github.com/IrPgFKS0/BeamMP-Launcher
- **Dedicated server** — https://github.com/IrPgFKS0/BeamMP-Server
