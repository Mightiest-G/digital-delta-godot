# Digital Delta: Data Clash — Godot

Godot 4.8 fighting game code for **digital Delta** by Gabriel Wright.
Promoted port build (2026-12-23): Unity DigitalDelta content ported to Godot.

Contents in code: 25-fighter roster, 10 arenas, 12 weapons,
Story (Erica/Jeremy vs Milky) / Versus (25x25) select, HP + DATA
gauge HUD, combo counter, Delta Wave special (30 DATA), Chronos ult
(100 DATA), Unity Think AI (approach/strafe/juggle, F9 dummy toggle),
rounds/timer. Jeremy/Gina/Thema/Nate carry dedicated Meshy
video-to-motion move sets; other Unity fighters share a 16-clip
animation bank with per-family move chains. Thema's board tracks her
feet. Test suite: 57 PASS / 0 FAIL at promotion.

## Assets are NOT in this repo

This repository is **code only**. The 3D models, textures, and other
binary assets (~237 MB, 113 files) are deliberately excluded — see
[ASSETS.md](ASSETS.md) for the full manifest and expected layout.
Assets live outside GitHub (local project / Cloudflare archive).
To run the game, place the asset files under `assets/` matching the
paths in ASSETS.md, then:

    godot --path .
    godot --path . -- --test

## Controls

1 Story / 2 Versus, Enter start, A/D or arrows move, Shift run,
Space hop, J light chain, K heavy, L Delta Wave, U ult, C dodge,
B block hold, V cycle arena, F9 AI dummy, R restart, Esc back.

## Known limits

Shared-bank fighters read samey; Unity-cast fingers are fused paddles
(no finger wrap on weapons); Gina ponytail/jiggle/face unanimated;
root travel baked in Meshy clips (XZ stripped at runtime, some foot
slide); no audio, no flight, Story is one matchup not chapters.
