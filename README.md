# Digital Delta: Data Clash — Godot (promoted port build)

Promoted 2026-12-23 at Gabriel's word from `godot-port/candidate`
(Unity DigitalDelta content ported to Godot 4.8). Previous shipped build
backed up as `godot-digital-delta-fight-prePortPromote-20261223-1144`
(+ matching .zip). Not published.

Contents: 25-fighter roster, 10 arenas, 11 weapons (Simon fist fighter, no staff), Story ladder (Erica/Jeremy vs Milky→Pink→Damon→Nefarious→MaliceKing, Enter advances) / Versus (25x25) select, HP + DATA gauge HUD, combo counter,
Delta Wave special (30 DATA, 2s cooldown), Chronos ult (100 DATA), pattern-reading
AI (block/dodge chance grows per attack seen, dodges/jumps specials,
jump-ins, whiff punish, baiting; --cpu-vs-cpu --seed=N runs both sides),
F9 dummy toggle, rounds/timer.
BGM instrumentals only: menu = Delta Glow instrumental, arena = Bought
The Grave instrumental (N mute, also mutes SFX/ambience). Fresh Flow tracks later.
SFX: 173 wired sounds from Gabriel's Creamy Chronicles + Rich Integrity
generated libraries (trimmed/normalized) — per-fighter swing/hit/special/ult
for all 25 fighters (100), hit/block/dodge/hurt/whiff pools, footsteps by
arena surface, combo/DATA/low-HP/timer cues, round/KO/win/lose/draw/perfect/
story stingers, UI sounds, and a looping ambience bed per arena (10).
All 25 fighters carry unique Meshy animation sets (556 animations total,
promoted 2026-12-24): Erica 30, Gina 19, Milky 13, heroes/villains/
squad/family/variants unique idles, chains and reactions. Thema board tracks her feet
with a proper deck/trucks/wheels model.

Run: godot --path .
Test: godot --path . -- --test   (111 PASS / 0 FAIL)
Animation timing (2026-12-28): one-shot clips (~3 s Meshy, Erica combo
6.93 s) play at speed_scale = clip_length / move lock (cap 6x, lock
stretches when the cap binds) so full clips play instead of the first
8-20%; repeated clips force-restart; walk/run speed-matched to move
speed; winner plays a finisher win pose then idle; per-clip grounding
offsets ease instead of popping; web preload warms only the selected
matchup (single-thread export froze warming all 25 fighters).
Controls: 1 Story / 2 Versus / 3 toggle 2P, Q/E cycle P1, Z/X cycle CPU,
[ ] arena, Enter start/next rival, A/D move, Shift run, Space hop,
J light chain, K heavy, L Delta Wave, U ult, C dodge, B block hold,
P pause, N music mute, V cycle arena, F9 AI dummy, R restart, Esc back (works after match).
Gamepad + touch buttons supported. 2P: arrows move, , light . heavy / special M ult, Down block.

Known limits: Unity-cast fingers are fused paddles (no finger wrap on
weapons); Gina ponytail/jiggle/face unanimated; root travel baked in
Meshy clips (XZ stripped at runtime, some foot slide); no voices;
no export templates (.exe/.apk) in this env.

## Assets (not in GitHub repo)
Code-only repo: download `assets/` per ASSETS.md (Cloudflare R2
manifest: https://pub-5dd541f9efed4aa7b146de102b1627df.r2.dev/manifest.json)
into the project root, then import once:
`godot --headless --import --path .`
Verify: `godot --headless --path . -s scripts/asset_check.gd`
(47 GLBs) and `godot --headless --path . -s scripts/port_test.gd`.
Missing assets print a clear MISSING ASSET message with the path.

Accessibility (2026-12-26): spoken menus + TTS announcements (web:
speechSynthesis + aria-live via window.ddAnnounce, queued until first
tap/key; desktop: DisplayServer TTS). Select screen speaks matchup and
controls, every pick/mode/arena, button focus; fight speaks round start,
specials/ults, incoming-special warning, combo milestones, HP thresholds
(75/50/25), low HP, DATA ready/ult ready, 10s timer, KO/win/draw/story.
T toggles speech, H reads status (health/data/opponent distance+side/
round/score/time) or select summary. N mute keeps speech on.
