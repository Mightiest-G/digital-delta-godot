# Digital Delta: Data Clash — Godot (promoted port build)

Promoted 2026-12-23 at Gabriel's word from `godot-port/candidate`
(Unity DigitalDelta content ported to Godot 4.8). Previous shipped build
backed up as `godot-digital-delta-fight-prePortPromote-20261223-1144`
(+ matching .zip). Not published.

Contents: 25-fighter roster, 10 arenas, 11 weapons (Erica skinned energy blade, Gina/GinaPurple procedural gladius, Jeremy boombox, Thema/ThemaBase boards, Nate gun, Ramon mouse+tablet, Lyon sword, Pink chain, Gordan gloves, Malice blade; Simon fist fighter, no staff), Story ladder (Erica/Jeremy vs Milky→Pink→Damon→Nefarious→MaliceKing, Enter advances) / Versus (25x25) select, HP + DATA gauge HUD, combo counter,
Delta Wave special (30 DATA, 3.0s cooldown), per-fighter named ult (100 DATA,
startup frames, blockable/dodgeable, half refund on whiff), pattern-reading
AI (block/dodge chance grows per attack seen, dodges/jumps/crouches specials,
jump-ins, whiff punish, baiting, throws vs blockers; story ladder ramps AI
level 0-4 Milky->MaliceKing; --cpu-vs-cpu --seed=N runs both sides),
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
Test: xvfb-run -a godot --path . -- --test   (round 15, 2026-12-30: 247 PASS, see below)
Do NOT use --headless for the suite: round-9 pixel checks read the
viewport image, which the headless dummy driver never renders (black/
empty frame = false failures). xvfb gives a real GL framebuffer.
Round 15 (2026-12-30, Gabriel loop fifteenth fix): speech/aria
truth — speech off is silent (no spoken-log entry, stale pending
line cleared, never speaks late after toggle), focus and press
announce the same line ("Player 1 Erica") so dedupe makes it one
announcement instead of two; web bridge dedupes identical lines,
flushes its queue on utterance error, and the loader progress is
aria-live=off (percent chatter) with a truthful first-visit MB
figure computed from the actual brotli wire sizes. Portrait tap
targets: select portraits are 164x164 buttons (tap = next
fighter/opponent, spoken on focus) over the 162x38 roster grid.
Real pixel assertions (not constants): Erica warm face + blade
clear of head crop + green blade at grip hand, Gina blonde/warm
face + black gi/white belt, Chronos silver + rendered height,
Jeremy brown face + boombox hand distance (hang -0.63 -> -0.48,
0.476m -> 0.326m from hand, speakers to camera; left-hand mount
hid speakers and was rejected by render). Gina blonde rule
tightened face_w<0.35 -> <0.15 (less gold on face patches).
Hands v53 still unpromoted. Split packs implemented (Gabriel
better-route add-on): base download is select/portraits/audio/
weapons/procedural Burger Bell only; 25 fighter + 9 arena .pck
packs stream on select via packs/manifest.json (hash-named
immutable, brotli, SW dd-packs cache + user:// copy, spoken +
visual progress, START retries a failed pack, picks stay
changeable). Hair alpha trim thins Erica fringe (strand discard)
so eyes/face read; left-hand SkeletonIK3D onto the tsuka at 0.65
influence (arm placement only, fingers unchanged, v53 still
unpromoted). TTS/aria split: speechSynthesis primary, aria-live
only when synthesis unavailable or ?aria=1 — no double announce.
test-log.txt replaced: the old port-test log named SimonStaff /
Mali Cavern and no longer described the game.
Round 14 (2026-12-30, Gabriel loop fourteenth fix): Erica face yaw
-1.08 -> -1.35 (yaw sweep: face/chest + tsuka hand to camera, blade
clear in combo frames; hands v53 still unpromoted), face-weight shader
channel so Gina's blonde rule no longer paints her face gold — warm
brown face, solid white belt, black gi, cuffs are gi cloth; Gina yaw
-0.75 (idle stance turned her face away), Jeremy yaw 0.55 + boombox
axis trial (pure -Y hang at waist, speakers to camera, clear of face).
Touch utility balance: BACK/MUTE/PAUSE/RESTART small 80x52 visuals in
the top row, hit rects still inflated to >=96x72, fight cluster more
translucent (0.36) and dropped 16px. DATA labels inset/larger, name
row clear; Burger menu boards taller, bottom line clear of the edge.
SimonStaff remnants removed (files, ASSETS manifest, export filter;
11 weapons truthful). Loader states first-visit ~120 MB / repeat
cached; brotli q11 wire. Per-fighter pack splitting still deferred
(same loader-rewrite route as round 13); COOP/COEP/CSP still not
settable per-object on the r2.dev host (needs Worker/custom domain).
Round 13 (2026-12-30, Gabriel loop thirteenth fix): Cronos wireframe
cage FIXED in the mesh, no regen/credits — the cage was flat hologram
panel shells (head/shoulder/hip) plus the runtime shard filter
punching holes in them; panels removed from Chronos.glb by shell
analysis (50,000 -> 40,187 tris), weights smoothed, runtime filter
deleted, material solid silver (metallic 0.15). Erica hair mass warm
brown all over (side/back hair past the head bone lifted), face/grip
evidence close-ups in fix-round13 folder (hands v53 still unpromoted).
Gina blonde hair forced (was white/grey + black ponytail), warm-brown
skin base, belt band narrowed; Jeremy boombox smaller/lower, clear of
his face. HUD DATA label on a dark pill clear of bar/name, 30/100
ticks labelled (68 tick gone); Burger Bell menu lines all inside the
boards. Touch clusters translucent (fighters read through corners),
utility row below HUD names, targets/multitouch unchanged. Arena
renamed Mali Cavern -> Malice Cavern everywhere user-visible (Mali =
dark-data foes, short for malice, not a place; internal id MaliCavern
stable for saves/assets). Tautology tests replaced with real
assertions (Gina shader mode, key-edge consumption). First load:
brotli wire for pck/wasm/js (measured ~2.4MB under gzip9); per-fighter
pack splitting still deferred — feasible route is --export-pack per
fighter/arena + HTTPRequest + load_resource_pack with user:// cache
and spoken progress, a loader rewrite that needs its own round with
offline/SW regression tests; repeat visits stay SW-cached. Headers:
versioned immutable 1y, html/sw no-cache, charset content types;
X-Content-Type-Options/CSP cannot be set per-object on R2 (needs a
Worker/transform rule on a custom domain, r2.dev has none).
Round 12 (2026-12-29, Gabriel loop twelfth fix): canon corrections —
Gina BLACK gi base (bone-weighted shader mode 3: non-skin/non-head
pale cloth darkened to black, white belt band kept; GinaPurple
purple data gi untouched) + black-gi portrait cropped from the
corrected consistency sheet; Cronos/Chronos 8 ft humanoid robot
(roster 2.44 m, display scale 2.34, silver tint, gold ring removed,
camera pulls back when he fights; portrait = corrected sheet, was
tripod TV; pose wireframe cage is skin-weight stretch — measured
rest tris clean, model/rig regen is the real fix, eye remaining);
Simon silver-black (tint 1.55->1.34 so strap/chain stops blowing
to bright silver, no staff) + silver portrait from sheet; Erica
warm/golden design kept, face yaw -1.08 (face reads 3/4, hair mass
lifted warm brown; grip evidence crop in fix-round12 folder, hands
v53 still unpromoted — Gabriel eye), Erica portrait from sheet
(face visible, light bg like roster); Jeremy brown kept, boombox
hangs below guard hand with speakers to camera + material lift
(was black lump at face). DATA bars labelled with 30/68/100 ticks,
fill green at special-ready, gold at ult-ready. Burger Bell menu
boards raised to y2.82 clear of fighter heads, all lines inside
the board. Touch: 96x72 targets (was 88x62 = 55x39 CSS px on an
800px phone) + true multitouch tracking per finger index in
_input (hold LEFT + tap LIGHT both register; slide re-targets;
Buttons visual-only). Web shell: WebGL context-loss recovery
(truthful overlay, one auto-reload with loop guard, Retry after),
persistent-storage request; SW quota evicts old dd-* caches before
giving up on caching the new build, Range cache-miss forwards the
range to origin (no whole-pck blob), cache-put failures surface
the low-storage note. Ult truth: 100 DATA, 30 dmg, facing+height
gate, half refund on whiff/dodge, ~1-2 per match (round 3/4
economy); special 30 DATA. First load: still one ~116MB pck
(~113MB gzip wire with wasm). Split/stream assessed, NOT done:
per-fighter resource packs (22 fighter + 9 arena packs via
--export-pack + HTTPRequest + load_resource_pack with progress/
speech + user:// cache) is the feasible route but a loader
rewrite with real regression risk; deferred as its own round
rather than rushed into a fix pass. Repeat visits are SW-cached.
Round 11 (2026-12-29): duplicate REMATCH gone (NEXT only on a story
win as NEXT RIVAL; versus/loss centres REMATCH+SELECT); touch set
dark-backed white-on-black with green edge at 96% (was 45% grey,
unreadable on bright arenas) and the fight cluster + PAUSE/RESTART
hide at match end (speech/help/back/mute stay). SW: navigate
non-OK (500/404) falls back to the cached shell like a network
throw; Range slices via Blob.slice (no whole-pck arrayBuffer copy);
complete() skips the index.png splash pixel. Pixel checks average
5x5 and an empty frame fails loud (no silent skip). Erica: hair
lifted warm dark-brown on head-weighted near-black texels (black
blob hid face/torso), skin golden base up, dress/boots green
saturated + roughness floor (pale wash blob). Simon silver-black
canon lift (neutral 1.55, matte; was near-black blue). Portraits:
one framed panel both sides, Erica pure-black plate lifted to
charcoal-green studio (flood-to-light ate her hair, reverted),
Milky/JeremyData/MaliceKing lifted; all 25 in one luminance band.
Web v-6efae0541504.
Round 10 (2026-12-29): persistence -- story stage/cleared, mode, picks,
arena, 2P, mute, speech and touch-pin save to user:// on every change
and reload at boot (CLI args override; scripted/test modes never touch
the player's save; tampered values clamped/ignored). SW: Range requests
answered as 206 slices from the full body (partials never cached),
quota decided BEFORE the big fetch with a low-storage note to the page,
updateViaCache none; speech bridge no longer cancels queued lines and
stale pending lines expire. Touch speech/help live while paused and at
match end, hiding touch clears stuck holds; all 25 roster buttons
verified on-screen; Simon ~6 ft (1.83 m, scale 1.87, gorilla, no
staff); Thema pale-gold trim excluded from skin gate (b > 0.48r);
Jeremy boombox hand-sized (0.72 m); Oak dirt path covers the floor
seam, benches have legs/shadows, bins out of the fight lane. Web v-51af160fb116.
Round 8 (2026-12-29): skin shader carries full PBR (emission/metallic-/
roughness-/AO textures with channels, normal scale, UV1/UV2 transforms,
smooth bone-weight blend); Thema gold arm armor excluded by colour +
metallic gate; boneless/bone-array-less surfaces keep their material (no
white recolour), no-surface meshes skipped; blob shadow sized per fighter,
shrinks+fades with jump height, floor-locked; Burger planters moved outside
the fight lane (occlusion test); input edges snapshotted once per physics
frame (held-button refire fixed, keyboard + pad); P2 buffer/run/select/end
parity. Web service worker: cache puts waitUntil, quota uses decoded sizes,
old cache kept until the new set is fully cached (offline falls back to the
old shell rather than a half-cached mix).
Round 6 (2026-12-28): versioned immutable web deploy (web/v-<hash>/, 1y cache + service worker; repeat visits no longer re-download ~125MB), hidden BurgerBell GLB excluded from web pack, Erica/Gina warm/golden-brown + Thema brown face/arms via bone-weighted skin shader (gi/dress/gold armor untouched), Burger menu boards labelled on posts + contact shadows + foreground parking bays, select opaque bg/hint fit, rounds pill off roofline, help backing. Live pck sha256 4d9e71ad, version v-17161e825c8d.
Animation timing (2026-12-28): one-shot clips (~3 s Meshy, Erica combo
6.93 s) play a windowed strike portion at capped speed (3.4x, seek past
wind-up) inside snappy locks (light 0.45-0.68 s); repeated clips
force-restart; walk/run speed-matched; winner win pose; per-clip
grounding from skinned-mesh probe; web preload warms only the selected
matchup. Playtest fix pass (2026-12-28): real pause (tree freeze),
full touch controls + match-end NEXT, input flush/buffer, story ladder
reset after clear, AI chain continuation + immediate block reads +
strike startup frames, per-fighter HP/speed/damage/reach stats, pushbox,
double-KO draw, ult facing/half-refund, speech throttle, Gina gladius
mount, Thema skin-tone vertex tint, Simon baked staff removed from mesh,
web package 225.8->199.0 MB with cache headers on payloads.
Controls: 1 Story / 2 Versus / 3 toggle 2P, Q/E cycle P1, Z/X cycle CPU,
[ ] arena, Enter start/next rival, A/D move (facing tracks foe), Shift run,
Space jump, J light chain, K heavy, L Delta Wave, U ult, C dodge, B block hold,
S crouch (ducks specials), F throw (beats block),
P pause, N music mute, V cycle arena, F9 AI dummy, R restart, Esc back (works after match).
Round intro holds fighters/timer, then FIGHT. Block chip is 5% and cannot KO.
Gamepad: stick/dpad move, X light, Y heavy, B dodge, A jump, LB block,
RB special, LT ult, RT run, right-stick throw, dpad-down crouch
(edge-triggered, one snapshot per physics frame so held buttons in an
elif chain cannot refire).
Touch buttons auto-hide on desktop/keyboard, show on first touch, pin via
select-screen TOUCH button; touch set includes run/crouch/throw/speech/help.
Select screen has character-art portraits, bigger buttons, 2P/speech/help/touch row.
2P: arrows move, Up jump, ' dodge, Right-Shift run, , light . heavy / special M ult,
0 throw, ; crouch, Down block. P1 run is Left-Shift (pad RT either side).
P2 taps buffer during a swing like P1; no air block/crouch. Gamepad select:
pad 1 dpad/stick picks P1 + opponent, pad 2 left/right picks its own fighter,
either pad LB/RB arena, A/Start fight, Y 2P, X story/versus; either pad also
pauses (Start), backs out (Back), and at match end A advances / X rematches /
B selects.

Round 5 (2026-12-28 fifth playtest): web package cut by excluding duplicate
external textures (GLBs embed their own) and disabling LOD/shadow-mesh
generation — pck 184->118 MB raw (~166->115 MB gzipped), total first load
~175->~125 MB; loading overlay shows percent/MB with stall/failure retry.
Burger Bell GLB (black shard, sliced facade, cropped sign) replaced by a
solid procedural facade with in-frame sign; arena floors run past the frame
bottom with court lines; bottom help fits 1280x720. Gina gladius is now a
true short sword (~0.6 m) with warm-brown tint; Thema gold sheen over brown
face/hands; portraits share one light background (Erica sparkle removed,
Simon tail removed, MaliceKing standing); select subtitle/arena labels
simplified. MaliceKing throne sculpt mitigated (smaller, standing idle) —
model regen still flagged for Gabriel, no credits spent.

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
(46 GLBs) and `godot --headless --path . -s scripts/port_test.gd`.
Missing assets print a clear MISSING ASSET message with the path.

Accessibility (2026-12-26): spoken menus + TTS announcements (web:
speechSynthesis + aria-live via window.ddAnnounce, queued until first
tap/key; desktop: DisplayServer TTS). Select screen speaks matchup and
controls, every pick/mode/arena, button focus; fight speaks round start,
specials/ults, incoming-special warning, combo milestones, HP thresholds
(75/50/25), low HP, DATA ready/ult ready, 10s timer, KO/win/draw/story.
T toggles speech, H reads status (health/data/opponent distance+side/
round/score/time) or select summary. N mute keeps speech on.

Second playtest fix pass (2026-12-28 evening, Gabriel "Fix all errors"):
AI special stall fixed (gate was 30 DATA vs 40 cost), flaky whiff-punish
test fixed, desktop TTS silent without voices, ObjectDB exit leaks cleaned.
Balance: HP x1.55 (rounds ~15s -> longer, timer matters), DATA gain up
(light 6/heavy 9/taken 3/whiff 2 + 0.35/s trickle), AI saves for ult past
85 DATA, ult 20 dmg with startup. Defense: queued pattern-read plans,
smaller hit spheres/shorter lunges (real whiffs), mistimed AI swings,
jump clears waves, crouch ducks waves, throw beats block, equal dodge,
combo counter both sides, CPU bars drain toward center. Visual: 3/4 facing
yaw, Erica warm tint, Thema gold sheen, Simon standing guard idle, guard
poses + guard bubble, bigger Gina gladius + Jeremy boombox, arena
foreground cull/backdrops/indoor backgrounds, Briefing exposure down.
Web: Erica/Gina/Milky textures capped 1024 (first load ~186MB -> ~176MB wire;
still one big pck, split/lazy-load is future work), payload cache headers
shortened (html/js/wasm no-cache, pck 5 min) so returning players get fresh builds.
CPU evidence: Thema vs Gina seed3 97.6s/3 rounds, specials fired 4/4 attempts
(no stall), 10 ults; Erica vs Simon 112.2s, hit rate ~71%; story Erica CPU
beat Milky 2-0, lost MaliceKing 0-2 (ramp works).

Third playtest fix pass (2026-12-28 evening, Gabriel "Fix all errors"):
DATA economy rebalanced (light 3/heavy 5/taken 2/whiff 0.5/trickle 0.15,
special 30 DATA, AI spends specials readily and saves past 68, ult whiff
refund 25, blocked hits farm quarter DATA + guard-break after 6 quick
blocks): CPU batch ults 2/match versus (was avg 5.9), specials 2-6/match,
speech 15-22 lines/match (was 40-52), heavy share ~20% (was ~50%).
Arena foreground cutaway shader clips merged arena meshes camera-side of
the fight plane in all 10 arenas (Classroom desks no longer hide fighters),
camera pulled back per arena, ground slab behind fight plane. Simon idle =
standing-guard window of Block, pingpong-looped; strap repainted to fur.
Erica face yaw corrected (model faces +X; was back/hair to camera) and
legs repainted warm golden brown by bone-masked texture edit (outfit/
katana untouched); Thema face/arms brown skin vs gold armor, ThemaBase no
longer gold-tinted; Gina gladius shrunk; MaliceKing seated lower.
Portraits: two-panel sheets cropped to single character, Simon staff
painted out. Input: 2P throw 0 (was N = P1 mute), Left/Right Shift split,
gamepad select navigation, held jump no longer auto-rejumps, desktop help
line always visible. Throw has 0.22 s startup, Milky taunt rare/out-of-
range, facing resets at round start, single fight_start SFX, seeded
CPU-vs-CPU runs deterministic (physics-frame combat timing + separate FX
RNG, verified identical repeat), exit leaks/TTS synth error cleaned.
Story mid-ladder softened: brain levels 0,1,1,3,3; Damon/MaliceKing
stats trimmed. CPU evidence: Erica/Simon s1 66.1 s 0-2, 2 ults/4 specials,
identical on repeat; Thema/Gina s3 2-0, 2 ults/4 specials; story Erica
beat Milky 2-0, lost Damon/MaliceKing 0-2 (bosses still walls for CPU).

Fourth playtest fix pass (2026-12-28 evening, Gabriel "Fix all errors"):
Pad/touch dead-ends closed: pad Start pause / Back select / dpad-up
speech / L-stick mute in-fight, pause-menu X restart B back Y speech
LB mute, match-end A next X rematch B select plus on-screen NEXT /
REMATCH / SELECT buttons; touch BACK/MUTE added, touch set shrunk to
88x62 at 45% in edge clusters, select targets enlarged (38px rows).
Balance: HP scale 1.55->1.22 (CPU matches 46-82 s, was avg 83), ult
20->30 dmg, Erica chain 18.5->27.5 total + dmg 1.08, Pink/Nefarious
trimmed, Nefarious brain 3->2, DATA gain up so ults stay ~1-2/match
(story CPU: Nefarious 2-0 win, Pink close 1-2). Mechanics: ult/throw
facing+height checks, no air throws, crouch ducks lower (0.62) and
takes 20% less (was +15%), mid-air jump tap no longer queues a
rejump, input buffer outlives the swing, N mute works in 2P, speech
plain whole numbers, legacy block/hit/special SFX wired, SFX pool
16->32 round-robin steal, exit cleanup frees HUD/select/camera.
Visual: camera closer/lower + floor-foreground clip (bottom slab),
solid set dressing in all 10 arenas (Burger counter/menus/stools,
Warehouse crates/shelves/data strips, Classroom solid desks +
blackboard, crystals/pillars/hedges/benches/planters), Malice Cavern floor
exposure pulled down, Erica/EricaCombat portrait legs repainted warm
golden brown, Gina white gi (SUPERSEDED round 12: canon is BLACK gi base / purple data, Gabriel Dec 29 book line 135),
Erica face yaw further toward camera, Simon bigger + upright idle
window + green headband, Gina gladius enlarged/raised, MaliceKing
standing Hit1 idle + raised/bigger throne sculpt, apes differentiated
(Milky warm + cream cuffs, Simon blue-grey + headband, Mobius violet
+ shoulder orbs, scale ladder), Oscur scaled up, Chronos shard
triangles filtered + gold clock ring (ring REMOVED round 12: Cronos is an 8ft silver humanoid robot, book line 376).
