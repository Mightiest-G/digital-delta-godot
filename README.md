# Digital Delta: Data Clash — Godot (promoted port build)

Promoted 2026-12-23 at Gabriel's word from `godot-port/candidate`
(Unity DigitalDelta content ported to Godot 4.8). Previous shipped build
backed up as `godot-digital-delta-fight-prePortPromote-20261223-1144`
(+ matching .zip). Not published.

Contents: 25-fighter roster, 10 arenas, 11 weapons (Simon fist fighter, no staff), Story ladder (Erica/Jeremy vs Milky→Pink→Damon→Nefarious→MaliceKing, Enter advances) / Versus (25x25) select, HP + DATA gauge HUD, combo counter,
Delta Wave special (30 DATA), Chronos ult (100 DATA), Unity Think AI
(approach/strafe/juggle, F9 dummy toggle), rounds/timer.
All 25 fighters carry unique Meshy animation sets (556 animations total,
promoted 2026-12-24): Erica 30, Gina 19, Milky 13, heroes/villains/
squad/family/variants unique idles, chains and reactions. Thema board tracks her feet
with a proper deck/trucks/wheels model.

Run: godot --path .
Test: godot --path . -- --test   (see test-log; 75+ PASS / 0 FAIL)
Controls: 1 Story / 2 Versus / 3 toggle 2P, Q/E cycle P1, Z/X cycle CPU,
[ ] arena, Enter start/next rival, A/D move, Shift run, Space hop,
J light chain, K heavy, L Delta Wave, U ult, C dodge, B block hold,
P pause, V cycle arena, F9 AI dummy, R restart, Esc back (works after match).
Gamepad + touch buttons supported. 2P: arrows move, , light . heavy / special M ult, Down block.

Known limits: Unity-cast fingers are fused paddles (no finger wrap on
weapons); Gina ponytail/jiggle/face unanimated; root travel baked in
Meshy clips (XZ stripped at runtime, some foot slide); procedural SFX
only (no music/voices); no export templates (.exe/.apk) in this env.

## Assets (not in GitHub repo)
Code-only repo: download `assets/` per ASSETS.md (Cloudflare R2
manifest: https://pub-5dd541f9efed4aa7b146de102b1627df.r2.dev/manifest.json)
into the project root, then import once:
`godot --headless --import --path .`
Verify: `godot --headless --path . -s scripts/asset_check.gd`
(47 GLBs) and `godot --headless --path . -s scripts/port_test.gd`.
Missing assets print a clear MISSING ASSET message with the path.
