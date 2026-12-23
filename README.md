# Digital Delta: Data Clash — Godot (promoted port build)

Promoted 2026-12-23 at Gabriel's word from `godot-port/candidate`
(Unity DigitalDelta content ported to Godot 4.8). Previous shipped build
backed up as `godot-digital-delta-fight-prePortPromote-20261223-1144`
(+ matching .zip). Not published.

Contents: 25-fighter roster, 10 arenas, 12 weapons, Story (Erica/Jeremy
vs Milky) / Versus (25x25) select, HP + DATA gauge HUD, combo counter,
Delta Wave special (30 DATA), Chronos ult (100 DATA), Unity Think AI
(approach/strafe/juggle, F9 dummy toggle), rounds/timer.
Erica = v12 file of record (29 animations, sha256 3ecfc775...);
Gina final candidate (96 bones, 18 animations incl. 6 Meshy
video-to-motion moves); Milky monster v2 (27 bones, 6 animations).
Jeremy/Gina/Thema/Nate carry dedicated Meshy video-to-motion move sets
(24 clips + 4 fix clips); other Unity fighters share the EricaAnims
16-clip bank with per-family move chains. Thema board tracks her feet
with a proper deck/trucks/wheels model.

Run: godot --path .
Test: godot --path . -- --test   (69 PASS / 0 FAIL)
Controls: 1 Story / 2 Versus, Enter start, A/D or arrows move,
Shift run, Space hop, J light chain, K heavy, L Delta Wave,
U ult, C dodge, B block hold, V cycle arena, F9 AI dummy,
R restart, Esc back.

Known limits: shared-bank fighters read samey; Unity-cast fingers are
fused paddles (no finger wrap on weapons); Gina ponytail/jiggle/face
unanimated; root travel baked in Meshy clips (XZ stripped at runtime,
some foot slide); no audio, no flight, Story is one matchup not
chapters; no export templates (.exe/.apk) in this env.

## Assets (not in GitHub repo)
Code-only repo: download `assets/` per ASSETS.md (Cloudflare R2
manifest: https://pub-5dd541f9efed4aa7b146de102b1627df.r2.dev/manifest.json)
into the project root, then import once:
`godot --headless --import --path .`
Verify: `godot --headless --path . -s scripts/asset_check.gd`
(47 GLBs) and `godot --headless --path . -s scripts/port_test.gd`.
Missing assets print a clear MISSING ASSET message with the path.
