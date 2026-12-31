extends Node3D
## Digital Delta — Godot port candidate (Unity content port, phase 2).
## Phase 2: per-fighter combo chains (Jeremy void / Gina gladius / Thema
## skate / Nate gamma 6-step Unity controllers), FighterMoves families for
## the rest, per-weapon orientation fit, per-arena camera framing.
## 25 roster, 10 arenas, 11 weapons, Story/Versus select, DATA gauge HUD,
## Area3D hit/hurt volumes (Unity HitCombat), AI Think (Unity FightMatch),
## rounds/timer/block kept from shipped Godot (ahead of Unity).
## SHIPPED build. Unique animations for all 25 fighters (promoted 2026-12-24).
const BOUND_X := 8.0
const WALK_SPEED := 3.0
const RUN_SPEED := 6.5
const TURN_CAP := deg_to_rad(720.0)
const FACE_YAW := 0.95  # port cast faces +Z: 54 deg toward foe, face still reads 3/4
const HP_SCALE := 1.22  # round 4: matches averaged 83 s (48-141); target ~45-75 s
# Round-3 rebalance: gauge filled in ~15 s and AI hoarded past 85, giving
# 53 ults / 9 matches (avg 5.9) and rare specials. Slower gain + cheaper
# special (30) + AI spends specials readily = ~1-2 ults per match total,
# specials regular. Blocked hits gain a quarter (no block-farming).
const DATA_GAIN_LIGHT := 3.8  # round 4: shorter matches starved ults (0/match)
const DATA_GAIN_HEAVY := 6.2
const DATA_GAIN_TAKEN := 2.6
const DATA_GAIN_WHIFF := 0.5
const DATA_TRICKLE := 0.22  # per second, both fighters
const ULT_DMG := 30.0  # round 4: 20 vs 136-183 HP felt like a jab
const ULT_NAMES := {"Erica":"Delta Execution","EricaCombat":"Delta Execution",
 "Jeremy":"Void Howl","JeremyData":"Blue Screen Howl","Gina":"Neck Chop Finish",
 "GinaPurple":"Violet Finish","Thema":"Comet Slam","ThemaBase":"Foundation Slam",
 "Nate":"Magma Upper","NateBase":"Eruption Upper","Milky":"Custard Catastrophe",
 "Ramon":"System Crash","Lyon":"Absolute Zero Thrust","Pink":"Pink Barrage",
 "Damon":"Basilisk Stare","Mobius":"Mobius Bloom","Nefarious":"Nefarious Howl",
 "Simon":"Ground Slam","Gordan":"Knockout Upper","Eric":"Big Brother Finish",
 "Monica":"Because I Said So Slam","Natrena":"Overcharge Burst","Oscur":"Venom Drop",
 "Chronos":"Time Stop Slam","MaliceKing":"King's Execution"}
# id, label, height_m (Unity Roster.cs), weapon, story_lead
const ROSTER := [
 ["Erica","Erica",1.65,"",true],["EricaCombat","Erica Combat",1.65,"EricaSword",false],
 ["Jeremy","Jeremy",1.78,"JeremyBoombox",true],["Gina","Gina",1.62,"",false],
 ["GinaPurple","Gina Purple",1.62,"",false],["Thema","Thema",1.64,"ThemaBoard",false],
 ["Nate","Nate",1.88,"NateGun",false],["Milky","Milky",1.35,"",false],
 ["Ramon","Ramon",1.78,"RamonTablet",false],["Lyon","Lyon",1.80,"LyonSword",false],
 ["Pink","Pink",1.68,"PinkChain",false],["Damon","Damon",1.82,"",false],
 ["Mobius","Mobius",1.85,"",false],["Nefarious","Nefarious",1.83,"",false],
 ["Simon","Simon",1.83,"",false],["Gordan","Gordan",1.84,"GordanGloves",false],  # Simon ~6ft gorilla, no staff
 ["Eric","Eric",1.70,"",false],["Monica","Monica",1.70,"",false],
 ["Natrena","Natrena",1.72,"",false],["Oscur","Oscur",1.60,"",false],
 ["Chronos","Chronos",2.44,"",false],["MaliceKing","Malice King",1.90,"MaliceBlade",false],  # Cronos: 8 ft humanoid robot (canon Dec 29)
 ["JeremyData","Jeremy Data",1.78,"JeremyBoombox",false],
 ["ThemaBase","Thema Base",1.64,"ThemaYellowBoard",false],
 ["NateBase","Nate Base",1.88,"NateGun",false]]
const ARENAS := [
 ["SuburbanStreet","Suburban Street"],["Classroom2B","Classroom 2-B"],
 ["OakTreePark","Oak Tree Park"],["DigitalWarehouse","Digital Warehouse"],
 ["BurgerBell","Burger Bell"],["SchoolCourtyard","School Courtyard"],
 ["RoarHandDojo","Roar Hand Dojo"],["MaliCavern","Malice Cavern"],  # round 13: Mali = dark-data foes (malice), not a place; id stable for saves/assets
 ["EclipseSky","Eclipse Sky Arena"],["BriefingRoom","HQ Briefing Room"]]
const WEAPONS := ["EricaSword","JeremyBoombox","ThemaBoard","ThemaYellowBoard",
 "NateGun","RamonMouse","RamonTablet","LyonSword","PinkChain",
 "GordanGloves","MaliceBlade"]
# Per-arena camera framing (Unity FrameMeshArena/FitArenaScale port):
# dist_mul, cam_height, look_y, fov, bound_x, arena_center_z. Tall/huge arenas pull back+up.
const ARENA_CAM := {
 "SuburbanStreet":[1.18,1.85,1.45,62.0,8.5,-2.0],"Classroom2B":[1.18,2.25,1.35,58.0,7.0,-5.0],
 "OakTreePark":[1.15,1.9,1.5,62.0,8.5,-2.0],"DigitalWarehouse":[1.28,2.0,1.5,64.0,8.5,-7.0],
 "BurgerBell":[1.30,2.0,1.35,60.0,8.0,-9.0],"SchoolCourtyard":[1.22,1.9,1.5,62.0,8.5,-3.0],
 "RoarHandDojo":[1.08,1.75,1.4,58.0,7.0,-4.0],"MaliCavern":[1.32,2.25,1.4,62.0,8.0,-7.0],
 "EclipseSky":[1.38,2.45,1.55,62.0,9.0,-19.0],"BriefingRoom":[1.02,1.7,1.4,58.0,6.5,-5.0]}
# Per-weapon fit: bone, world longest m, rotation deg (bone-local), offset m.
# Weapon GLBs run long-axis -Z from grip at origin (board centered, yellow
# board +Y). Unity WeaponMount: hand +Y wrist->fingers, grip 5cm along +Y,
# board at feet. Rotations tuned from phase2 weapon sheet renders.
const WEAPON_FIT := {
 "EricaSword":["RightHand",1.55,Vector3(0,0,0),Vector3(0,0.05,0.02)],
 "JeremyBoombox":["RightHand",0.58,Vector3(0,90,0),Vector3(0,-0.48,0.02)],  # round 15: -0.63 hang read floating/detached; -0.48 keeps speakers to camera at waist, nearer the hand (left-hand mount hid speakers, rejected by render)
 "ThemaBoard":["Root",1.45,Vector3(0,90,0),Vector3(0,0.25,0.10)],
 "ThemaYellowBoard":["Root",1.45,Vector3(0,90,0),Vector3(0,0.32,0.10)],
 "NateGun":["RightHand",0.95,Vector3(0,0,0),Vector3(0,0.10,0.06)],
 "RamonMouse":["RightHand",0.45,Vector3(90,0,0),Vector3(0,0.08,0.04)],
 "RamonTablet":["LeftHand",0.65,Vector3(0,0,0),Vector3(0,0.08,0.03)],
 "LyonSword":["RightHand",1.65,Vector3(0,90,0),Vector3(0,0.05,0.02)],
 "PinkChain":["RightHand",1.45,Vector3(0,0,0),Vector3(0,0.05,0.02)],
 "GordanGloves":["RightHand",0.75,Vector3(90,0,0),Vector3(0,0.08,0.04)],
 "MaliceBlade":["RightHand",1.80,Vector3(0,0,0),Vector3(0,0.05,0.02)]}
# Move step: [name, dmg, knock, launch, lunge, radius, duration, hop].
# Damage is in current HP units (max HP = FIGHTER_STATS hp x HP_SCALE,
# then x attacker dmg_mul in _apply_hit) -- NOT Unity HP=100 units.
# Chains verbatim from Unity combo controllers.
const CHAINS := {
 "Jeremy":[["Volume Click",2.8,2.2,0.3,1.4,0.36,0.32,0],["Short Sonic Jab",4.2,3.1,0.5,3.4,0.34,0.34,0],
  ["Barrier Raise",1.8,3.4,0.2,0.4,0.85,0.78,0],["Bass Upper",7.6,3.2,7.2,2.2,0.40,0.46,2.4],
  ["Stereo Sweep",6.8,5.4,1.4,4.6,0.72,0.50,0],["Void Howl",11.2,6.5,3.8,1.1,1.55,0.78,0]],
 "Gina":[["Ready Chop",3.2,2.4,0.4,1.6,0.30,0.30,0],["Lead Palm",2.8,2.8,0.3,2.8,0.30,0.32,0],
  ["Reverse Chop",5.2,3.6,0.8,3.2,0.32,0.36,0],["Low Roundhouse",6.4,4.8,1.2,3.8,0.40,0.44,0],
  ["Jump Knee",8.6,3.6,5.4,3.4,0.38,0.52,6.2],["Neck Chop Finish",10.4,5.2,3.2,2.6,0.36,0.48,0]],
 "Thema":[["Board Draw",2.6,2.2,0.3,1.2,0.34,0.36,0],["Grind Dash",5.6,4.6,0.8,9.5,0.46,0.48,0],
  ["Kickflip Strike",6.8,3.8,2.4,3.6,0.40,0.40,0],["Rail Upper",7.8,3.2,7.4,2.4,0.40,0.44,3.2],
  ["Shield Spin",7.2,4.2,1.6,2.8,0.90,0.56,0],["Comet Slam",12.4,5.6,8.2,2.2,0.72,0.62,7.4]],
 "Nate":[["Knuckle Cock",2.2,1.8,0.2,0.8,0.28,0.28,0],["Jab",3.8,2.6,0.4,2.8,0.30,0.26,0],
  ["Cross",5.4,3.8,0.8,3.6,0.32,0.30,0],["Blaster Shot",7.0,5.2,1.1,0.6,1.35,0.38,0],
  ["Spike Guard",2.6,3.6,0.4,1.4,0.42,0.40,0],["Magma Upper",11.8,3.4,8.4,2.4,0.48,0.50,3.6]],
 "Pink":[["Dart Flick",2.8,2.2,0.3,1.6,0.42,0.40,0],["Chain Lash",4.6,3.4,0.6,2.4,0.55,0.50,0],
  ["Chain Guard",4.8,3.6,0.3,0.6,0.55,0.50,0],["Rising Lash",6.8,3.4,3.4,1.8,0.48,0.55,3.0],
  ["Sweeping Chain",7.6,4.8,1.2,2.0,0.60,0.60,0],["Pink Barrage",11.0,5.4,2.6,2.6,0.55,0.70,0]],
 "MaliceKing":[["Dark Draw",3.2,2.4,0.4,2.0,0.42,0.45,0],["Horizontal Rend",5.0,3.6,0.8,2.4,0.50,0.50,0],
  ["Vertical Rend",6.8,4.2,1.2,1.8,0.48,0.55,0],["Thrust of Malice",7.4,3.8,1.0,3.6,0.40,0.50,0],
  ["Rising Blade",8.8,3.6,4.2,2.0,0.48,0.55,3.0],["King's Execution",12.0,6.0,2.8,2.2,0.60,0.70,0]],
 "Nefarious":[["Dark Flick",2.8,2.2,0.3,1.4,0.38,0.40,0],["Void Line",4.6,3.4,0.6,2.2,0.45,0.45,0],
  ["Shadow Shield",4.8,3.6,0.3,0.6,0.55,0.50,0],["Void Upper",6.8,3.4,3.4,1.8,0.45,0.52,3.0],
  ["Grasping Claw",7.6,4.4,1.2,2.4,0.52,0.55,0],["Nefarious Howl",11.4,5.8,2.4,1.6,0.70,0.68,0]],
 "Chronos":[["Servo Jab",3.0,2.4,0.4,2.4,0.38,0.42,0],["Piston Cross",5.0,3.6,0.8,3.0,0.40,0.45,0],
  ["Static Shield",4.8,3.6,0.3,0.6,0.55,0.50,0],["Uppercut Protocol",7.2,3.6,4.0,1.8,0.45,0.55,3.2],
  ["Sweep Protocol",6.4,4.6,1.2,2.2,0.55,0.55,0],["Time Stop Slam",12.4,6.2,3.0,1.8,0.75,0.70,0]],
 "Oscur":[["Skitter Jab",2.8,2.2,0.3,2.8,0.36,0.40,0],["Web Flick",4.8,3.6,0.6,3.2,0.45,0.48,0],
  ["Crouch Guard",4.6,3.4,0.3,0.8,0.55,0.50,0],["Pounce",7.6,4.2,2.6,4.6,0.50,0.55,3.4],
  ["Leg Sweep",7.2,4.8,1.4,2.4,0.60,0.58,0],["Venom Drop",11.6,5.8,3.0,2.0,0.68,0.68,0]],
 "Mobius":[["Loop Flick",2.8,2.2,0.3,1.6,0.38,0.42,0],["Ribbon Line",4.8,3.6,0.6,2.6,0.45,0.48,0],
  ["Loop Shield",4.8,3.6,0.3,0.6,0.55,0.50,0],["Spiral Upper",7.0,3.6,3.8,1.8,0.45,0.55,3.2],
  ["Orbit Sweep",7.4,4.8,1.2,2.4,0.58,0.58,0],["Mobius Bloom",11.8,5.8,2.6,1.8,0.68,0.68,0]],
 "Damon":[["Gaze Jab",2.8,3.6,0.4,2.0,0.45,0.5,0],["Stone Palm",4.6,3.6,0.4,2.0,0.45,0.5,0],
  ["Petrify Guard",4.8,3.6,0.4,2.0,0.45,0.5,0],["Stone Upper",7.0,3.6,0.4,2.0,0.45,0.5,0],
  ["Ground Crack Stomp",7.4,3.6,3.0,2.0,0.45,0.5,3.0],["Basilisk Stare",11.6,3.6,0.4,2.0,0.45,0.5,0]],
 "Lyon":[["Frost Draw",3.0,3.6,0.4,2.0,0.45,0.5,0],["Gale Slash",5.0,3.6,0.4,2.0,0.45,0.5,0],
  ["Ice Guard",4.6,3.6,0.4,2.0,0.45,0.5,0],["Rising Gale",7.2,3.6,0.4,2.0,0.45,0.5,0],
  ["Cyclone Sweep",7.0,3.6,3.0,2.0,0.45,0.5,3.0],["Absolute Zero Thrust",11.8,3.6,0.4,2.0,0.45,0.5,0]],
 "Ramon":[["Mouse Click Jab",2.6,3.6,0.4,2.0,0.45,0.5,0],["Cable Whip",4.4,3.6,0.4,2.0,0.45,0.5,0],
  ["Tablet Shield",4.8,3.6,0.4,2.0,0.45,0.5,0],["Overclock Upper",6.8,3.6,0.4,2.0,0.45,0.5,0],
  ["Cursor Sweep",7.0,3.6,3.0,2.0,0.45,0.5,3.0],["System Crash",11.2,3.6,0.4,2.0,0.45,0.5,0]],
 "Gordan":[["Glove Jab",3.2,3.6,0.4,2.0,0.45,0.5,0],["Cross",5.2,3.6,0.4,2.0,0.45,0.5,0],
  ["Clinch Guard",4.6,3.6,0.4,2.0,0.45,0.5,0],["Hook",7.4,3.6,0.4,2.0,0.45,0.5,0],
  ["Body Blow",7.2,3.6,3.0,2.0,0.45,0.5,3.0],["Knockout Upper",12.0,3.6,0.4,2.0,0.45,0.5,0]],
 "Eric":[["Brother Jab",3.0,3.6,0.4,2.0,0.45,0.5,0],["Shoulder Tackle",5.4,3.6,0.4,2.0,0.45,0.5,0],
  ["Bear Guard",4.8,3.6,0.4,2.0,0.45,0.5,0],["Wild Hook",7.2,3.6,0.4,2.0,0.45,0.5,0],
  ["Dinner Table Slam",7.6,3.6,3.0,2.0,0.45,0.5,3.0],["Big Brother Finish",11.8,3.6,0.4,2.0,0.45,0.5,0]],
 "Monica":[["Scold Jab",2.8,3.6,0.4,2.0,0.45,0.5,0],["Purse Swing",4.8,3.6,0.4,2.0,0.45,0.5,0],
  ["Mom Guard",4.8,3.6,0.4,2.0,0.45,0.5,0],["Uppercut",7.0,3.6,0.4,2.0,0.45,0.5,0],
  ["Sweep",7.2,3.6,3.0,2.0,0.45,0.5,3.0],["Because I Said So Slam",11.6,3.6,0.4,2.0,0.45,0.5,0]],
 "Natrena":[["Spark Jab",2.8,3.6,0.4,2.0,0.45,0.5,0],["Gadget Sweep",4.8,3.6,0.4,2.0,0.45,0.5,0],
  ["Energy Guard",4.8,3.6,0.4,2.0,0.45,0.5,0],["Rising Spark",7.2,3.6,0.4,2.0,0.45,0.5,0],
  ["Spin Kick",7.4,3.6,3.0,2.0,0.45,0.5,3.0],["Overcharge Burst",11.8,3.6,0.4,2.0,0.45,0.5,0]],
 "Simon":[["Knuckle Punch",3.4,2.6,0.4,2.4,0.40,0.42,0],["Overhead Hammer",5.2,3.6,0.8,1.6,0.45,0.50,0],
  ["Sweep Low",6.4,4.8,1.2,2.2,0.55,0.55,0],["Chest Beat",4.8,3.4,0.3,0.6,0.70,0.65,0],
  ["Vault Roll",7.8,4.4,2.2,4.0,0.55,0.60,3.0],["Ground Slam",12.0,6.0,3.0,1.8,0.75,0.70,0]]}
# FighterMoves families: 3 light chain + heavy + special (Unity verbatim).
const FAMILY_MOVES := {
 "brawler":[["Brawl Jab",2.8,2.2,0.3,2.0,0.34,0.40,0],["Brawl Hook",4.6,3.4,0.6,2.8,0.34,0.42,0],
  ["Brawl Upper",6.2,3.2,2.4,1.2,0.34,0.45,0],["Brawl Slap",7.0,4.2,0.8,1.6,0.40,0.55,0],
  ["Brawl Shove",8.8,5.4,1.6,0.8,0.55,0.60,0]],
 "caster":[["Cast Flick",2.6,2.0,0.2,1.2,0.34,0.40,0],["Cast Line",4.2,3.0,0.4,1.4,0.34,0.42,0],
  ["Cast Shield",4.8,3.6,0.3,0.4,0.50,0.50,0],["Cast Upper",6.4,3.0,3.2,1.6,0.40,0.55,0],
  ["Cast Howl",9.6,5.8,2.2,0.8,0.80,0.65,0]],
 "blade":[["Blade Chop",3.0,2.4,0.4,1.8,0.34,0.40,0],["Blade Palm",4.4,3.2,0.5,2.2,0.34,0.42,0],
  ["Blade Back",6.0,3.8,0.8,1.6,0.34,0.45,0],["Blade Thrust",7.6,4.4,1.0,2.4,0.40,0.55,0],
  ["Blade Rise",9.8,3.4,4.2,1.2,0.55,0.60,3.0]],
 "skater":[["Skate Crouch",2.5,2.2,0.3,2.4,0.34,0.40,0],["Skate Knee",4.8,3.4,1.4,3.2,0.34,0.42,0],
  ["Skate Rail",6.0,3.2,2.8,1.4,0.34,0.45,0],["Skate Check",7.2,4.6,0.6,2.0,0.40,0.55,0],
  ["Skate Plant",8.6,4.0,1.2,0.8,0.55,0.60,0]],
 "fists":[["Fist Jab",2.4,2.0,0.2,2.2,0.34,0.38,0],["Fist Cross",4.6,3.6,0.6,2.6,0.34,0.42,0],
  ["Fist Aim",5.2,3.8,0.4,0.6,0.60,0.48,0],["Fist Hook",7.0,4.0,1.2,1.8,0.40,0.55,0],
  ["Fist Burst",9.4,4.8,2.6,0.8,0.70,0.60,0]],
 "gadget":[["Gadget Poke",2.2,1.8,0.2,1.4,0.34,0.38,0],["Gadget Sweep",4.0,3.2,0.4,1.8,0.34,0.42,0],
  ["Gadget Show",5.2,2.8,0.6,0.6,0.50,0.48,0],["Gadget Tap",6.0,3.4,0.8,1.6,0.40,0.55,0],
  ["Gadget Burst",8.2,4.6,1.8,0.8,0.65,0.60,0]]}
const SPECIAL_COLORS := {"caster":Color(0.55,0.4,1.0),"blade":Color(0.3,0.9,0.5),
 "skater":Color(1.0,0.75,0.25),"fists":Color(1.0,0.45,0.2),"gadget":Color(0.35,0.85,1.0),
 "brawler":Color(1.0,0.6,0.35)}

# Shared-bank (non-Meshy) clips float: per-fighter drop measured from the
# OLD shared Idle foot/toe bones at display scale (probe_drops.gd run
# 2026-12-23 before the Meshy Fighting_Idle replaced Idle). The new Idle
# is grounded on its own (small idle_drop sampled at runtime); Walk/Hit/
# Strafe/etc. still need this drop.
const SHARED_GROUND_DROP := {"EricaCombat":0.291,"Jeremy":0.377,"GinaPurple":0.751,
 "Thema":0.800,"Nate":0.308,"Ramon":0.739,"Lyon":0.742,"Pink":0.614,"Damon":0.743,
 "Mobius":0.678,"Nefarious":0.797,"Simon":0.520,"Gordan":0.448,"Eric":0.719,
 "Monica":0.749,"Natrena":0.709,"Oscur":0.719,"Chronos":0.669,"MaliceKing":0.779,
 "JeremyData":0.716,"ThemaBase":0.625,"NateBase":0.672}
# Per-fighter balance: [max_hp, speed_mul, dmg_mul, reach_mul]. Tanks are
# slow, lightweights fast; Erica stays the 100/1.0 baseline.
const FIGHTER_STATS := {
 "Erica":[100,1.0,1.08,1.0],"EricaCombat":[102,1.02,1.05,1.05],
 "Jeremy":[98,1.05,0.95,0.95],"Gina":[92,1.12,0.95,0.92],
 "GinaPurple":[94,1.10,1.0,0.92],"Thema":[95,1.15,0.95,0.95],
 "Nate":[112,0.94,1.08,0.98],"Milky":[90,1.14,0.92,0.90],
 "Ramon":[96,1.06,0.95,1.0],"Lyon":[100,1.03,1.0,1.12],
 "Pink":[90,1.10,0.86,1.15],"Damon":[102,0.92,1.0,1.0],
 "Mobius":[100,1.04,1.0,1.02],"Nefarious":[104,1.0,1.0,1.05],
 "Simon":[118,0.90,1.12,1.02],"Gordan":[110,0.95,1.10,0.95],
 "Eric":[106,0.97,1.05,0.97],"Monica":[100,1.0,1.0,1.0],
 "Natrena":[94,1.09,0.97,1.0],"Oscur":[88,1.18,0.92,0.95],
 "Chronos":[106,0.96,1.05,1.0],"MaliceKing":[108,0.90,1.04,1.08],
 "JeremyData":[98,1.06,1.0,0.97],"ThemaBase":[95,1.13,0.95,0.95],
 "NateBase":[110,0.95,1.05,0.98]}
const SPECIAL_COST := 30.0
const SPECIAL_CD := 3.0
func _stats(id: String) -> Array:
	return FIGHTER_STATS.get(id, [100, 1.0, 1.0, 1.0])
var mode := "select"  # select | fight
var game_mode := "Versus"  # Story | Versus
var sel_p1 := "Erica"
var sel_cpu := "Simon"
var sel_arena := 4  # BurgerBell
var arena_root: Node3D
var camera: Camera3D
var p1: Dictionary = {}
var cpu: Dictionary = {}
var hud: Dictionary = {}
var select_layer: CanvasLayer
var select_info: Label
var pack_status_label: Label
var start_btn: Button
var hud_layer: CanvasLayer
var sun_light: DirectionalLight3D
var fill_light: OmniLight3D
var env_res: Environment
var sel_p1_btns := {}
var sel_cpu_btns := {}
var sel_arena_btns: Array = []
var sel_mode_btns := {}
var timer_left := 99.0
var round_num := 1
var p1_rounds := 0
var cpu_rounds := 0
var round_over := false
var match_over := false
var combo := 0
var combo_timer := 0.0
var combo_side := ""
var intro_t := 0.0
var touch_visible := false
var touch_manual := false
var joy_prev := {}
var joy_edge := {}
var key_edge := {}
var input_polled_frame := -1
var exiting := false
var shift_left_held := false
var shift_right_held := false
var joy_axis_prev := {}
var desktop_tts_ok := OS.get_name() in ["Windows", "macOS", "Android", "iOS"] or FileAccess.file_exists("/usr/bin/spd-say")
var cpu_timer := 1.0
var cpu_state := "approach"
var cpu_vs_cpu := false
var clip_time := 0.0
var clip_end_wait := 0.0
var cpu_brain: Dictionary = {}
var p1_brain: Dictionary = {}
var ai_stats := {"p1": {"attack":0,"heavy":0,"block":0,"dodge":0,"special":0,"ult":0,"jump":0,"punish":0,"bait":0},
	"cpu": {"attack":0,"heavy":0,"block":0,"dodge":0,"special":0,"ult":0,"jump":0,"punish":0,"bait":0}}
var training_dummy := false
var test_mode := false
var demo_mode := false
var board_demo := false
var reel_mode := false
var test_failures := 0
var rng := RandomNumberGenerator.new()
var fx_rng := RandomNumberGenerator.new()  # SFX pitch/pool only; never gameplay
var waves: Array = []
var paused_game := false
var two_player := false
var story_stage := 0
var story_cleared := false
var prev_keys := {}
var queued_keys := {}
var sfx: AudioStreamPlayer
var bgm: AudioStreamPlayer
var bgm_kind := ""
var bgm_muted := false
var bgm_cache := {}
var speech_on := true
var speech_unlocked := false
var last_spoken := ""
var spoken_log: Array = []
var hp_announced := {"p1": 100, "cpu": 100}
const STORY_LADDER := ["Milky","Pink","Damon","Nefarious","MaliceKing"]
var bound_x := BOUND_X
var fight_gen := 0  # bumped on every fight/round restart; async guards capture it
var _preload_requested := {}  # threaded-load paths already requested this session
# Round 10 persistence: story progress + settings survive relaunch
# (user:// ConfigFile; on web this is IndexedDB-backed). Scripted modes
# (test/demo/cpu/shots) never read or write it, so runs stay deterministic
# and tests cannot clobber the player's save.
const SAVE_PATH := "user://digital-delta-settings.cfg"
var _scripted_mode := false
func _save_settings(path := SAVE_PATH) -> void:
	if _scripted_mode and path == SAVE_PATH: return
	var cfg := ConfigFile.new()
	cfg.set_value("game", "mode", game_mode)
	cfg.set_value("game", "sel_p1", sel_p1)
	cfg.set_value("game", "sel_cpu", sel_cpu)
	cfg.set_value("game", "sel_arena", sel_arena)
	cfg.set_value("game", "two_player", two_player)
	cfg.set_value("story", "stage", story_stage)
	cfg.set_value("story", "cleared", story_cleared)
	cfg.set_value("settings", "bgm_muted", bgm_muted)
	cfg.set_value("settings", "speech_on", speech_on)
	cfg.set_value("settings", "touch_manual", touch_manual)
	var err := cfg.save(path)
	if err != OK: print("PORT settings save failed err=", err)
func _load_settings(path := SAVE_PATH) -> bool:
	if _scripted_mode and path == SAVE_PATH: return false
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK: return false
	var ids: Array = ROSTER.map(func(r): return r[0])
	var m = cfg.get_value("game", "mode", game_mode)
	if m in ["Story", "Versus"]: game_mode = m
	var p1id = cfg.get_value("game", "sel_p1", sel_p1)
	if p1id in ids: sel_p1 = p1id
	var cpuid = cfg.get_value("game", "sel_cpu", sel_cpu)
	if cpuid in ids: sel_cpu = cpuid
	var ar = cfg.get_value("game", "sel_arena", sel_arena)
	if typeof(ar) in [TYPE_INT, TYPE_FLOAT]: sel_arena = clampi(int(ar), 0, ARENAS.size() - 1)
	var tp = cfg.get_value("game", "two_player", two_player)
	if typeof(tp) == TYPE_BOOL: two_player = tp
	var st = cfg.get_value("story", "stage", story_stage)
	if typeof(st) in [TYPE_INT, TYPE_FLOAT]: story_stage = clampi(int(st), 0, STORY_LADDER.size() - 1)
	var cl = cfg.get_value("story", "cleared", story_cleared)
	if typeof(cl) == TYPE_BOOL: story_cleared = cl
	var mu = cfg.get_value("settings", "bgm_muted", bgm_muted)
	if typeof(mu) == TYPE_BOOL: bgm_muted = mu
	var sp = cfg.get_value("settings", "speech_on", speech_on)
	if typeof(sp) == TYPE_BOOL: speech_on = sp
	var tm = cfg.get_value("settings", "touch_manual", touch_manual)
	if typeof(tm) == TYPE_BOOL: touch_manual = tm
	if game_mode == "Story":
		if not _roster_entry(sel_p1)[4]: sel_p1 = "Erica"
		sel_cpu = STORY_LADDER[story_stage]
	print("PORT settings loaded mode=", game_mode, " stage=", story_stage,
		" mute=", bgm_muted, " speech=", speech_on, " touch=", touch_manual, " 2p=", two_player)
	return true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # pause menu keys keep working
	rng.randomize(); fx_rng.randomize()
	test_mode = "--test" in OS.get_cmdline_user_args()
	demo_mode = "--demo" in OS.get_cmdline_user_args()
	board_demo = "--board-demo" in OS.get_cmdline_user_args()
	_scripted_mode = test_mode or demo_mode or board_demo \
		or "--cpu-vs-cpu" in OS.get_cmdline_user_args() \
		or "--shot-only" in OS.get_cmdline_user_args() \
		or "--select-shot" in OS.get_cmdline_user_args() \
		or "--win-shot" in OS.get_cmdline_user_args() \
		or "--idle-lineup" in OS.get_cmdline_user_args() \
		or "--touch-shot" in OS.get_cmdline_user_args() \
		or "--reel" in OS.get_cmdline_user_args()
	_load_settings()  # CLI args below still override the saved picks
	if board_demo: demo_mode = true; sel_p1 = "Thema"; sel_cpu = "Nate"; sel_arena = 4
	var seeded := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="): seeded = true
		if a.begins_with("--p1="): sel_p1 = a.trim_prefix("--p1=")
		if a.begins_with("--cpu="): sel_cpu = a.trim_prefix("--cpu=")
		if a.begins_with("--arena="): sel_arena = clampi(int(a.trim_prefix("--arena=")), 0, 9)
		if a == "--story": game_mode = "Story"
		if a.begins_with("--story-stage="): game_mode = "Story"; story_stage = clampi(int(a.trim_prefix("--story-stage=")), 0, 4)
		if a == "--cpu-vs-cpu": cpu_vs_cpu = true
		if a.begins_with("--seed="): rng.seed = int(a.trim_prefix("--seed=")); fx_rng.seed = rng.seed + 7919
	# Round 9: every scripted mode (test/demo/shot/cpu) is seeded by
	# default — screenshots used to roll rng.randomize() so the same
	# shot differed run to run. --seed=N still overrides.
	if not seeded and (test_mode or demo_mode or cpu_vs_cpu or board_demo
			or "--shot-only" in OS.get_cmdline_user_args()
			or "--select-shot" in OS.get_cmdline_user_args()
			or "--win-shot" in OS.get_cmdline_user_args()
			or "--idle-lineup" in OS.get_cmdline_user_args()
			or "--touch-shot" in OS.get_cmdline_user_args()
			or "--reel" in OS.get_cmdline_user_args()):
		rng.seed = 20261229; fx_rng.seed = 20261229 + 7919
	_build_lights()
	_build_sfx()
	_build_bgm()
	if not cpu_vs_cpu and not test_mode and not demo_mode:
		_preload_matchup()  # selected fighters/arena only (see _preload_matchup)
	arena_root = Node3D.new(); arena_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena_root)
	camera = Camera3D.new(); camera.position = Vector3(0, 1.55, 5.5); camera.near = 2.8  # clip arena foreground (desks/rubble) between camera and fighters
	add_child(camera)
	camera.look_at(Vector3(0, 1.45, 0))
	_build_hud()
	_build_select()
	hud_layer.visible = false
	if "--touch-shot" in OS.get_cmdline_user_args():
		demo_mode = true; _start_fight(); _set_touch_visible(true); _run_demo()
	elif "--select-shot" in OS.get_cmdline_user_args():
		_select_shot()
	elif "--win-shot" in OS.get_cmdline_user_args():
		_start_fight(); _win_shot()
	elif "--idle-lineup" in OS.get_cmdline_user_args():
		_idle_lineup()
	elif "--reel" in OS.get_cmdline_user_args():
		demo_mode = true; reel_mode = true  # freeze AI/input; reel drives the action
		sel_p1 = "Ramon"; sel_cpu = "Simon"; sel_arena = 7
		_start_fight(); _run_reel()
	elif test_mode or demo_mode or cpu_vs_cpu:
		_start_fight()
		if cpu_vs_cpu: hud.center.text = "CPU vs CPU"
	print("PORT roster=", ROSTER.size(), " arenas=", ARENAS.size(), " weapons=", WEAPONS.size(), " mode=", mode)
	_play_bgm("arena" if mode == "fight" else "menu")
	if mode == "select" and not test_mode and not demo_mode:
		_speak("Digital Delta. " + _select_summary(), true)
	if test_mode: _run_tests()
	if board_demo: _run_board_demo()
	elif demo_mode and not reel_mode: _run_demo()

# ---------- data / assets ----------
func _cleanup_exit() -> void:
	exiting = true  # physics/process stop touching freed fighters
	# Free everything the exit-leak reports named, then let frames flush
	# queue_free'd nodes before quit (CPU matches leaked 4 ObjectDB).
	_claim_preloads()
	_preload_requested.clear()
	bgm_cache.clear(); sfx_cache.clear()
	if bgm: bgm.stop(); bgm.stream = null
	if amb: amb.stop(); amb.stream = null
	for pl in sfx_pool: pl.stop(); pl.stream = null
	if is_instance_valid(sel_portrait_p1): sel_portrait_p1.texture = null
	if is_instance_valid(sel_portrait_cpu): sel_portrait_cpu.texture = null
	for w in waves:
		if is_instance_valid(w.get("area")): w.area.free()
	waves.clear()
	if not p1.is_empty() and is_instance_valid(p1.get("root")): p1.root.free()
	if not cpu.is_empty() and is_instance_valid(cpu.get("root")): cpu.root.free()
	if is_instance_valid(arena_root):
		for c in arena_root.get_children(): c.free()
		arena_root.free()
	spoken_log.clear(); touch_held.clear(); prev_keys.clear(); queued_keys.clear()
	sfx_pool.clear(); sel_p1_btns.clear(); sel_cpu_btns.clear()
	sel_arena_btns.clear(); sel_mode_btns.clear(); sel_util_btns.clear()
	hud.clear(); p1.clear(); cpu.clear()
	if is_instance_valid(hud_layer): hud_layer.free()
	if is_instance_valid(select_layer): select_layer.free()
	if is_instance_valid(camera): camera.free()
	if is_instance_valid(sun_light): sun_light.free()
	if is_instance_valid(fill_light): fill_light.free()
	if is_instance_valid(bgm): bgm.free()
	if is_instance_valid(amb): amb.free()
	if is_instance_valid(sfx): sfx.free()
	for i in 6:
		await get_tree().process_frame
		await get_tree().physics_frame

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not exiting:
		# Window close used to skip cleanup entirely (ObjectDB leaks).
		await _cleanup_exit()
		get_tree().quit()
	elif what == NOTIFICATION_EXIT_TREE:
		# Claim threaded preloads + drop caches: unclaimed threaded loads
		# were the 5-6 ObjectDB RefCounted leaks at exit.
		_claim_preloads()
		_preload_requested.clear()
		bgm_cache.clear(); sfx_cache.clear()
		if bgm: bgm.stop(); bgm.stream = null
		if amb: amb.stop(); amb.stream = null
		for pl in sfx_pool: pl.stop(); pl.stream = null
		if is_instance_valid(sel_portrait_p1): sel_portrait_p1.texture = null
		if is_instance_valid(sel_portrait_cpu): sel_portrait_cpu.texture = null
		for w in waves:
			if is_instance_valid(w.get("area")): w.area.free()
		waves.clear()
		if not p1.is_empty() and is_instance_valid(p1.get("root")): p1.root.free()
		if not cpu.is_empty() and is_instance_valid(cpu.get("root")): cpu.root.free()

func _roster_entry(id: String) -> Array:
	for r in ROSTER:
		if r[0] == id: return r
	return ROSTER[0]

func _fighter_path(id: String) -> String:
	match id:
		"Erica": return "res://assets/erica.glb"
		"Gina": return "res://assets/gina.glb"
		"Milky": return "res://assets/milky.glb"
		_: return "res://assets/port/fighters/%s.glb" % id

func _claim_preloads() -> void:
	for path in _preload_requested.keys():
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)
			_preload_requested.erase(path)
func _preload_matchup() -> void:
	_claim_preloads()
	_ensure_packs()  # round 15: stream selected fighter/arena packs
	# Warm ONLY the selected matchup. The old code threaded-requested all
	# 25 fighters (~147 MB) at boot; the web export is single-threaded
	# (variant/thread_support=false), so those loads decode on the main
	# thread and froze the select screen. Two fighters + their weapons +
	# the selected arena is a few MB and still kills the first-load hitch
	# for the fight actually picked. Called on every pick change.
	var paths: Array = [_fighter_path(sel_p1), _fighter_path(sel_cpu)]
	# Round 6: BurgerBell GLB is excluded from the web pack (procedural
	# facade replaces it); never preload a file that is not shipped.
	if ARENAS[sel_arena][0] != "BurgerBell":
		paths.append("res://assets/port/arenas/%s.glb" % ARENAS[sel_arena][0])
	for id in [sel_p1, sel_cpu]:
		if id == "Ramon": paths += ["res://assets/port/weapons/RamonMouse.glb",
			"res://assets/port/weapons/RamonTablet.glb"]
		else:
			var w: String = _roster_entry(id)[3]
			if w != "": paths.append("res://assets/port/weapons/%s.glb" % w)
	for path in paths:
		if not _preload_requested.has(path) and ResourceLoader.exists(path):
			_preload_requested[path] = true
			ResourceLoader.load_threaded_request(path)

# ---------- streamed packs (round 15 split) ----------
# Initial download is the base pack only (select screen, portraits,
# audio, weapons, procedural Burger Bell). Fighter/arena GLBs ship
# as per-fighter/per-arena .pck packs streamed on select: manifest
# (packs/manifest.json, no-cache) names hash-versioned immutable
# pack files; downloads land in user://packs and load via
# load_resource_pack. Repeat visits: SW cache + user:// copy, no
# re-download. Failure: status + spoken retry, picks stay changeable,
# START retries — never a soft-lock. Desktop/dev: GLBs already in
# res://, packs are ready instantly (tests stay deterministic).
var pack_manifest := {}
var pack_state := {}  # name -> loading|ready|failed
var pack_http := {}  # name -> HTTPRequest
var pack_pending_start := false
var pack_manifest_loading := false
func _pack_name_fighter(id: String) -> String: return "fighter-" + id
func _pack_name_arena(id: String) -> String: return "arena-" + id
func _matchup_packs() -> Array:
	var names: Array = [_pack_name_fighter(sel_p1)]
	if sel_cpu != sel_p1: names.append(_pack_name_fighter(sel_cpu))
	if ARENAS[sel_arena][0] != "BurgerBell": names.append(_pack_name_arena(ARENAS[sel_arena][0]))
	return names
func _pack_resource_path(name: String) -> String:
	if name.begins_with("fighter-"): return _fighter_path(name.trim_prefix("fighter-"))
	return "res://assets/port/arenas/%s.glb" % name.trim_prefix("arena-")
func _pack_ready(name: String) -> bool:
	return pack_state.get(name, "") == "ready" or ResourceLoader.exists(_pack_resource_path(name))
func _packs_ready() -> bool:
	for n in _matchup_packs():
		if not _pack_ready(n): return false
	return true
func _web_base() -> String:
	if OS.has_feature("web"):
		var href := str(JavaScriptBridge.eval("window.location.href"))
		return href.substr(0, href.rfind("/") + 1)
	return ""
func _set_pack_status(text: String) -> void:
	if pack_status_label: pack_status_label.text = text
	if start_btn:
		start_btn.text = "START FIGHT" if _packs_ready() else ("RETRY LOAD" if text.contains("failed") else "LOADING...")
func _ensure_packs() -> void:
	for n in _matchup_packs():
		if _pack_ready(n): pack_state[n] = "ready"
	if _packs_ready():
		_set_pack_status("Ready.")
		if pack_pending_start:
			pack_pending_start = false
			_start_fight()
		return
	if not OS.has_feature("web"):
		# Desktop without local GLBs: try sibling web-build packs.
		for n in _matchup_packs():
			if _pack_ready(n): continue
			var local := ProjectSettings.globalize_path("res://../web-build/packs/%s.pck" % n)
			if FileAccess.file_exists(local) and ProjectSettings.load_resource_pack(local):
				pack_state[n] = "ready"
		if _packs_ready():
			_set_pack_status("Ready.")
			if pack_pending_start:
				pack_pending_start = false
				_start_fight()
			return
		_set_pack_status("Pack files missing locally. Build packs first.")
		return
	if pack_manifest.is_empty():
		if pack_manifest_loading: return
		pack_manifest_loading = true
		_set_pack_status("Loading pack list...")
		var http := HTTPRequest.new(); add_child(http)
		http.request_completed.connect(_on_manifest_done.bind(http))
		if http.request(_web_base() + "packs/manifest.json") != OK:
			pack_manifest_loading = false
			_pack_failed("manifest")
		return
	for n in _matchup_packs():
		if _pack_ready(n) or pack_state.get(n, "") == "loading": continue
		_download_pack(n)
func _on_manifest_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void:
	pack_manifest_loading = false
	http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_pack_failed("manifest"); return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		_pack_failed("manifest"); return
	pack_manifest = parsed
	_ensure_packs()
func _download_pack(name: String) -> void:
	var entry: Dictionary = pack_manifest.get(name, {})
	if entry.is_empty():
		_pack_failed(name); return
	DirAccess.make_dir_recursive_absolute("user://packs")
	var dest := "user://packs/" + str(entry.file)
	if FileAccess.file_exists(dest):
		var f := FileAccess.open(dest, FileAccess.READ)
		if f and f.get_length() == int(entry.bytes):
			f.close()
			if ProjectSettings.load_resource_pack(dest):
				pack_state[name] = "ready"; _ensure_packs(); return
	pack_state[name] = "loading"
	_set_pack_status("Downloading %s (%.1f MB)..." % [name, float(entry.wire_bytes) / 1048576.0])
	_speak("Downloading %s." % name.replace("-", " "))
	var http := HTTPRequest.new(); add_child(http)
	http.download_file = dest
	pack_http[name] = http
	http.request_completed.connect(_on_pack_done.bind(name, http))
	if http.request(_web_base() + "packs/" + str(entry.file)) != OK:
		_pack_failed(name)
func _on_pack_done(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray, name: String, http: HTTPRequest) -> void:
	pack_http.erase(name)
	http.queue_free()
	var entry: Dictionary = pack_manifest.get(name, {})
	var dest := "user://packs/" + str(entry.get("file", ""))
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not ProjectSettings.load_resource_pack(dest):
		_pack_failed(name); return
	pack_state[name] = "ready"
	_speak("%s ready." % name.replace("-", " "))
	_ensure_packs()
func _pack_failed(name: String) -> void:
	pack_state[name] = "failed"
	pack_pending_start = false
	_set_pack_status("Download failed (%s). Check connection, press START to retry, or change pick." % name)
	_speak("Download failed for %s. Press start to retry, or change your pick." % name.replace("-", " "), true)

func _fighter_scale(id: String) -> float:
	# Display height = roster height x1.8 (shipped Erica 2.945m / Gina 2.948m).
	# Raw GLB height = roster height for Unity cast; Erica raw 1.90, Milky 1.35 hunched.
	match id:
		"Erica": return 1.55
		"Gina": return 1.82
		"Milky": return 1.88  # round 4: apes differentiated by size
		"Simon": return 1.87  # ~6 ft at display scale (1.83 m x ~1.8), gorilla, no staff
		"Mobius": return 2.08  # biggest ape
		"Oscur": return 2.30  # was tiny next to the cast
		"Chronos": return 2.34  # raw 1.88 m x 2.34 = 4.40 display = 8 ft vs Erica 5.4 ft
		"MaliceKing": return 1.75  # throne sculpt; standing idle, grounded (model regen flagged)
		_: return 1.8

func _anim_map(id: String) -> Dictionary:
	match id:
		"Erica": return {"idle":"Idle","walk":"Walking","run":"Running","light":"Katana_Combo",
			"heavy":"Karen_Combo","hurt":"Hurt_Pierce","block":"Block","dodge":"Dodge_Slash","jump":"Jump","ko":"Hurt_Slam"}
		"Gina": return {"idle":"Idle","walk":"Walk","run":"Run","light":"PunchCombo",
			"heavy":"RoundhouseKick","hurt":"Hurt","block":"Block","dodge":"Dodge","jump":"Jump","ko":"KO"}
		"Jeremy","Thema","Nate": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"Hit1",
			"heavy":"Hit5","hurt":"Hurt","block":"Block","dodge":"Dodge","jump":"Jump","ko":"KO"}
		"Pink": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"DartFlick",
			"heavy":"SweepingChain","hurt":"Hurt","block":"Block","dodge":"Dodge","jump":"Jump","ko":"KO"}
		"Simon": return {"idle":"Block","walk":"Walk","run":"RunForward","light":"KnucklePunch",
			"heavy":"GroundSlam","hurt":"Hurt","block":"Block","dodge":"Dodge","jump":"Jump","ko":"KO"}
		"MaliceKing": return {"idle":"Hit1",  # Idle clip is throne-seated; Hit1 stands"walk":"Walk","run":"RunForward","light":"DarkDraw",
			"heavy":"KingsExecution","hurt":"HitStun","block":"HorizontalRend","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Nefarious": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"DarkFlick",
			"heavy":"NefariousHowl","hurt":"HitStun","block":"ShadowShield","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Chronos": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"ServoJab",
			"heavy":"TimeStopSlam","hurt":"HitStun","block":"StaticShield","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Oscur": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"SkitterJab",
			"heavy":"VenomDrop","hurt":"HitStun","block":"CrouchGuard","dodge":"StrafeRight","jump":"Pounce","ko":"Knockdown"}
		"Mobius": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"LoopFlick",
			"heavy":"MobiusBloom","hurt":"HitStun","block":"LoopShield","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Damon": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"GazeJab",
			"heavy":"BasiliskStare","hurt":"HitStun","block":"PetrifyGuard","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Lyon": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"FrostDraw",
			"heavy":"AbsoluteZeroThrust","hurt":"HitStun","block":"IceGuard","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Ramon": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"MouseClickJab",
			"heavy":"SystemCrash","hurt":"HitStun","block":"TabletShield","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Gordan": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"GloveJab",
			"heavy":"KnockoutUpper","hurt":"HitStun","block":"ClinchGuard","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Eric": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"BrotherJab",
			"heavy":"BigBrotherFinish","hurt":"HitStun","block":"BearGuard","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Monica": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"ScoldJab",
			"heavy":"BecauseISaidSoSlam","hurt":"HitStun","block":"MomGuard","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Natrena": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"SparkJab",
			"heavy":"OverchargeBurst","hurt":"HitStun","block":"EnergyGuard","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"EricaCombat": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"CombatDraw",
			"heavy":"DeltaExecution","hurt":"HitStun","block":"DoubleSlash","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"GinaPurple": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"PurplePalm",
			"heavy":"VioletFinish","hurt":"HitStun","block":"SpinningChop","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"JeremyData": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"DataClick",
			"heavy":"BlueScreenHowl","hurt":"HitStun","block":"BufferOverflow","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"NateBase": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"BaseJab",
			"heavy":"EruptionUpper","hurt":"HitStun","block":"MagmaRush","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"ThemaBase": return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"BaseDraw",
			"heavy":"FoundationSlam","hurt":"HitStun","block":"YellowGrind","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}
		"Milky": return {"idle":"Idle","walk":"KnuckleWalk","run":"KnuckleRun","light":"Attack",
			"heavy":"OverheadSlam","hurt":"Hurt","block":"Block","dodge":"Dodge","jump":"Jump","ko":"KO"}
		_: return {"idle":"Idle","walk":"Walk","run":"RunForward","light":"Hit1",
			"heavy":"Hit5","hurt":"HitStun","block":"Idle","dodge":"StrafeRight","jump":"Launch","ko":"Knockdown"}

func _family(id: String) -> String:
	# Unity FighterMoves.Family verbatim.
	if id.begins_with("Thema"): return "skater"
	if id.begins_with("Nate"): return "fists"
	if id.begins_with("Jeremy") or id in ["Chronos","Oscur","Nefarious","Mobius"]:
		return "caster"
	if id.begins_with("Gina") or id in ["Lyon","MaliceKing","Pink"]: return "blade"
	if id in ["Ramon","Monica","Natrena"]: return "gadget"
	return "brawler"

func _move_set(id: String) -> Dictionary:
	# {chain:[steps], heavy:step, special:step, family}
	var fam := _family(id)
	if CHAINS.has(id):
		var fm: Array = FAMILY_MOVES[fam]
		return {"chain": CHAINS[id], "heavy": fm[3], "special": fm[4], "family": fam}
	if id in ["Erica","EricaCombat"]:
		# Round 4: Erica's 3-step chain totalled 18.5 vs rivals' 34-43
		# (story CPU lost to Pink/Nefarious); fewer, heavier katana steps.
		return {"chain":[["Draw Sword",8.5,2.4,0.4,1.8,0.40,0.55,0],
			["Horizontal Slash",9.0,2.8,0.5,2.2,0.40,0.55,0],
			["Vertical Slash",10.0,3.2,0.8,1.6,0.40,0.55,0]],
			"heavy":["Overhead Chop",12.0,4.4,1.0,1.6,0.45,0.85,0],
			"special":["Delta Wave",9.5,4.0,1.2,0.0,0.55,0.60,0],"family":"blade"}
	if id == "Milky":
		return {"chain":[["Peel Jab",5.0,2.6,0.3,2.0,0.40,0.55,0],
			["Split Rush",6.0,3.4,0.6,3.0,0.42,0.55,0],
			["Cream Flick",6.5,3.6,1.0,1.8,0.45,0.55,0]],
			"heavy":["Banana Swipe",10.0,5.0,1.4,2.0,0.50,0.85,0],
			"special":["Custard Wave",8.0,4.6,1.6,0.0,0.60,0.60,0],"family":"brawler"}
	var fm2: Array = FAMILY_MOVES[fam]
	return {"chain":[fm2[0],fm2[1],fm2[2]],"heavy":fm2[3],"special":fm2[4],"family":fam}

func _clip_for(f: Dictionary, step_idx: int, step: Array) -> String:
	# Meshy video-to-motion clips for Jeremy/Gina/Thema/Nate chains;
	# other Unity cast uses shared bank Hit1-5 / Launch (hop).
	match f.id:
		"Erica":
			return "Katana_Combo" if step_idx < 2 else "Karen_Combo"
		"EricaCombat":
			return ["CombatDraw","DoubleSlash","DeltaExecution"][mini(step_idx,2)]
		"JeremyData":
			return ["DataClick","BufferOverflow","BlueScreenHowl"][mini(step_idx,2)]
		"NateBase":
			return ["BaseJab","MagmaRush","EruptionUpper"][mini(step_idx,2)]
		"ThemaBase":
			return ["BaseDraw","YellowGrind","FoundationSlam"][mini(step_idx,2)]
		"Jeremy":
			return ["VolumeClick","ShortSonicJab","BarrierRaise","BassUpper","StereoSweep","VoidHowl"][mini(step_idx,5)]
		"Gina":
			return ["ReadyChop","LeadPalm","ReverseChop","LowRoundhouse","JumpKnee","NeckChopFinish"][mini(step_idx,5)]
		"Thema":
			return ["BoardDraw","GrindDash","KickflipStrike","RailUpper","ShieldSpin","CometSlam"][mini(step_idx,5)]
		"Nate":
			return ["KnuckleCock","Jab","Cross","BlasterShot","SpikeGuard","MagmaUpper"][mini(step_idx,5)]
		"Pink":
			return ["DartFlick","ChainLash","ChainGuard","RisingLash","SweepingChain","PinkBarrage"][mini(step_idx,5)]
		"Simon":
			return ["KnucklePunch","OverheadHammer","SweepLow","ChestBeat","VaultRoll","GroundSlam"][mini(step_idx,5)]
		"MaliceKing":
			return ["DarkDraw","HorizontalRend","VerticalRend","ThrustOfMalice","RisingBlade","KingsExecution"][mini(step_idx,5)]
		"Nefarious":
			return ["DarkFlick","VoidLine","ShadowShield","VoidUpper","GraspingClaw","NefariousHowl"][mini(step_idx,5)]
		"Chronos":
			return ["ServoJab","PistonCross","StaticShield","UppercutProtocol","SweepProtocol","TimeStopSlam"][mini(step_idx,5)]
		"Oscur":
			return ["SkitterJab","WebFlick","CrouchGuard","Pounce","LegSweep","VenomDrop"][mini(step_idx,5)]
		"Mobius":
			return ["LoopFlick","RibbonLine","LoopShield","SpiralUpper","OrbitSweep","MobiusBloom"][mini(step_idx,5)]
		"Damon":
			return ["GazeJab", "StonePalm", "PetrifyGuard", "StoneUpper", "GroundCrackStomp", "BasiliskStare"][mini(step_idx,5)]
		"Lyon":
			return ["FrostDraw", "GaleSlash", "IceGuard", "RisingGale", "CycloneSweep", "AbsoluteZeroThrust"][mini(step_idx,5)]
		"Ramon":
			return ["MouseClickJab", "CableWhip", "TabletShield", "OverclockUpper", "CursorSweep", "SystemCrash"][mini(step_idx,5)]
		"Gordan":
			return ["GloveJab", "Cross", "ClinchGuard", "Hook", "BodyBlow", "KnockoutUpper"][mini(step_idx,5)]
		"Eric":
			return ["BrotherJab", "ShoulderTackle", "BearGuard", "WildHook", "DinnerTableSlam", "BigBrotherFinish"][mini(step_idx,5)]
		"Monica":
			return ["ScoldJab", "PurseSwing", "MomGuard", "Uppercut", "Sweep", "BecauseISaidSoSlam"][mini(step_idx,5)]
		"Natrena":
			return ["SparkJab", "GadgetSweep", "EnergyGuard", "RisingSpark", "SpinKick", "OverchargeBurst"][mini(step_idx,5)]
		"GinaPurple":
			return ["PurplePalm","SpinningChop","VioletFinish"][mini(step_idx,2)]
		"Milky":
			return ["Attack","OverheadSlam","SweepingClaw","LeapingBite","ChestBeat","OverheadSlam"][mini(step_idx,5)]
		_:
			if float(step[7]) > 0.0: return "Launch"
			return "Hit%d" % mini(step_idx + 1, 5)

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer: return n
	for c in n.get_children():
		var f := _find_anim(c)
		if f: return f
	return null

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D: return n
	for c in n.get_children():
		var f := _find_skeleton(c)
		if f: return f
	return null

func _model_aabb(root: Node) -> AABB:
	var out := AABB(); var first := true
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var a: AABB = mi.global_transform * mi.get_aabb()
			if first: out = a; first = false
			else: out = out.merge(a)
	return out

# ---------- scene building ----------
func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9; return m

func _build_lights() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-50, -30, 0); sun_light.light_energy = 1.25
	sun_light.shadow_enabled = not cpu_vs_cpu  # capture perf
	add_child(sun_light)
	fill_light = OmniLight3D.new()
	fill_light.position = Vector3(0, 4.5, 3.5); fill_light.light_energy = 0.0
	fill_light.omni_range = 16.0; fill_light.light_color = Color(0.85, 0.8, 1.0)
	add_child(fill_light)
	var env := WorldEnvironment.new(); env_res = Environment.new()
	env_res.background_mode = Environment.BG_COLOR
	env_res.background_color = Color(0.35, 0.55, 0.8)
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color(0.6, 0.65, 0.75)
	env_res.ambient_light_energy = 0.85
	env_res.adjustment_enabled = true
	env.environment = env_res; add_child(env)

const ARENA_BG := {
 "SuburbanStreet":Color(0.35,0.55,0.80),"Classroom2B":Color(0.42,0.36,0.30),
 "OakTreePark":Color(0.38,0.60,0.78),"DigitalWarehouse":Color(0.10,0.13,0.20),
 "BurgerBell":Color(0.36,0.56,0.82),"SchoolCourtyard":Color(0.40,0.58,0.80),
 "RoarHandDojo":Color(0.30,0.22,0.16),"MaliCavern":Color(0.16,0.12,0.30),
 "EclipseSky":Color(0.12,0.10,0.24),"BriefingRoom":Color(0.16,0.20,0.28)}
const ARENA_OFFSET := {  # x shift / extra z pushback so sets frame the fight
 "BurgerBell":Vector2(6.0,0.0),"Classroom2B":Vector2(0.0,-1.5),
 "SchoolCourtyard":Vector2(0.0,-1.5),
 "RoarHandDojo":Vector2(0.0,-1.5),
 "SuburbanStreet":Vector2(0.0,-1.0),"DigitalWarehouse":Vector2(0.0,-1.0)}
func _arena_lighting(arena_id: String) -> void:
	# Per-arena rig: indoor arenas get wall-toned backgrounds (no blue sky
	# indoors), BriefingRoom exposure pulled down (was blown white),
	# Malice Cavern (id MaliCavern) brightened with a violet fill.
	sun_light.light_energy = 1.25
	fill_light.light_energy = 0.0
	env_res.background_color = ARENA_BG.get(arena_id, Color(0.35, 0.55, 0.8))
	env_res.ambient_light_color = Color(0.6, 0.65, 0.75)
	env_res.ambient_light_energy = 0.85
	env_res.adjustment_brightness = 1.0
	env_res.adjustment_contrast = 1.0
	env_res.adjustment_saturation = 1.0
	match arena_id:
		"MaliCavern":
			# Round 4: floor was blown white (sun 1.8 + fill 2.2 +
			# ambient 1.5 + brightness 1.18 stacked).
			sun_light.light_energy = 1.05
			fill_light.light_energy = 0.8
			env_res.ambient_light_color = Color(0.62, 0.58, 0.80)
			env_res.ambient_light_energy = 0.90
			env_res.adjustment_brightness = 0.98
			env_res.adjustment_contrast = 1.04
			env_res.adjustment_saturation = 1.10
		"BriefingRoom":
			sun_light.light_energy = 0.85
			env_res.ambient_light_energy = 0.62
			env_res.adjustment_brightness = 0.82
			env_res.adjustment_contrast = 1.05
		"Classroom2B", "RoarHandDojo":
			sun_light.light_energy = 1.05
			env_res.ambient_light_color = Color(0.72, 0.66, 0.58)
			env_res.adjustment_brightness = 0.96
		"DigitalWarehouse", "EclipseSky":
			fill_light.light_energy = 1.2
			env_res.ambient_light_energy = 1.0

func _build_arena(idx: int) -> void:
	sel_arena = idx
	var cam_cfg: Array = ARENA_CAM[ARENAS[idx][0]]
	bound_x = cam_cfg[4]
	_arena_lighting(ARENAS[idx][0])
	if camera: camera.fov = cam_cfg[3]
	for c in arena_root.get_children(): c.queue_free()
	# ground collision always (arena GLB is visual; Unity StageDress equivalent)
	var ground := MeshInstance3D.new(); var gm := BoxMesh.new()
	# Round 5: floor runs past the bottom of the frame (front edge z=6,
	# behind the camera near plane) so no floating slab edge is visible;
	# colour per arena so it reads as that arena's floor, not a grey slab.
	var floor_col: Color = {"BurgerBell": Color(0.23, 0.23, 0.26),
		"SuburbanStreet": Color(0.30, 0.30, 0.33), "Classroom2B": Color(0.55, 0.44, 0.32),
		"OakTreePark": Color(0.30, 0.48, 0.26), "DigitalWarehouse": Color(0.20, 0.24, 0.32),
		"SchoolCourtyard": Color(0.52, 0.48, 0.44), "RoarHandDojo": Color(0.62, 0.50, 0.36),
		"MaliCavern": Color(0.16, 0.13, 0.24), "EclipseSky": Color(0.22, 0.20, 0.34),
		"BriefingRoom": Color(0.26, 0.30, 0.38)}.get(ARENAS[idx][0], Color(0.16, 0.15, 0.18))
	gm.size = Vector3(36, 0.4, 18); gm.material = _mat(floor_col)
	ground.mesh = gm; ground.position = Vector3(0, -0.22, -3.0); arena_root.add_child(ground)
	ground.set_meta("floor_front_z", 6.0)
	# Backdrop wall/sky plane fills empty frame edges (Burger Bell right
	# side was bare sky; indoor arenas read as rooms, not sky).
	var back := MeshInstance3D.new(); var bm2 := QuadMesh.new()
	bm2.size = Vector2(76, 26)
	var bmat := _mat(ARENA_BG.get(ARENAS[idx][0], Color(0.35, 0.55, 0.8)).darkened(0.12))
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm2.material = bmat; back.mesh = bm2
	back.position = Vector3(0, 7.0, -30.0); arena_root.add_child(back)
	var body := StaticBody3D.new(); var shape := CollisionShape3D.new(); var bx := BoxShape3D.new()
	bx.size = Vector3(20, 1, 8); shape.shape = bx; body.add_child(shape)
	body.position = Vector3(0, -0.5, 0); arena_root.add_child(body)
	var path := "res://assets/port/arenas/%s.glb" % ARENAS[idx][0]
	# Round 6: BurgerBell's merged GLB (black diagonal shard, hollow facade)
	# is no longer loaded or shipped in the web pack at all — the solid
	# procedural facade in _arena_dressing is the arena.
	if ARENAS[idx][0] == "BurgerBell":
		pass
	elif ResourceLoader.exists(path):
		var inst: Node3D = load(path).instantiate()
		arena_root.add_child(inst)
		# Unity FitArenaScale/GroundMeshyArena: arena native scale (StreetFloor
		# already fight-sized 14-26m), deck top grounded to y~0.
		var floor_node := inst.find_child("StreetFloor", true, false)
		if floor_node is MeshInstance3D:
			var fa0: AABB = (floor_node as MeshInstance3D).global_transform * (floor_node as MeshInstance3D).get_aabb()
			# Unity FitArenaScale: floor longest 14-26m keep; <14 -> 16, >26 -> 24
			# (SuburbanStreet shape: 72m long axis keep).
			var longest := maxf(fa0.size.x, fa0.size.z)
			if ARENAS[idx][0] != "SuburbanStreet" and longest > 0.01 \
					and (longest < 14.0 or longest > 26.0):
				var target := 16.0 if longest < 14.0 else 24.0
				inst.scale *= target / longest
				print("PORT arena fit ", ARENAS[idx][0], " floor ", longest, " -> ", target)
			var fa: AABB = (floor_node as MeshInstance3D).global_transform * (floor_node as MeshInstance3D).get_aabb()
			# BurgerBell visible parking surface sits ~1.05m above its StreetFloor
			var sink := 1.05 if ARENAS[idx][0] == "BurgerBell" else 0.0
			var off: Vector2 = ARENA_OFFSET.get(ARENAS[idx][0], Vector2.ZERO)
			inst.position += Vector3(off.x - (fa.position.x + fa.size.x * 0.5),
				-(fa.position.y + fa.size.y) - sink,
				float(ARENA_CAM[ARENAS[idx][0]][5]) + off.y - (fa.position.z + fa.size.z * 0.5))
			print("PORT arena ", ARENAS[idx][0], " streetfloor=", fa.size, " aabb=", _model_aabb(inst).size)
		else:
			var a := _model_aabb(inst)
			inst.position += Vector3(-(a.position.x + a.size.x * 0.5), -a.position.y,
				2.0 - (a.position.z + a.size.z))
			print("PORT arena ", ARENAS[idx][0], " no StreetFloor aabb=", _model_aabb(inst).size)
	else:
		_missing_asset(path)
	# Foreground clip: arena GLBs are ONE merged mesh (desks+walls+floor),
	# so per-mesh culling never hid the Classroom desks. A cutaway shader
	# discards arena fragments camera-side of the fight plane (z > -1.1,
	# above floor level) in every arena; backdrop/floor stay intact.
	var arena_tint: Color = {"MaliCavern": Color(0.74, 0.70, 0.88),
		"DigitalWarehouse": Color(0.82, 0.90, 1.08),
		"BurgerBell": Color(1.04, 1.0, 0.94)}.get(ARENAS[idx][0], Color.WHITE)
	var stack: Array = [arena_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n is MeshInstance3D and n != ground and n != back:
			_apply_arena_clip(n as MeshInstance3D, arena_tint)
	_arena_dressing(ARENAS[idx][0])

const ARENA_CLIP_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_col : source_color = vec4(1.0);
uniform float roughness_v = 0.9;
uniform float metallic_v = 0.0;
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (world_pos.z > 0.9) discard;  // floor foreground slab (bottom 30% of frame)
	if (world_pos.z > -1.1 && world_pos.y > 0.12) discard;
	vec4 tex = texture(albedo_tex, UV);
	ALBEDO = tex.rgb * albedo_col.rgb;
	ROUGHNESS = roughness_v;
	METALLIC = metallic_v;
}
"""
func _apply_arena_clip(mi: MeshInstance3D, tint := Color.WHITE) -> void:
	if not mi.mesh: return
	for si in mi.mesh.get_surface_count():
		var m: Material = mi.get_surface_override_material(si)
		if m == null: m = mi.mesh.surface_get_material(si)
		if m is ShaderMaterial: continue
		var sh := Shader.new(); sh.code = ARENA_CLIP_SHADER
		var sm := ShaderMaterial.new(); sm.shader = sh
		if m is StandardMaterial3D:
			var std := m as StandardMaterial3D
			if std.albedo_texture: sm.set_shader_parameter("albedo_tex", std.albedo_texture)
			sm.set_shader_parameter("albedo_col", std.albedo_color * tint)
			sm.set_shader_parameter("roughness_v", std.roughness)
			sm.set_shader_parameter("metallic_v", std.metallic)
		mi.set_surface_override_material(si, sm)

func _dress_box(pos: Vector3, size: Vector3, c: Color, rot_y := 0.0, tag := "") -> void:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new()
	bm.size = size; bm.material = _mat(c)
	mi.mesh = bm; mi.position = pos; mi.rotation_degrees.y = rot_y
	if tag != "": mi.set_meta(tag, true)
	arena_root.add_child(mi)

func _dress_cyl(pos: Vector3, r: float, h: float, c: Color) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r; cm.height = h
	cm.material = _mat(c); mi.mesh = cm; mi.position = pos
	arena_root.add_child(mi)

func _contact_shadow(pos: Vector3, size: Vector3) -> void:
	# Soft dark ground patch so props/fighters sit ON the floor instead of
	# floating over a flat slab (round 6; sun shadows alone read too faint
	# on the Burger Bell asphalt foreground).
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new()
	bm.size = Vector3(size.x, 0.02, size.z)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.02, 0.04, 0.30)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = m; mi.mesh = bm
	mi.position = Vector3(pos.x, 0.016, pos.z)
	mi.set_meta("contact_shadow", true)
	arena_root.add_child(mi)

func _dress_label(text: String, pos: Vector3, px: int, col: Color) -> void:
	var l := Label3D.new()
	l.text = text; l.font_size = px; l.pixel_size = 0.0038
	l.modulate = col; l.outline_size = 10
	l.outline_modulate = Color(0.08, 0.06, 0.04)
	l.position = pos; l.set_meta("dress_label", text)
	arena_root.add_child(l)

func _arena_dressing(arena_id: String) -> void:
	# Round 4 set dressing, all behind the fight plane (z <= -1.6) or
	# far to the sides, so nothing hides the fighters. The merged GLBs
	# read hollow after the cutaway clip; solid props fill them.
	# Round 5: court lines on every floor so the slab reads as a stage.
	var line_col: Color = {"BurgerBell": Color(0.95, 0.80, 0.30),
		"MaliCavern": Color(0.65, 0.45, 1.0), "EclipseSky": Color(0.95, 0.60, 0.30),
		"DigitalWarehouse": Color(0.30, 0.85, 1.0)}.get(arena_id, Color(0.90, 0.90, 0.88))
	_dress_box(Vector3(0, 0.012, 1.45), Vector3(17, 0.024, 0.14), line_col)
	_dress_box(Vector3(0, 0.012, -1.65), Vector3(17, 0.024, 0.14), line_col)
	# Centre mark is a painted RING, not a solid mustard disc (round 7:
	# the filled cylinder read as a mustard puddle under the fighters).
	var ring := MeshInstance3D.new(); var tm := TorusMesh.new()
	tm.inner_radius = 0.70; tm.outer_radius = 1.00; tm.rings = 48; tm.ring_segments = 6
	tm.material = _mat(line_col.darkened(0.12)); ring.mesh = tm
	ring.position = Vector3(0, 0.02, -0.1); ring.scale.y = 0.14
	ring.set_meta("centre_ring", true)  # round 9: pixel-tested hollow, not a manhole disc
	arena_root.add_child(ring)
	match arena_id:
		"BurgerBell":
			# Solid facade replacing the sliced GLB: wall, roof trim,
			# striped awning, glass windows, door, and a sign that sits
			# fully inside the frame (left of the timer, below the HUD).
			_dress_box(Vector3(0, 2.35, -5.6), Vector3(18.5, 4.7, 0.5), Color(0.96, 0.90, 0.78))
			_dress_box(Vector3(0, 4.85, -5.6), Vector3(19.0, 0.35, 0.8), Color(0.78, 0.20, 0.16))
			_dress_box(Vector3(0, 0.28, -5.3), Vector3(18.5, 0.56, 0.25), Color(0.78, 0.20, 0.16))
			for i in 10:  # awning stripes
				_dress_box(Vector3(-7.6 + i * 1.7, 3.55, -5.05), Vector3(1.65, 0.55, 0.7),
					Color(0.85, 0.25, 0.20) if i % 2 == 0 else Color(0.98, 0.96, 0.90))
			for i in 5:  # windows with frames
				var wx := -6.8 + i * 3.4
				_dress_box(Vector3(wx, 2.05, -5.32), Vector3(2.5, 1.9, 0.12), Color(0.35, 0.28, 0.22))
				_dress_box(Vector3(wx, 2.05, -5.25), Vector3(2.25, 1.65, 0.08), Color(0.55, 0.78, 0.88))
				_dress_box(Vector3(wx, 2.05, -5.20), Vector3(0.09, 1.65, 0.05), Color(0.35, 0.28, 0.22))
			_dress_box(Vector3(8.15, 1.45, -5.32), Vector3(1.3, 2.9, 0.14), Color(0.45, 0.25, 0.16))  # door
			_dress_box(Vector3(-4.6, 4.28, -5.28), Vector3(5.6, 0.95, 0.16), Color(0.16, 0.16, 0.22))  # sign board
			var sign := Label3D.new()
			sign.text = "BURGER BELL"; sign.font_size = 160; sign.pixel_size = 0.0038
			sign.modulate = Color(1.0, 0.82, 0.30); sign.outline_size = 18
			sign.outline_modulate = Color(0.55, 0.12, 0.08)
			sign.position = Vector3(-4.6, 4.28, -5.15); arena_root.add_child(sign)
			# Burger icon right of the sign: bun / lettuce / patty / bun.
			_dress_cyl(Vector3(0.15, 4.52, -5.25), 0.34, 0.20, Color(0.95, 0.72, 0.38))
			_dress_cyl(Vector3(0.15, 4.38, -5.25), 0.38, 0.08, Color(0.35, 0.80, 0.35))
			_dress_cyl(Vector3(0.15, 4.28, -5.25), 0.36, 0.12, Color(0.42, 0.25, 0.14))
			_dress_cyl(Vector3(0.15, 4.14, -5.25), 0.34, 0.16, Color(0.95, 0.72, 0.38))
			for i in 6:  # parking lines in front of the facade
				_dress_box(Vector3(-7.5 + i * 3.0, 0.014, -3.9), Vector3(0.14, 0.028, 1.9), Color(0.92, 0.92, 0.90))
			_dress_box(Vector3(-3.4, 0.55, -2.0), Vector3(4.6, 1.1, 0.9), Color(0.85, 0.30, 0.22))  # counter
			_dress_box(Vector3(-3.4, 1.16, -2.0), Vector3(4.8, 0.12, 1.05), Color(0.95, 0.92, 0.85))
			# Menu boards on posts rooted in the counter (round 6: they
			# floated blank over the windows). Text faces the camera.
			var menus := [["BURGERS", "Bell Burger  6", "Double Bell  9", "Chicken Bell  7"],
				["SIDES", "Fries  3", "Onion Rings  4", "Salad  5"],
				["DRINKS", "Soda  2", "Shake  4", "Iced Tea  2"]]
			for i in 3:
				# Posts stand ON the counter top (y 1.22, z -2.35 inside the
				# counter footprint) and meet the board bottom (y 1.95);
				# round 6 posts/board sat behind the counter, floating.
				# Round 12: boards sat at fighter head height (y 2.45)
				# and were hidden/clipped behind fighters. Raised to
				# y 2.82 (top 3.28, under the awning) on longer posts,
				# spread wider so all three read at once.
				var mx := -5.6 + i * 2.2
				_dress_box(Vector3(mx - 0.55, 1.79, -2.35), Vector3(0.09, 1.14, 0.09), Color(0.30, 0.30, 0.34))
				_dress_box(Vector3(mx + 0.55, 1.79, -2.35), Vector3(0.09, 1.14, 0.09), Color(0.30, 0.30, 0.34))
				_dress_box(Vector3(mx, 2.86, -2.35), Vector3(1.55, 1.02, 0.1), Color(0.16, 0.18, 0.24))  # round 14 taller board
				_dress_box(Vector3(mx, 2.86, -2.28), Vector3(1.38, 0.86, 0.04), Color(0.98, 0.80, 0.35))
				# Round 13: third line sat on/below the board's bottom
				# edge (clipped). Tighter stack, all inside the yellow.
				_dress_label(menus[i][0], Vector3(mx, 3.14, -2.23), 54, Color(0.45, 0.10, 0.06))
				for j in 3:
					_dress_label(menus[i][j + 1], Vector3(mx, 2.94 - j * 0.17, -2.23), 34, Color(0.16, 0.12, 0.08))  # round 14 bottom line 2.60, clear of board edge (2.43)
			_contact_shadow(Vector3(-3.4, 0, -2.0), Vector3(5.4, 0, 1.7))  # counter
			for i in 4:  # stools with legs + contact shadows
				var sx := -5.2 + i * 1.25
				_dress_cyl(Vector3(sx, 0.80, -1.35), 0.28, 0.12, Color(0.75, 0.22, 0.18))
				_dress_cyl(Vector3(sx, 0.38, -1.35), 0.07, 0.76, Color(0.35, 0.35, 0.40))
				_dress_cyl(Vector3(sx, 0.04, -1.35), 0.24, 0.08, Color(0.30, 0.30, 0.34))
				_contact_shadow(Vector3(sx, 0, -1.35), Vector3(0.85, 0, 0.85))
			for i in 2:  # booth tables right side
				_dress_box(Vector3(3.6 + i * 2.6, 0.42, -3.4), Vector3(1.5, 0.84, 0.8), Color(0.45, 0.28, 0.16))
				_dress_box(Vector3(3.6 + i * 2.6, 0.90, -3.4), Vector3(1.7, 0.1, 1.0), Color(0.95, 0.92, 0.85))
				_dress_box(Vector3(3.6 + i * 2.6, 0.55, -4.15), Vector3(1.7, 1.1, 0.35), Color(0.70, 0.20, 0.16))
				_contact_shadow(Vector3(3.6 + i * 2.6, 0, -3.6), Vector3(2.3, 0, 2.0))
			# Foreground (round 6: bottom ~35% was blank asphalt): painted
			# parking bays, a curb strip and planters at the frame edges,
			# all camera-side but low/at the sides so fighters stay clear.
			for i in 7:
				_dress_box(Vector3(-7.5 + i * 2.5, 0.014, 3.3), Vector3(0.10, 0.028, 1.7), Color(0.62, 0.62, 0.60))
			_dress_box(Vector3(0, 0.05, 4.55), Vector3(19, 0.10, 0.35), Color(0.55, 0.55, 0.58))
			_dress_box(Vector3(0, 0.105, 4.55), Vector3(19, 0.02, 0.10), Color(0.95, 0.80, 0.30))
			for px in [-8.75, 8.75]:
				# Round 8: x +-7.3 sat INSIDE Burger bound_x=8.0 at z 2.7
				# (camera side), occluding a fighter backed to the wall.
				# Inner edge now 8.1 > bound: foreground framing only,
				# never over the fight lane. Lower top (0.55 m) too.
				_dress_box(Vector3(px, 0.20, 2.7), Vector3(1.3, 0.40, 0.8), Color(0.62, 0.45, 0.34), 0.0, "planter")
				_dress_box(Vector3(px, 0.475, 2.7), Vector3(1.15, 0.15, 0.68), Color(0.25, 0.55, 0.28), 0.0, "planter")
				_contact_shadow(Vector3(px, 0, 2.7), Vector3(1.9, 0, 1.3))
		"DigitalWarehouse":
			for i in 5:  # crate stacks
				var cx := -6.4 + i * 3.2
				_dress_box(Vector3(cx, 0.55, -4.6), Vector3(1.5, 1.1, 1.5), Color(0.55, 0.42, 0.26), 8.0 * (i % 2))
				_dress_box(Vector3(cx + 0.2, 1.55, -4.6), Vector3(1.2, 0.9, 1.2), Color(0.62, 0.48, 0.30), -6.0 * (i % 2))
			for i in 3:  # shelf uprights + glowing data strips
				_dress_box(Vector3(-5.5 + i * 5.5, 1.9, -6.2), Vector3(3.6, 3.8, 0.5), Color(0.22, 0.28, 0.38))
				for j in 3:
					var strip := MeshInstance3D.new(); var sb := BoxMesh.new()
					sb.size = Vector3(3.2, 0.09, 0.06)
					var sm2 := _mat(Color(0.25, 0.85, 1.0))
					sm2.emission_enabled = true; sm2.emission = Color(0.2, 0.8, 1.0)
					sm2.emission_energy_multiplier = 1.2
					sb.material = sm2; strip.mesh = sb
					strip.position = Vector3(-5.5 + i * 5.5, 1.0 + j * 1.05, -5.92)
					arena_root.add_child(strip)
			for i in 3:  # barrels
				_dress_cyl(Vector3(5.8 + i * 0.95, 0.5, -2.6), 0.34, 1.0, Color(0.20, 0.42, 0.65))
		"Classroom2B":
			_dress_box(Vector3(0, 2.2, -5.6), Vector3(6.4, 2.2, 0.15), Color(0.14, 0.30, 0.22))  # blackboard
			_dress_box(Vector3(0, 2.2, -5.5), Vector3(6.0, 1.9, 0.05), Color(0.18, 0.38, 0.28))
			for r in 2:
				for i in 4:  # solid desks with legs (cutaway sliced the GLB ones)
					var dx := -4.8 + i * 3.1; var dz := -2.6 - r * 1.7
					_dress_box(Vector3(dx, 0.78, dz), Vector3(1.5, 0.09, 0.85), Color(0.78, 0.62, 0.40))
					_dress_box(Vector3(dx - 0.62, 0.38, dz), Vector3(0.09, 0.76, 0.7), Color(0.35, 0.35, 0.40))
					_dress_box(Vector3(dx + 0.62, 0.38, dz), Vector3(0.09, 0.76, 0.7), Color(0.35, 0.35, 0.40))
					_dress_box(Vector3(dx, 0.45, dz - 0.75), Vector3(0.85, 0.9, 0.1), Color(0.30, 0.42, 0.62))
		"BriefingRoom":
			_dress_box(Vector3(0, 0.5, -3.6), Vector3(5.6, 1.0, 1.4), Color(0.24, 0.28, 0.36))
			_dress_box(Vector3(0, 2.6, -5.4), Vector3(5.2, 2.4, 0.12), Color(0.10, 0.30, 0.42))
			_dress_box(Vector3(0, 2.6, -5.32), Vector3(4.8, 2.0, 0.04), Color(0.20, 0.65, 0.85))
		"RoarHandDojo":
			for i in 4:
				_dress_box(Vector3(-4.5 + i * 3.0, 0.06, -3.0), Vector3(2.7, 0.12, 1.9),
					Color(0.72, 0.30, 0.22) if i % 2 == 0 else Color(0.85, 0.78, 0.62))
			_dress_box(Vector3(0, 2.7, -5.2), Vector3(3.4, 1.5, 0.1), Color(0.92, 0.88, 0.78))
			_dress_box(Vector3(0, 2.7, -5.13), Vector3(0.5, 1.1, 0.04), Color(0.65, 0.16, 0.12))
		"MaliCavern":
			for i in 6:  # violet crystals
				var cr := MeshInstance3D.new(); var pm := PrismMesh.new()
				pm.size = Vector3(0.55, 1.5 + 0.35 * (i % 3), 0.55)
				var cm2 := _mat(Color(0.55, 0.30, 0.90))
				cm2.emission_enabled = true; cm2.emission = Color(0.5, 0.2, 0.9)
				cm2.emission_energy_multiplier = 0.30
				pm.material = cm2; cr.mesh = pm
				cr.position = Vector3(-7.0 + i * 2.8, 0.6, -3.4 - 0.5 * (i % 2))
				cr.rotation_degrees = Vector3(0, 24.0 * i, 7.0 - 3.0 * (i % 3))
				arena_root.add_child(cr)
		"EclipseSky":
			var moon := MeshInstance3D.new(); var mm := SphereMesh.new()
			mm.radius = 1.5; mm.height = 3.0
			var mmat := _mat(Color(0.92, 0.88, 0.78)); mmat.emission_enabled = true
			mmat.emission = Color(0.85, 0.80, 0.65); mmat.emission_energy_multiplier = 0.7
			mm.material = mmat; moon.mesh = mm; moon.position = Vector3(5.8, 5.6, -12)
			arena_root.add_child(moon)
			for i in 4:
				_dress_box(Vector3(-6.6 + i * 4.4, 1.5, -4.2), Vector3(0.7, 3.0, 0.7), Color(0.30, 0.26, 0.44))
				_dress_box(Vector3(-6.6 + i * 4.4, 3.12, -4.2), Vector3(1.0, 0.24, 1.0), Color(0.85, 0.55, 0.25))
		"SuburbanStreet":
			for i in 7:
				_dress_box(Vector3(-7.5 + i * 2.5, 0.5, -3.2), Vector3(2.3, 1.0, 0.5), Color(0.20, 0.36, 0.19))
			_dress_cyl(Vector3(6.8, 1.5, -2.6), 0.09, 3.0, Color(0.35, 0.35, 0.38))
			_dress_box(Vector3(6.8, 3.05, -2.6), Vector3(0.7, 0.18, 0.18), Color(0.95, 0.85, 0.45))
		"OakTreePark":
			# Dirt path over the fight lane covers the GLB-grass/procedural-
			# floor seam (clip discards GLB at z>0.9, colours never matched).
			_dress_box(Vector3(0, 0.006, -0.1), Vector3(17, 0.012, 3.4), Color(0.55, 0.44, 0.30), 0.0, "oak_path")
			for tx in [-8.6, 8.6]:  # trees framing the stage
				_dress_cyl(Vector3(tx, 1.4, -6.0), 0.22, 2.8, Color(0.40, 0.28, 0.18))
				var canopy := MeshInstance3D.new(); var sm3 := SphereMesh.new()
				sm3.radius = 1.25; sm3.height = 2.2; sm3.material = _mat(Color(0.22, 0.52, 0.24))
				canopy.mesh = sm3; canopy.position = Vector3(tx, 3.5, -6.0)
				arena_root.add_child(canopy)
			for i in 3:  # benches WITH legs + contact shadows (seats floated)
				var bx2 := -5.0 + i * 5.0
				_dress_box(Vector3(bx2, 0.45, -3.0), Vector3(2.2, 0.12, 0.6), Color(0.52, 0.36, 0.20), 0.0, "oak_bench")
				_dress_box(Vector3(bx2, 0.85, -3.32), Vector3(2.2, 0.55, 0.1), Color(0.52, 0.36, 0.20), 0.0, "oak_bench")
				for lx in [-0.95, 0.95]:
					_dress_box(Vector3(bx2 + lx, 0.20, -3.0), Vector3(0.12, 0.40, 0.5), Color(0.30, 0.30, 0.34), 0.0, "oak_bench_leg")
					_dress_box(Vector3(bx2 + lx, 0.62, -3.32), Vector3(0.10, 0.85, 0.10), Color(0.30, 0.30, 0.34), 0.0, "oak_bench_leg")
				_contact_shadow(Vector3(bx2, 0, -3.05), Vector3(2.6, 0, 1.1))
			for bx3 in [-8.2, 8.2]:  # bins at the edges, not in the fight lane
				_dress_cyl(Vector3(bx3, 0.5, -2.4), 0.32, 1.0, Color(0.25, 0.45, 0.30))
				_contact_shadow(Vector3(bx3, 0, -2.4), Vector3(0.9, 0, 0.9))
		"SchoolCourtyard":
			for i in 9:  # fence posts behind the planters
				_dress_box(Vector3(-8.0 + i * 2.0, 0.85, -4.6), Vector3(0.12, 1.7, 0.12), Color(0.45, 0.47, 0.52))
			_dress_box(Vector3(0, 1.55, -4.6), Vector3(16.5, 0.1, 0.08), Color(0.45, 0.47, 0.52))
			for i in 4:
				_dress_box(Vector3(-6.0 + i * 4.0, 0.4, -3.2), Vector3(2.0, 0.8, 0.9), Color(0.62, 0.45, 0.34))
				_dress_box(Vector3(-6.0 + i * 4.0, 0.95, -3.2), Vector3(1.8, 0.35, 0.7), Color(0.32, 0.55, 0.30))
			_dress_cyl(Vector3(7.2, 2.2, -3.4), 0.07, 4.4, Color(0.75, 0.78, 0.82))
			_dress_box(Vector3(6.65, 4.05, -3.4), Vector3(1.1, 0.62, 0.05), Color(0.20, 0.45, 0.80))

func _missing_asset(path: String) -> void:
	# Clear, actionable message (assets are not in the GitHub repo;
	# download assets/ per ASSETS.md / R2 manifest into project root).
	var msg := "MISSING ASSET: %s — download assets/ per ASSETS.md (R2 manifest) into the project root, then re-import." % path
	printerr(msg)
	print(msg)
	if hud.has("center") and hud.center: hud.center.text = "MISSING ASSET — see console / ASSETS.md"

func _ground_fighter(f: Dictionary) -> void:
	# New Meshy Fighting_Idle (Idle) is grounded/upright on its own; only
	# a small per-fighter idle_drop if its lowest toe bone still floats.
	# The remaining shared-bank clips (Walk/Hit/Strafe/Launch...) still
	# float by the old amount, kept in SHARED_GROUND_DROP. Erica/Gina/
	# Milky use their own clips and are already grounded.
	if f.id in ["Erica", "Gina", "Milky"]: return
	f.ground_drop = float(SHARED_GROUND_DROP.get(f.id, 0.0))
	var skel := _find_skeleton(f.model)
	var idle_clip: String = "Idle" if f.anim and f.anim.has_animation("Idle") else f.map.get("idle", "Idle")
	if not skel or not f.anim or not f.anim.has_animation(idle_clip): return
	var min_y := 1e9
	var ilen: float = f.anim.get_animation(idle_clip).length
	for frac in [0.0, 0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875]:
		f.anim.play(idle_clip); f.anim.seek(frac * ilen, true)
		for bn in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
			for i in skel.get_bone_count():
				if skel.get_bone_name(i).ends_with(bn):
					var y: float = (skel.global_transform * skel.get_bone_global_pose(i).origin).y
					min_y = minf(min_y, y)
	if f.id == "MaliceKing": min_y += 0.12  # cloak base floated; seat him
	if min_y < 1e8:
		# Signed: most fighters float a touch, MaliceKing's long legs sink
		# below ground in the retarget and need raising instead.
		# Toe bone sits ~0.10 above the sole when floating; when the clip
		# already sinks below ground (MaliceKing cloak/legs) do not add
		# the extra 0.10 raise that left him floating.
		f.idle_drop = clampf(min_y - 0.10, -0.80, 0.80) if min_y > 0.0 else clampf(min_y, -0.80, 0.0)
		print("PORT ground ", f.id, " shared_drop=", snappedf(f.ground_drop, 0.01),
			" idle_min_y=", snappedf(min_y, 0.01), " idle_drop=", snappedf(f.idle_drop, 0.01))

func _make_fighter(id: String, pos: Vector3, is_player: bool) -> Dictionary:
	var root := CharacterBody3D.new(); root.position = pos
	root.process_mode = Node.PROCESS_MODE_PAUSABLE  # anims freeze on pause
	add_child(root)
	var cap_shape := CollisionShape3D.new(); var cap := CapsuleShape3D.new()
	cap.radius = 0.35; cap.height = 1.6; cap_shape.shape = cap
	cap_shape.position = Vector3(0, 0.85, 0); root.add_child(cap_shape)
	var fpath := _fighter_path(id)
	if not ResourceLoader.exists(fpath):
		_missing_asset(fpath)
		fpath = "res://assets/erica.glb"  # fallback so the game still runs
	var model: Node3D = load(fpath).instantiate()
	model.scale = Vector3.ONE * _fighter_scale(id)
	root.add_child(model)
	var anim := _find_anim(model)
	if anim:
		for n in anim.get_animation_list():
			if n in ["Idle","Walk","Walking","Running","Run","RunForward","RunBack",
					"KnuckleWalk","KnuckleRun","FlyIdle"]:
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		var idle_name: String = _anim_map(id).get("idle", "Idle")
		if anim.has_animation(idle_name):
			# Simon idle is the standing-guard window of Block: pingpong so
			# it never freezes in an end pose or snaps back to the crouch.
			anim.get_animation(idle_name).loop_mode = \
				Animation.LOOP_PINGPONG if id in ["Simon", "MaliceKing"] else Animation.LOOP_LINEAR
		_make_inplace(anim)
	# hurt volume (Unity HurtVolume r=0.35, scaled to display size)
	var hurt := Area3D.new(); hurt.collision_layer = 2; hurt.collision_mask = 0
	hurt.monitoring = false
	var hs := CollisionShape3D.new(); var sph := SphereShape3D.new(); sph.radius = 0.55
	hs.shape = sph; hs.position = Vector3(0, 1.45, 0); hurt.add_child(hs); root.add_child(hurt)
	# hit volume (Unity HitVolume), enabled only during strike active frames
	var hit := Area3D.new(); hit.collision_layer = 4; hit.collision_mask = 2
	hit.monitoring = true
	var hts := CollisionShape3D.new(); var hsph := SphereShape3D.new(); hsph.radius = 0.68
	hts.shape = hsph; hts.position = Vector3(0, 1.5, 1.15)  # local +Z = facing dir (root profile-rotated); hts.disabled = true
	hit.add_child(hts); root.add_child(hit)
	# No floating Label3D name (Visual Mastery): names live in the HUD.
	# Block guard bubble: reads as a guard even where the clip is subtle.
	var guard := MeshInstance3D.new(); var gsm := SphereMesh.new()
	gsm.radius = 0.85; gsm.height = 1.7
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.35, 0.85, 1.0, 0.28)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gsm.material = gmat; guard.mesh = gsm
	guard.scale = Vector3(1.0, 1.0, 0.35); guard.position = Vector3(0, 1.45, 0.75)
	guard.visible = false; root.add_child(guard)
	var st := _stats(id)
	var f := {"id": id, "root": root, "model": model, "anim": anim, "map": _anim_map(id),
		"hp": float(st[0]) * HP_SCALE, "max_hp": float(st[0]) * HP_SCALE, "speed_mul": float(st[1]),
		"dmg_mul": float(st[2]), "reach_mul": float(st[3]), "data": 0.0, "facing": 1.0 if is_player else -1.0,
		"state": "Idle", "lock": 0.0, "hurt": hurt, "hit": hit, "hit_shape": hts,
		"chain": 0, "chain_timer": 0.0, "last_move": "", "vy": 0.0, "special_cd": 0.0,
		"is_player": is_player, "ground_drop": 0.0, "idle_drop": 0.0, "weapon": null, "weapons": [], "board": {}, "board_state": "",
		"anim_key": "", "ground_target": 0.0, "ground_cur": 0.0,
		"guard": guard, "base_scale": _fighter_scale(id), "crouching": false,
		"dodge_vx": 0.0, "guard_strain": 0.0}
	# Blob contact shadow (round 6): grounds the fighter on flat floors
	# where the sun shadow is faint/off-frame. Counteracts root height in
	# _process so it stays on the floor while jumping.
	# Radial-falloff quad: the round-6 hard-edged cylinder read as a
	# solid dark disc glued to the fighter, not a shadow.
	var blob := MeshInstance3D.new(); var bqm := QuadMesh.new()
	# Sized to the fighter (Simon/Mobius wider than Milky/Gina), alpha
	# driven per-frame in _process so it shrinks AND fades with height.
	var blob_d := 1.35 * clampf(_fighter_scale(id) / 1.8, 0.82, 1.30)
	bqm.size = Vector2(blob_d, blob_d); bqm.orientation = PlaneMesh.FACE_Y
	var bsh := Shader.new()
	bsh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never;\nuniform float alpha_v = 0.50;\nvoid fragment() { float d = distance(UV, vec2(0.5)) * 2.0; ALBEDO = vec3(0.01, 0.01, 0.03); ALPHA = alpha_v * (1.0 - smoothstep(0.25, 1.0, d)); }"
	var bmat := ShaderMaterial.new(); bmat.shader = bsh; bmat.render_priority = 2  # draw over floor decals/lines
	# Round 9: shader used smoothstep(1.0, 0.25, d) — reversed edges are
	# undefined in GLSL and Mesa returned 0, so the blob was invisible
	# in every screenshot while node-valid tests passed.
	bqm.material = bmat; blob.mesh = bqm
	blob.position = Vector3(0, 0.02, 0); blob.set_meta("contact_shadow", true)
	root.add_child(blob)
	f["blob_shadow"] = blob
	f["blob_mat"] = bmat
	_apply_visual_tint(f)
	# Round 13: Chronos cage was the shard filter punching holes in
	# flat hologram-panel shells; panels removed from the GLB and
	# weights smoothed offline, so no runtime filter (it holed him).
	_add_accessory(f)
	_ground_fighter(f)
	_mount_weapon(f)
	_add_erica_ik(f)
	_play(f, "idle")
	f.ground_cur = f.ground_target  # spawn already grounded, no slide-in
	f.model.position.y = f.ground_cur
	return f

const SKIN_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D metallic_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_tex : filter_linear_mipmap, repeat_enable;
uniform float has_normal = 0.0;
uniform float has_emission_tex = 0.0;
uniform float has_metallic_tex = 0.0;
uniform float has_roughness_tex = 0.0;
uniform float has_ao_tex = 0.0;
uniform vec4 albedo_col : source_color = vec4(1.0);
uniform vec4 emission_col : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float emission_mul = 0.0;
uniform float roughness_v = 0.85;
uniform float metallic_v = 0.0;
uniform float metallic_specular_v = 0.5;
uniform vec4 metallic_chan = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 roughness_chan = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 ao_chan = vec4(1.0, 0.0, 0.0, 0.0);
uniform float ao_light_affect_v = 0.0;
uniform float normal_scale_v = 1.0;
uniform vec3 uv1_scale_v = vec3(1.0);
uniform vec3 uv1_offset_v = vec3(0.0);
uniform vec3 uv2_scale_v = vec3(1.0);
uniform vec3 uv2_offset_v = vec3(0.0);
uniform float ao_uv2 = 0.0;
uniform float emission_uv2 = 0.0;
uniform float alpha_scissor_v = 0.0;
uniform vec3 skin_base = vec3(0.52, 0.28, 0.12);
uniform int skin_mode = 0;
varying float skin_w;
varying float head_w;
varying float face_w;
varying float local_y;
void vertex() {
	// Skin factor baked into vertex color by _apply_skin_shader from the
	// mesh bone weights (BONE_INDICES in-shader proved unreliable here:
	// Gina's whole gi recolored black in the round-6 screenshot).
	skin_w = COLOR.a;
	head_w = COLOR.r;  // round 11: head-bone weight for the hair lift
	face_w = COLOR.g;  // round 14: front-of-face head weight (fringe excluded)
	local_y = VERTEX.y;  // round 12: Gina belt band stays white
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;  // double-sided GLBs: back faces lit black otherwise (Gina gi)
	vec2 uv = UV * uv1_scale_v.xy + uv1_offset_v.xy;
	vec2 uv2 = UV2 * uv2_scale_v.xy + uv2_offset_v.xy;
	vec4 tex = texture(albedo_tex, uv);
	vec3 col = tex.rgb * albedo_col.rgb;
	float metallic = metallic_v;
	if (has_metallic_tex > 0.5) metallic *= dot(texture(metallic_tex, uv), metallic_chan);
	float roughness = roughness_v;
	if (has_roughness_tex > 0.5) roughness *= dot(texture(roughness_tex, uv), roughness_chan);
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	if (skin_mode == 2) {
		// Round 11 Erica blob: hair texels are near-black, so the whole
		// back of her head/torso read as one black mass hiding face,
		// skin and dress. Lift head-weighted near-black texels to warm
		// dark brown (strand variation rides the original luminance);
		// pale face texels (lum > 0.4) never enter this branch.
		// Round 13: side/back hair hangs past the head bone (neck/
		// shoulder weights), so head_w alone left a black mass framing
		// her face. Upper-body near-black texels lift too; the green
		// dress and boots are never near-black at that height.
		// Round 15 hair alpha trim: thin the fringe/head hair mass
		// (strand-cell discard) so the face reads through it; warm
		// brown lift below keeps remaining hair canon-coloured.
		if (lum < 0.16 && head_w > 0.55 && local_y > 1.58) {
			float cell = fract(sin(dot(floor(UV * 420.0), vec2(12.9898, 78.233))) * 43758.5453);
			if (cell < 0.25) discard;
		}
		if (lum < 0.14 && (head_w > 0.45 || local_y > 1.02)) {
			vec3 hair = vec3(0.38, 0.23, 0.12) * (0.62 + lum * 3.4);
			float hw2 = max(smoothstep(0.45, 0.85, head_w), smoothstep(1.02, 1.30, local_y) * 0.85);
			col = mix(col, hair, 0.88 * hw2);
			lum = dot(col, vec3(0.299, 0.587, 0.114));
		}
		// Dress/boots: pale washed green read as a grey-green blob.
		// Saturate green-dominant texels and pull the wash down.
		if (col.g > col.r + 0.03 && col.g > col.b + 0.02) {
			col = clamp(vec3(lum) + (col - vec3(lum)) * 1.38, 0.0, 1.0);
			if (lum > 0.55) col *= 0.92;
			lum = dot(col, vec3(0.299, 0.587, 0.114));
		}
	}
	if (skin_mode == 3) {
		// Round 12 canon (Gabriel Dec 29, book line 135): Gina base gi
		// is BLACK (purple is the data form), white belt. The model
		// texture renders the gi cream/white. Non-skin, non-head pale
		// texels are gi cloth: darken to black keeping fold shading
		// (lum). Skin (skin_w), blonde hair (head_w) and the waist
		// belt band are never touched.
		// Round 13: hair rendered white/grey with brown skin-gate
		// patches and the ponytail black; the wide belt band left a
		// mottled white midriff. Blonde is forced on head-weighted
		// pale texels + the dark ponytail above the shoulders, and
		// the belt band narrows to the actual waist.
		if (head_w > 0.40 && face_w < 0.15 && lum > 0.42 && col.r > col.b + 0.03) {  // round 15: face_w<0.35 still gold-painted face patches; fringe only
			col = vec3(0.88, 0.70, 0.36) * clamp(0.45 + lum * 0.75, 0.55, 1.10);
			lum = dot(col, vec3(0.299, 0.587, 0.114));
		} else if (local_y > 1.22 && lum < 0.22 && skin_w < 0.60 && head_w < 0.40) {
			col = vec3(0.80, 0.62, 0.30) * (0.55 + lum * 2.6);  // ponytail
			lum = dot(col, vec3(0.299, 0.587, 0.114));
		}
		bool belt = local_y > 0.985 && local_y < 1.035 && lum > 0.55;
		if (belt) { col = vec3(0.92, 0.90, 0.86) * clamp(0.72 + lum * 0.35, 0.80, 1.05); lum = dot(col, vec3(0.299, 0.587, 0.114)); }  // round 14: solid white belt, no mottling
		if (skin_w < 0.65 && head_w < 0.35 && !belt && lum > 0.28) {  // round 13: arm-weight bleed left white midriff
			col = vec3(0.030, 0.032, 0.040) + vec3(lum * 0.10);
			lum = dot(col, vec3(0.299, 0.587, 0.114));
		}
	}
	bool gate = false;
	// Round 13: face texels in shadow fell under the 0.40 gate and
	// mottled pale/brown; head-weighted skin gates lower. Blonde
	// hair (mode 3, lum > 0.62 warm) never gates to skin.
	if (skin_mode == 0 || skin_mode == 3) gate = lum > (face_w > 0.45 ? 0.16 : (head_w > 0.50 ? 0.24 : 0.40)) && col.r > col.b + 0.05 && col.r >= col.g - 0.04 && !(skin_mode == 3 && head_w > 0.40 && face_w < 0.15 && lum > 0.62);
	// Thema: gold armor/trim is r>>b (even pale gold trim b < 0.48*r);
	// brown skin keeps b > 0.48*r. Metallic armor
	// never recolours either (round 8: her arm armor went brown).
	else if (skin_mode == 1) gate = lum > 0.22 && col.r > col.b + 0.16 && col.g > col.b + 0.05 && col.b > col.r * 0.48;
	else gate = lum > (face_w > 0.45 ? 0.22 : 0.40) && col.g < col.r + 0.05 && col.b < col.r + 0.07 && col.b < col.r - 0.02;  // modes 2 (Erica) + 3 (Gina skin); round 14 face gate lower so the face reads through fringe shadow
	if (gate && metallic < 0.35) {
		// Smooth bone-weight blend, not a hard 0.45 step (seam line).
		float face_boost = face_w > 0.45 ? 1.16 : 1.0;  // round 14: warm face lift vs hair mass
		col = mix(col, skin_base * face_boost * clamp(lum / 0.78, 0.66, 1.22), 0.95 * smoothstep(skin_mode == 3 ? 0.60 : 0.30, 0.85, skin_w));  // round 13: mode 3 arm-weight bleed mottled the gi
	}
	ALBEDO = col;
	ALPHA = tex.a * albedo_col.a;
	if (alpha_scissor_v > 0.0 && ALPHA < alpha_scissor_v) discard;
	if (has_normal > 0.5) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = normal_scale_v;
	}
	ROUGHNESS = roughness;
	METALLIC = metallic;
	SPECULAR = metallic_specular_v;
	if (has_ao_tex > 0.5) {
		AO = dot(texture(ao_tex, ao_uv2 > 0.5 ? uv2 : uv), ao_chan);
		AO_LIGHT_AFFECT = ao_light_affect_v;
	}
	if (emission_energy > 0.0) {
		vec3 em = emission_col.rgb;
		if (has_emission_tex > 0.5) {
			vec3 et = texture(emission_tex, emission_uv2 > 0.5 ? uv2 : uv).rgb;
			em = emission_mul > 0.5 ? em * et : em + et;
		}
		EMISSION = em * emission_energy;
	}
}
"""
func _chan_mask(ch: int) -> Vector4:
	match ch:
		1: return Vector4(0, 1, 0, 0)
		2: return Vector4(0, 0, 1, 0)
		3: return Vector4(0, 0, 0, 1)
		_: return Vector4(1, 0, 0, 0)

func _skin_material(std: StandardMaterial3D, mode: int) -> ShaderMaterial:
	var sh := Shader.new(); sh.code = SKIN_SHADER
	var sm := ShaderMaterial.new(); sm.shader = sh
	sm.set_shader_parameter("albedo_tex", std.albedo_texture)
	sm.set_shader_parameter("albedo_col", std.albedo_color)
	# Round 11: Erica's dress/boots specular-washed to a pale blob;
	# a roughness floor keeps the green saturated under arena light.
	sm.set_shader_parameter("roughness_v", maxf(std.roughness, 0.72) if mode == 2 else std.roughness)
	sm.set_shader_parameter("metallic_v", std.metallic)
	sm.set_shader_parameter("metallic_specular_v", std.metallic_specular)
	sm.set_shader_parameter("uv1_scale_v", std.uv1_scale)
	sm.set_shader_parameter("uv1_offset_v", std.uv1_offset)
	sm.set_shader_parameter("uv2_scale_v", std.uv2_scale)
	sm.set_shader_parameter("uv2_offset_v", std.uv2_offset)
	if std.normal_enabled and std.normal_texture:
		sm.set_shader_parameter("normal_tex", std.normal_texture)
		sm.set_shader_parameter("has_normal", 1.0)
		sm.set_shader_parameter("normal_scale_v", std.normal_scale)
	if std.emission_enabled:
		sm.set_shader_parameter("emission_col", std.emission)
		sm.set_shader_parameter("emission_energy", std.emission_energy_multiplier)
		sm.set_shader_parameter("emission_mul", 1.0 if std.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY else 0.0)
		if std.emission_texture:
			sm.set_shader_parameter("emission_tex", std.emission_texture)
			sm.set_shader_parameter("has_emission_tex", 1.0)
			sm.set_shader_parameter("emission_uv2", 1.0 if std.emission_on_uv2 else 0.0)
	if std.metallic_texture:
		sm.set_shader_parameter("metallic_tex", std.metallic_texture)
		sm.set_shader_parameter("has_metallic_tex", 1.0)
		sm.set_shader_parameter("metallic_chan", _chan_mask(std.metallic_texture_channel))
	if std.roughness_texture:
		sm.set_shader_parameter("roughness_tex", std.roughness_texture)
		sm.set_shader_parameter("has_roughness_tex", 1.0)
		sm.set_shader_parameter("roughness_chan", _chan_mask(std.roughness_texture_channel))
	if std.ao_enabled and std.ao_texture:
		sm.set_shader_parameter("ao_tex", std.ao_texture)
		sm.set_shader_parameter("has_ao_tex", 1.0)
		sm.set_shader_parameter("ao_chan", _chan_mask(std.ao_texture_channel))
		sm.set_shader_parameter("ao_light_affect_v", std.ao_light_affect)
		sm.set_shader_parameter("ao_uv2", 1.0 if std.ao_on_uv2 else 0.0)
	if std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		sm.set_shader_parameter("alpha_scissor_v", std.alpha_scissor_threshold)
	sm.set_shader_parameter("skin_mode", mode)
	# Round 13: warmer/lighter skin base per canon (Gina warm brown,
	# Erica warm/golden brown) — default read dark/mottled on faces.
	if mode == 3: sm.set_shader_parameter("skin_base", Vector3(0.62, 0.38, 0.20))
	elif mode == 2: sm.set_shader_parameter("skin_base", Vector3(0.58, 0.34, 0.16))
	return sm

func _apply_skin_shader(f: Dictionary) -> void:
	var want: Array = []
	var mode := 0
	var face_y := 1.52
	match f.id:
		"Erica":
			want = ["Head", "Neck", "ForeArm", "Hand", "UpLeg", "Leg"]; mode = 2; face_y = 1.78
		"EricaCombat":
			want = ["Head", "Neck", "ForeArm", "Hand", "UpLeg", "Leg"]; mode = 2; face_y = 1.72
		"Gina":
			want = ["Head", "Neck", "Hand"]; mode = 3  # black gi + skin; round 14 ForeArm dropped — cuffs are gi cloth, read white-grey mottled
		"GinaPurple":
			want = ["Head", "Neck", "Hand"]; mode = 0  # purple data gi untouched; ForeArm = sleeve, not skin
		"Thema":
			want = ["Head", "Neck", "Arm", "ForeArm", "Hand"]; mode = 1; face_y = 1.48
	var stack: Array = [f.model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if not (n is MeshInstance3D): continue
		var mi := n as MeshInstance3D
		if not mi.mesh or mi.mesh.get_surface_count() == 0: continue
		var bind_skin: Array = []
		var bind_head: Array = []
		if mi.skin:
			for bi in mi.skin.get_bind_count():
				var bn := mi.skin.get_bind_name(bi)
				var is_skin := false
				if not ("Ponytail" in bn or "Toe" in bn or "Shoulder" in bn):
					for w in want:
						if bn.ends_with(w) or (w == "Hand" and "Hand" in bn):
							is_skin = true
							break
				bind_skin.append(is_skin)
				bind_head.append(bn.ends_with("Head"))
		var out_mesh := ArrayMesh.new()
		var changed := false
		for si in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(si)
			var m: Material = mi.get_surface_override_material(si)
			if m == null: m = mi.mesh.surface_get_material(si)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] if arrays[Mesh.ARRAY_VERTEX] else PackedVector3Array()
			var bones_arr: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] else PackedInt32Array()
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] else PackedFloat32Array()
			var std := m as StandardMaterial3D
			var has_bones := mi.skin != null and verts.size() > 0 \
					and bones_arr.size() == verts.size() * 4 and weights.size() == verts.size() * 4
			# Boneless skin part (separate head/body mesh, no Skin): only
			# when the mesh/material name says skin/face/head/body. Any
			# other boneless or bone-array-less surface keeps its original
			# material -- applying the shader there read COLOR.a=1 and
			# recoloured whole white surfaces brown (round 8).
			var boneless_skin := false
			if not has_bones and std and std.albedo_texture:
				var nm := (mi.name + " " + std.resource_name).to_lower()
				boneless_skin = "skin" in nm or "face" in nm or "head" in nm or "body" in nm
			var gets_shader: bool = std != null and std.albedo_texture != null \
					and not ("Blade" in std.resource_name) and (has_bones or boneless_skin)
			if gets_shader:
				var colors := PackedColorArray()
				colors.resize(verts.size())
				for vi in verts.size():
					var sw := 1.0 if boneless_skin else 0.0
					var hw := 1.0 if boneless_skin else 0.0
					if has_bones:
						sw = 0.0; hw = 0.0
						for k in 4:
							var bi: int = bones_arr[vi * 4 + k]
							if bi >= 0 and bi < bind_skin.size():
								if bind_skin[bi]: sw += weights[vi * 4 + k]
								if bind_head[bi]: hw += weights[vi * 4 + k]
					# Face only on head bone: fringe/hair above brow or
					# behind face plane keeps its colour (Gina blonde,
					# Erica/Thema side hair, round 7).
					if hw > 0.45 and (verts[vi].y > face_y or verts[vi].z < 0.02 \
							or (absf(verts[vi].x) > 0.115 and verts[vi].y > face_y - 0.28)):
						sw = 0.0
					var fw := hw if (hw > 0.45 and sw > 0.0) else 0.0  # front face only; fringe zeroed above
					colors[vi] = Color(hw, fw, 1, sw)  # r=head (hair), g=face, a=skin
				arrays[Mesh.ARRAY_COLOR] = colors
				changed = true
			out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			if gets_shader:
				out_mesh.surface_set_material(si, _skin_material(std, mode))
			elif m:
				out_mesh.surface_set_material(si, m)
		if changed:
			mi.mesh = out_mesh

func _apply_visual_tint(f: Dictionary) -> void:
	# Material fixes verified by render: Erica warm/golden-brown read
	# (legs read pale white), Thema gold armor sheen instead of flat
	# yellow mannequin, MaliceKing cloak lifted out of near-black.
	var tint := Color.WHITE
	var metallic := -1.0
	var rough := -1.0
	# Skin tones are baked into the basecolor textures by bone-masked
	# repaint (Erica legs / Thema face+arms / Simon strap, round 3), so
	# no whole-model tint may touch outfit/katana/armor any more.
	# ThemaBase is a normal girl (yellow shirt) — she was tinted gold.
	# Round 6: Erica/Gina/Thema skin via bone-weighted shader (below).
	# Texture repaint was tried first and rejected by screenshot: UV
	# islands overlap (Gina's gi went black), and Erica's white legs are
	# near-white texels no color gate can separate from lace. Per-vertex
	# bone weights are exact: only skin-bone vertices recolor, outfit /
	# hair / armor / gi vertices never do. No whole-model tint/metallic.
	if f.id in ["Erica", "EricaCombat", "Gina", "GinaPurple", "Thema"]:
		_apply_skin_shader(f)
		return
	match f.id:
		"MaliceKing": tint = Color(1.25, 1.12, 1.35)
		# Round 11: Simon read near-black against bright arenas
		# (face/fur form lost). Canon (Gabriel Dec 29): silver-black
		# fur — neutral silver lift + matte finish, no blue cast;
		# still clearly darker than Milky's warm brown.
		"Simon": tint = Color(1.34, 1.34, 1.38); rough = 0.9  # round 12: 1.55 blew strap/chain to bright silver
		"Milky": tint = Color(1.22, 0.90, 0.66)  # warm brown monkey
		"Mobius": tint = Color(0.76, 0.70, 1.22)  # violet-black fiend
		"Oscur": tint = Color(1.18, 1.02, 1.30)
		"Chronos": tint = Color(1.10, 1.13, 1.18); metallic = 0.15; rough = 0.52  # round 13: solid silver robot (0.55 metallic read as dark chrome cage), blue face glow only
	if tint == Color.WHITE: return
	var stack: Array = [f.model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if not mi.mesh: continue
			for si in mi.mesh.get_surface_count():
				var m: Material = mi.get_surface_override_material(si)
				if m == null: m = mi.mesh.surface_get_material(si)
				if m is StandardMaterial3D:
					var d := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
					d.albedo_color = d.albedo_color * tint
					if metallic >= 0.0: d.metallic = metallic
					if rough >= 0.0: d.roughness = rough
					if f.id == "Chronos": d.cull_mode = BaseMaterial3D.CULL_BACK  # round 13: no interior speckle lines
					mi.set_surface_override_material(si, d)

func _bone_attach(f: Dictionary, bone_suffix: String) -> Node3D:
	var skel := _find_skeleton(f.model)
	if not skel: return null
	for i in skel.get_bone_count():
		if skel.get_bone_name(i).ends_with(bone_suffix):
			var attach := BoneAttachment3D.new()
			attach.bone_name = skel.get_bone_name(i)
			skel.add_child(attach)
			return attach
	return null

func _add_erica_ik(f: Dictionary) -> void:
	# Round 15: left-hand IK onto the tsuka (no regen, hands v53
	# unpromoted — this is arm placement only, fingers unchanged).
	# Target rides the RightHand bone, offset down-grip; influence
	# 0.65 so combo swings keep their authored motion.
	if f.id != "Erica": return
	var skel := _find_skeleton(f.model)
	if not skel: return
	var names := {}
	for i in skel.get_bone_count():
		var bn := skel.get_bone_name(i)
		for suf in ["LeftArm", "LeftHand", "RightHand"]:
			if bn.ends_with(suf): names[suf] = bn
	if names.size() < 3: return
	var attach := _bone_attach(f, "RightHand")
	if not attach: return
	var target := Node3D.new()
	target.name = "TsukaTarget"
	target.position = Vector3(0, -0.09, 0.02)
	attach.add_child(target)
	var ik := SkeletonIK3D.new()
	ik.name = "LeftHandTsukaIK"
	ik.root_bone = names["LeftArm"]
	ik.tip_bone = names["LeftHand"]
	ik.influence = 0.65
	ik.max_iterations = 16
	skel.add_child(ik)
	ik.target_node = ik.get_path_to(target)
	ik.start()

func _add_accessory(f: Dictionary) -> void:
	# Round 4: Milky/Mobius/Simon read as the same ape. Distinct
	# accessory per ape (plus tint/scale): Simon green headband,
	# Mobius violet shoulder orbs, Milky cream wrist bands.
	# Round 12: Chronos gold clock ring removed (canon silver robot, no ring).
	var bs := float(f.get("base_scale", 1.8))
	match f.id:
		"Simon":
			var at := _bone_attach(f, "Head")
			if at:
				var band := MeshInstance3D.new(); var tm := TorusMesh.new()
				tm.inner_radius = 0.16 / bs; tm.outer_radius = 0.20 / bs
				tm.material = _mat(Color(0.15, 0.85, 0.35))
				band.mesh = tm; band.rotation_degrees = Vector3(90, 0, 0)
				band.position = Vector3(0, 0.10 / bs, 0)
				at.add_child(band)
		"Mobius":
			for bn in ["LeftArm", "RightArm"]:
				var at2 := _bone_attach(f, bn)
				if at2:
					var orb := MeshInstance3D.new(); var sm := SphereMesh.new()
					sm.radius = 0.17 / bs; sm.height = 0.34 / bs
					var om := _mat(Color(0.55, 0.25, 0.95))
					om.emission_enabled = true; om.emission = Color(0.45, 0.15, 0.9)
					om.emission_energy_multiplier = 0.8
					sm.material = om; orb.mesh = sm
					at2.add_child(orb)
		"Milky":
			for bn2 in ["LeftHand", "RightHand"]:
				var at3 := _bone_attach(f, bn2)
				if at3:
					var cuff := MeshInstance3D.new(); var cm := TorusMesh.new()
					cm.inner_radius = 0.10 / bs; cm.outer_radius = 0.14 / bs
					cm.material = _mat(Color(0.98, 0.90, 0.70))
					cuff.mesh = cm; cuff.rotation_degrees = Vector3(90, 0, 0)
					at3.add_child(cuff)

func _make_inplace(ap: AnimationPlayer) -> void:
	for aname in ap.get_animation_list():
		var a := ap.get_animation(aname)
		for ti in a.get_track_count():
			if a.track_get_type(ti) != Animation.TYPE_POSITION_3D: continue
			if not str(a.track_get_path(ti)).contains("Hips"): continue
			if a.track_get_key_count(ti) == 0: continue
			var first: Vector3 = a.track_get_key_value(ti, 0)
			for ki in a.track_get_key_count(ti):
				var v: Vector3 = a.track_get_key_value(ti, ki)
				a.track_set_key_value(ti, ki, Vector3(first.x, v.y, first.z))

func _mount_weapon(f: Dictionary) -> void:
	# Unity WeaponMount port: Thema/ThemaBase board at feet (root), Ramon
	# mouse RightHand + tablet LeftHand, rest RightHand grip. Erica keeps
	# skinned EnergyBlade (no mount), Gina gladius is combo-only in Unity.
	var mounts: Array = []
	match f.id:
		"Erica", "Milky": return
		"Gina", "GinaPurple":
			_mount_gladius(f); return
		"Ramon": mounts = ["RamonMouse", "RamonTablet"]
		_:
			var w0: String = _roster_entry(f.id)[3]
			if w0 != "": mounts = [w0]
	var skel := _find_skeleton(f.model)
	for weapon in mounts:
		var path := "res://assets/port/weapons/%s.glb" % weapon
		if not ResourceLoader.exists(path):
			_missing_asset(path); continue
		var fit: Array = WEAPON_FIT.get(weapon, ["RightHand",0.95,Vector3.ZERO,Vector3.ZERO])
		var w: Node3D = load(path).instantiate()
		if fit[0] == "Root":
			f.root.add_child(w)
		else:
			if not skel: continue
			var bone := -1
			for i in skel.get_bone_count():
				if skel.get_bone_name(i).ends_with(fit[0]): bone = i; break
			if bone < 0: continue
			var attach := BoneAttachment3D.new()
			attach.bone_name = skel.get_bone_name(bone)
			skel.add_child(attach)
			attach.add_child(w)
		# normalize longest dimension to fit world size (display scale divides
		# out for bone mounts; root board is already world-sized)
		var a := _model_aabb(w)
		var longest := maxf(a.size.x, maxf(a.size.y, a.size.z))
		if longest > 0.01:
			var div := 1.0 if fit[0] == "Root" else _fighter_scale(f.id)
			w.scale = Vector3.ONE * (float(fit[1]) / longest / div)
		w.rotation_degrees = fit[2]
		w.position = (fit[3] as Vector3) / (1.0 if fit[0] == "Root" else _fighter_scale(f.id))
		if f.weapon == null: f.weapon = w
		f.weapons.append(w)
		if weapon == "JeremyBoombox":
			# Round 12: boombox read as a black lump in Jeremy's hand.
			# Lift its materials so speakers/handle read; size unchanged.
			var wstack: Array = [w]
			while not wstack.is_empty():
				var wn: Node = wstack.pop_back()
				for wc in wn.get_children(): wstack.append(wc)
				if wn is MeshInstance3D and (wn as MeshInstance3D).mesh:
					var wmi := wn as MeshInstance3D
					for wsi in wmi.mesh.get_surface_count():
						var wm: Material = wmi.get_surface_override_material(wsi)
						if wm == null: wm = wmi.mesh.surface_get_material(wsi)
						if wm is StandardMaterial3D:
							var wd := (wm as StandardMaterial3D).duplicate() as StandardMaterial3D
							wd.albedo_color = wd.albedo_color * Color(1.45, 1.45, 1.5)
							wd.roughness = minf(wd.roughness, 0.55)
							wmi.set_surface_override_material(wsi, wd)
		print("PORT weapon ", weapon, " -> ", f.id, " ", fit[0], " size=", fit[1])
		if fit[0] == "Root" and skel:
			# Thema/ThemaBase board: tracked to feet every frame (see
			# _update_board); root mount kept so it inherits fighter travel.
			w.force_update_transform()
			var ba := _model_aabb(w)
			var bones := {}
			for bn in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
				for i in skel.get_bone_count():
					if skel.get_bone_name(i).ends_with(bn): bones[bn] = i
			f.board = {"node": w, "skel": skel, "bones": bones,
				"scale": w.scale.x,
				"center_local": w.global_transform.affine_inverse() * (ba.position + ba.size * 0.5),
				"half_h": ba.size.y * 0.5,
				"ankle_drop": 0.34 if weapon == "ThemaYellowBoard" else 0.28,
				"pos": ba.position + ba.size * 0.5,
				"dir": Vector3(f.facing, 0, 0), "roll": 0.0, "init": false}


func _mount_gladius(f: Dictionary) -> void:
	var skel := _find_skeleton(f.model)
	if not skel: return
	var bone := -1
	for i in skel.get_bone_count():
		if skel.get_bone_name(i).ends_with("RightHand"): bone = i; break
	if bone < 0: return
	var attach := BoneAttachment3D.new()
	attach.bone_name = skel.get_bone_name(bone)
	skel.add_child(attach)
	var g := Node3D.new(); attach.add_child(g)
	var steel := _mat(Color(0.82, 0.85, 0.90)); steel.metallic = 0.85; steel.roughness = 0.3
	var bronze := _mat(Color(0.72, 0.52, 0.22)); bronze.metallic = 0.7; bronze.roughness = 0.4
	var grip_m := _mat(Color(0.30, 0.18, 0.10))
	# Blade along bone-local +Y (wrist->fingers), gladius: wide, short, pointed.
	# Round 5: sized in bone units (fighter scale 1.82) so the whole
	# weapon is ~0.59m in world — a short gladius, not a longsword.
	g.scale = Vector3.ONE
	g.position = Vector3(0, 0.03, 0)
	var blade := MeshInstance3D.new(); var bm := BoxMesh.new()
	bm.size = Vector3(0.058, 0.22, 0.014); bm.material = steel
	blade.mesh = bm; blade.position = Vector3(0, 0.165, 0); g.add_child(blade)
	var fuller := MeshInstance3D.new(); var fm := BoxMesh.new()  # center groove
	fm.size = Vector3(0.014, 0.19, 0.017); fm.material = _mat(Color(0.45, 0.48, 0.55))
	fuller.mesh = fm; fuller.position = Vector3(0, 0.165, 0); g.add_child(fuller)
	var tip := MeshInstance3D.new(); var tm := PrismMesh.new()
	tm.size = Vector3(0.058, 0.065, 0.014); tm.material = steel
	tip.mesh = tm; tip.position = Vector3(0, 0.308, 0)
	g.add_child(tip)
	var guard := MeshInstance3D.new(); var gm2 := BoxMesh.new()
	gm2.size = Vector3(0.095, 0.022, 0.038); gm2.material = bronze
	guard.mesh = gm2; guard.position = Vector3(0, 0.052, 0); g.add_child(guard)
	var grip := MeshInstance3D.new(); var grm := CylinderMesh.new()
	grm.top_radius = 0.017; grm.bottom_radius = 0.017; grm.height = 0.075; grm.material = grip_m
	grip.mesh = grm; grip.position = Vector3(0, 0.008, 0); g.add_child(grip)
	for i in 3:  # grip wrap rings
		var ring := MeshInstance3D.new(); var rm := TorusMesh.new()
		rm.inner_radius = 0.015; rm.outer_radius = 0.021; rm.material = bronze
		ring.mesh = rm; ring.position = Vector3(0, -0.018 + i * 0.026, 0)
		ring.rotation_degrees = Vector3(90, 0, 0); g.add_child(ring)
	var pommel := MeshInstance3D.new(); var pm := SphereMesh.new()
	pm.radius = 0.028; pm.height = 0.056; pm.material = bronze
	pommel.mesh = pm; pommel.position = Vector3(0, -0.038, 0); g.add_child(pommel)
	f.gladius_world_len = 0.34 * _fighter_scale(f.id)
	f.weapon = g; f.weapons.append(g)
	print("PORT weapon GinaGladius (procedural) -> ", f.id, " RightHand")

func _bone_world(f: Dictionary, bn: String) -> Vector3:
	var b: Dictionary = f.board
	var skel: Skeleton3D = b.skel
	var idx: int = b.bones.get(bn, -1)
	if idx < 0: return f.root.global_position
	return skel.global_transform * skel.get_bone_global_pose(idx).origin

func _update_board(f: Dictionary, delta: float, snap := false) -> void:
	# Board follows feet during skate clips: XZ = weighted foot midpoint
	# (support/lower foot weighted when one foot kicks), yaw = foot-line
	# direction (facing fallback), ground = deck clamped to floor while
	# feet planted, air = board rises under soles with clip pitch/roll
	# (KickflipStrike full roll, CometSlam nose-down, RailUpper nose-up,
	# GrindDash grind roll). Smoothed; snap=true for tests/seeks.
	if f.is_empty() or f.board.is_empty(): return
	if not is_instance_valid(f.get("root")) or not is_instance_valid(f.get("model")): return
	var b: Dictionary = f.board
	var w: Node3D = b.node
	if not is_instance_valid(w): return
	var lf := _bone_world(f, "LeftFoot")
	var rf := _bone_world(f, "RightFoot")
	var lo := lf if lf.y <= rf.y else rf
	var hi := rf if lf.y <= rf.y else lf
	var mid := (lf + rf) * 0.5
	if hi.y - lo.y > 0.4: mid = lo * 0.75 + hi * 0.25
	var sole_y: float = lo.y - 0.18
	var ground_y := 0.0
	var min_center: float = ground_y + float(b.half_h) + 0.01
	var clip := ""
	var prog: float = 0.0
	if f.anim and f.anim.current_animation != "":
		clip = f.anim.current_animation
		var clen: float = f.anim.get_animation(clip).length
		if clen > 0.0: prog = f.anim.current_animation_position / clen
	# Clip-driven pop: Kickflip/Comet feet barely leave ground in the
	# Meshy clips, so board pops/flips/slams on clip timing instead.
	var lift: float = 0.0
	if clip == "KickflipStrike":
		lift = 0.34 * sin(PI * clampf((prog - 0.48) / 0.32, 0.0, 1.0))
	elif clip == "CometSlam":
		lift = 0.16 * sin(PI * clampf((prog - 0.25) / 0.35, 0.0, 1.0))
	var airborne: bool = sole_y > 0.22 or f.root.global_position.y > 0.12 or lift > 0.05
	f.board_state = "air" if airborne else "ground"
	var target := Vector3(mid.x, min_center, mid.z)
	if airborne:
		target.y = maxf(min_center + lift, mid.y - float(b.ankle_drop))
	# yaw/pitch from foot line
	var sep := rf - lf
	var sep_xz := Vector3(sep.x, 0, sep.z)
	var dir: Vector3 = b.dir
	if sep_xz.length() > 0.30:
		var want := sep_xz.normalized()
		if want.dot(dir) < 0.0: want = -want  # board symmetric, no 180 snap
		dir = want if snap or not b.init else dir.lerp(want, minf(1.0, 10.0 * delta)).normalized()
	else:
		var want2 := Vector3(f.facing, 0, 0)
		dir = want2 if snap or not b.init else dir.lerp(want2, minf(1.0, 6.0 * delta)).normalized()
	var pitch: float = 0.0
	if sep_xz.length() > 0.30:
		pitch = clampf(atan2(sep.y * 0.6, sep_xz.length()), -0.6, 0.6)
		if sep_xz.normalized().dot(dir) < 0.0: pitch = -pitch
	var roll: float = 0.0
	match clip:
		"KickflipStrike":
			roll = TAU * smoothstep(0.48, 0.80, prog)
		"CometSlam":
			pitch += -0.42 * sin(PI * clampf((prog - 0.25) / 0.35, 0.0, 1.0)) if airborne else 0.0
		"RailUpper":
			pitch += 0.34 * sin(PI * clampf((prog - 0.15) / 0.4, 0.0, 1.0))
		"GrindDash":
			roll = 0.20 if airborne else 0.08
		"ShieldSpin":
			roll = 0.12 * sin(TAU * prog)
	var rate: float = 20.0 if not airborne else 14.0
	var pos: Vector3 = target if snap or not b.init else (b.pos as Vector3).lerp(target, minf(1.0, rate * delta))
	var cur_roll: float = roll if snap or not b.init else lerpf(float(b.roll), roll, minf(1.0, 16.0 * delta))
	b.pos = pos; b.dir = dir; b.roll = cur_roll; b.init = true
	var z_axis := Vector3(dir.x * cos(pitch), sin(pitch), dir.z * cos(pitch)).normalized()
	var x_axis := Vector3.UP.cross(z_axis).normalized()
	if x_axis.length() < 0.1: x_axis = Vector3.RIGHT
	var y_axis := z_axis.cross(x_axis).normalized()
	var basis := Basis(x_axis, y_axis, z_axis) * Basis(Vector3(0, 0, 1), cur_roll)
	var scaled := basis.scaled(Vector3.ONE * float(b.scale))
	w.global_transform = Transform3D(scaled, pos - scaled * (b.center_local as Vector3))

func _process(delta: float) -> void:
	if exiting: return
	if not pack_http.is_empty() and pack_status_label:
		var got := 0; var total := 0
		for n in pack_http:
			var h: HTTPRequest = pack_http[n]
			got += h.get_downloaded_bytes()
			total += int(pack_manifest.get(n, {}).get("wire_bytes", 0))
		if total > 0:
			pack_status_label.text = "Downloading... %d%% (%.1f of %.1f MB)" % [
				clampi(int(100.0 * got / total), 0, 100), got / 1048576.0, total / 1048576.0]
	if pending_speech != "":
		var _now := Time.get_ticks_msec() / 1000.0
		if _now - pending_speech_at > 5.0:
			pending_speech = ""  # stale line (mode/fight moved on): drop, never speak late
		elif _now - last_speech_at >= 2.8:
			var t := pending_speech; pending_speech = ""
			_speak(t)
	if paused_game: return
	# Grounding smoothing: per-clip ground offsets differ by up to ~0.8 m
	# (idle_drop vs shared-bank drop); snapping model.position.y on every
	# clip change popped fighters up/down. _apply_ground now only sets a
	# target and the offset eases to it here (~95% in 0.17 s).
	for f in [p1, cpu]:
		if f.is_empty() or not is_instance_valid(f.get("model")): continue
		if f.id == "Simon" and f.get("anim_key", "") == "idle" and f.anim \
				and f.anim.current_animation == "Block" \
				and f.anim.current_animation_position > f.anim.get_animation("Block").length * 0.45:
			f.anim.seek(f.anim.get_animation("Block").length * 0.30, true)
		if is_instance_valid(f.get("blob_shadow")):
			var blob: MeshInstance3D = f.blob_shadow
			var hgt: float = maxf(f.root.position.y, 0.0)
			# World-locked just above floor top (-0.02): root settles at
			# y=-0.05, so a fixed local +0.02 put the blob UNDER the slab
			# (round 9 pixel test caught what node checks never did).
			blob.position.y = 0.03 - f.root.position.y
			var bs := clampf(1.0 - hgt * 0.30, 0.35, 1.0)
			blob.scale = Vector3(bs, 1.0, bs)
			if f.get("blob_mat") is ShaderMaterial:
				(f.blob_mat as ShaderMaterial).set_shader_parameter("alpha_v", 0.50 * clampf(1.0 - hgt * 0.48, 0.22, 1.0))
		var target: float = float(f.get("ground_target", 0.0))
		var cur: float = float(f.get("ground_cur", target))
		if not is_equal_approx(cur, target):
			cur += (target - cur) * minf(1.0, 18.0 * delta)
			if absf(target - cur) < 0.002: cur = target
			f.ground_cur = cur
			f.model.position.y = cur
	if mode == "fight":
		_update_board(p1, delta)
		_update_board(cpu, delta)
		for f in [p1, cpu]:
			if not f.is_empty() and is_instance_valid(f.get("guard")):
				f.guard.visible = f.state == "BlockHold"
				if f.guard.visible:
					# Bubble sits between fighter and foe (was camera-diagonal).
					var want := Vector3(f.facing * 0.62, 0.0, 0.30)
					var local: Vector3 = f.root.global_transform.basis.inverse() * want
					f.guard.position = Vector3(local.x, 1.45, local.z)

const PINK_DROP := {"Walk":0.235,"RunForward":0.116,"Jump":0.235,"Block":0.244,"Dodge":0.249,
	"Hurt":0.132,"KO":0.20,"DartFlick":0.0,"ChainLash":0.197,"ChainGuard":0.192,
	"RisingLash":0.294,"SweepingChain":0.303,"PinkBarrage":0.156}
const SIMON_DROP := {"Walk": 0.278, "RunForward": 0.264, "Jump": 0.397, "Block": 0.327, "Dodge": 0.341, "Hurt": 0.361, "KO": 0.1, "KnucklePunch": 0.341, "OverheadHammer": 0.309, "SweepLow": 0.224, "ChestBeat": 0.37, "VaultRoll": 0.1, "GroundSlam": 0.314}
const HERO_DROP := {
 "Jeremy":{"Walk":0.13,"RunForward":0.14,"Jump":0.14,"Block":0.13,"Dodge":0.12,"Hurt":0.16,"KO":0.05},
 "Thema":{"Walk":0.16,"RunForward":0.16,"Jump":0.17,"Block":0.19,"Dodge":0.13,"Hurt":0.12,"KO":0.0},
 "Nate":{"Walk":0.22,"RunForward":0.20,"Jump":0.26,"Block":0.24,"Dodge":0.18,"Hurt":0.17,"KO":0.05},
 "Gina":{"KO":0.13},
 "Milky":{"Jump":0.0,"Dodge":0.11,"Block":0.06,"KO":0.0,"OverheadSlam":0.04,"SweepingClaw":0.05,"LeapingBite":0.05}}
const VILLAIN_DROP := {
 "MaliceKing":{"DarkDraw":0.12,"HorizontalRend":0.15,"VerticalRend":0.18,"ThrustOfMalice":0.24,"RisingBlade":0.11,"KingsExecution":0.01},
 "Nefarious":{"DarkFlick":0.14,"VoidLine":0.14,"ShadowShield":0.14,"VoidUpper":0.13,"GraspingClaw":0.14,"NefariousHowl":0.13},
 "Chronos":{"ServoJab":0.17,"PistonCross":0.16,"StaticShield":0.17,"UppercutProtocol":0.17,"SweepProtocol":0.18,"TimeStopSlam":0.14},
 "Oscur":{"SkitterJab":0.10,"WebFlick":0.10,"CrouchGuard":0.11,"Pounce":0.10,"LegSweep":0.15,"VenomDrop":0.10},
 "Mobius":{"LoopFlick":0.16,"RibbonLine":0.20,"LoopShield":0.19,"SpiralUpper":0.19,"OrbitSweep":0.17,"MobiusBloom":0.19}}
const SQUAD_FAMILY_DROP := {"Damon": {"Walk": 0.108, "GazeJab": 0.113, "StonePalm": 0.125, "PetrifyGuard": 0.117, "StoneUpper": 0.118, "GroundCrackStomp": 0.132, "BasiliskStare": 0.106}, "Lyon": {"FrostDraw": 0.114, "GaleSlash": 0.144, "IceGuard": 0.119, "RisingGale": 0.128, "CycloneSweep": 0.109, "AbsoluteZeroThrust": 0.134}, "Ramon": {"MouseClickJab": 0.12, "CableWhip": 0.107, "TabletShield": 0.111, "OverclockUpper": 0.119, "CursorSweep": 0.124, "SystemCrash": 0.11}, "Gordan": {"GloveJab": 0.147, "Cross": 0.146, "ClinchGuard": 0.158, "Hook": 0.195, "BodyBlow": 0.144, "KnockoutUpper": 0.144}, "Eric": {"BrotherJab": 0.085, "ShoulderTackle": 0.081, "BearGuard": 0.075, "WildHook": 0.077, "DinnerTableSlam": 0.102, "BigBrotherFinish": 0.105}, "Monica": {"ScoldJab": 0.067, "PurseSwing": 0.074, "MomGuard": 0.084, "Uppercut": 0.069, "Sweep": 0.074, "BecauseISaidSoSlam": 0.068}, "Natrena": {"SparkJab": 0.107, "GadgetSweep": 0.098, "EnergyGuard": 0.087, "RisingSpark": 0.099, "SpinKick": 0.103, "OverchargeBurst": 0.096}}
const VARIANT_DROP := {"EricaCombat":{"CombatDraw":0.0,"DoubleSlash":0.0,"DeltaExecution":0.0},
 "GinaPurple":{"PurplePalm":0.071,"SpinningChop":0.09,"VioletFinish":0.076},
 "JeremyData":{"DataClick":0.0,"BufferOverflow":0.0,"BlueScreenHowl":0.0},
 "NateBase":{"BaseJab":0.142,"MagmaRush":0.155,"EruptionUpper":0.132},
 "ThemaBase":{"BaseDraw":0.178,"YellowGrind":0.123,"FoundationSlam":0.132}}
const MESHY_CLIPS := ["Idle","VolumeClick","ShortSonicJab","BarrierRaise","BassUpper",
	"StereoSweep","VoidHowl","ReadyChop","LeadPalm","ReverseChop","LowRoundhouse",
	"JumpKnee","NeckChopFinish","BoardDraw","GrindDash","KickflipStrike",
	"RailUpper","ShieldSpin","CometSlam","KnuckleCock","Jab","Cross",
	"BlasterShot","SpikeGuard","MagmaUpper"]

# Per-clip grounding from skinned-mesh minimum Y probe (2026-12-28):
# drop = mesh min Y at display scale, so the lowest point touches ground.
# Locomotion/defense clips only; chain clips keep the foot-measured tables
# below (blade tips dip under the floor mid-swing and must not lift feet).
const CLIP_DROP := {
 "Erica":{"Walking":0.017, "Running":-0.011, "Block":-0.069, "Dodge_Slash":-0.03, "Hurt_Pierce":-0.204},
 "EricaCombat":{"Walk":-0.125, "RunForward":-0.13, "StrafeRight":0.005, "HitStun":0.286},
 "Jeremy":{"Walk":-0.008, "RunForward":-0.012, "Block":-0.002, "Dodge":-0.017, "Hurt":-0.01},
 "Gina":{"Walk":-0.071, "Run":-0.024, "Block":-0.185, "Dodge":-0.239, "Hurt":-0.126},
 "GinaPurple":{"Walk":0.455, "RunForward":0.449, "StrafeRight":0.417, "HitStun":0.687},
 "Thema":{"Walk":0.015, "RunForward":0.018, "Block":0.014, "Dodge":-0.001, "Hurt":-0.026},
 "Nate":{"Walk":0.029, "RunForward":-0.048, "Block":0.041, "Dodge":0.021, "Hurt":0.032},
 "Milky":{"KnuckleWalk":-0.231, "KnuckleRun":-0.35, "Block":0.016, "Dodge":-0.238, "Hurt":-0.264},
 "Ramon":{"Walk":0.365, "RunForward":0.323, "TabletShield":-0.007, "StrafeRight":0.374, "HitStun":0.569},
 "Lyon":{"Walk":0.38, "RunForward":0.344, "IceGuard":0.012, "StrafeRight":0.382, "HitStun":0.568},
 "Pink":{"Walk":0.039, "RunForward":-0.01, "Block":0.082, "Dodge":0.086, "Hurt":-0.008},
 "Damon":{"Walk":-0.018, "RunForward":0.329, "PetrifyGuard":-0.004, "StrafeRight":0.39, "HitStun":0.576},
 "Mobius":{"Walk":0.306, "RunForward":0.282, "LoopShield":0.054, "StrafeRight":0.348, "HitStun":0.468},
 "Nefarious":{"Walk":0.367, "RunForward":0.379, "ShadowShield":-0.044, "StrafeRight":0.442, "HitStun":0.661},
 "Simon":{"Walk":-0.35, "RunForward":-0.196, "Block":-0.007, "Dodge":-0.35, "Hurt":-0.029},
 "Gordan":{"Walk":0.269, "RunForward":0.291, "ClinchGuard":0.091, "StrafeRight":0.237, "HitStun":0.351},
 "Eric":{"Walk":0.409, "RunForward":0.391, "BearGuard":-0.027, "StrafeRight":0.416, "HitStun":0.615},
 "Monica":{"Walk":0.397, "RunForward":0.38, "MomGuard":-0.007, "StrafeRight":0.403, "HitStun":0.603},
 "Natrena":{"Walk":0.371, "RunForward":0.35, "EnergyGuard":-0.034, "StrafeRight":0.413, "HitStun":0.602},
 "Oscur":{"Walk":0.586, "RunForward":0.572, "CrouchGuard":-0.022, "StrafeRight":0.446, "HitStun":0.809},
 "Chronos":{"Walk":0.372, "RunForward":0.367, "StaticShield":0.037, "StrafeRight":0.45, "HitStun":0.579},
 "MaliceKing":{"Walk":0.16, "RunForward":0.02, "StrafeRight":0.397, "HitStun":0.419, "Hit1":-0.28},  # negative = raise throne sculpt, head clears cloak
 "JeremyData":{"Walk":0.489, "RunForward":0.285, "StrafeRight":0.541, "HitStun":0.775},
 "ThemaBase":{"Walk":0.407, "RunForward":0.395, "StrafeRight":0.366, "HitStun":0.514},
 "NateBase":{"Walk":0.309, "RunForward":0.303, "StrafeRight":0.365, "HitStun":0.512},
}
func _apply_ground(f: Dictionary, clip: String) -> void:
	# Sets the grounding TARGET only; _process eases model.position.y to
	# it so clip changes do not pop the fighter up/down by up to ~0.8 m.
	if not f.model: return
	if CLIP_DROP.has(f.id) and CLIP_DROP[f.id].has(clip):
		f.ground_target = -float(CLIP_DROP[f.id][clip])
	elif VARIANT_DROP.has(f.id) and VARIANT_DROP[f.id].has(clip):
		f.ground_target = -float(VARIANT_DROP[f.id][clip])
	elif SQUAD_FAMILY_DROP.has(f.id) and SQUAD_FAMILY_DROP[f.id].has(clip):
		f.ground_target = -float(SQUAD_FAMILY_DROP[f.id][clip])
	elif VILLAIN_DROP.has(f.id) and VILLAIN_DROP[f.id].has(clip):
		f.ground_target = -float(VILLAIN_DROP[f.id][clip])
	elif HERO_DROP.has(f.id) and HERO_DROP[f.id].has(clip):
		f.ground_target = -float(HERO_DROP[f.id][clip])
	elif f.id == "Pink" and PINK_DROP.has(clip):
		f.ground_target = -float(PINK_DROP[clip])
	elif f.id == "Simon" and SIMON_DROP.has(clip):
		f.ground_target = -float(SIMON_DROP[clip])
	elif clip == "Idle":
		f.ground_target = -float(f.get("idle_drop", 0.0))
	elif clip in MESHY_CLIPS:
		f.ground_target = 0.0
	else:
		f.ground_target = -float(f.get("ground_drop", 0.0))

# Animation timing (2026-12-28 fix): the unique Meshy clips run ~3 s
# (Erica's combo 6.93 s) but move locks are 0.26-0.78 s, so at
# speed_scale 1 only 8-20% of each clip played before idle snapped in.
# One-shot clips now play at speed_scale = clip_length / lock so the
# FULL clip fits inside the lock. The speed is capped so motion stays
# readable; when the cap binds, the returned lock stretches to
# clip_length / cap instead of truncating the clip. Callers assign the
# return value to f.lock. Looping clips (idle/walk/run) pass duration 0:
# idle plays at 1x, walk/run scale to the actual move speed so feet do
# not slide (stride = metres per cycle at display scale).
const ANIM_SPEED_CAP := 3.4
const ANIM_SPEED_MIN := 0.6
const WALK_STRIDE_M := 2.4
const RUN_STRIDE_M := 4.8

func _loco_speed(f: Dictionary, key: String, move_speed: float) -> float:
	var ap: AnimationPlayer = f.anim
	var clip: String = f.map.get(key, "")
	if not ap or clip == "" or not ap.has_animation(clip): return 1.0
	var stride := RUN_STRIDE_M if key == "run" else WALK_STRIDE_M
	var spd := move_speed if move_speed > 0.0 else (RUN_SPEED if key == "run" else WALK_SPEED)
	return clampf(spd * ap.get_animation(clip).length / stride, 0.5, 4.0)

func _play_clip(f: Dictionary, clip: String, blend: float, duration: float,
		force: bool, key: String, move_speed: float) -> float:
	# Returns the effective lock seconds for timed clips (0 for loops).
	var ap: AnimationPlayer = f.anim
	if not ap or clip == "" or not ap.has_animation(clip): return 0.0
	_apply_ground(f, clip)
	var clen: float = ap.get_animation(clip).length
	var eff := 0.0
	if duration > 0.0 and clip == "Idle":
		eff = duration  # block-as-idle fighters: stun lock, idle at 1x
		ap.speed_scale = 1.0
	elif duration > 0.0:
		# Snappy lock, meaningful clip window: play at capped speed and
		# seek past the wind-up so the strike portion shows inside the
		# lock instead of stretching the lock to fit a ~3-7 s clip.
		eff = duration
		ap.speed_scale = clampf(clen / eff, ANIM_SPEED_MIN, ANIM_SPEED_CAP)
	elif key in ["walk", "run"]:
		ap.speed_scale = _loco_speed(f, key, move_speed)
	else:
		ap.speed_scale = 1.0
	if not force and f.get("anim_key", "") == key \
			and (ap.current_animation == clip or key in ["block", "idle", "walk", "run"]):
		return eff  # already on this clip: keep playing (idle loops/pingpongs)
	if ap.current_animation == clip:
		ap.stop()  # same clip re-triggered: play() alone would not restart it
	ap.play(clip, blend)
	if key == "idle" and f.id == "Simon":
		# Standing-guard window of Block: head-bone probe peaks upright
		# at ~30% of the clip (2.41 m) and crouches at both ends
		# (2.18 m); loop only the upright window (see _process clamp).
		ap.speed_scale = 0.20
		ap.seek(clen * 0.30, true)
	if key == "idle" and f.id == "MaliceKing":
		ap.speed_scale = 0.5  # standing Hit1 sway, not the throne Idle
	if duration > 0.0 and clen > eff * ANIM_SPEED_CAP:
		ap.seek((clen - eff * ANIM_SPEED_CAP) * 0.30, true)
	f.anim_key = key
	return eff

func _face_yaw(f: Dictionary) -> float:
	# Erica's model faces +X (profile at yaw 0); the port cast faces +Z.
	# The shared +0.65 yaw turned Erica's back/hair to camera. Tilt her
	# toward camera instead so her face/skin read in 3/4 profile.
	if f.id == "Erica":
		# Round 14 yaw sweep: -1.08 still showed mostly hair mass;
		# -1.35 brings face/chest and the tsuka hand to camera while
		# the blade stays clear of her body in combo frames.
		return -1.35 * f.facing if f.facing > 0.0 else PI + 1.35
	if f.id in ["Gina", "GinaPurple"]:
		# Round 14 yaw sweep: Gina's idle stance turns her face away
		# at the shared +0.95 (gold hair mask); -0.75 brings her
		# warm-brown face to camera, blonde hair at the sides.
		return -0.75 * f.facing
	if f.id in ["Jeremy", "JeremyData"]:
		# Round 14: 0.55 reads Jeremy's face 3/4 beside his guard
		# hand (0.95 hid it) and still angles toward the foe.
		return 0.55 * f.facing
	return FACE_YAW * f.facing

func _play(f: Dictionary, key: String, blend := 0.12, duration := 0.0,
		force := false, move_speed := -1.0) -> float:
	return _play_clip(f, f.map.get(key, ""), blend, duration, force, key, move_speed)

func _play_named(f: Dictionary, n: String, blend := 0.1, duration := 0.0,
		force := false) -> float:
	return _play_clip(f, n, blend, duration, force, "named:" + n, -1.0)

# ---------- HUD / select ----------
func _bar(layer: CanvasLayer, pos: Vector2, c: Color, w := 420.0) -> ColorRect:
	var bg := ColorRect.new(); bg.position = pos; bg.size = Vector2(w, 24)
	bg.color = Color(0.1, 0.1, 0.12, 0.85); layer.add_child(bg)
	var fg := ColorRect.new(); fg.position = pos + Vector2(3, 3); fg.size = Vector2(w - 6, 18)
	fg.color = c; layer.add_child(fg); return fg

func _label(layer: CanvasLayer, pos: Vector2, size: int, text := "") -> Label:
	var l := Label.new(); l.position = pos
	l.add_theme_font_size_override("font_size", size); l.text = text
	layer.add_child(l); return l

func _build_hud() -> void:
	hud_layer = CanvasLayer.new(); add_child(hud_layer)
	var layer := hud_layer
	hud.p1_bar = _bar(layer, Vector2(30, 24), Color(0.25, 0.9, 0.4))
	hud.cpu_bar = _bar(layer, Vector2(830, 24), Color(0.95, 0.35, 0.25))
	hud.p1_data = _bar(layer, Vector2(30, 52), Color(0.45, 0.9, 1.0), 300)
	hud.cpu_data = _bar(layer, Vector2(950, 52), Color(0.45, 0.9, 1.0), 300)
	# Round 12: DATA bars read as empty black slabs (no label, no
	# thresholds). Label + special (30) / ult (100) ticks; fill turns
	# green at special-ready and gold at ult-ready in _update_hud.
	# Round 13: DATA label sat on the bar's bottom edge and under the
	# fighter name (clipped both). Dark pill + label row clear of the
	# bar (ends y76) and the name (moved to y100); the unexplained 68
	# tick is gone — 30 = special, 100 = ult, both labelled.
	hud.data_labels = []
	for spec in [[30.0, false], [950.0, true]]:
		var pill := ColorRect.new()
		pill.position = Vector2(spec[0], 76); pill.size = Vector2(300, 23)
		pill.color = Color(0.02, 0.04, 0.07, 0.72); layer.add_child(pill)
		# Round 14: DATA sat at the screen edge, half-clipped by the
		# name row; inset 10px, larger, pill taller, name pushed down.
		var dl := _label(layer, Vector2(spec[0] + 10, 77), 15, "DATA")
		dl.size = Vector2(280, 20)
		hud.data_labels.append(dl)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if spec[1] else HORIZONTAL_ALIGNMENT_LEFT
		dl.add_theme_color_override("font_color", Color(0.65, 0.95, 1.0))
		dl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		dl.add_theme_constant_override("outline_size", 5)
		for frac in [0.30, 1.0]:
			var tick := ColorRect.new()
			var tx: float = spec[0] + (300.0 * (1.0 - frac) if spec[1] else 300.0 * frac)
			tick.position = Vector2(tx - 1.0, 50); tick.size = Vector2(2, 28)
			tick.color = Color(1.0, 0.85, 0.25, 0.95) if frac >= 1.0 else Color(0.9, 0.95, 1.0, 0.8)
			layer.add_child(tick)
			var tl := _label(layer, Vector2(tx - 20, 79), 12, "100" if frac >= 1.0 else "30")
			tl.size = Vector2(40, 14); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
			tl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
			tl.add_theme_constant_override("outline_size", 4)
	hud.p1_name = _label(layer, Vector2(30, 104), 24, "")
	hud.cpu_name = _label(layer, Vector2(830, 104), 24, "")
	hud.cpu_name.size = Vector2(420, 30)
	hud.cpu_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.timer = _label(layer, Vector2(612, 10), 44, "99")
	# Round 6: rounds line sat exactly on the Burger Bell roofline/sign.
	# Dark pill under the timer, clear of arena rooflines.
	var rounds_bg := ColorRect.new()
	rounds_bg.position = Vector2(390, 56); rounds_bg.size = Vector2(500, 30)
	rounds_bg.color = Color(0.02, 0.02, 0.06, 0.62); layer.add_child(rounds_bg)
	hud.rounds_bg = rounds_bg
	hud.rounds = _label(layer, Vector2(290, 58), 20, "")
	hud.rounds.size = Vector2(700, 26)
	hud.rounds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.center = _label(layer, Vector2(0, 250), 56, "")
	hud.center.size = Vector2(1280, 70)
	hud.center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.center.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.center.add_theme_constant_override("outline_size", 12)
	# Win banner: dark band + huge centered "ERICA WINS!" + sub-line.
	hud.banner_bg = ColorRect.new()
	hud.banner_bg.position = Vector2(0, 262); hud.banner_bg.size = Vector2(1280, 150)
	hud.banner_bg.color = Color(0.02, 0.02, 0.06, 0.78)
	hud.banner_bg.visible = false; layer.add_child(hud.banner_bg)
	hud.banner = _label(layer, Vector2(0, 278), 84, "")
	hud.banner.size = Vector2(1280, 100)
	hud.banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.banner.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	hud.banner.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.banner.add_theme_constant_override("outline_size", 16)
	hud.banner_sub = _label(layer, Vector2(0, 380), 28, "")
	hud.banner_sub.size = Vector2(1280, 36)
	hud.banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.banner_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.banner_sub.add_theme_constant_override("outline_size", 8)
	hud.combo = _label(layer, Vector2(900, 190), 36, "")
	hud.move = _label(layer, Vector2(30, 146), 26, "")
	# Full touch set, sized for thumbs. Auto-hidden on desktop/keyboard
	# (was covering the lower quarter of every screenshot); first screen
	# touch shows it, any key hides it, select-screen TOUCH button pins it.
	hud.touch_btns = {}
	# Round 4: 88x62 in edge clusters (100x80 covered the lower
	# fighters); BACK/MUTE added so touch players can leave or silence
	# a match mid-fight. Round 11: 45% opacity grey-on-bright-arena
	# was unreadable (contrast) and the full cluster crowded the
	# match-end buttons — dark backing + white text + green edge at
	# near-full opacity, and the fight cluster hides at match end.
	# Round 12: 88x62 measured 55x39 CSS px on an 800px phone (under
	# the 44px touch floor). 96x72 = 60x45 there, and the hit test
	# below inflates each rect a further 6px. Buttons are visual only
	# (mouse_filter ignore): _input tracks every touch index itself,
	# because Godot Buttons + emulate-mouse drop the second finger
	# (hold LEFT + tap LIGHT never fired LIGHT).
	# Round 14 utility balance: BACK/MUTE/PAUSE/RESTART/SPEECH/HELP
	# are small visuals (80x52) in the top utility row so they stop
	# covering fighters; _touch_hit inflates every rect to at least
	# 96x72, so thumb targets are unchanged. Fight rows drop 16px.
	for spec in [["LEFT",4,564,"left"],["RIGHT",104,564,"right"],
			["RUN",4,484,"run"],["JUMP",104,484,"jump"],
			["DODGE",4,404,"dodge"],["CROUCH",104,404,"crouch"],
			["LIGHT",880,564,"light"],["HEAVY",980,564,"heavy"],
			["BLOCK",1080,564,"block"],["THROW",1180,564,"throw"],
			["SPECIAL",980,484,"special"],["ULT",1080,484,"ult"],
			["SPEECH",1080,404,"speech"],["HELP",1180,404,"help"],
			["BACK",4,136,"back"],["MUTE",88,136,"mute"],
			["PAUSE",1028,136,"pause"],["RESTART",1112,136,"restart"]]:
		var tb := Button.new(); tb.text = spec[0]
		var utility: bool = spec[3] in ["back", "mute", "pause", "restart"]
		tb.position = Vector2(spec[1], spec[2])
		tb.size = Vector2(80, 52) if utility else Vector2(96, 72)
		tb.set_meta("utility", utility)
		tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_theme_font_size_override("font_size", 16)
		var tsb := StyleBoxFlat.new()
		# Round 13: near-opaque clusters hid fighters backed into the
		# corners. Translucent backing (fighter reads through) with
		# outlined white text keeps labels readable on bright arenas;
		# target size unchanged (96x72 + 6px hit inflation).
		tsb.bg_color = Color(0.02, 0.05, 0.04, 0.36)  # round 14: fighters read through the cluster
		tsb.border_color = Color(0.35, 0.95, 0.55, 0.9)
		tsb.set_border_width_all(2); tsb.set_corner_radius_all(10)
		tb.add_theme_stylebox_override("normal", tsb)
		var tsb_down := tsb.duplicate() as StyleBoxFlat
		tsb_down.bg_color = Color(0.08, 0.35, 0.18, 0.78)
		tb.add_theme_stylebox_override("pressed", tsb_down)
		tb.add_theme_stylebox_override("hover", tsb)
		tb.add_theme_color_override("font_color", Color.WHITE)
		tb.add_theme_color_override("font_pressed_color", Color.WHITE)
		tb.add_theme_color_override("font_hover_color", Color.WHITE)
		tb.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		tb.add_theme_constant_override("outline_size", 6)
		tb.focus_mode = Control.FOCUS_NONE
		layer.add_child(tb)
		hud.touch_btns[spec[3]] = tb
	# Match-end advance (story next rival / restart) — touch had no way out.
	hud.next_btn = Button.new(); hud.next_btn.text = "NEXT"
	hud.next_btn.position = Vector2(400, 440); hud.next_btn.size = Vector2(240, 72)
	hud.next_btn.add_theme_font_size_override("font_size", 26)
	hud.next_btn.visible = false; hud.next_btn.focus_mode = Control.FOCUS_NONE
	hud.next_btn.pressed.connect(_advance_match)
	layer.add_child(hud.next_btn)
	# Match-end REMATCH / SELECT buttons (touch + mouse + pad parity;
	# was NEXT only, and pad players had no way out at all).
	hud.rematch_btn = Button.new(); hud.rematch_btn.text = "REMATCH"
	hud.rematch_btn.position = Vector2(140, 440); hud.rematch_btn.size = Vector2(240, 72)
	hud.rematch_btn.add_theme_font_size_override("font_size", 26)
	hud.rematch_btn.visible = false; hud.rematch_btn.focus_mode = Control.FOCUS_NONE
	hud.rematch_btn.pressed.connect(_restart_match)
	layer.add_child(hud.rematch_btn)
	hud.select_btn = Button.new(); hud.select_btn.text = "SELECT"
	hud.select_btn.position = Vector2(900, 440); hud.select_btn.size = Vector2(240, 72)
	hud.select_btn.add_theme_font_size_override("font_size", 26)
	hud.select_btn.visible = false; hud.select_btn.focus_mode = Control.FOCUS_NONE
	hud.select_btn.pressed.connect(_back_to_select)
	layer.add_child(hud.select_btn)
	for l in [hud.p1_name, hud.cpu_name, hud.timer, hud.rounds, hud.combo, hud.move]:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		l.add_theme_constant_override("outline_size", 8)
	var help_bg := ColorRect.new()
	help_bg.position = Vector2(0, 664); help_bg.size = Vector2(1280, 56)
	help_bg.color = Color(0.02, 0.02, 0.06, 0.55); layer.add_child(help_bg)
	hud.help_bg = help_bg
	hud.help = _label(layer, Vector2(20, 668), 14,
		"A/D move  Shift run  Space jump  J combo  K heavy  B block  C dodge  S crouch  F throw  L special  U ult\nP pause  N music  T speech  H status  V arena  R restart  Esc  |  Pad: Start/Back  |  2P: arrows + , . /")
	_set_touch_visible((touch_manual or DisplayServer.is_touchscreen_available()) and not test_mode and not demo_mode)
	hud.help.size = Vector2(1240, 40)
	hud.help.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.help.add_theme_constant_override("outline_size", 6)

var touch_held := {}
var _touch_points := {}  # touch index (or -1 mouse) -> action held
const TOUCH_MATCH_END_KEEP := ["speech", "help", "back", "mute"]
func _touch_hit(pos: Vector2) -> String:
	# Inflated rects, nearest centre wins on overlap; hidden/match-end
	# buttons never hit.
	if not touch_visible or not hud.has("touch_btns"): return ""
	var best := ""; var best_d := 1e18
	for act in hud.touch_btns:
		var b: Button = hud.touch_btns[act]
		if not b.visible: continue
		# Inflate to a >=96x72 thumb target even for small utility visuals.
		var gx: float = maxf(6.0, (96.0 - b.size.x) * 0.5)
		var gy: float = maxf(6.0, (72.0 - b.size.y) * 0.5)
		var r := Rect2(b.position, b.size).grow_individual(gx, gy, gx, gy)
		if r.has_point(pos):
			var d := pos.distance_squared_to(b.position + b.size * 0.5)
			if d < best_d: best_d = d; best = act
	return best
func _touch_point(idx: int, pos: Vector2, down: bool) -> void:
	var prev: String = _touch_points.get(idx, "")
	if not down:
		if prev != "": _touch(prev, false)
		_touch_points.erase(idx)
		return
	var act := _touch_hit(pos)
	if act == prev: return
	if prev != "": _touch(prev, false)
	if act != "":
		_touch_points[idx] = act
		_touch(act, true)
	else:
		_touch_points.erase(idx)
func _input(event: InputEvent) -> void:
	# Round 12 multitouch: track each finger independently so move +
	# attack/block chords work; sliding a finger re-targets it.
	if mode != "fight": return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		_touch_point(t.index, t.position, t.pressed)
		if t.pressed and _touch_hit(t.position) != "": get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var dr := event as InputEventScreenDrag
		if _touch_points.has(dr.index): _touch_point(dr.index, dr.position, true)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and touch_visible:
			_touch_point(-1, mb.position, mb.pressed)
	elif event is InputEventMouseMotion:
		if _touch_points.has(-1):
			_touch_point(-1, (event as InputEventMouseMotion).position, true)
func _refresh_touch_visibility() -> void:
	# Round 11 crowd: at match end the fight cluster + PAUSE/RESTART
	# sat under/around REMATCH/SELECT/NEXT (RESTART even duplicated
	# REMATCH). Only speech/help/back/mute stay; the rest return
	# when the next round starts.
	if hud.has("touch_btns"):
		for act in hud.touch_btns:
			hud.touch_btns[act].visible = touch_visible \
					and (not match_over or act in TOUCH_MATCH_END_KEEP)
func _set_touch_visible(v: bool) -> void:
	touch_visible = v
	if not v: touch_held.clear(); _touch_points.clear()  # hiding mid-press: no stuck move/block
	_refresh_touch_visibility()
	if hud.has("help"): hud.help.visible = not v  # touch set replaces the help line
	if hud.has("help_bg"): hud.help_bg.visible = not v
func _advance_match() -> void:
	# Enter / pad A / NEXT button: next rival on a story win,
	# otherwise a rematch. Works from any input device.
	if not match_over: return
	_flush_input()
	if game_mode == "Story" and p1_rounds >= 2:
		_sfx_named("story_next", -7.0)
		if story_stage < STORY_LADDER.size() - 1: story_stage += 1
		else:
			story_stage = 0; story_cleared = false
			_speak("Story clear! New ladder, first rival Milky.", true)
		_save_settings()
		_start_fight()
	else:
		_restart_match()

func _restart_match() -> void:
	_flush_input()
	paused_game = false; get_tree().paused = false
	_sfx_named("ui_restart", -9.0); _speak("Restarting match.", true)
	p1_rounds = 0; cpu_rounds = 0; round_num = 0; match_over = false
	_start_round()

func _back_to_select() -> void:
	paused_game = false; get_tree().paused = false
	_sfx_named("ui_back", -9.0); _stop_ambience()
	mode = "select"; select_layer.visible = true; hud_layer.visible = false
	_flush_input(); _refresh_select(); _play_bgm("menu")
	_speak("Select screen. " + _select_summary(), true)

func _toggle_mute() -> void:
	# Works in 2P too (N was gated off there).
	bgm_muted = not bgm_muted; _save_settings()
	if bgm_muted:
		if bgm: bgm.stop()
		_stop_ambience()
	else:
		if bgm and bgm_kind != "": bgm.play()
		if mode == "fight": _play_ambience(ARENAS[sel_arena][0])
	_sfx_named("ui_mute", -9.0)
	print("PORT BGM muted=", bgm_muted)
	_speak("Music and sound off. Speech still on, T toggles speech." if bgm_muted else "Music and sound on.", true)
func _touch(act: String, down: bool) -> void:
	touch_held[act] = down
	if mode != "fight" or p1.is_empty(): return
	if down and act == "pause":
		_toggle_pause(); return
	if down and act == "back":
		_back_to_select(); return
	if down and act == "mute":
		_toggle_mute(); return
	# Speech/help stay live while paused and at match end (were dead there).
	if down and act == "speech":
		_toggle_speech(); return
	if down and act == "help":
		_speak(_status_readout(), true); return
	if paused_game: return
	if down and act == "restart":
		_restart_match(); return
	if round_over: return
	if down:
		if act == "jump" and not p1.root.is_on_floor():
			return  # mid-air tap must not queue a rejump on landing
		if act in ["light", "heavy", "special", "ult", "dodge", "jump", "throw"] and p1.lock > 0.0:
			_buffer(act)  # input buffer: tap during a swing still counts
			return
		_touch_action(act)
	if not down and act == "block" and p1.state == "BlockHold" \
			and not Input.is_physical_key_pressed(KEY_B):
		p1.state = "Idle"
	if not down and act == "crouch" and p1.state == "Crouch":
		_set_crouch(p1, false); p1.state = "Idle"
func _touch_action(act: String) -> void:
	match act:
		"light": _attack(p1, cpu, false)
		"heavy": _attack(p1, cpu, true)
		"special": _delta_wave(p1, cpu)
		"ult": _ult(p1, cpu)
		"dodge": _dodge(p1)
		"throw": _throw(p1, cpu)
		"jump":
			if p1.root.is_on_floor():
				p1.root.velocity.y = 7.4; p1.state = "Jump"; p1.lock = 0.25
				_play(p1, "jump", 0.07, 0.68, true); _sfx_named("jump", -11.0)
		"block":
			p1.state = "BlockHold"; _play(p1, "block", 0.07, 0.45, true)
		"crouch":
			p1.state = "Crouch"; _set_crouch(p1, true)
			_play(p1, "block", 0.07, 0.45, true)
func _toggle_pause() -> void:
	paused_game = not paused_game
	get_tree().paused = paused_game  # freezes anims, timers, physics bodies
	_sfx_named("ui_pause" if paused_game else "ui_unpause", -9.0)
	hud.center.text = "PAUSED — P/Start resume, X restart, B/Esc select" if paused_game else ""
	_speak("Paused. P or Start resume, X restart, B or Escape select, Y speech, left bumper mute." if paused_game else "Resumed.", true)
	if bgm: bgm.stream_paused = paused_game
	if amb: amb.stream_paused = paused_game
	_flush_input()
var sel_portrait_p1: TextureRect
var sel_portrait_cpu: TextureRect
var sel_portrait_btn_p1: Button
var sel_portrait_btn_cpu: Button
var sel_story_btn: Button
var sel_util_btns := {}
func _portrait_path(id: String) -> String:
	return "res://assets/portraits/%s.jpg" % id

func _portrait_modulate(id: String) -> Color:
	# Round 9 portrait light: Erica warm/golden (never pale), Milky
	# lifted so dark fur/face read on the select panel (source images
	# also re-graded; modulate is the in-engine guarantee).
	match id:
		"Erica", "EricaCombat": return Color(1.14, 1.05, 0.92)
		"Milky": return Color(1.22, 1.20, 1.16)
		# Round 11 consistency: the dark-studio portraits sat a full
		# stop under the light-background majority on the same panel.
		"Simon": return Color(1.18, 1.18, 1.19)  # silver-black fur, neutral lift
		"JeremyData", "MaliceKing": return Color(1.12, 1.12, 1.14)
		_: return Color.WHITE
func _build_select() -> void:
	select_layer = CanvasLayer.new(); select_layer.layer = 2; add_child(select_layer)
	var bg := ColorRect.new(); bg.size = Vector2(1280, 720)
	bg.color = Color(0.05, 0.06, 0.1, 1.0); select_layer.add_child(bg)  # opaque: arena behind bled through (round 6)
	bg.set_meta("select_bg", true)
	var title := _label(select_layer, Vector2(0, 0), 40, "DIGITAL DELTA")
	title.size = Vector2(1280, 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 10)
	var subtitle := _label(select_layer, Vector2(0, 44), 18, "Data Clash")
	subtitle.size = Vector2(1280, 26)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sel_story_btn = Button.new(); sel_story_btn.text = "STORY"
	sel_story_btn.position = Vector2(180, 68); sel_story_btn.size = Vector2(380, 42)
	sel_story_btn.add_theme_font_size_override("font_size", 18)
	sel_story_btn.set_meta("speak_text", "Story mode")
	sel_story_btn.pressed.connect(func() -> void: _set_game_mode("Story"))
	select_layer.add_child(sel_story_btn); sel_mode_btns["Story"] = sel_story_btn
	var versus_btn := Button.new(); versus_btn.text = "VERSUS"
	versus_btn.position = Vector2(700, 68); versus_btn.size = Vector2(380, 42)
	versus_btn.add_theme_font_size_override("font_size", 18)
	versus_btn.set_meta("speak_text", "Versus mode")
	versus_btn.pressed.connect(func() -> void: _set_game_mode("Versus"))
	select_layer.add_child(versus_btn); sel_mode_btns["Versus"] = versus_btn
	_label(select_layer, Vector2(30, 112), 20, "PLAYER 1")
	_label(select_layer, Vector2(750, 112), 20, "CPU / PLAYER 2")
	# Portrait previews (character art, center column)
	for py in [110, 294]:
		# Round 11: identical dark frame + light panel both sides, so
		# every portrait presents the same way whatever its source bg.
		var frame := ColorRect.new()
		frame.position = Vector2(558, py - 3); frame.size = Vector2(164, 164)
		frame.color = Color(0.16, 0.20, 0.24)
		select_layer.add_child(frame)
		var panel := ColorRect.new()
		panel.position = Vector2(561, py); panel.size = Vector2(158, 158)
		panel.color = Color(0.88, 0.90, 0.93)  # one light panel both sides (portraits share light bg; black vs white mismatched)
		select_layer.add_child(panel)
	sel_portrait_p1 = TextureRect.new()
	sel_portrait_p1.position = Vector2(565, 114); sel_portrait_p1.size = Vector2(150, 150)
	sel_portrait_p1.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sel_portrait_p1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	select_layer.add_child(sel_portrait_p1)
	var vs := _label(select_layer, Vector2(545, 266), 24, "VS")
	vs.size = Vector2(190, 30); vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sel_portrait_cpu = TextureRect.new()
	sel_portrait_cpu.position = Vector2(565, 298); sel_portrait_cpu.size = Vector2(150, 150)
	sel_portrait_cpu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sel_portrait_cpu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	select_layer.add_child(sel_portrait_cpu)
	# Round 15 portrait tap targets: roster buttons are 162x38 in a
	# 1280x720 layout (~11px tall on a phone). The portraits are
	# the big target now: tap P1 portrait = next P1 fighter, tap
	# CPU portrait = next opponent, 164x164 each, spoken on focus
	# and on pick (same line, deduped). Transparent, gold focus ring.
	for spec in [[110, true], [294, false]]:
		var pb := Button.new()
		pb.position = Vector2(558, spec[0] - 3); pb.size = Vector2(164, 164)
		pb.text = ""
		var empty := StyleBoxEmpty.new()
		pb.add_theme_stylebox_override("normal", empty)
		pb.add_theme_stylebox_override("hover", empty)
		pb.add_theme_stylebox_override("pressed", empty)
		var ring := StyleBoxFlat.new()
		ring.bg_color = Color(0, 0, 0, 0)
		ring.border_color = Color(1.0, 0.85, 0.25)
		ring.set_border_width_all(3)
		pb.add_theme_stylebox_override("focus", ring)
		var is_p1: bool = spec[1]
		pb.pressed.connect(func() -> void: _cycle_pick(is_p1, 1))
		select_layer.add_child(pb)
		if is_p1: sel_portrait_btn_p1 = pb
		else: sel_portrait_btn_cpu = pb
	for i in ROSTER.size():
		var id: String = ROSTER[i][0]
		var b1 := Button.new(); b1.text = ROSTER[i][1]
		b1.position = Vector2(30 + (i % 3) * 168, 136 + (i / 3) * 40); b1.size = Vector2(162, 38)
		b1.add_theme_font_size_override("font_size", 16)
		b1.set_meta("speak_text", "Player 1 " + ROSTER[i][1])  # round 15: focus == press line, deduped
		b1.pressed.connect(func() -> void: _pick_p1(id))
		select_layer.add_child(b1); sel_p1_btns[id] = b1
		var b2 := Button.new(); b2.text = ROSTER[i][1]
		b2.position = Vector2(750 + (i % 3) * 168, 136 + (i / 3) * 40); b2.size = Vector2(162, 38)
		b2.add_theme_font_size_override("font_size", 16)
		b2.set_meta("speak_text", "Opponent " + ROSTER[i][1])
		b2.pressed.connect(func() -> void: _pick_cpu(id))
		select_layer.add_child(b2); sel_cpu_btns[id] = b2
	select_info = _label(select_layer, Vector2(290, 498), 24, "")
	select_info.size = Vector2(700, 30)
	select_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pack_status_label = _label(select_layer, Vector2(290, 470), 17, "")
	pack_status_label.size = Vector2(700, 24)
	pack_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pack_status_label.add_theme_color_override("font_color", Color(0.65, 0.95, 1.0))
	var start := Button.new(); start.text = "START FIGHT"; start_btn = start
	start.position = Vector2(520, 526); start.size = Vector2(240, 48)
	start.add_theme_font_size_override("font_size", 20)
	start.pressed.connect(_start_fight)
	select_layer.add_child(start)
	_style_button(start, Color(0.16, 0.55, 0.25), Color.WHITE)
	var arena_short := ["Suburban", "Classroom", "Oak Park", "Warehouse", "Burger Bell",
		"Courtyard", "Dojo", "Malice Cavern", "Eclipse", "Briefing"]
	for i in ARENAS.size():
		var ab := Button.new(); ab.text = arena_short[i]
		ab.position = Vector2(30 + (i % 5) * 248, 574 + (i / 5) * 38); ab.size = Vector2(240, 36)
		ab.add_theme_font_size_override("font_size", 16)
		var idx := i
		ab.set_meta("speak_text", "Arena " + ARENAS[idx][1])
		ab.pressed.connect(func() -> void: sel_arena = idx; _save_settings(); _preload_matchup(); _sfx_named("ui_pick_arena", -9.0); _refresh_select(); _speak("Arena " + ARENAS[idx][1]))
		select_layer.add_child(ab); sel_arena_btns.append(ab)
	# Utility row: touch/mouse access to 2P, speech, help, touch controls
	for spec in [["2P: OFF", 230, "2p"], ["SPEECH", 430, "speech"],
			["HELP", 630, "help"], ["MUTE", 830, "mute"], ["TOUCH: AUTO", 1030, "touch"]]:
		var ub := Button.new(); ub.text = spec[0]
		ub.position = Vector2(spec[1] - 80, 648); ub.size = Vector2(190, 40)
		ub.add_theme_font_size_override("font_size", 17)
		var act: String = spec[2]
		ub.pressed.connect(func() -> void: _select_util(act))
		select_layer.add_child(ub); sel_util_btns[act] = ub
		_style_button(ub, Color(0.13, 0.14, 0.18), Color(0.85, 0.87, 0.92))
	var hint := _label(select_layer, Vector2(0, 692), 13,
		"Q/E fighter  Z/X opponent  [ ] arena  Enter start  T speech  H help  |  Pad: dpad pick, LB/RB arena, A start")
	hint.size = Vector2(1280, 20); hint.set_meta("select_hint", true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Screen-reader / keyboard: every select button speaks on focus.
	# No initial grab_focus: it spoke "START FIGHT" at boot unprompted.
	for b in sel_p1_btns.values() + sel_cpu_btns.values() + sel_arena_btns + sel_mode_btns.values() + sel_util_btns.values() + [start, sel_portrait_btn_p1, sel_portrait_btn_cpu]:
		var btn: Button = b
		btn.focus_mode = Control.FOCUS_ALL
		btn.focus_entered.connect(func() -> void: _speak(str(btn.get_meta("speak_text", btn.text))))
	_refresh_select()

func _select_util(act: String) -> void:
	match act:
		"2p":
			two_player = not two_player; _save_settings(); _sfx_named("ui_2p", -9.0)
			_speak("Two player on." if two_player else "Two player off, versus CPU.")
		"speech": _toggle_speech()
		"help": _speak(_status_readout(), true)
		"mute": _toggle_mute()
		"touch":
			touch_manual = not touch_manual; _save_settings()
			_set_touch_visible(touch_manual or DisplayServer.is_touchscreen_available())
			_speak("Touch controls pinned on." if touch_manual else "Touch controls auto, shown on first touch.")
	_refresh_select()

func _set_game_mode(m: String) -> void:
	if m != game_mode: _sfx_named("ui_mode", -9.0); _speak(m + " mode.")
	game_mode = m
	if m == "Story":
		if story_cleared or story_stage >= STORY_LADDER.size():
			story_stage = 0; story_cleared = false  # fresh ladder from Milky
		if not _roster_entry(sel_p1)[4]: sel_p1 = "Erica"
		sel_cpu = STORY_LADDER[story_stage]
	_save_settings()
	_preload_matchup()
	_refresh_select()

func _cycle_pick(is_p1: bool, dir: int) -> void:
	var ids: Array = ROSTER.map(func(r): return r[0])
	var cur: String = sel_p1 if is_p1 else sel_cpu
	var nxt: String = ids[(ids.find(cur) + dir + ids.size()) % ids.size()]
	if is_p1: _pick_p1(nxt)
	else: _pick_cpu(nxt)
func _pick_p1(id: String) -> void:
	if game_mode == "Story" and not _roster_entry(id)[4]:
		select_info.text = "Story lead: Erica or Jeremy only"
		_sfx_named("ui_denied", -9.0); _speak("Story lead is Erica or Jeremy only.", true)
		return
	sel_p1 = id; _save_settings(); _preload_matchup(); _sfx_fighter({"id": id}, "swing", -11.0); _refresh_select(); _speak("Player 1 " + str(_roster_entry(id)[1]))

func _pick_cpu(id: String) -> void:
	if game_mode == "Story":
		var rival: String = _roster_entry(STORY_LADDER[clampi(story_stage, 0, STORY_LADDER.size() - 1)])[1]
		select_info.text = "Story rival is " + rival
		_sfx_named("ui_denied", -9.0); _speak("Story rival is " + rival + ".", true)
		return
	sel_cpu = id; _save_settings(); _preload_matchup(); _sfx_fighter({"id": id}, "swing", -11.0, 0.9); _refresh_select(); _speak("Opponent " + str(_roster_entry(id)[1]))

func _style_button(b: Button, bg: Color, fg: Color) -> void:
	var sb := StyleBoxFlat.new(); sb.bg_color = bg
	sb.corner_radius_top_left = 6; sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6; sb.corner_radius_bottom_right = 6
	sb.border_color = fg; sb.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)

func _refresh_select() -> void:
	if sel_portrait_p1 and ResourceLoader.exists(_portrait_path(sel_p1)):
		sel_portrait_p1.texture = load(_portrait_path(sel_p1))
		sel_portrait_p1.modulate = _portrait_modulate(sel_p1)
	if sel_portrait_cpu and ResourceLoader.exists(_portrait_path(sel_cpu)):
		sel_portrait_cpu.texture = load(_portrait_path(sel_cpu))
		sel_portrait_cpu.modulate = _portrait_modulate(sel_cpu)
	if sel_portrait_btn_p1:
		sel_portrait_btn_p1.set_meta("speak_text",
			"Player 1 portrait, %s. Activate to change fighter." % _roster_entry(sel_p1)[1])
		sel_portrait_btn_p1.tooltip_text = "Tap: next Player 1 fighter"
	if sel_portrait_btn_cpu:
		sel_portrait_btn_cpu.set_meta("speak_text",
			"Opponent portrait, %s. Activate to change opponent." % _roster_entry(sel_cpu)[1])
		sel_portrait_btn_cpu.tooltip_text = "Tap: next opponent"
	if sel_story_btn:
		sel_story_btn.text = "STORY (vs %s, %d/5)" % [
			_roster_entry(STORY_LADDER[clampi(story_stage, 0, STORY_LADDER.size() - 1)])[1],
			clampi(story_stage, 0, STORY_LADDER.size() - 1) + 1]
	if sel_util_btns.has("2p"):
		sel_util_btns["2p"].text = "2P: ON" if two_player else "2P: OFF"
	if sel_util_btns.has("touch"):
		sel_util_btns["touch"].text = "TOUCH: ON" if touch_manual else "TOUCH: AUTO"
	if select_info:
		select_info.text = "%s%s:  %s  vs  %s   @  %s" % [game_mode, " 2P" if two_player else "",
			_roster_entry(sel_p1)[1], _roster_entry(sel_cpu)[1], ARENAS[sel_arena][1]]
	# Highlight the current picks so the selection reads at a glance:
	# P1 green, CPU red, arena gold, mode cyan; everything else dim.
	for id in sel_p1_btns:
		if id == sel_p1: _style_button(sel_p1_btns[id], Color(0.16, 0.65, 0.28), Color.WHITE)
		else: _style_button(sel_p1_btns[id], Color(0.13, 0.14, 0.18), Color(0.85, 0.87, 0.92))
	for id in sel_cpu_btns:
		if id == sel_cpu: _style_button(sel_cpu_btns[id], Color(0.72, 0.20, 0.16), Color.WHITE)
		else: _style_button(sel_cpu_btns[id], Color(0.13, 0.14, 0.18), Color(0.85, 0.87, 0.92))
	for i in sel_arena_btns.size():
		if i == sel_arena: _style_button(sel_arena_btns[i], Color(0.85, 0.62, 0.10), Color.BLACK)
		else: _style_button(sel_arena_btns[i], Color(0.13, 0.14, 0.18), Color(0.85, 0.87, 0.92))
	for m in sel_mode_btns:
		if m == game_mode: _style_button(sel_mode_btns[m], Color(0.10, 0.45, 0.62), Color.WHITE)
		else: _style_button(sel_mode_btns[m], Color(0.13, 0.14, 0.18), Color(0.85, 0.87, 0.92))

func _start_fight() -> void:
	if mode == "select" and not _packs_ready():
		# Streamed packs not in yet: wait with truthful status, or
		# retry a failed download. Never start into missing GLBs.
		for n in _matchup_packs():
			if pack_state.get(n, "") == "failed": pack_state.erase(n)
		pack_pending_start = true
		_set_pack_status("Loading fighters and arena...")
		_speak("Loading fighters and arena.", true)
		_ensure_packs()
		return
	paused_game = false; get_tree().paused = false
	_flush_input()
	if game_mode == "Story":
		if story_stage >= STORY_LADDER.size(): story_stage = 0
		sel_cpu = STORY_LADDER[story_stage]
	fight_gen += 1  # invalidate async work (strike/win/round timers) from the old fight
	for w in waves:
		if is_instance_valid(w.get("area")): w.area.queue_free()
	waves.clear()
	if not p1.is_empty() and is_instance_valid(p1.root): p1.root.queue_free()
	if not cpu.is_empty() and is_instance_valid(cpu.root): cpu.root.queue_free()
	_build_arena(sel_arena)
	p1 = _make_fighter(sel_p1, Vector3(-2.5, 0.05, 0), true)
	cpu = _make_fighter(sel_cpu, Vector3(2.5, 0, 0), false)
	p1.facing = 1.0; cpu.facing = -1.0
	p1_rounds = 0; cpu_rounds = 0; round_num = 1; match_over = false; cpu_timer = 1.2
	cpu_brain = _new_brain(_ai_level("cpu")); p1_brain = _new_brain(_ai_level("p1")); clip_time = 0.0; clip_end_wait = 0.0
	for side in ai_stats: for k in ai_stats[side]: ai_stats[side][k] = 0
	_reset_round_state()
	mode = "fight"
	select_layer.visible = false
	hud_layer.visible = true
	hud.p1_name.text = _roster_entry(sel_p1)[1].to_upper()
	hud.cpu_name.text = _roster_entry(sel_cpu)[1].to_upper()
	print("PORT fight ", sel_p1, " vs ", sel_cpu, " @ ", ARENAS[sel_arena][0], " ", game_mode)
	_play_bgm("arena"); _play_ambience(ARENAS[sel_arena][0])
	hp_announced = {"p1": 100, "cpu": 100}
	_begin_intro()
	if intro_t <= 0.0: _sfx_named("fight_start", -7.0)  # else FIGHT! plays it (was double)
	_speak("%s versus %s at %s. Round 1." % [_roster_entry(sel_p1)[1], _roster_entry(sel_cpu)[1], ARENAS[sel_arena][1]], true)

func _begin_intro() -> void:
	# Round intro: fighters hold, timer holds, then FIGHT. Skipped in
	# test/demo so scripted checks and screenshots stay deterministic.
	intro_t = 0.0 if test_mode or demo_mode else 1.1
	if intro_t > 0.0 and hud.has("center"):
		hud.center.text = "ROUND %d" % round_num
func _reset_round_state() -> void:
	for w in waves:  # a wave must not persist into the next round/restart
		if is_instance_valid(w.get("area")): w.area.queue_free()
	waves.clear()
	p1.hp = p1.max_hp; cpu.hp = cpu.max_hp; p1.data = 0.0; cpu.data = 0.0; timer_left = 99.0; round_over = false; paused_game = false
	p1.special_cd = 0.0; cpu.special_cd = 0.0; p1.guard_strain = 0.0; cpu.guard_strain = 0.0
	for brain in [cpu_brain, p1_brain]:  # pattern memory (seen_*) persists across rounds
		if not brain.is_empty():
			brain.timer = 1.2; brain.whiff_t = 0.0; brain.bait_t = 0.0; brain.plan = ""
			brain.foe_was_attacking = false; brain.air_attack_done = false
	cpu_timer = 1.2
	combo = 0; combo_side = ""; hud.combo.text = ""; hud.move.text = ""
	if intro_t <= 0.0: hud.center.text = ""
	low_hp_warned = {"p1": false, "cpu": false}; timer_warned = false
	data_warned = {"p1": 0, "cpu": 0}
	if hud.has("banner"):
		hud.banner.text = ""; hud.banner_sub.text = ""; hud.banner_bg.visible = false

func _start_round(replay := false) -> void:
	paused_game = false; get_tree().paused = false
	_flush_input()
	fight_gen += 1
	if not replay: round_num += 1  # a draw replays the same round number
	_sfx_named("round_start", -8.0)
	hp_announced = {"p1": 100, "cpu": 100}
	_begin_intro()
	_speak("Round %d." % round_num, true)
	_reset_round_state()
	p1.root.position = Vector3(-2.5, 0.05, 0); p1.root.velocity = Vector3.ZERO
	cpu.root.position = Vector3(2.5, 0, 0); cpu.root.velocity = Vector3.ZERO
	p1.facing = 1.0; cpu.facing = -1.0  # intro pose faces the foe, always
	p1.root.rotation.y = _face_yaw(p1); cpu.root.rotation.y = _face_yaw(cpu)
	for f in [p1, cpu]:  # clear win/KO/hurt pose + lock from the last round
		f.state = "Idle"; f.lock = 0.0; f.chain = 0; f.chain_timer = 0.0; f.vy = 0.0
		f.guard_strain = 0.0
		f.dodge_vx = 0.0; _set_crouch(f, false)
		_play(f, "idle", 0.05, 0.0, true)
		f.ground_cur = f.ground_target; f.model.position.y = f.ground_cur

func _wait_physics(frames: int) -> void:
	# Combat timing in physics frames, not wall-clock timers: seeded
	# CPU-vs-CPU runs then resolve identically at any render fps.
	for i in frames: await get_tree().physics_frame

# ---------- combat (hit volumes) ----------
func _strike(atk: Dictionary, def: Dictionary, step: Array, heavy: bool) -> void:
	# Hit volume sized/placed from move radius (Unity HitCombat radius,
	# display-scaled x1.8); resolve overlap next physics frames.
	if not is_instance_valid(atk.get("root")) or not is_instance_valid(def.get("root")): return
	var gen := fight_gen
	# Startup frames: the hit resolves 0.20 s after the swing starts so a
	# defender (player or AI pattern-read) can actually get block/dodge up.
	# Instant resolution made rolled AI blocks expire before they applied.
	await _wait_physics(12)  # 0.20 s startup
	if gen != fight_gen or round_over or not is_instance_valid(atk.get("root")) \
			or not is_instance_valid(def.get("root")):
		return
	var radius := float(step[5]) * 1.02 * float(atk.get("reach_mul", 1.0))
	(atk.hit_shape.shape as SphereShape3D).radius = maxf(radius, 0.34)
	# World-space placement along facing: root yaw cheat (FACE_YAW) would
	# otherwise swing the sphere sideways off the fight plane.
	atk.hit_shape.global_position = atk.root.global_position \
		+ Vector3(atk.facing * (0.45 + radius * 0.40), 1.5, 0)
	atk.hit_shape.disabled = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	# Fight may have restarted during the await, freeing both fighters;
	# touching atk.hit_shape then was the headless-suite segfault.
	if gen != fight_gen or not is_instance_valid(atk.get("root")) \
			or not is_instance_valid(def.get("root")) or not is_instance_valid(atk.get("hit")):
		return
	var overlaps: Array = atk.hit.get_overlapping_areas()
	atk.hit_shape.disabled = true
	if def.hurt in overlaps:
		_apply_hit(atk, def, float(step[1]), heavy, float(step[2]), float(step[3]))
	else:
		atk.data = minf(100.0, atk.data + DATA_GAIN_WHIFF)
		_sfx_pool("whiff", 4, -12.0)
		print("PORT whiff ", atk.id, " ", step[0], " -> ", def.id)
		_open_punish(def, 0.85)  # whiffed swing = punish window for the defender AI

var ko_grace_until := 0.0  # hits landing within 0.12 s of a KO can force a draw
func _apply_hit(atk: Dictionary, def: Dictionary, dmg_in: float, heavy: bool,
		knock := 3.0, launch := 0.5, source := "strike") -> void:
	if round_over and Time.get_ticks_msec() / 1000.0 > ko_grace_until: return
	var dmg := dmg_in * float(atk.get("dmg_mul", 1.0))
	# Crouch ducks under the special wave; throws beat block (not dodge).
	if source == "wave" and def.state == "Crouch":
		print("PORT ducked wave ", def.id); _open_punish(def, 0.6); return
	var blocking: bool = def.state == "BlockHold" and source != "throw"
	if def.state == "Dodge":
		_sfx_pool("dodge", 3, -10.0)
		print("PORT dodged ", def.id); _open_punish(def, 0.85); return
	if def.state == "Crouch" and not blocking:
		dmg *= 0.80  # round 4: crouching is defense, not a damage bonus
		_set_crouch(def, false)
	if blocking:
		_sfx_named("block", -13.0, fx_rng.randf_range(0.95, 1.05))
		# Chip is 5% and can never KO, but turtling is not free: blocked
		# hits build guard strain and the 6th quick block breaks guard
		# (stagger), so a 1 HP blocker cannot stall to the timer.
		if def.hp > 1.0:
			def.hp = maxf(1.0, def.hp - maxf(0.3, dmg * 0.05))
		def.root.position.x = clampf(def.root.position.x + atk.facing * 0.18, -bound_x, bound_x)
		def.guard_strain = float(def.get("guard_strain", 0.0)) + (1.6 if heavy else 1.0)
		if def.guard_strain >= 6.0:
			def.guard_strain = 0.0
			def.state = "Hurt"
			def.lock = maxf(def.lock, _play(def, "hurt", 0.05, 0.85, true))
			_sfx_named("block_heavy", -5.0, 0.8)
			_speak("%s guard broken!" % _roster_entry(def.id)[1])
			print("PORT guard break ", def.id)
		else:
			# blockstun lock stretches so the full guard clip plays
			def.lock = maxf(def.lock, _play(def, "block", 0.05, 0.5 if heavy else 0.4, true))
			_sfx_named("block_heavy" if heavy else "block_2", -7.0, fx_rng.randf_range(0.95, 1.05))
		_open_punish(def, 0.5)
	else:
		def.hp = maxf(0.0, def.hp - dmg)
		_sfx_fighter(atk, "hit", -4.0 if heavy else -7.0, 0.9 if heavy else fx_rng.randf_range(0.96, 1.08))
		_sfx_named("hit_heavy" if heavy else "hit_light", -14.0, fx_rng.randf_range(0.95, 1.05))
		_sfx_pool("hurt", 4, -13.0)
		def.state = "Hurt"
		def.lock = _play(def, "hurt", 0.05, 0.55 if heavy else 0.4, true)
		def.root.position.x = clampf(def.root.position.x + atk.facing * knock * 0.11,
			-bound_x, bound_x)
		if launch > 1.5:
			_sfx_named("launch", -10.0)
			def.vy = launch * 0.62
			if def.is_player: def.root.velocity.y = def.vy
	# Blocked hits farm a quarter DATA (was full: block-farming to ult).
	var gain_mul := 0.25 if blocking else 1.0
	atk.data = minf(100.0, atk.data + (DATA_GAIN_HEAVY if heavy else DATA_GAIN_LIGHT) * gain_mul)
	def.data = minf(100.0, def.data + DATA_GAIN_TAKEN * (0.5 if blocking else 1.0))
	if not blocking:
		var side := "p1" if atk.is_player else "cpu"
		if combo_side != side: combo = 0; combo_side = side
		combo += 1; combo_timer = 2.0
		hud.combo.position = Vector2(900, 190) if atk.is_player else Vector2(60, 190)
		hud.combo.text = "%d HITS" % combo if combo > 1 else ""
		if combo in [3, 5, 8, 12]: _sfx_named("combo_%d" % combo, -8.0)
	print("PORT hit ", atk.id, " ", atk.last_move, " -> ", def.id, " dmg=", snappedf(dmg * (0.05 if blocking else 1.0), 0.01), " blocked=", blocking, " hp=", def.hp)
	if combo in [5, 8, 12] and not blocking:
		_speak("%s %d hit combo!" % [_roster_entry(atk.id)[1], combo])
	var def_side := "p1" if def.is_player else "cpu"
	for mark in [50, 25]:
		if def.hp <= def.max_hp * mark / 100.0 and int(hp_announced[def_side]) > mark and def.hp > 0.0:
			hp_announced[def_side] = mark
			_speak("%s at %d health." % [_roster_entry(def.id)[1], int(def.hp)])
	if def.hp <= 0.0:
		_sfx_named("ko", -4.0); _sfx_named("ko_fall", -6.0)
		def.state = "KO"; def.lock = _play(def, "ko", 0.05, 1.2, true)
		if atk.hp <= 0.0:
			# Double KO: both down in the same exchange = draw, no point.
			atk.state = "KO"; _play(atk, "ko", 0.05, 1.2, true)
			if round_over:  # undo the point just awarded
				if atk.is_player: cpu_rounds = maxi(0, cpu_rounds - 1)
				else: p1_rounds = maxi(0, p1_rounds - 1)
				round_over = false; match_over = false
			_end_round(false, "DOUBLE K.O.", true)
		else:
			_end_round(atk.is_player, "K.O.")

func _attack(f: Dictionary, foe: Dictionary, heavy: bool) -> void:
	if round_over or f.lock > 0.0: return
	var ms := _move_set(f.id)
	var step: Array
	var idx := 0
	if heavy:
		step = ms.heavy; idx = 3; f.chain = 0
	else:
		if f.chain_timer <= 0.0: f.chain = 0
		idx = f.chain % ms.chain.size()
		step = ms.chain[idx]
		f.chain = idx + 1
	f.last_move = step[0]
	if foe.root.position.x != f.root.position.x:
		f.facing = signf(foe.root.position.x - f.root.position.x)
	_set_crouch(f, false)
	f.state = "Attack"
	var clip := _clip_for(f, idx if not heavy else 4, step)
	if f.id == "Erica" and heavy: clip = "Karen_Combo"
	elif f.id == "Gina" and heavy: clip = "RoundhouseKick"
	elif f.id == "Milky" and heavy: clip = "ChestBeat"
	# Full clip inside the lock (speed-capped; lock stretches if needed),
	# force-restart so a repeated same clip replays from frame 0.
	var lock_dur := clampf(float(step[6]), 0.62, 0.80) if heavy \
		else clampf(float(step[6]) + 0.03 * idx, 0.45, 0.68)
	f.lock = _play_named(f, clip, 0.07, lock_dur, true)
	if f.lock <= 0.0: f.lock = lock_dur  # missing clip fallback
	if not heavy: f.chain_timer = f.lock + 0.45  # Unity cancel window grace
	_sfx_fighter(f, "swing", -9.0, 0.92 + 0.05 * idx)
	# lunge + hop (Unity ComboChain lungeSpeed/hop, display scale)
	var lunge := float(step[4]) * float(step[6]) * 0.42
	var gap: float = (foe.root.position.x - f.root.position.x) * f.facing
	if gap > 0.0: lunge = minf(lunge, maxf(0.0, gap - 1.20))
	else: lunge = 0.0
	f.root.position.x = clampf(f.root.position.x + f.facing * lunge, -bound_x, bound_x)
	if float(step[7]) > 0.0:
		f.vy = float(step[7]) * 0.85
		if f.is_player: f.root.velocity.y = f.vy
		else: f.root.position.y += 0.35
	if hud.has("move"):
		hud.move.text = ("%s: %s" % [f.id, step[0]]) if f.is_player else hud.move.text
	print("PORT move ", f.id, " ", step[0], " clip=", clip, " dmg=", step[1])
	_strike(f, foe, step, heavy)

func _delta_wave(f: Dictionary, foe: Dictionary) -> void:
	# Per-fighter special (30 DATA, 3.0s cooldown): a banked gauge must
	# not spam waves (playtest: special spam up to 34 damage).
	if f.data < SPECIAL_COST or round_over or float(f.get("special_cd", 0.0)) > 0.0: return
	f.data -= SPECIAL_COST; f.special_cd = SPECIAL_CD
	var ms := _move_set(f.id)
	var step: Array = ms.special
	f.last_move = step[0]; f.state = "Attack"
	f.lock = _play_named(f, _clip_for(f, 3, step), 0.07, 0.65, true)
	if f.lock <= 0.0: f.lock = 0.65
	var area := Area3D.new(); area.collision_layer = 4; area.collision_mask = 2
	var cs := CollisionShape3D.new(); var sph := SphereShape3D.new(); sph.radius = 0.45
	cs.shape = sph; area.add_child(cs)
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new()
	sm.radius = 0.36; sm.height = 0.72
	sm.material = _mat(SPECIAL_COLORS.get(ms.family, Color(0.3, 0.9, 0.5)))
	mi.mesh = sm; area.add_child(mi)
	area.position = f.root.position + Vector3(f.facing * 1.2, 1.12, 0)
	area.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(area)
	waves.append({"area": area, "dir": f.facing, "atk": f, "def": foe, "life": 1.6,
		"dmg": float(step[1]), "knock": float(step[2]), "launch": float(step[3])})
	if hud.has("move") and f.is_player: hud.move.text = "%s: %s" % [f.id, step[0]]
	_sfx_fighter(f, "special", -6.0)
	_sfx_named("special", -15.0)
	print("PORT special ", f.id, " ", step[0])
	if not f.is_player: _speak("%s special, %s!" % [_roster_entry(f.id)[1], step[0]])

func _ult(f: Dictionary, foe: Dictionary) -> void:
	if f.data < 100.0 or round_over: return
	f.data = 0.0
	var ult_name: String = ULT_NAMES.get(f.id, "Chronos Connection")
	f.state = "Attack"; f.last_move = ult_name
	_set_crouch(f, false)
	f.lock = maxf(f.lock, _play_named(f, _clip_for(f, 5, _move_set(f.id).special), 0.05, 0.9, true))
	_sfx_fighter(f, "ult", -4.0); _sfx_named("ult", -10.0)
	hud.center.text = ult_name.to_upper()
	print("PORT ult ", f.id, " ", ult_name)
	_speak("%s ult, %s!" % [_roster_entry(f.id)[1], ult_name], true)
	var gen := fight_gen
	# Startup frames: the defender can block or dodge the ult now.
	await _wait_physics(21)  # 0.35 s startup
	if gen != fight_gen or round_over or not is_instance_valid(f.get("root")) \
			or not is_instance_valid(foe.get("root")):
		return
	var gap: float = (foe.root.position.x - f.root.position.x) * f.facing
	# Facing + height: no ult hits on a foe behind you, far above
	# you, or far below an airborne ult.
	var dy: float = foe.root.position.y - f.root.position.y
	if gap > -0.2 and gap < 4.6 and absf(dy) < 1.4 and foe.state != "Dodge":
		_apply_hit(f, foe, ULT_DMG, true, 5.0, 2.0, "ult")
	else:
		f.data = 25.0  # whiff/dodged refunds a quarter (half looped ults)
		_sfx_named("ult_whiff", -9.0)
		print("PORT ult whiff ", f.id, " gap=", gap)
	if not test_mode:
		await _wait_physics(66)
		if gen == fight_gen and not round_over and intro_t <= 0.0: hud.center.text = ""

func _set_crouch(f: Dictionary, on: bool) -> void:
	if f.is_empty() or not is_instance_valid(f.get("model")): return
	f.crouching = on
	var bs := float(f.get("base_scale", 1.8))
	f.model.scale = Vector3(bs, bs * (0.62 if on else 1.0), bs)  # duck properly
	if is_instance_valid(f.get("hurt")) and f.hurt.get_child_count() > 0:
		var hs: CollisionShape3D = f.hurt.get_child(0)
		hs.position.y = 0.78 if on else 1.45
		(hs.shape as SphereShape3D).radius = 0.42 if on else 0.55

func _dodge(f: Dictionary) -> void:
	# One dodge for everyone: same slide distance/lock for player, CPU, 2P
	# (player used to slide ~3.3 m, CPU teleported 1.4 m).
	_set_crouch(f, false)
	f.state = "Dodge"
	f.lock = _play(f, "dodge", 0.07, 0.45, true)
	_sfx_pool("dodge", 3, -11.0)
	f.dodge_vx = -f.facing * 4.2
	if f.is_player and not cpu_vs_cpu: f.root.velocity.x = f.dodge_vx

func _throw(f: Dictionary, foe: Dictionary) -> void:
	if round_over or f.lock > 0.0: return
	_set_crouch(f, false)
	f.state = "Attack"; f.last_move = "Throw"
	if foe.root.position.x != f.root.position.x:
		f.facing = signf(foe.root.position.x - f.root.position.x)
	f.lock = _play_named(f, _clip_for(f, 4, _move_set(f.id).heavy), 0.07, 0.70, true)
	if f.lock <= 0.0: f.lock = 0.70
	_sfx_fighter(f, "swing", -9.0, 0.85)
	# Startup frames (was instant): defender can dodge/jump out of it.
	var gen := fight_gen
	await _wait_physics(13)  # ~0.22 s
	if gen != fight_gen or round_over or not is_instance_valid(f.get("root")) \
			or not is_instance_valid(foe.get("root")):
		return
	var gap: float = (foe.root.position.x - f.root.position.x) * f.facing
	print("PORT throw ", f.id, " gap=", gap)
	# No air throws, no throwing a foe behind you or above you.
	if gap > -0.2 and gap < 1.75 and foe.state != "Dodge" \
			and foe.root.position.y < 0.6 and f.root.position.y < 0.6:
		_apply_hit(f, foe, 9.0, true, 6.0, 2.2, "throw")
	else:
		_sfx_pool("whiff", 4, -12.0)
		_open_punish(foe, 0.85)

func _win_pose(f: Dictionary) -> void:
	# Winner used to freeze in whatever pose the last swing ended in.
	# No dedicated win clips exist in the roster GLBs, so the winner
	# plays their finisher clip timed over ~1.3 s, then settles to idle
	# (looping) for the banner / match-end screen.
	if f.is_empty() or not is_instance_valid(f.get("root")): return
	var gen := fight_gen
	f.state = "Win"
	f.lock = _play_named(f, _clip_for(f, 5, _move_set(f.id).special), 0.08, 1.3, true)
	await _wait_physics(81)
	if gen != fight_gen or not is_instance_valid(f.get("root")): return
	if round_over: _play(f, "idle", 0.15, 0.0, true)

func _end_round(player_won: bool, reason: String, draw := false) -> void:
	if round_over: return
	round_over = true
	ko_grace_until = Time.get_ticks_msec() / 1000.0 + 0.12
	_flush_input()  # banner-mashed keys must not leak into the next round
	if reason == "TIME": _sfx_named("time_up", -6.0)
	if draw: _sfx_named("draw", -6.0)
	elif p1_rounds + (1 if player_won else 0) >= 2 or cpu_rounds + (0 if player_won else 1) >= 2:
		_sfx_named("match_win" if player_won else "match_lose", -5.0)
		if player_won and p1.hp >= p1.max_hp: _sfx_named("perfect", -6.0)
		if game_mode == "Story" and player_won and story_stage >= STORY_LADDER.size() - 1:
			_sfx_named("story_clear", -5.0)
	else:
		_sfx_named("win", -8.0)
	if draw: pass
	elif player_won: p1_rounds += 1
	else: cpu_rounds += 1
	if draw:
		_play(p1, "idle", 0.12, 0.0, true); _play(cpu, "idle", 0.12, 0.0, true)
	else:
		_win_pose(p1 if player_won else cpu)
		var loser: Dictionary = cpu if player_won else p1
		if loser.hp > 0.0: _play(loser, "idle", 0.12, 0.0, true)  # TIME win: loser stands down
	var winner: String = str(_roster_entry(sel_p1)[1] if player_won else _roster_entry(sel_cpu)[1]).to_upper()
	hud.center.text = ""
	hud.banner.text = winner + " WINS!"
	hud.banner_bg.visible = true
	print("PORT round_end won=", player_won, " score=", p1_rounds, "-", cpu_rounds)
	if draw:
		_speak("Draw. Round replayed.", true)
	elif p1_rounds >= 2 or cpu_rounds >= 2:
		_speak("%s. %s wins the match, %d to %d.%s" % [reason, winner, p1_rounds, cpu_rounds, " Press Enter for next rival." if game_mode == "Story" and player_won and story_stage < STORY_LADDER.size() - 1 else (" Story clear!" if game_mode == "Story" and player_won else " R restart, Escape select.")], true)
	else:
		_speak("%s. %s wins round %d. Score %d to %d." % [reason, winner, round_num, p1_rounds, cpu_rounds], true)
	if draw:
		hud.banner.text = "DRAW!"
		hud.banner_sub.text = "%s — tied, round replayed" % reason
		if not test_mode and not demo_mode:
			var gen := fight_gen
			await _wait_physics(120)
			if gen == fight_gen and round_over: _start_round(true)
	elif p1_rounds >= 2 or cpu_rounds >= 2:
		match_over = true
		var extra := ""
		if game_mode == "Story" and player_won and story_stage < STORY_LADDER.size() - 1:
			extra = "  •  Enter next rival: " + STORY_LADDER[story_stage + 1]
		elif game_mode == "Story" and player_won:
			story_cleared = true; _save_settings()
			extra = "  •  STORY CLEAR! Enter: new ladder"
		hud.banner_sub.text = "%s — %s wins the match  •  Enter/A next  X rematch  B/Esc select%s" % [reason, winner, extra]
	else:
		hud.banner_sub.text = "%s — Round %d  •  %s %d — %d %s" % [reason, round_num,
			_roster_entry(sel_p1)[1].to_upper(), p1_rounds, cpu_rounds,
			_roster_entry(sel_cpu)[1].to_upper()]
		if not test_mode and not demo_mode:
			var gen := fight_gen
			await _wait_physics(120)
			if gen == fight_gen and round_over: _start_round()

# ---------- audio / input helpers ----------
func _build_sfx() -> void:
	sfx = AudioStreamPlayer.new(); add_child(sfx)
# Instrumental BGM only (Gabriel's pick): menu = Delta Glow instrumental
# (vocal-separated from the opening song), arena = Bought The Grave
# instrumental. No Creamy tracks, NOT Heart Of A Target. Fresh Flow
# tracks later. N mutes.
func _build_bgm() -> void:
	bgm = AudioStreamPlayer.new(); add_child(bgm)
# ---------- speech / screen-reader announcements ----------
# Web: window.ddAnnounce (injected by upload_web.py) -> speechSynthesis +
# aria-live region, queued until first tap/key (mobile autoplay policy).
# Desktop: DisplayServer TTS. T toggles speech, H reads status/help.
var last_speech_at := -10.0
var pending_speech := ""
var pending_speech_at := -10.0
func _speak(text: String, assertive := false) -> void:
	if text == "": return
	# Round 15: speech off means silent. The old path still logged
	# the line as spoken (last_spoken/spoken_log) and left a pending
	# line that could speak stale after toggling back on.
	if not speech_on:
		pending_speech = ""
		return
	var now := Time.get_ticks_msec() / 1000.0
	# Round 15: exact-duplicate dedupe applies in test mode too, so
	# the focus-then-press double announcement (focus speaks
	# "Player 1 Erica", press spoke it again) is one line, and the
	# suite can assert it. Throttle/coalesce stays live-only:
	# non-assertive lines speak at most every 2.8 s; newer replaces older.
	if not assertive and text == last_spoken and now - last_speech_at < 5.0: return
	if not assertive and not test_mode:
		if now - last_speech_at < 2.8:
			pending_speech = text; pending_speech_at = now; return
	pending_speech = ""
	last_speech_at = now
	last_spoken = text
	spoken_log.append(text)
	if spoken_log.size() > 40: spoken_log.pop_front()
	print("PORT_SPEAK ", text)
	if test_mode: return
	if OS.has_feature("web"):
		var js := "window.ddAnnounce && window.ddAnnounce(%s, %s)" % [JSON.stringify(text), "true" if assertive else "false"]
		JavaScriptBridge.eval(js)
	elif desktop_tts_ok and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("en")
		if voices.is_empty():
			desktop_tts_ok = false  # no speech-dispatcher: stay silent, no ERROR spam
			return
		if assertive: DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, voices[0], 80, 1.0, 1.05)
func _select_summary() -> String:
	return "%s%s. Player 1 %s versus %s at %s. Q and E change your fighter, Z and X change opponent, brackets change arena, 1 story, 2 versus, Enter start fight. T speech on or off, H help." % [game_mode, ", two player" if two_player else "", _roster_entry(sel_p1)[1], _roster_entry(sel_cpu)[1], ARENAS[sel_arena][1]]
func _status_readout() -> String:
	if mode != "fight" or p1.is_empty():
		return "Digital Delta select screen. " + _select_summary()
	var gap: float = cpu.root.position.x - p1.root.position.x
	var side := "to your right" if gap > 0.3 else ("to your left" if gap < -0.3 else "right next to you")
	return "%s %d health, %d data. %s %d health, %d data, %d meters %s. Round %d, score %d to %d, %d seconds left. J light, K heavy, B block, C dodge, S crouch, F throw, L special at 30 data, U ult at 100, P pause, R restart, Escape select." % [_roster_entry(sel_p1)[1], int(round(p1.hp)), int(p1.data), _roster_entry(sel_cpu)[1], int(round(cpu.hp)), int(cpu.data), int(round(absf(gap))), side, round_num, p1_rounds, cpu_rounds, int(ceil(timer_left))]
func _toggle_speech() -> void:
	speech_on = not speech_on; _save_settings()
	pending_speech = ""  # round 15: never speak a pre-toggle line late
	if speech_on:
		_speak("Speech on. " + (_select_summary() if mode == "select" else _status_readout()), true)
	else:
		# say it before going quiet
		last_spoken = "Speech off. Press T to turn speech on."
		last_speech_at = Time.get_ticks_msec() / 1000.0
		spoken_log.append(last_spoken)
		print("PORT_SPEAK ", last_spoken)
		if OS.has_feature("web") and not test_mode:
			JavaScriptBridge.eval("window.ddAnnounce && window.ddAnnounce('Speech off. Press T to turn speech on.', true)")
		elif not test_mode and desktop_tts_ok and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
			var v := DisplayServer.tts_get_voices_for_language("en")
			if v.is_empty(): desktop_tts_ok = false
			else: DisplayServer.tts_speak(last_spoken, v[0], 80, 1.0, 1.05)
const BGM_FILES := {"menu": "menu_delta_glow_instrumental.mp3",
	"arena": "arena_bought_grave_instrumental.mp3"}
func _bgm_stream(kind: String) -> AudioStreamMP3:
	if bgm_cache.has(kind): return bgm_cache[kind]
	var path: String = "res://assets/audio/" + BGM_FILES[kind]
	if not ResourceLoader.exists(path):
		print("PORT BGM missing ", path); return null
	var stream: AudioStreamMP3 = load(path).duplicate()
	stream.loop = true
	bgm_cache[kind] = stream
	return stream
func _play_bgm(kind: String) -> void:
	if test_mode or bgm == null: return
	var track := kind
	if track == bgm_kind and bgm.playing: return
	var stream := _bgm_stream(track)
	if stream == null: return
	bgm_kind = track
	bgm.stream = stream
	bgm.volume_db = -14.0 if track == "menu" else -11.0
	bgm.pitch_scale = 1.0
	if not bgm_muted: bgm.play()
	print("PORT BGM ", track, " arena=", sel_arena)
# Real SFX (Gabriel's generated sets, trimmed): hit_light=Punch Impact,
# hit_heavy=Kick Impact, special=Electric Shock, win=Victory Stinger
# (Creamy Chronicles SFX, local); block=Shield Block, ult=Critical Hit
# Ding (Rich Integrity SFX, also on R2 rich-integrity-assets/audio/).
# 173 SFX (Gabriel's Creamy/Rich generated libraries, trimmed+normalized;
# build: digital-delta/sfx-build/build_sfx.py, provenance sfx_manifest.json).
# Per-fighter swing/hit/special/ult (25x4=100) + generic event pools +
# 10 arena ambience loops + legacy 6. Every key is wired to a game event.
const SFX_BANK := [
	"block","hit_heavy","hit_light","special","ult","win",
	"erica_swing","erica_hit","erica_special","erica_ult","ericacombat_swing","ericacombat_hit",
	"ericacombat_special","ericacombat_ult","jeremy_swing","jeremy_hit","jeremy_special","jeremy_ult",
	"jeremydata_swing","jeremydata_hit","jeremydata_special","jeremydata_ult","gina_swing","gina_hit",
	"gina_special","gina_ult","ginapurple_swing","ginapurple_hit","ginapurple_special","ginapurple_ult",
	"thema_swing","thema_hit","thema_special","thema_ult","themabase_swing","themabase_hit",
	"themabase_special","themabase_ult","nate_swing","nate_hit","nate_special","nate_ult",
	"natebase_swing","natebase_hit","natebase_special","natebase_ult","milky_swing","milky_hit",
	"milky_special","milky_ult","ramon_swing","ramon_hit","ramon_special","ramon_ult",
	"lyon_swing","lyon_hit","lyon_special","lyon_ult","pink_swing","pink_hit",
	"pink_special","pink_ult","damon_swing","damon_hit","damon_special","damon_ult",
	"mobius_swing","mobius_hit","mobius_special","mobius_ult","nefarious_swing","nefarious_hit",
	"nefarious_special","nefarious_ult","simon_swing","simon_hit","simon_special","simon_ult",
	"gordan_swing","gordan_hit","gordan_special","gordan_ult","eric_swing","eric_hit",
	"eric_special","eric_ult","monica_swing","monica_hit","monica_special","monica_ult",
	"natrena_swing","natrena_hit","natrena_special","natrena_ult","oscur_swing","oscur_hit",
	"oscur_special","oscur_ult","chronos_swing","chronos_hit","chronos_special","chronos_ult",
	"maliceking_swing","maliceking_hit","maliceking_special","maliceking_ult","whiff_1","whiff_2",
	"whiff_3","whiff_4","hurt_1","hurt_2","hurt_3","hurt_4",
	"block_2","block_heavy","dodge_1","dodge_2","dodge_3","jump",
	"land","launch","ko_fall","wave_expire","taunt_milky","ult_whiff",
	"step_grass","step_stone","step_metal","step_gravel","step_snow","step_forest",
	"combo_3","combo_5","combo_8","combo_12","data_ready","data_full",
	"low_hp","round_start","fight_start","ko","match_win","match_lose",
	"draw","perfect","story_clear","story_next","timer_warn","time_up",
	"ui_click","ui_pick_fighter","ui_pick_arena","ui_mode","ui_back","ui_pause",
	"ui_unpause","ui_mute","ui_dummy","ui_2p","ui_arena_switch","ui_restart",
	"ui_denied","amb_suburbanstreet","amb_classroom2b","amb_oaktreepark","amb_digitalwarehouse","amb_burgerbell",
	"amb_schoolcourtyard","amb_roarhanddojo","amb_malicavern","amb_eclipsesky","amb_briefingroom"]
const ARENA_STEP := {"SuburbanStreet":"step_gravel","Classroom2B":"step_stone",
	"OakTreePark":"step_grass","DigitalWarehouse":"step_metal","BurgerBell":"step_stone",
	"SchoolCourtyard":"step_gravel","RoarHandDojo":"step_forest","MaliCavern":"step_stone",
	"EclipseSky":"step_snow","BriefingRoom":"step_metal"}
var sfx_cache := {}
var amb: AudioStreamPlayer
var amb_arena := ""
var sfx_last_pool := {}
var low_hp_warned := {"p1": false, "cpu": false}
var timer_warned := false
var data_warned := {"p1": 0, "cpu": 0}
var sfx_pool: Array[AudioStreamPlayer] = []
const SFX_POOL_SIZE := 32  # round 4: 16 stole voices in busy exchanges
var sfx_steal_idx := 0
func _sfx_stream(name: String) -> AudioStream:
	if not sfx_cache.has(name):
		var path := "res://assets/audio/sfx/" + name + ".mp3"
		if not ResourceLoader.exists(path):
			print("PORT SFX missing ", path); return null
		sfx_cache[name] = load(path)
	return sfx_cache[name]
func _sfx_named(name: String, vol_db := -6.0, pitch := 1.0) -> void:
	if test_mode or bgm_muted: return
	var stream := _sfx_stream(name)
	if stream == null: return
	if sfx_pool.is_empty():
		for i in SFX_POOL_SIZE:
			var pl := AudioStreamPlayer.new(); add_child(pl); sfx_pool.append(pl)
	for pl in sfx_pool:
		if not pl.playing:
			pl.stream = stream; pl.volume_db = vol_db; pl.pitch_scale = pitch; pl.play(); return
	# Steal round-robin (was always voice 0, chopping the same sound).
	var victim: AudioStreamPlayer = sfx_pool[sfx_steal_idx % sfx_pool.size()]
	sfx_steal_idx += 1
	victim.stream = stream; victim.volume_db = vol_db
	victim.pitch_scale = pitch; victim.play()
func _sfx_fighter(f: Dictionary, kind: String, vol_db := -6.0, pitch := 1.0) -> void:
	_sfx_named(str(f.id).to_lower() + "_" + kind, vol_db, pitch)
func _sfx_pool(prefix: String, count: int, vol_db := -8.0) -> void:
	var idx := fx_rng.randi_range(1, count)
	if count > 1 and idx == int(sfx_last_pool.get(prefix, 0)): idx = idx % count + 1
	sfx_last_pool[prefix] = idx
	_sfx_named("%s_%d" % [prefix, idx], vol_db, fx_rng.randf_range(0.94, 1.06))
func _play_ambience(arena_id: String) -> void:
	if test_mode: return
	if amb == null:
		amb = AudioStreamPlayer.new(); add_child(amb)
	if amb_arena == arena_id and amb.playing: return
	var stream: AudioStreamMP3 = _sfx_stream("amb_" + arena_id.to_lower())
	if stream == null: return
	stream = stream.duplicate(); stream.loop = true
	amb_arena = arena_id; amb.stream = stream; amb.volume_db = -26.0
	if not bgm_muted: amb.play()
	print("PORT ambience ", arena_id)
func _stop_ambience() -> void:
	if amb: amb.stop()
	amb_arena = ""
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_set_touch_visible(true)
	if event is InputEventKey:
		# Left Shift = P1 run, Right Shift = 2P run (was one shared Shift).
		if event.physical_keycode == KEY_SHIFT:
			if event.location == KEY_LOCATION_RIGHT: shift_right_held = event.pressed
			else: shift_left_held = event.pressed
		if event.pressed and not event.echo:
			queued_keys[event.physical_keycode] = true
			if not touch_manual: _set_touch_visible(false)
const POLL_KEYS := [KEY_0, KEY_1, KEY_2, KEY_3, KEY_A, KEY_B, KEY_C, KEY_D, KEY_E,
	KEY_F, KEY_H, KEY_J, KEY_K, KEY_L, KEY_M, KEY_N, KEY_P, KEY_Q, KEY_R, KEY_S,
	KEY_T, KEY_U, KEY_V, KEY_X, KEY_Z, KEY_ENTER, KEY_ESCAPE, KEY_SPACE, KEY_LEFT,
	KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_SEMICOLON,
	KEY_APOSTROPHE, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_F9]
func _poll_input_edges() -> void:
	# Snapshot every edge ONCE per physics frame (round 8). The old
	# per-call edge state refired held buttons: in an elif chain the
	# later buttons were never polled that frame, so prev stayed false
	# and a held Y/B/A fired as a fresh press next frame (gamepad and
	# keyboard alike). _pressed/_joy_pressed now read the snapshot.
	var frame := Engine.get_physics_frames()
	if input_polled_frame == frame: return
	input_polled_frame = frame
	key_edge.clear(); joy_edge.clear()
	for key in POLL_KEYS:
		var now := Input.is_physical_key_pressed(key)
		key_edge[key] = bool(queued_keys.get(key, false)) or (now and not bool(prev_keys.get(key, false)))
		prev_keys[key] = now
	queued_keys.clear()
	for device in [0, 1]:
		for btn in range(24):
			var jnow := Input.is_joy_button_pressed(device, btn as JoyButton)
			var jkey: int = int(device) * 100 + int(btn)
			joy_edge[jkey] = jnow and not bool(joy_prev.get(jkey, false))
			joy_prev[jkey] = jnow
		var ult_now := Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.5
		joy_ult_edge[device] = ult_now and not bool(joy_ult_was.get(device, false))
		joy_ult_was[device] = ult_now
func _pressed(key: Key) -> bool:  # edge trigger, no hold-repeat
	_poll_input_edges()
	return bool(key_edge.get(key, false))
func _joy_pressed(btn: JoyButton, device := 0) -> bool:  # edge trigger, no hold auto-repeat
	_poll_input_edges()
	return bool(joy_edge.get(device * 100 + int(btn), false))
var joy_ult_was := {}
var joy_ult_edge := {}
func _joy_ult_pressed(device := 0) -> bool:  # left trigger = ult
	_poll_input_edges()
	return bool(joy_ult_edge.get(device, false))
func _flush_input() -> void:
	# Drop queued/held edge state so keys pressed on one screen (banner,
	# select, pause) cannot leak into the next screen/round.
	queued_keys.clear(); key_edge.clear(); joy_edge.clear(); joy_ult_edge.clear()
	for key in POLL_KEYS:
		prev_keys[key] = Input.is_physical_key_pressed(key)
	for device in [0, 1]:
		for btn in range(24):
			joy_prev[int(device) * 100 + int(btn)] = Input.is_joy_button_pressed(device, btn as JoyButton)
		joy_ult_was[device] = Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.5
	buffered_action = ""; buffered_until = 0.0
	buffered_action2 = ""; buffered_until2 = 0.0
var buffered_action := ""
var buffered_until := 0.0
var buffered_action2 := ""
var buffered_until2 := 0.0
func _buffer(act: String) -> void:
	buffered_action = act
	# 0.30 s flat expired before 0.45-0.68 s locks ended, eating the
	# tap. The buffer now lives until the swing ends + 0.18 s grace.
	var lock_left: float = float(p1.get("lock", 0.0)) if not p1.is_empty() else 0.0
	buffered_until = Time.get_ticks_msec() / 1000.0 + maxf(0.30, lock_left + 0.18)
func _p2_action(act: String) -> void:
	match act:
		"light": _attack(cpu, p1, false)
		"heavy": _attack(cpu, p1, true)
		"special": _delta_wave(cpu, p1)
		"ult": _ult(cpu, p1)
		"throw": _throw(cpu, p1)
		"dodge": _dodge(cpu)
		"jump":
			if cpu.root.position.y <= 0.05:
				cpu.state = "Jump"; cpu.lock = 0.25; cpu.vy = 7.4
				_play(cpu, "jump", 0.07, 0.68, true); _sfx_named("jump", -11.0)

func _update_p2(delta: float) -> void:
	# 2P: arrows move, , . / light/heavy/special, M ult, 0 throw, Down block,
	# ; crouch, ' dodge, Up jump, Right-Shift or pad RT run; second gamepad
	# (device 1) mirrors P1's pad mapping. Taps during a swing buffer like
	# P1's (round 8: P2 taps in lock were simply eaten).
	if round_over: return
	cpu.facing = signf(p1.root.position.x - cpu.root.position.x) if p1.root.position.x != cpu.root.position.x else cpu.facing
	cpu.root.rotation.y = _face_yaw(cpu)
	var mv := 0.0
	if Input.is_physical_key_pressed(KEY_LEFT): mv -= 1
	if Input.is_physical_key_pressed(KEY_RIGHT): mv += 1
	var pad_x := Input.get_joy_axis(1, JOY_AXIS_LEFT_X)
	if mv == 0.0 and absf(pad_x) > 0.35: mv = signf(pad_x)
	if Input.is_joy_button_pressed(1, JOY_BUTTON_DPAD_LEFT): mv = -1
	if Input.is_joy_button_pressed(1, JOY_BUTTON_DPAD_RIGHT): mv = 1
	var tap := ""
	if _pressed(KEY_COMMA) or _joy_pressed(JOY_BUTTON_X, 1): tap = "light"
	elif _pressed(KEY_PERIOD) or _joy_pressed(JOY_BUTTON_Y, 1): tap = "heavy"
	elif _pressed(KEY_SLASH) or _joy_pressed(JOY_BUTTON_RIGHT_SHOULDER, 1): tap = "special"
	elif _pressed(KEY_M) or _joy_ult_pressed(1): tap = "ult"
	elif _pressed(KEY_0) or _joy_pressed(JOY_BUTTON_RIGHT_STICK, 1): tap = "throw"
	elif _pressed(KEY_APOSTROPHE) or _joy_pressed(JOY_BUTTON_B, 1): tap = "dodge"
	elif _pressed(KEY_UP) or _joy_pressed(JOY_BUTTON_A, 1): tap = "jump"
	if cpu.lock > 0.0:
		if tap != "":
			buffered_action2 = tap
			buffered_until2 = Time.get_ticks_msec() / 1000.0 + maxf(0.30, cpu.lock + 0.18)
		return
	if tap == "" and buffered_action2 != "" and Time.get_ticks_msec() / 1000.0 <= buffered_until2:
		tap = buffered_action2
	buffered_action2 = ""
	if tap != "":
		_p2_action(tap)
	elif cpu.root.position.y > 0.05:
		# Airborne: drift only -- no air block/crouch/ground move state.
		cpu.root.position.x = clampf(cpu.root.position.x + mv * WALK_SPEED * delta, -bound_x, bound_x)
	elif Input.is_physical_key_pressed(KEY_SEMICOLON) or Input.is_joy_button_pressed(1, JOY_BUTTON_DPAD_DOWN):
		if cpu.state != "Crouch": _play(cpu, "block", 0.07, 0.45, true)
		cpu.state = "Crouch"; _set_crouch(cpu, true)
	elif Input.is_physical_key_pressed(KEY_DOWN) or Input.is_joy_button_pressed(1, JOY_BUTTON_LEFT_SHOULDER):
		if cpu.state != "BlockHold": _play(cpu, "block", 0.07, 0.45, true)
		cpu.state = "BlockHold"
	elif mv != 0.0:
		var run2 := shift_right_held or Input.get_joy_axis(1, JOY_AXIS_TRIGGER_RIGHT) > 0.5
		var spd2 := (RUN_SPEED if run2 else WALK_SPEED) * float(cpu.get("speed_mul", 1.0))
		cpu.state = "Run" if run2 else "Walk"
		cpu.root.position.x = clampf(cpu.root.position.x + mv * spd2 * delta, -bound_x, bound_x)
		_play(cpu, "run" if run2 else "walk", 0.12, 0.0, false, spd2)
	else:
		if cpu.state == "Crouch": _set_crouch(cpu, false)
		cpu.state = "Idle"; _play(cpu, "idle")

# ---------- AI (Unity FightMatch.Think port + pattern brain) ----------
# One brain for both sides: shipped CPU uses cpu_brain, --cpu-vs-cpu gives
# P1 the same brain (p1_brain). Fixes from the 2026-12-25 CPU-vs-CPU clip:
# special spam (2s cooldown in _delta_wave + AI gate), no jumping (jump-in
# attacks + jump/dodge vs waves), pure-dice defense (one read per incoming
# attack, chance grows as it sees more attacks), no whiff punish (whiff /
# dodged / blocked swings open a punish window), no baiting (step out/in
# just outside attack range).
func _new_brain(level := 2) -> Dictionary:
	return {"timer": 1.2, "decide_t": 0.0, "jump_cd": 2.0, "bait_cd": 3.0,
		"bait_t": 0.0, "whiff_t": 0.0, "seen_attacks": 0, "seen_specials": 0,
		"foe_was_attacking": false, "plan": "", "plan_t": 0.0,
		"air_attack_done": false, "bait_counted": false, "level": level}

func _ai_level(side: String) -> int:
	# Story ladder ramps the brain itself (reaction/defense/pace), not
	# just rival stats: Milky 0 ... MaliceKing 4. Versus/CPU-vs-CPU = 2.
	if game_mode == "Story" and side == "cpu":
		# Softened mid-ladder (Damon/MaliceKing were 0-2 walls): brain
		# levels 0,1,1,3,3 instead of 0,1,2,3,4.
		return [0, 1, 1, 2, 3][clampi(story_stage, 0, 4)]  # round 4: Nefarious 3->2
	return 2

func _defense_chance(brain: Dictionary) -> float:
	# Pattern read: base by AI level + growth per attack seen, cap 72%.
	var lvl := int(brain.get("level", 2))
	return minf(0.72, 0.20 + 0.07 * lvl + float(brain.seen_attacks) * 0.02)

func _open_punish(def: Dictionary, secs: float) -> void:
	if not def.is_player:
		if not cpu_brain.is_empty(): cpu_brain.whiff_t = maxf(cpu_brain.whiff_t, secs)
	elif cpu_vs_cpu and not p1_brain.is_empty():
		p1_brain.whiff_t = maxf(p1_brain.whiff_t, secs)

func _think() -> Dictionary:
	# Shipped CPU wrapper (tests/harness call this); cpu_timer stays the
	# externally visible decision timer.
	if cpu_brain.is_empty(): cpu_brain = _new_brain(_ai_level("cpu"))
	cpu_brain.timer = minf(cpu_brain.timer, cpu_timer) if cpu_timer < cpu_brain.timer else cpu_timer
	return _think_for(cpu, p1, cpu_brain, "cpu", true)

func _think_for(me: Dictionary, foe: Dictionary, brain: Dictionary, side: String, can_decide: bool) -> Dictionary:
	# Returns command: move (-1/0/1 world sign), run, attack, heavy, state
	var d: float = foe.root.position.x - me.root.position.x
	var dist := absf(d)
	var cmd := {"move": 0.0, "run": false, "attack": false, "heavy": false, "state": "wait"}
	if training_dummy and side == "cpu":
		# Unity F9 dummy: closes in, does not attack, still takes hits
		if dist > 1.85: cmd.move = signf(d)
		cmd.run = dist > 3.2
		cmd.state = "dummy"
		return cmd
	# --- pattern read: one defense roll per incoming attack (edge), not
	# per-frame dice. Chance grows with attacks seen; block preferred once
	# the foe has shown a habit (seen >= 5).
	var lvl := int(brain.get("level", 2))
	var foe_attacking: bool = foe.state == "Attack"
	if foe_attacking and not brain.foe_was_attacking:
		brain.seen_attacks += 1
		# Roll even while locked: the plan queues and executes when free
		# (most swings used to land while the defender was locked, so the
		# defense roll never applied at all).
		if dist < 3.1 and rng.randf() < _defense_chance(brain):
			var block_p := 0.8 if brain.seen_attacks >= 5 else 0.65
			brain.plan = "block" if rng.randf() < block_p else "dodge"
			brain.plan_t = 0.85
	brain.foe_was_attacking = foe_attacking
	# A whiff to punish beats a stale defense plan (also the flaky test:
	# pattern defense pre-empted punish ~1 run in 3).
	if brain.whiff_t > 0.0 and not foe_attacking:
		brain.plan = ""
	# --- dodge / jump incoming specials (wave headed at me, one roll each)
	for w in waves:
		if w.def == me and not w.get("ai_rolled", false):
			var gap: float = (me.root.position.x - w.area.position.x) * w.dir
			if gap > 0.0 and gap < 2.8:
				w.ai_rolled = true
				brain.seen_specials += 1
				if rng.randf() < 0.55 + 0.08 * lvl:
					var roll := rng.randf()
					brain.plan = "jump" if roll < 0.30 else ("crouch" if roll < 0.55 else "dodge")
					brain.plan_t = 0.85
	if me.data >= 100.0 and dist < 4.2 and signf(d) == me.facing and me.lock <= 0.0:
		cmd.state = "ult"; brain.plan = ""; return cmd
	if brain.plan != "" and brain.plan_t > 0.0 and me.lock <= 0.0:
		# Defense executes immediately; gating block on the decision timer
		# let rolled blocks expire unused.
		cmd.state = brain.plan; brain.plan = ""; return cmd
	# Throw beats a turtling blocker at close range.
	if foe.state == "BlockHold" and dist < 1.7 and can_decide \
			and rng.randf() < 0.45 + 0.10 * lvl:
		cmd.state = "throw"; return cmd
	# --- whiff punish: foe swung and missed / got dodged / got blocked
	if brain.whiff_t > 0.0 and me.lock <= 0.0:
		if dist < 3.0:
			cmd.state = "punish"; cmd.attack = true; cmd.heavy = dist < 1.9 and rng.randf() < 0.35
			brain.whiff_t = 0.0; return cmd
		elif dist < 4.2:
			cmd.state = "punish"; cmd.move = signf(d); cmd.run = true; return cmd
	# Chain continuation: keep swinging while the cancel window is open
	# (decision timer 0.9-1.7 s used to outlast the window, so steps 4-6
	# were never seen).
	if me.chain >= 1 and me.chain < 6 and me.chain_timer > 0.12 \
			and me.lock <= 0.0 and dist < 2.35 and rng.randf() < 0.62 + 0.07 * lvl:
		cmd.state = "chain"; cmd.attack = true
		cmd.heavy = me.chain >= 4 and rng.randf() < 0.20
		return cmd
	# Specials are the regular spend now (30 DATA); only past 78 does
	# the AI mostly save toward an ult, and even then it sometimes fires.
	# (68 threshold + gain tuned from CPU batches: 0 ults at 78/slow gain.)
	if me.data >= SPECIAL_COST and float(me.get("special_cd", 0.0)) <= 0.0 \
			and dist > 1.35 and dist < 7.0 and can_decide \
			and (me.data < 68.0 or rng.randf() < 0.22) \
			and rng.randf() < 0.72 + 0.07 * lvl:
		cmd.state = "special"; return cmd
	var juggle: bool = foe.root.position.y > 0.4
	if juggle and dist < 3.4:
		cmd.move = signf(d); cmd.run = true; cmd.state = "juggle"
		if dist < 2.2: cmd.attack = true
	elif dist > 2.05:
		# Occasional mistimed swing from just out of range: real whiffs
		# (attacks used to hit 87-100% because AI only swung in range).
		if dist < 2.45 and can_decide and me.lock <= 0.0 and rng.randf() < 0.10 + 0.02 * lvl:
			cmd.state = "attack-range"; cmd.attack = true
			cmd.heavy = rng.randf() < 0.15
			return cmd
		# --- jump-in from mid range (was: AI never left the ground)
		if dist < 4.8 and brain.jump_cd <= 0.0 and me.lock <= 0.0 \
				and me.root.position.y <= 0.05 and can_decide and rng.randf() < 0.35 + 0.08 * lvl:
			cmd.state = "jump"; return cmd
		# --- bait: hover just outside attack range, step out then in
		if brain.bait_t > 0.0:
			cmd.state = "bait"
			cmd.move = -signf(d) if brain.bait_t > 0.4 else signf(d)
			cmd.run = brain.bait_t <= 0.4
			return cmd
		if dist < 3.6 and brain.bait_cd <= 0.0 and can_decide and rng.randf() < 0.22 + 0.08 * lvl:
			brain.bait_t = 0.8; brain.bait_cd = rng.randf_range(2.5, 4.0); brain.bait_counted = false
			cmd.state = "bait"; cmd.move = -signf(d); return cmd
		cmd.move = signf(d); cmd.run = dist > 4.5; cmd.state = "approach"
	elif dist < 1.1 and rng.randf() < 0.25:
		cmd.move = -signf(d); cmd.state = "strafe-back"
	else:
		cmd.state = "attack-range"
		if brain.timer <= 0.0:
			cmd.attack = true
			cmd.heavy = rng.randf() < 0.18  # was 0.35: ~50% of AI attacks heavy
	return cmd

func _update_cpu(delta: float) -> void:
	if test_mode or demo_mode or round_over or mode != "fight": return
	cpu.lock = maxf(0.0, cpu.lock - delta)
	if two_player:
		_update_p2(delta); return
	if cpu_brain.is_empty(): cpu_brain = _new_brain()
	cpu_brain.timer = minf(cpu_brain.timer, cpu_timer)  # external reset (harness) wins
	_update_ai(delta, cpu, p1, cpu_brain, "cpu")
	cpu_timer = cpu_brain.timer

func _update_ai(delta: float, me: Dictionary, foe: Dictionary, brain: Dictionary, side: String) -> void:
	if round_over or mode != "fight": return
	brain.timer -= delta
	brain.decide_t = maxf(0.0, brain.decide_t - delta)
	brain.jump_cd = maxf(0.0, brain.jump_cd - delta)
	brain.bait_cd = maxf(0.0, brain.bait_cd - delta)
	brain.bait_t = maxf(0.0, brain.bait_t - delta)
	brain.whiff_t = maxf(0.0, brain.whiff_t - delta)
	brain.plan_t = maxf(0.0, brain.plan_t - delta)
	if brain.plan_t <= 0.0: brain.plan = ""
	var d: float = foe.root.position.x - me.root.position.x
	if d != 0.0 and me.state != "Attack": me.facing = signf(d)
	me.root.rotation.y = _face_yaw(me)
	# airborne: drift toward foe, jump-in attack in range, land clean
	if me.root.position.y > 0.05 and me.state == "Jump":
		me.root.position.x = clampf(me.root.position.x + signf(d) * RUN_SPEED * 0.72 * delta, -bound_x, bound_x)
		if absf(d) < 2.1 and not brain.air_attack_done and me.lock <= 0.0:
			brain.air_attack_done = true
			var jump_heavy := rng.randf() < 0.4
			ai_stats[side].attack += 1
			if jump_heavy: ai_stats[side].heavy += 1
			print("PORT_AI t=%.1f %s JUMP-IN dist=%.2f" % [clip_time, side, absf(d)])
			_attack(me, foe, jump_heavy)
			brain.timer = rng.randf_range(0.9, 1.5)
		return
	if me.state == "Jump" and me.root.position.y <= 0.05:
		me.state = "Idle"; brain.air_attack_done = false
	var can_decide: bool = brain.decide_t <= 0.0
	var cmd := _think_for(me, foe, brain, side, can_decide)
	if can_decide: brain.decide_t = 0.42 - 0.045 * int(brain.get("level", 2))
	if side == "cpu": cpu_state = cmd.state
	if cmd.state == "block" and me.lock <= 0.0:
		me.state = "BlockHold"; brain.timer = 1.4
		me.lock = _play(me, "block", 0.07, 0.45, true)
		ai_stats[side].block += 1
		print("PORT_AI t=%.1f %s BLOCK seen=%d" % [clip_time, side, brain.seen_attacks])
	elif cmd.state == "dodge" and me.lock <= 0.0:
		brain.timer = 1.4
		_dodge(me)
		ai_stats[side].dodge += 1
		print("PORT_AI t=%.1f %s DODGE seen=%d" % [clip_time, side, brain.seen_attacks])
	elif cmd.state == "crouch" and me.lock <= 0.0:
		me.state = "Crouch"; _set_crouch(me, true)
		me.lock = _play(me, "block", 0.07, 0.5, true)
		brain.timer = 0.8
		print("PORT_AI t=%.1f %s CROUCH (duck wave)" % [clip_time, side])
	elif cmd.state == "throw" and me.lock <= 0.0:
		_throw(me, foe); brain.timer = 1.2
		print("PORT_AI t=%.1f %s THROW" % [clip_time, side])
	elif cmd.state == "jump" and me.lock <= 0.0 and me.root.position.y <= 0.05:
		me.state = "Jump"; me.lock = 0.25; brain.timer = 0.5  # lock stays short: jump-in attack window
		brain.jump_cd = rng.randf_range(2.0, 3.5); brain.air_attack_done = false
		if me.is_player: me.root.velocity.y = 7.4
		else: me.vy = 7.4
		_play(me, "jump", 0.07, 0.68, true); _sfx_named("jump", -11.0)  # clip timed to air time
		ai_stats[side].jump += 1
		print("PORT_AI t=%.1f %s JUMP dist=%.2f" % [clip_time, side, absf(d)])
	elif cmd.state == "ult" and me.lock <= 0.0:
		_ult(me, foe); brain.timer = 1.2
		ai_stats[side].ult += 1
		print("PORT_AI t=%.1f %s ULT" % [clip_time, side])
	elif cmd.state == "special" and me.lock <= 0.0:
		_delta_wave(me, foe); brain.timer = rng.randf_range(1.2, 1.8)
		ai_stats[side].special += 1
		print("PORT_AI t=%.1f %s SPECIAL cd=%.1f" % [clip_time, side, SPECIAL_CD])
	elif cmd.attack and me.lock <= 0.0:
		# Light attacks keep the chain window reachable; heavies reset pace.
		# Pace tightens with AI level (story ramp).
		var lvl2 := int(brain.get("level", 2))
		brain.timer = rng.randf_range(1.25 - 0.14 * lvl2, 2.0 - 0.16 * lvl2) if cmd.heavy else 0.05
		if cmd.state == "punish":
			ai_stats[side].punish += 1
			print("PORT_AI t=%.1f %s PUNISH dist=%.2f" % [clip_time, side, absf(d)])
		if me.id == "Milky" and absf(d) > 2.2 and rng.randf() < 0.06:
			# Rare taunt, out of range only, not counted as an attack
			# (was 20% of her attacks doing nothing for 1.0 s).
			me.lock = _play(me, "heavy", 0.07, 0.6, true)
			_sfx_named("taunt_milky", -7.0)
			print("PORT milky chestbeat taunt")
		else:
			ai_stats[side].attack += 1
			if cmd.heavy: ai_stats[side].heavy += 1
			_attack(me, foe, cmd.heavy)
	elif cmd.move != 0.0 and me.lock <= 0.0:
		if cmd.state == "bait" and not brain.get("bait_counted", false):
			brain.bait_counted = true
			ai_stats[side].bait += 1
			print("PORT_AI t=%.1f %s BAIT dist=%.2f" % [clip_time, side, absf(d)])
		var spd := (RUN_SPEED * 0.85 if cmd.run else WALK_SPEED) * float(me.get("speed_mul", 1.0))
		me.root.position.x = clampf(me.root.position.x + cmd.move * spd * delta, -bound_x, bound_x)
		me.state = "Run" if cmd.run else "Walk"
		_play(me, "run" if cmd.run else "walk", 0.12, 0.0, false, spd)
	elif me.lock <= 0.0:
		if me.state in ["BlockHold", "Dodge", "Crouch"]:
			me.state = "Idle"; _set_crouch(me, false)
		_play(me, "idle")

# ---------- main loop ----------
func _physics_process(delta: float) -> void:
	if exiting: return
	_poll_input_edges()
	if mode == "fight" and (p1.is_empty() or cpu.is_empty() \
			or not is_instance_valid(p1.get("root")) or not is_instance_valid(cpu.get("root"))):
		return
	if mode != "fight" or p1.is_empty():
		if mode == "select" and not test_mode:
			if _pressed(KEY_1): _set_game_mode("Story")
			if _pressed(KEY_2): _set_game_mode("Versus")
			if _pressed(KEY_3): two_player = not two_player; _save_settings(); _sfx_named("ui_2p", -9.0); _refresh_select(); _speak("Two player on." if two_player else "Two player off, versus CPU.")
			if _pressed(KEY_T): _toggle_speech()
			if _pressed(KEY_H): _speak(_status_readout(), true)
			if _pressed(KEY_Q): _cycle_pick(true, -1)
			if _pressed(KEY_E): _cycle_pick(true, 1)
			if _pressed(KEY_Z): _cycle_pick(false, -1)
			if _pressed(KEY_X): _cycle_pick(false, 1)
			if _pressed(KEY_BRACKETLEFT): sel_arena = (sel_arena + ARENAS.size() - 1) % ARENAS.size(); _save_settings(); _preload_matchup(); _refresh_select(); _speak("Arena " + ARENAS[sel_arena][1])
			if _pressed(KEY_BRACKETRIGHT): sel_arena = (sel_arena + 1) % ARENAS.size(); _save_settings(); _preload_matchup(); _refresh_select(); _speak("Arena " + ARENAS[sel_arena][1])
			if _pressed(KEY_ENTER): _start_fight()
			# Gamepad select nav (pad-only players could not start a fight):
			# dpad/stick left-right P1, up-down opponent, LB/RB arena,
			# A/Start fight, Y two-player, X story/versus.
			var jx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
			var jy := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
			var jx_edge := 0
			if absf(jx) > 0.6 and absf(float(joy_axis_prev.get("x", 0.0))) <= 0.6: jx_edge = int(signf(jx))
			var jy_edge := 0
			if absf(jy) > 0.6 and absf(float(joy_axis_prev.get("y", 0.0))) <= 0.6: jy_edge = int(signf(jy))
			joy_axis_prev["x"] = jx; joy_axis_prev["y"] = jy
			# Pad 1 picks P1 (left/right) + opponent (up/down); pad 2
			# left/right picks its own fighter. Either pad: LB/RB arena,
			# Y 2P, X mode, A/Start fight -- booleans dedupe a both-pads
			# press so 2P/mode never toggle twice and cancel out.
			var j2x := Input.get_joy_axis(1, JOY_AXIS_LEFT_X)
			var j2_edge := 0
			if absf(j2x) > 0.6 and absf(float(joy_axis_prev.get("x2", 0.0))) <= 0.6: j2_edge = int(signf(j2x))
			joy_axis_prev["x2"] = j2x
			if _joy_pressed(JOY_BUTTON_DPAD_LEFT) or jx_edge < 0: _cycle_pick(true, -1)
			elif _joy_pressed(JOY_BUTTON_DPAD_RIGHT) or jx_edge > 0: _cycle_pick(true, 1)
			elif _joy_pressed(JOY_BUTTON_DPAD_LEFT, 1) or j2_edge < 0: _cycle_pick(false, -1)
			elif _joy_pressed(JOY_BUTTON_DPAD_RIGHT, 1) or j2_edge > 0: _cycle_pick(false, 1)
			elif _joy_pressed(JOY_BUTTON_DPAD_UP) or jy_edge < 0: _cycle_pick(false, -1)
			elif _joy_pressed(JOY_BUTTON_DPAD_DOWN) or jy_edge > 0: _cycle_pick(false, 1)
			elif _joy_pressed(JOY_BUTTON_LEFT_SHOULDER) or _joy_pressed(JOY_BUTTON_LEFT_SHOULDER, 1):
				sel_arena = (sel_arena + ARENAS.size() - 1) % ARENAS.size(); _save_settings(); _preload_matchup(); _refresh_select(); _speak("Arena " + ARENAS[sel_arena][1])
			elif _joy_pressed(JOY_BUTTON_RIGHT_SHOULDER) or _joy_pressed(JOY_BUTTON_RIGHT_SHOULDER, 1):
				sel_arena = (sel_arena + 1) % ARENAS.size(); _save_settings(); _preload_matchup(); _refresh_select(); _speak("Arena " + ARENAS[sel_arena][1])
			elif _joy_pressed(JOY_BUTTON_Y) or _joy_pressed(JOY_BUTTON_Y, 1):
				two_player = not two_player; _save_settings(); _sfx_named("ui_2p", -9.0); _refresh_select(); _speak("Two player on." if two_player else "Two player off, versus CPU.")
			elif _joy_pressed(JOY_BUTTON_X) or _joy_pressed(JOY_BUTTON_X, 1):
				_set_game_mode("Versus" if game_mode == "Story" else "Story")
			elif _joy_pressed(JOY_BUTTON_LEFT_STICK): _toggle_mute()
			elif _joy_pressed(JOY_BUTTON_A) or _joy_pressed(JOY_BUTTON_START) or _joy_pressed(JOY_BUTTON_A, 1) or _joy_pressed(JOY_BUTTON_START, 1): _start_fight()
		return
	if paused_game:
		# Frozen: timer, locks, cooldowns, AI, waves, anims (tree paused).
		# Meta keys + pad + touch: resume / restart / back / speech / mute.
		if not test_mode and not demo_mode:
			if _pressed(KEY_P) or _joy_pressed(JOY_BUTTON_START) or _joy_pressed(JOY_BUTTON_A) or _joy_pressed(JOY_BUTTON_START, 1) or _joy_pressed(JOY_BUTTON_A, 1):
				_toggle_pause()
			elif _joy_pressed(JOY_BUTTON_X) or _joy_pressed(JOY_BUTTON_X, 1):
				_restart_match()
			elif _pressed(KEY_ESCAPE) or _joy_pressed(JOY_BUTTON_B) or _joy_pressed(JOY_BUTTON_BACK) or _joy_pressed(JOY_BUTTON_B, 1) or _joy_pressed(JOY_BUTTON_BACK, 1):
				_back_to_select()
			elif _pressed(KEY_T) or _joy_pressed(JOY_BUTTON_Y): _toggle_speech()
			elif _pressed(KEY_N) or _joy_pressed(JOY_BUTTON_LEFT_SHOULDER): _toggle_mute()
			elif _pressed(KEY_H): _speak(_status_readout(), true)
		return
	if intro_t > 0.0 and not round_over:
		if not test_mode and not demo_mode:
			if _pressed(KEY_P) or _joy_pressed(JOY_BUTTON_START) or _joy_pressed(JOY_BUTTON_START, 1):
				_toggle_pause(); return
			if _pressed(KEY_ESCAPE) or _joy_pressed(JOY_BUTTON_BACK) or _joy_pressed(JOY_BUTTON_BACK, 1):
				_back_to_select(); return
		intro_t -= delta
		if intro_t <= 0.0:
			hud.center.text = "FIGHT!"
			_sfx_named("fight_start", -7.0)
			_speak("Fight!", true)
			var gen := fight_gen
			get_tree().create_timer(0.7).timeout.connect(func() -> void:
				if gen == fight_gen and not round_over: hud.center.text = "")
		_update_camera(delta); _update_hud()
		return
	if not round_over and not test_mode:
		p1.data = minf(100.0, p1.data + DATA_TRICKLE * delta)
		cpu.data = minf(100.0, cpu.data + DATA_TRICKLE * delta)
	# Unified dodge slide for CPU/2P (player slides via velocity below)
	if cpu.state == "Dodge" and absf(float(cpu.get("dodge_vx", 0.0))) > 0.01:
		cpu.root.position.x = clampf(cpu.root.position.x + cpu.dodge_vx * delta, -bound_x, bound_x)
		cpu.dodge_vx = move_toward(cpu.dodge_vx, 0.0, 14.0 * delta)
	if cpu_vs_cpu and p1.state == "Dodge" and absf(float(p1.get("dodge_vx", 0.0))) > 0.01:
		p1.root.position.x = clampf(p1.root.position.x + p1.dodge_vx * delta, -bound_x, bound_x)
		p1.dodge_vx = move_toward(p1.dodge_vx, 0.0, 14.0 * delta)
	p1.lock = maxf(0.0, p1.lock - delta)
	p1.chain_timer = maxf(0.0, p1.chain_timer - delta)
	cpu.chain_timer = maxf(0.0, cpu.chain_timer - delta)
	p1.special_cd = maxf(0.0, float(p1.get("special_cd", 0.0)) - delta)
	cpu.special_cd = maxf(0.0, float(cpu.get("special_cd", 0.0)) - delta)
	p1.guard_strain = maxf(0.0, float(p1.get("guard_strain", 0.0)) - 0.8 * delta)
	cpu.guard_strain = maxf(0.0, float(cpu.get("guard_strain", 0.0)) - 0.8 * delta)
	if cpu.root.position.y > 0.0 or cpu.vy > 0.0:
		cpu.vy -= 20.0 * delta
		cpu.root.position.y = maxf(0.0, cpu.root.position.y + cpu.vy * delta)
		if cpu.root.position.y <= 0.0:
			if cpu.vy < -3.0: _sfx_named("land", -12.0)
			cpu.vy = 0.0
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0: combo = 0; combo_side = ""; hud.combo.text = ""
	if not round_over and not test_mode:
		timer_left -= delta
		if timer_left <= 0.0:
			timer_left = 0.0
			_end_round(p1.hp > cpu.hp, "TIME", is_equal_approx(p1.hp, cpu.hp))
	var move := 0.0
	if not test_mode and not demo_mode:
		# Match-end / pause / back / speech / mute work from keyboard,
		# pad and touch, even when round_over (pad dead-ends, round 4).
		# Pad: Start pause, Back select, dpad-up speech, L-stick mute;
		# at match end A advance, X rematch, B select.
		if match_over:
			if _pressed(KEY_ENTER) or _joy_pressed(JOY_BUTTON_A) or _joy_pressed(JOY_BUTTON_START) or _joy_pressed(JOY_BUTTON_A, 1) or _joy_pressed(JOY_BUTTON_START, 1):
				_advance_match(); return
			if _joy_pressed(JOY_BUTTON_X) or _joy_pressed(JOY_BUTTON_X, 1):
				_restart_match(); return
			if _joy_pressed(JOY_BUTTON_B) or _joy_pressed(JOY_BUTTON_B, 1):
				_back_to_select(); return
		if _pressed(KEY_R):
			_restart_match(); return
		if _pressed(KEY_ESCAPE) or _joy_pressed(JOY_BUTTON_BACK) or _joy_pressed(JOY_BUTTON_BACK, 1):
			_back_to_select(); return
		if _pressed(KEY_P) or (not match_over and (_joy_pressed(JOY_BUTTON_START) or _joy_pressed(JOY_BUTTON_START, 1))):
			_toggle_pause(); return
		if _pressed(KEY_N) or _joy_pressed(JOY_BUTTON_LEFT_STICK):
			_toggle_mute()
		if _pressed(KEY_T) or _joy_pressed(JOY_BUTTON_DPAD_UP): _toggle_speech()
		if _pressed(KEY_H): _speak(_status_readout(), true)
	if not test_mode and not demo_mode and not round_over and not cpu_vs_cpu:
		if Input.is_physical_key_pressed(KEY_A) or touch_held.get("left", false): move -= 1
		if Input.is_physical_key_pressed(KEY_D) or touch_held.get("right", false): move += 1
		if not two_player:
			if Input.is_physical_key_pressed(KEY_LEFT): move -= 1
			if Input.is_physical_key_pressed(KEY_RIGHT): move += 1
		# gamepad: dpad/stick move, X light Y heavy B dodge A jump LB block
		# RB special, LT ult, right-stick throw, dpad-down crouch. All
		# edge-triggered (holding used to auto-repeat attacks every lock).
		var joy_x := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if move == 0.0 and absf(joy_x) > 0.35: move = signf(joy_x)
		if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT): move = -1
		if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT): move = 1
		var joy_light := _joy_pressed(JOY_BUTTON_X)
		var joy_heavy := _joy_pressed(JOY_BUTTON_Y)
		var joy_special := _joy_pressed(JOY_BUTTON_RIGHT_SHOULDER)
		var joy_dodge := _joy_pressed(JOY_BUTTON_B)
		var joy_throw := _joy_pressed(JOY_BUTTON_RIGHT_STICK)
		var joy_ult := _joy_ult_pressed()
		if _pressed(KEY_F9):
			training_dummy = not training_dummy; _sfx_named("ui_dummy", -9.0); _speak("Training dummy on." if training_dummy else "Training dummy off.")
			print("PORT training dummy ", training_dummy)
		if _pressed(KEY_V):
			_build_arena((sel_arena + 1) % ARENAS.size()); _save_settings()
			_sfx_named("ui_arena_switch", -9.0); _play_ambience(ARENAS[sel_arena][0]); _speak("Arena " + ARENAS[sel_arena][1])
			_play_bgm("arena")
		if p1.lock > 0.0:
			# Buffer attack taps during a swing (chain feel + touch taps).
			if _pressed(KEY_J) or joy_light: _buffer("light")
			elif _pressed(KEY_K) or joy_heavy: _buffer("heavy")
			elif _pressed(KEY_L) or joy_special: _buffer("special")
			elif _pressed(KEY_U) or joy_ult: _buffer("ult")
			elif _pressed(KEY_F) or joy_throw: _buffer("throw")
			elif _pressed(KEY_C) or joy_dodge: _buffer("dodge")
			elif (_pressed(KEY_SPACE) or _joy_pressed(JOY_BUTTON_A)) and p1.root.is_on_floor(): _buffer("jump")
		elif buffered_action != "" and Time.get_ticks_msec() / 1000.0 <= buffered_until:
			var ba := buffered_action; buffered_action = ""
			_touch_action(ba)
		if p1.lock <= 0.0:
			if _pressed(KEY_J) or joy_light: _attack(p1, cpu, false)
			elif _pressed(KEY_K) or joy_heavy: _attack(p1, cpu, true)
			elif _pressed(KEY_L) or joy_special: _delta_wave(p1, cpu)
			elif _pressed(KEY_U) or joy_ult: _ult(p1, cpu)
			elif _pressed(KEY_F) or joy_throw: _throw(p1, cpu)
			elif _pressed(KEY_C) or joy_dodge: _dodge(p1)
			elif Input.is_physical_key_pressed(KEY_B) or touch_held.get("block", false) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER):
				_set_crouch(p1, false)
				if p1.state != "BlockHold": _play(p1, "block", 0.07, 0.45, true)
				p1.state = "BlockHold"
			elif Input.is_physical_key_pressed(KEY_S) or touch_held.get("crouch", false) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN):
				if p1.state != "Crouch": _play(p1, "block", 0.07, 0.45, true)
				p1.state = "Crouch"; _set_crouch(p1, true)
	if p1.state == "BlockHold" and not Input.is_physical_key_pressed(KEY_B) \
			and not Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER) \
			and not touch_held.get("block", false) \
			and not test_mode and not demo_mode and not cpu_vs_cpu:
		p1.state = "Idle"
	if p1.state == "Crouch" and not Input.is_physical_key_pressed(KEY_S) \
			and not Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN) \
			and not touch_held.get("crouch", false) \
			and not test_mode and not demo_mode and not cpu_vs_cpu:
		_set_crouch(p1, false); p1.state = "Idle"
	if not p1.root.is_on_floor():
		p1.was_air = true
		p1.root.velocity.y -= 20.0 * delta
	elif p1.get("was_air", false):
		p1.was_air = false; _sfx_named("land", -12.0)
	elif not test_mode and not demo_mode and not round_over \
			and not cpu_vs_cpu and (_pressed(KEY_SPACE) or _joy_pressed(JOY_BUTTON_A)) and p1.lock <= 0.0:
		# Edge-triggered: holding Space/A used to auto-rejump on landing.
		_set_crouch(p1, false)
		p1.root.velocity.y = 7.4
		p1.state = "Jump"; p1.lock = 0.25; _play(p1, "jump", 0.07, 0.68, true); _sfx_named("jump", -11.0)
	if cpu_vs_cpu: move = 0.0
	var running: bool = shift_left_held or bool(touch_held.get("run", false)) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	# Facing tracks the foe, not movement (walking away used to turn
	# your back and whiff attacks away from the opponent).
	if not cpu.is_empty() and is_instance_valid(cpu.root) and p1.state != "Attack" \
			and cpu.root.position.x != p1.root.position.x and not cpu_vs_cpu:
		p1.facing = signf(cpu.root.position.x - p1.root.position.x)
	if p1.state == "Dodge" and absf(float(p1.get("dodge_vx", 0.0))) > 0.01 and not cpu_vs_cpu:
		p1.root.velocity.x = p1.dodge_vx
		p1.dodge_vx = move_toward(p1.dodge_vx, 0.0, 14.0 * delta)
	elif p1.lock > 0.0 and p1.state != "Dodge":
		p1.root.velocity.x = move_toward(p1.root.velocity.x, 0.0, 24.0 * delta)
	elif move != 0.0 and p1.state not in ["BlockHold", "Crouch"]:
		p1.root.velocity.x = move * (RUN_SPEED if running else WALK_SPEED)
	else:
		p1.root.velocity.x = move_toward(p1.root.velocity.x, 0.0, 24.0 * delta)
	p1.root.velocity.z = 0.0
	if move != 0.0 and p1.state not in ["BlockHold", "Crouch", "Dodge"]:
		p1.root.velocity.x *= float(p1.get("speed_mul", 1.0))
	p1.root.move_and_slide()
	# Pushbox: fighters cannot overlap / pass through each other.
	if not cpu.is_empty() and is_instance_valid(cpu.root) and not round_over:
		var dx: float = cpu.root.position.x - p1.root.position.x
		if absf(dx) < 0.85 and absf(cpu.root.position.y - p1.root.position.y) < 1.2:
			var push := (0.85 - absf(dx)) * 0.5 * (1.0 if dx >= 0.0 else -1.0)
			p1.root.position.x = clampf(p1.root.position.x - push, -bound_x, bound_x)
			cpu.root.position.x = clampf(cpu.root.position.x + push, -bound_x, bound_x)
	p1.root.position.x = clampf(p1.root.position.x, -bound_x, bound_x)
	p1.root.position.z = 0.0
	cpu.root.position.z = 0.0
	p1.root.rotation.y = lerp_angle(p1.root.rotation.y, _face_yaw(p1), minf(1.0, 10.0 * delta))
	var speed := absf(p1.root.velocity.x)
	_step_sfx(p1, speed, delta); _step_sfx(cpu, RUN_SPEED if cpu.state == "Run" else (WALK_SPEED if cpu.state in ["Walk", "Idle"] and cpu.lock <= 0.0 and absf(cpu.root.position.x - p1.root.position.x) > 2.2 else 0.0), delta)
	if p1.lock <= 0.0 and p1.root.is_on_floor() and p1.state not in ["BlockHold", "Crouch"] and not round_over and not board_demo and not cpu_vs_cpu:
		p1.state = "Idle" if speed < 0.12 else ("Walk" if speed < 4.2 else "Run")
		_play(p1, "idle" if speed < 0.12 else ("walk" if speed < 4.2 else "run"),
			0.12, 0.0, false, speed)
	# waves
	for w in waves.duplicate():
		if not is_instance_valid(w.get("area")) or not is_instance_valid(w.def.get("root")):
			waves.erase(w); continue
		if w.def == p1 and not w.get("warned", false) and absf(w.area.position.x - p1.root.position.x) < 3.5:
			w.warned = true
			_sfx_named("timer_warn", -12.0, 1.4)
			_speak("Incoming special! Block, dodge, crouch, or jump.")
		w.life -= delta
		w.area.position.x += w.dir * 7.5 * delta
		var hit_def: bool = w.def.hurt in w.area.get_overlapping_areas()
		if hit_def:
			_apply_hit(w.atk, w.def, w.dmg, false, w.knock, w.launch, "wave")
		if hit_def or w.life <= 0.0 or absf(w.area.position.x) > bound_x + 1.0:
			if not hit_def: _sfx_named("wave_expire", -14.0)
			w.area.queue_free(); waves.erase(w)
	_update_cpu(delta)
	if cpu_vs_cpu:
		clip_time += delta
		if clip_time > 2.5 and hud.center.text == "CPU vs CPU": hud.center.text = ""
		_update_ai(delta, p1, cpu, p1_brain, "p1")
		if match_over:
			clip_end_wait += delta
			if clip_end_wait > 3.0:
				print("PORT_AI SUMMARY time=%.1f score=%d-%d p1=%s cpu=%s" % [clip_time, p1_rounds, cpu_rounds, str(ai_stats.p1), str(ai_stats.cpu)])
				await _cleanup_exit()
				get_tree().quit()
		elif clip_time > 150.0:
			print("PORT_AI SUMMARY timeout time=%.1f score=%d-%d p1=%s cpu=%s" % [clip_time, p1_rounds, cpu_rounds, str(ai_stats.p1), str(ai_stats.cpu)])
			await _cleanup_exit()
			get_tree().quit()
	_update_camera(delta)
	_update_hud()

func _step_sfx(f: Dictionary, speed: float, delta: float) -> void:
	if speed < 0.5 or round_over or f.root.position.y > 0.05: return
	f.step_t = float(f.get("step_t", 0.0)) - delta
	if f.step_t <= 0.0:
		f.step_t = 0.30 if speed > 4.2 else 0.42
		_sfx_named(ARENA_STEP.get(ARENAS[sel_arena][0], "step_gravel"), -20.0, fx_rng.randf_range(0.92, 1.08))
func _update_camera(delta: float) -> void:
	if p1.is_empty() or not is_instance_valid(p1.get("root")) or not is_instance_valid(cpu.get("root")): return
	var cfg: Array = ARENA_CAM[ARENAS[sel_arena][0]]
	var mid: float = (p1.root.position.x + cpu.root.position.x) * 0.5
	var sep: float = absf(p1.root.position.x - cpu.root.position.x)
	var dist := clampf(3.1 + sep * 0.29, 3.6, 7.2) * float(cfg[0])
	# Round 12: 8 ft Chronos head cropped at the normal framing.
	var tall: bool = p1.id == "Chronos" or cpu.id == "Chronos"
	if tall: dist *= 1.22
	var target := Vector3(clampf(mid, -bound_x + 2.0, bound_x - 2.0), float(cfg[1]) - 0.22, dist)
	camera.global_position = camera.global_position.lerp(target, minf(1.0, 5.0 * delta))
	camera.look_at(Vector3(camera.global_position.x, float(cfg[2]) + (0.42 if tall else 0.05), 0))

func _update_hud() -> void:
	if p1.is_empty() or not is_instance_valid(p1.get("root")): return
	if not round_over and timer_left <= 10.0 and timer_left > 0.0 and not timer_warned:
		timer_warned = true; _sfx_named("timer_warn", -9.0); _speak("10 seconds left.", true)
	for side in ["p1", "cpu"]:
		var f: Dictionary = p1 if side == "p1" else cpu
		if f.hp > 0.0 and f.hp <= f.max_hp * 0.25 and not low_hp_warned[side]:
			low_hp_warned[side] = true; _sfx_named("low_hp", -10.0)
			_speak("%s low health, %d." % [_roster_entry(f.id)[1], int(f.hp)], side == "p1")
		var tier := 2 if f.data >= 100.0 else (1 if f.data >= SPECIAL_COST else 0)
		if tier > int(data_warned[side]):
			_sfx_named("data_full" if tier == 2 else "data_ready", -11.0)
			if side == "p1" and tier == 2: _speak("Ult ready, press U.")
		data_warned[side] = tier
	hud.p1_bar.size.x = 414.0 * p1.hp / p1.max_hp
	hud.cpu_bar.size.x = 414.0 * cpu.hp / cpu.max_hp
	hud.cpu_bar.position.x = 833.0 + (414.0 - hud.cpu_bar.size.x)  # drain toward center
	hud.p1_data.size.x = 294.0 * p1.data / 100.0
	hud.cpu_data.size.x = 294.0 * cpu.data / 100.0
	hud.cpu_data.position.x = 953.0 + (294.0 - hud.cpu_data.size.x)
	for pair in [[hud.p1_data, p1.data], [hud.cpu_data, cpu.data]]:
		pair[0].color = Color(1.0, 0.80, 0.20) if pair[1] >= 100.0 else (Color(0.35, 0.95, 0.45) if pair[1] >= SPECIAL_COST else Color(0.45, 0.9, 1.0))
	hud.timer.text = str(int(ceil(timer_left)))
	if hud.has("next_btn"):
		# Round 11: NEXT duplicated REMATCH outside a story win (two
		# REMATCH buttons side by side). NEXT only exists when there
		# is a next rival; otherwise REMATCH/SELECT centre as a pair.
		var story_next: bool = match_over and game_mode == "Story" and p1_rounds >= 2
		hud.next_btn.visible = story_next
		hud.next_btn.text = "NEXT RIVAL"
		hud.rematch_btn.visible = match_over
		hud.select_btn.visible = match_over
		hud.rematch_btn.position.x = 140.0 if story_next else 400.0
		hud.select_btn.position.x = 900.0 if story_next else 660.0
		_refresh_touch_visibility()
	hud.rounds.text = "ROUND %d  %s %d — %d %s  ARENA %s%s" % [round_num,
		_roster_entry(sel_p1)[1].to_upper(), p1_rounds, cpu_rounds,
		_roster_entry(sel_cpu)[1].to_upper(), ARENAS[sel_arena][1],
		"  DUMMY" if training_dummy else ""]

# ---------- tests / demo ----------
func _skin_mode_of(f: Dictionary) -> int:
	var stack: Array = [f.model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var m: Material = mi.get_surface_override_material(si)
				if m == null: m = mi.mesh.surface_get_material(si)
				if m is ShaderMaterial:
					return int((m as ShaderMaterial).get_shader_parameter("skin_mode"))
	return -1

func _mesh_tri_count(f: Dictionary) -> int:
	var total := 0
	var stack: Array = [f.model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var idx: PackedInt32Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_INDEX]
				total += idx.size() / 3
	return total

func _check(label: String, ok: bool) -> void:
	print("PORT_TEST ", "PASS " if ok else "FAIL ", label)
	if not ok: test_failures += 1

func _quit_clean(code := 0) -> void:
	# Round 9: shot/demo exits skipped cleanup and leaked 4 ObjectDB
	# instances into every screenshot log. Same cleanup as test exit.
	await _cleanup_exit()
	get_tree().quit(code)

func _lum_at(img: Image, world: Vector3) -> float:
	# Round 11: 5x5 average, not one pixel — a single texel/stripe
	# could pass or fail the blob/ring checks by luck (pixel skip).
	var px := camera.unproject_position(world)
	var cx := clampi(int(px.x), 2, img.get_width() - 3)
	var cy := clampi(int(px.y), 2, img.get_height() - 3)
	var total := 0.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c := img.get_pixel(cx + dx, cy + dy)
			total += 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	return total / 25.0

func _bone_world_pos(f: Dictionary, suffix: String) -> Vector3:
	var skel := _find_skeleton(f.model)
	if not skel: return Vector3.ZERO
	for i in skel.get_bone_count():
		if skel.get_bone_name(i).ends_with(suffix):
			return skel.global_transform * skel.get_bone_global_pose(i).origin
	return Vector3.ZERO

func _crop_stats(img: Image, center: Vector2, half: int) -> Dictionary:
	# Round 15 pixel evidence: colour-class fractions in a crop, so
	# face/grip/canon checks assert rendered pixels, not constants.
	var n := 0; var warm := 0; var green := 0; var blonde := 0
	var black := 0; var white := 0; var silver := 0
	for y in range(maxi(0, int(center.y) - half), mini(img.get_height(), int(center.y) + half)):
		for x in range(maxi(0, int(center.x) - half), mini(img.get_width(), int(center.x) + half)):
			var c := img.get_pixel(x, y)
			var lum := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			n += 1
			if c.r > c.b + 0.06 and c.r >= c.g and lum > 0.12 and lum < 0.80: warm += 1
			if c.g > c.r + 0.18 and c.g > c.b + 0.10 and c.g > 0.35: green += 1
			if c.r > 0.45 and c.g > 0.32 and c.b < c.r - 0.18 and lum > 0.35: blonde += 1
			if lum < 0.10: black += 1
			if lum > 0.82 and absf(c.r - c.b) < 0.08: white += 1
			if lum > 0.45 and absf(c.r - c.b) < 0.18 and absf(c.g - c.b) < 0.18: silver += 1
	if n == 0: return {"warm": 0.0, "green": 0.0, "blonde": 0.0, "black": 0.0, "white": 0.0, "silver": 0.0}
	return {"warm": float(warm) / n, "green": float(green) / n,
		"blonde": float(blonde) / n, "black": float(black) / n,
		"white": float(white) / n, "silver": float(silver) / n}

func _save_shot(path: String) -> void:
	await get_tree().create_timer(0.5).timeout
	_update_hud()
	var img := get_viewport().get_texture().get_image()
	if img and img.get_width() > 0:
		img.save_png(path)
		print("PORT_TEST shot ", path, " ", img.get_width(), "x", img.get_height())

func _run_tests() -> void:
	# Fixed seeds: AI/hit checks rolled the shared rng, so pass/fail
	# depended on how many rolls earlier checks consumed (flaky).
	rng.seed = 20261229; fx_rng.seed = 20261229 + 7919
	await get_tree().create_timer(0.4).timeout
	_check("roster 25", ROSTER.size() == 25)
	_check("arenas 10", ARENAS.size() == 10)
	_check("weapons 11 (Simon fist, no staff)", WEAPONS.size() == 11)
	# every roster asset exists + loads (sequential, freed)
	var loaded := 0
	for r in ROSTER:
		var path := _fighter_path(r[0])
		if ResourceLoader.exists(path) and load(path) != null: loaded += 1
		else: print("PORT_TEST missing fighter ", r[0], " ", path)
	_check("all 25 fighter GLBs load", loaded == 25)
	var arenas_loaded := 0
	for a in ARENAS:
		var path := "res://assets/port/arenas/%s.glb" % a[0]
		if ResourceLoader.exists(path) and load(path) != null: arenas_loaded += 1
		else: print("PORT_TEST missing arena ", a[0])
	_check("all 10 arena GLBs load", arenas_loaded == 10)
	var weapons_loaded := 0
	for w in WEAPONS:
		var path := "res://assets/port/weapons/%s.glb" % w
		if ResourceLoader.exists(path) and load(path) != null: weapons_loaded += 1
		else: print("PORT_TEST missing weapon ", w)
	_check("all 11 weapon GLBs load", weapons_loaded == 11)
	# select logic
	_set_game_mode("Story")
	_check("story cpu milky", sel_cpu == "Milky")
	_pick_p1("Simon")
	_check("story rejects non-lead", sel_p1 != "Simon")
	_pick_p1("Jeremy")
	_check("story lead jeremy", sel_p1 == "Jeremy")
	_set_game_mode("Versus")
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4
	_start_fight()
	await get_tree().create_timer(0.4).timeout
	_check("fight mode", mode == "fight")
	_check("erica 29 anims", p1.anim.get_animation_list().size() >= 29)
	_check("simon bank anims 27", cpu.anim.get_animation_list().size() == 27)
	_check("simon fist no weapon", cpu.weapon == null)
	var ea := _model_aabb(p1.model); var sa := _model_aabb(cpu.model)
	print("PORT_TEST heights erica=", ea.size.y, " simon=", sa.size.y)
	_check("simon display height ~6ft", sa.size.y > 3.1 and sa.size.y < 3.45)  # 1.83m x display scale
	# hit volume: whiff at range, hit in range
	p1.root.position = Vector3(-4, 0.05, 0); cpu.root.position = Vector3(3, 0, 0)
	p1.facing = 1.0; p1.lock = 0.0; cpu.hp = 100.0
	_attack(p1, cpu, false)
	await get_tree().create_timer(0.5).timeout
	_check("hit volume whiff at range", cpu.hp == 100.0)
	p1.root.position = Vector3(-0.8, 0.05, 0); cpu.root.position = Vector3(0.6, 0, 0)
	p1.lock = 0.0
	_attack(p1, cpu, false)
	await get_tree().create_timer(0.5).timeout
	_check("hit volume connects light", absf(cpu.hp - 90.28) < 0.01)
	_check("data gained on hit", p1.data > 0.0)
	_check("combo counted", combo >= 1)
	# block chip
	cpu.state = "BlockHold"; p1.lock = 0.0
	_attack(p1, cpu, true)
	await get_tree().create_timer(0.5).timeout
	_check("blocked heavy chip 5pct", absf(cpu.hp - 89.632) < 0.01)
	cpu.state = "Idle"
	# delta wave costs 30, travels, hits
	p1.data = 30.0; p1.special_cd = 0.0; p1.root.position = Vector3(-3, 0.05, 0); cpu.root.position = Vector3(0.6, 0, 0)
	_delta_wave(p1, cpu)
	_check("wave cost 30", p1.data == 0.0)
	await get_tree().create_timer(0.9).timeout
	_check("wave hit", absf(cpu.hp - 79.372) < 0.01)
	# ult
	p1.data = 100.0; p1.root.position = Vector3(-0.8, 0.05, 0)
	_ult(p1, cpu)
	await get_tree().create_timer(0.55).timeout  # ult startup frames
	_check("ult damage 30 + data spent", absf(cpu.hp - 46.972) < 0.01 and p1.data < 100.0)
	# AI think: approach far, dummy no attack, attack range
	cpu.root.position = Vector3(6, 0, 0); p1.root.position = Vector3(-4, 0.05, 0)
	training_dummy = false
	var cmd := _think()
	_check("ai approach far", cmd.state == "approach" and cmd.move < 0.0)
	training_dummy = true
	cmd = _think()
	_check("ai dummy closes no attack", cmd.state == "dummy" and not cmd.attack)
	training_dummy = false
	cpu.root.position = Vector3(0.6, 0, 0); p1.root.position = Vector3(-0.8, 0.05, 0)
	cpu_timer = 0.0
	cmd = _think()
	_check("ai attack in range", cmd.attack or cmd.state in ["attack-range", "strafe-back"])
	# arena switch + generic vs generic fight (Jeremy fly lead vs Chronos)
	_build_arena(2)
	_check("arena oak built", sel_arena == 2)
	sel_p1 = "Jeremy"; sel_cpu = "Chronos"; sel_arena = 8
	_start_fight()
	await get_tree().create_timer(0.4).timeout
	_check("jeremy bank+meshy anims", p1.anim.get_animation_list().size() == 27 and p1.anim.has_animation("VoidHowl"))
	_check("jeremy boombox mounted", p1.weapon != null)
	_check("chronos loaded", cpu.id == "Chronos" and cpu.anim.has_animation("Idle"))
	# Gina / Milky specials still work
	sel_p1 = "Erica"; sel_cpu = "Gina"; sel_arena = 4
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	_check("gina 19 anims", cpu.anim.get_animation_list().size() == 19 and cpu.anim.has_animation("NeckChopFinish"))
	sel_cpu = "Milky"
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	_check("milky 13 anims", cpu.anim.get_animation_list().size() == 13)
	sel_p1 = "Thema"; sel_cpu = "Nate"; sel_arena = 4
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	_check("thema meshy clips", p1.anim.get_animation_list().size() == 27 and p1.anim.has_animation("CometSlam") and _clip_for(p1, 2, CHAINS.Thema[2]) == "KickflipStrike")
	_check("nate meshy clips", cpu.anim.get_animation_list().size() == 27 and cpu.anim.has_animation("Jab") and _clip_for(cpu, 5, CHAINS.Nate[5]) == "MagmaUpper")
	sel_p1 = "Pink"; sel_cpu = "Simon"; sel_arena = 4
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	_check("simon 14 unique clips", cpu.anim.get_animation_list().size() == 27 and cpu.anim.has_animation("GroundSlam") and _clip_for(cpu, 5, CHAINS.Simon[5]) == "GroundSlam" and cpu.map.ko == "KO" and cpu.map.dodge == "Dodge" and _roster_entry("Simon")[3] == "")
	_check("pink 14 unique clips", p1.anim.get_animation_list().size() == 27 and p1.anim.has_animation("PinkBarrage") and p1.anim.has_animation("KO") and _clip_for(p1, 5, CHAINS.Pink[5]) == "PinkBarrage" and p1.map.ko == "KO" and p1.map.dodge == "Dodge")
	sel_p1 = "Jeremy"; sel_cpu = "Milky"; sel_arena = 4
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	_check("heroes unique clips", p1.anim.get_animation_list().size() == 27 and p1.map.ko == "KO" and p1.map.dodge == "Dodge" and cpu.anim.get_animation_list().size() == 13 and cpu.anim.has_animation("LeapingBite") and cpu.map.block == "Block" and _clip_for(cpu, 1, ["x"]) == "OverheadSlam")
	# --- phase 2: per-fighter chains / families / weapons / arena cam ---
	for spec in [["Jeremy","Volume Click","Void Howl",6],["Gina","Ready Chop","Neck Chop Finish",6],
			["Thema","Board Draw","Comet Slam",6],["Nate","Knuckle Cock","Magma Upper",6],
			["Simon","Knuckle Punch","Ground Slam",6],["Lyon","Frost Draw","Absolute Zero Thrust",6],
			["Damon","Gaze Jab","Basilisk Stare",6],["Ramon","Mouse Click Jab","System Crash",6]]:
		var ms := _move_set(spec[0])
		_check("chain %s %d steps" % [spec[0], spec[3]], ms.chain.size() == spec[3]
			and ms.chain[0][0] == spec[1] and ms.chain[ms.chain.size()-1][0] == spec[2])
	_check("family map", _family("JeremyData") == "caster" and _family("GinaPurple") == "blade"
		and _family("ThemaBase") == "skater" and _family("NateBase") == "fists"
		and _family("Monica") == "gadget" and _family("Eric") == "brawler")
	# Jeremy chain actually advances + damages in range (Void Howl finisher)
	sel_p1 = "MaliceKing"; sel_cpu = "Chronos"; sel_arena = 4
	_start_fight()
	_check("villains unique clips", p1.anim.get_animation_list().size() == 22 and p1.anim.has_animation("KingsExecution") and cpu.anim.has_animation("TimeStopSlam") and _clip_for(p1, 5, CHAINS.MaliceKing[5]) == "KingsExecution" and _clip_for(cpu, 0, CHAINS.Chronos[0]) == "ServoJab")
	sel_p1 = "Damon"; sel_cpu = "Gordan"; sel_arena = 4
	_start_fight()
	_check("squad family unique clips", p1.anim.get_animation_list().size() == 22 and p1.anim.has_animation("BasiliskStare") and cpu.anim.has_animation("KnockoutUpper") and _clip_for(p1, 5, CHAINS.Damon[5]) == "BasiliskStare" and _clip_for(cpu, 0, CHAINS.Gordan[0]) == "GloveJab")
	sel_p1 = "EricaCombat"; sel_cpu = "ThemaBase"; sel_arena = 4
	_start_fight()
	_check("variants unique clips", p1.anim.get_animation_list().size() == 19 and p1.anim.has_animation("DeltaExecution") and cpu.anim.get_animation_list().size() == 19 and cpu.anim.has_animation("FoundationSlam") and _clip_for(p1, 2, ["x"]) == "DeltaExecution" and _clip_for(cpu, 2, ["x"]) == "FoundationSlam")
	sel_p1 = "Jeremy"; sel_cpu = "Simon"; sel_arena = 4
	_start_fight()
	await get_tree().create_timer(0.4).timeout
	_check("jeremy boombox fit mounted", p1.weapon != null)
	p1.root.position = Vector3(-0.8, 0.05, 0); cpu.root.position = Vector3(0.6, 0, 0)
	p1.facing = 1.0; cpu.hp = 100.0
	var names: Array = []
	for i in 6:
		p1.lock = 0.0; cpu.lock = 0.0; cpu.state = "Idle"
		p1.root.position = Vector3(-0.8, 0.05, 0); cpu.root.position = Vector3(0.6, 0, 0)
		_attack(p1, cpu, false); names.append(p1.last_move)
		await get_tree().create_timer(0.35).timeout
	_check("jeremy 6-step chain order", names == ["Volume Click","Short Sonic Jab",
		"Barrier Raise","Bass Upper","Stereo Sweep","Void Howl"])
	_check("jeremy chain damaged simon", cpu.hp < 75.0)
	print("PORT_TEST jeremy chain hp=", cpu.hp, " names=", names)
	p1.root.position = Vector3(-1.1, 0.05, 0); cpu.root.position = Vector3(1.0, 0, 0)
	p1.facing = 1.0; cpu.facing = -1.0; p1.root.rotation.y = _face_yaw(p1); cpu.root.rotation.y = _face_yaw(cpu)
	_play(p1, "idle"); _play(cpu, "idle")
	for i in 30: _update_camera(0.05)
	await _save_shot("res://screenshot-phase2-jeremy.png")
	# Thema board at feet + Nate gun + Ramon dual mount
	sel_p1 = "Thema"; sel_cpu = "Nate"; sel_arena = 2
	_start_fight()
	await get_tree().create_timer(0.4).timeout
	_check("thema board root-mounted", p1.weapon != null and p1.weapon.get_parent() == p1.root)
	# board tracking: ground clip deck on floor under feet, air clips board
	# rises under soles and stays near foot midpoint XZ
	for spec in [["BoardDraw", "ground"], ["GrindDash", "air"],
			["KickflipStrike", "air"], ["CometSlam", "air"],
			["ShieldSpin", "air"]]:
		# scan clip for both-feet-highest moment (air) / mid (ground)
		var best_prog := 0.5
		var best_y := -1.0
		for i in 25:
			var pr := float(i) / 24.0
			_play_named(p1, spec[0], 0.0)
			p1.anim.seek(pr * p1.anim.get_animation(spec[0]).length, true)
			var my := minf(_bone_world(p1, "LeftFoot").y, _bone_world(p1, "RightFoot").y)
			if my > best_y: best_y = my; best_prog = pr
		var use_prog: float = 0.5 if spec[1] == "ground" else best_prog
		if spec[0] == "KickflipStrike": use_prog = 0.64
		if spec[0] == "CometSlam": use_prog = 0.42
		_play_named(p1, spec[0], 0.0)
		p1.anim.seek(use_prog * p1.anim.get_animation(spec[0]).length, true)
		_update_board(p1, 1.0, true)
		var lf := _bone_world(p1, "LeftFoot"); var rf := _bone_world(p1, "RightFoot")
		var bpos: Vector3 = p1.board.pos
		var xz := Vector2(bpos.x - (lf.x + rf.x) * 0.5, bpos.z - (lf.z + rf.z) * 0.5).length()
		print("PORT_TEST board ", spec[0], " prog=", use_prog, " anim=", p1.anim.current_animation,
			" anim_pos=", p1.anim.current_animation_position, " best_y=", best_y,
			" state=", p1.board_state, " pos=", bpos, " lf=", lf, " rf=", rf, " xz_off=", xz)
		_check("board tracks feet " + spec[0], xz < 0.55 and p1.board_state == spec[1]
			and (spec[1] == "ground" or bpos.y > 0.18))
	_play_named(p1, "KickflipStrike", 0.0)
	p1.anim.seek(0.68 * p1.anim.get_animation("KickflipStrike").length, true)
	_update_board(p1, 1.0, true)
	p1.root.position = Vector3(-0.9, 0.05, 0); cpu.root.position = Vector3(1.6, 0, 0)
	p1.facing = 1.0; cpu.facing = -1.0; p1.root.rotation.y = _face_yaw(p1); cpu.root.rotation.y = _face_yaw(cpu)
	_update_board(p1, 1.0, true)
	for i in 30: _update_camera(0.05)
	await _save_shot("res://screenshot-thema-board.png")
	_check("nate gun mounted", cpu.weapon != null)
	p1.root.position = Vector3(-1.1, 0.05, 0); cpu.root.position = Vector3(1.0, 0, 0)
	p1.facing = 1.0; cpu.facing = -1.0; p1.root.rotation.y = _face_yaw(p1); cpu.root.rotation.y = _face_yaw(cpu)
	_play(p1, "idle"); _play(cpu, "idle")
	for i in 30: _update_camera(0.05)
	await _save_shot("res://screenshot-phase2-thema-nate.png")
	sel_p1 = "Ramon"; sel_cpu = "Gordan"; sel_arena = 6
	_start_fight()
	await get_tree().create_timer(0.4).timeout
	_check("ramon mouse+tablet dual", p1.weapons.size() == 2)
	_check("gordan gloves mounted", cpu.weapon != null)
	# arena camera framing: Eclipse pulls back, Briefing tightens
	_build_arena(8)
	_check("eclipse cam bound/fov", bound_x == 9.0 and camera.fov == 62.0 and ARENA_CAM.EclipseSky[5] == -19.0)
	for i in 30: _update_camera(0.05)
	await _save_shot("res://screenshot-phase2-eclipse.png")
	_build_arena(9)
	_check("briefing cam bound/fov", bound_x == 6.5 and camera.fov == 58.0)
	# special is per-fighter (Nate Fist Burst via family, Jeremy Cast Howl)
	_check("special names", _move_set("Jeremy").special[0] == "Cast Howl"
		and _move_set("Nate").special[0] == "Fist Burst"
		and _move_set("Thema").special[0] == "Skate Plant"
		and _move_set("Gina").special[0] == "Blade Rise")
	# --- idle/visual patch: Meshy Fighting_Idle + banner + no Label3D ---
	sel_p1 = "Ramon"; sel_cpu = "Simon"; sel_arena = 7
	_start_fight()
	await get_tree().create_timer(0.4).timeout
	_check("ramon new idle length ~3s", p1.anim.get_animation("Idle").length > 2.8)
	_check("simon anims 27", cpu.anim.get_animation_list().size() == 27)
	_check("idle_drop small", absf(float(p1.idle_drop)) < 0.30 and absf(float(cpu.idle_drop)) < 0.30)
	_check("shared drop kept", absf(float(cpu.ground_drop) - 0.52) < 0.01)
	_play(p1, "idle")
	_check("idle grounded offset", absf(float(p1.ground_target) + float(p1.idle_drop)) < 0.001)
	_play_named(p1, "Walk", 0.0)
	_check("walk clip drop offset", absf(float(p1.ground_target) + float(CLIP_DROP.Ramon.Walk)) < 0.001)
	_process(1.0)  # grounding ease settles on the target
	_check("grounding settles on target", absf(p1.model.position.y - float(p1.ground_target)) < 0.001)
	var label3d_found := false
	for n in p1.root.get_children() + cpu.root.get_children():
		if n is Label3D: label3d_found = true
	_check("no floating Label3D names", not label3d_found)
	_check("mali lighting not blown", fill_light.light_energy < 1.0 and env_res.ambient_light_energy < 1.0)
	p1_rounds = 1; round_over = false
	_end_round(true, "K.O.")
	_check("win banner RAMON WINS!", hud.banner.text == "RAMON WINS!" and hud.banner_bg.visible)
	_check("win banner sub match", hud.banner_sub.text.contains("wins the match"))
	p1_rounds = 0; cpu_rounds = 0; round_over = false; match_over = false
	_reset_round_state()
	_check("banner cleared on reset", hud.banner.text == "" and not hud.banner_bg.visible)
	# select highlight state
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4; _refresh_select()
	var sb: StyleBoxFlat = sel_p1_btns["Erica"].get_theme_stylebox("normal")
	var sb2: StyleBoxFlat = sel_p1_btns["Ramon"].get_theme_stylebox("normal")
	_check("select highlight p1", sb.bg_color.g > 0.5 and sb2.bg_color.g < 0.2)
	# screenshot: Erica vs Simon @ BurgerBell, katana combo
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4
	_start_fight()
	await get_tree().create_timer(0.4).timeout
	p1.root.position = Vector3(-1.1, 0.05, 0); cpu.root.position = Vector3(1.0, 0, 0)
	p1.facing = 1.0; cpu.facing = -1.0
	p1.root.rotation.y = _face_yaw(p1); cpu.root.rotation.y = _face_yaw(cpu)
	p1.lock = 0.0; _play(p1, "idle"); _play(cpu, "idle")
	for i in 30: _update_camera(0.05)
	await get_tree().create_timer(0.55).timeout
	_update_hud()
	var img := get_viewport().get_texture().get_image()
	if img and img.get_width() > 0:
		img.save_png("res://screenshot-port.png")
		print("PORT_TEST screenshot ", img.get_width(), "x", img.get_height())
	# --- playtest bug fixes ---
	sel_p1 = "Thema"; sel_cpu = "Nate"; sel_arena = 4; _start_fight()
	await get_tree().create_timer(0.3).timeout
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(1.2, 0, 0)
	p1.facing = 1.0; p1.lock = 0.0; p1.chain = 1; p1.chain_timer = 1.0
	_attack(p1, cpu, false)  # Grind Dash point-blank must not overshoot
	_check("grind dash no overshoot", p1.root.position.x < cpu.root.position.x)
	await get_tree().create_timer(0.45).timeout  # grind-dash strike resolves first
	p1.data = 100.0; cpu.hp = 100.0; cpu.state = "Idle"
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(1.2, 0, 0)
	_ult(p1, cpu)
	_check("ult plays animation", p1.anim.current_animation != "" and p1.lock > 0.0)
	await get_tree().create_timer(0.55).timeout
	_check("ult lands after startup", absf(cpu.hp - (100.0 - ULT_DMG * p1.dmg_mul)) < 0.01)
	cpu.state = "BlockHold"; cpu.hp = 100.0
	_apply_hit(p1, cpu, 20.0, true)
	_check("ult chip scaled + blockstun", absf(cpu.hp - (100.0 - 20.0 * p1.dmg_mul * 0.05)) < 0.01 and cpu.lock > 0.0)
	cpu.state = "Idle"; p1.data = 50.0; cpu.data = 50.0; _reset_round_state()
	_check("data resets per round", p1.data == 0.0 and cpu.data == 0.0)
	p1_rounds = 1; cpu_rounds = 1; round_over = false; match_over = false
	_end_round(true, "TIME", true)
	_check("timer tie draw no point", p1_rounds == 1 and cpu_rounds == 1 and hud.banner.text == "DRAW!")
	round_over = false; match_over = false; _reset_round_state()
	p1.state = "Attack"; cpu.lock = 0.0; cpu.data = 100.0
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(3.5, 0, 0)
	_check("ai ults at full data", _think().state == "ult")
	cpu.data = 0.0
	# defense: one pattern read per incoming attack (edge), chance grows
	cpu_brain = _new_brain()
	_check("ai defense chance grows + story ramp", _defense_chance(cpu_brain) > 0.30
		and _defense_chance({"seen_attacks": 10, "level": 2}) > _defense_chance(cpu_brain)
		and _defense_chance({"seen_attacks": 0, "level": 4}) > _defense_chance({"seen_attacks": 0, "level": 0}))
	var saw_defense := false
	for i in 40:
		p1.state = "Attack"; cpu.lock = 0.0; cpu_timer = 0.0; cpu.root.position = Vector3(1.5, 0, 0)
		cpu_brain.foe_was_attacking = false; cpu_brain.plan = ""; cpu_brain.timer = 0.0
		if _think().state in ["block", "dodge"]: saw_defense = true
	_check("ai blocks/dodges sometimes", saw_defense and cpu_brain.seen_attacks == 40)
	p1.state = "Idle"
	# special cooldown: banked DATA cannot spam waves
	p1.data = 90.0; p1.special_cd = 0.0; p1.root.position = Vector3(-3, 0.05, 0); cpu.root.position = Vector3(3, 0, 0)
	_delta_wave(p1, cpu)
	var waves_after_first := waves.size()
	_delta_wave(p1, cpu)
	_check("special cooldown gate", waves_after_first == 1 and waves.size() == 1 and p1.data == 60.0)
	for w in waves: w.area.queue_free()
	waves.clear(); p1.special_cd = 0.0; p1.data = 0.0
	# whiff punish bypasses decision timer
	cpu_brain = _new_brain(); cpu_brain.whiff_t = 0.8; cpu_brain.timer = 5.0; cpu_timer = 5.0
	p1.state = "Idle"  # was left "Attack": pattern defense pre-empted punish ~1/3 runs
	cpu.lock = 0.0; cpu.data = 0.0; cpu.root.position = Vector3(1.5, 0, 0); p1.root.position = Vector3(0, 0.05, 0)
	var punish_cmd := _think()
	_check("ai whiff punish", punish_cmd.state == "punish" and punish_cmd.attack)
	# jump-in from mid range
	cpu_brain = _new_brain(); cpu_brain.jump_cd = 0.0; cpu_brain.timer = 0.0; cpu_timer = 0.0
	cpu.root.position = Vector3(3.2, 0, 0); p1.root.position = Vector3(0, 0.05, 0)
	var saw_jump := false
	for i in 40:
		cpu_brain.timer = 0.0; cpu_timer = 0.0
		if _think().state == "jump": saw_jump = true
	_check("ai jumps sometimes", saw_jump)
	# bait just outside attack range (jump isolated off)
	cpu_brain = _new_brain(); cpu_brain.jump_cd = 99.0; cpu_brain.bait_cd = 0.0
	cpu.root.position = Vector3(3.0, 0, 0); p1.root.position = Vector3(0, 0.05, 0)
	var saw_bait := false
	for i in 40:
		cpu_brain.bait_cd = 0.0; cpu_brain.bait_t = 0.0
		if _think().state == "bait": saw_bait = true
	_check("ai baits sometimes", saw_bait)
	# dodge/jump incoming special wave
	cpu_brain = _new_brain(); cpu.lock = 0.0; cpu.root.position = Vector3(1.5, 0, 0); p1.root.position = Vector3(-3, 0.05, 0)
	var fake_area := Area3D.new(); fake_area.position = Vector3(0, 1.5, 0); add_child(fake_area)
	waves.append({"area": fake_area, "dir": 1.0, "atk": p1, "def": cpu, "life": 1.6, "dmg": 8.0, "knock": 3.0, "launch": 0.5})
	var saw_wave_defense := false
	for i in 40:
		waves[0].ai_rolled = false; cpu_brain.plan = ""; cpu_brain.timer = 0.0; cpu_timer = 0.0
		if _think().state in ["dodge", "jump", "crouch"]: saw_wave_defense = true
	_check("ai dodges specials", saw_wave_defense and cpu_brain.seen_specials == 40)
	fake_area.queue_free(); waves.clear()
	cpu_brain = _new_brain(); cpu_timer = 0.0
	_check("story ladder", STORY_LADDER.size() == 5 and STORY_LADDER[0] == "Milky")
	var menu_bgm := _bgm_stream("menu"); var arena_bgm := _bgm_stream("arena")
	_check("bgm delta glow + bought grave instrumentals loop", menu_bgm != null and arena_bgm != null
		and menu_bgm.loop and arena_bgm.loop
		and menu_bgm.get_length() > 50.0 and arena_bgm.get_length() > 120.0)
	var sfx_ok := 0
	for k in SFX_BANK:
		var st := _sfx_stream(k)
		if st != null and st.get_length() > 0.1: sfx_ok += 1
		else: print("PORT_TEST sfx missing/short ", k)
	_check("sfx bank >=100 wired files load (%d/%d)" % [sfx_ok, SFX_BANK.size()],
		SFX_BANK.size() >= 100 and sfx_ok == SFX_BANK.size())
	var fighter_sfx := 0
	for r in ROSTER:
		for kind in ["swing", "hit", "special", "ult"]:
			if (str(r[0]).to_lower() + "_" + kind) in SFX_BANK: fighter_sfx += 1
	_check("per-fighter sfx 25x4=100", fighter_sfx == 100)
	# --- speech / screen-reader ---
	spoken_log.clear(); speech_on = true
	_speak("test announcement")
	_check("speech logs announcement", last_spoken == "test announcement" and spoken_log.size() == 1)
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4; game_mode = "Versus"; mode = "select"
	_check("select summary spoken-ready", _select_summary().contains("Erica") and _select_summary().contains("Simon") and _select_summary().contains("Burger Bell"))
	sel_p1 = "Erica"; sel_cpu = "Simon"; _start_fight()
	await get_tree().create_timer(0.3).timeout
	_check("fight start spoken", last_spoken.contains("versus") and last_spoken.contains("Round"))
	_check("status readout hp/distance", _status_readout().contains("health") and _status_readout().contains("meters"))
	_toggle_speech()
	_check("speech toggle off speaks once", not speech_on and last_spoken.contains("Speech off"))
	_toggle_speech()
	_check("speech toggle on", speech_on)
	# --- animation timing fix (2026-12-28): full clips inside locks ---
	# Erica light: ~6.9 s combo clip must fit its lock at capped speed.
	p1.root.position = Vector3(-0.8, 0.05, 0); cpu.root.position = Vector3(0.6, 0, 0)
	p1.facing = 1.0; p1.lock = 0.0; p1.chain = 0; p1.chain_timer = 0.0; cpu.hp = 100.0
	_attack(p1, cpu, false)
	var atk_clip: String = p1.anim.current_animation
	var atk_len: float = p1.anim.get_animation(atk_clip).length
	_check("attack lock snappy, clip windowed at capped speed",
		p1.lock >= 0.45 and p1.lock <= 0.68 and p1.anim.speed_scale <= ANIM_SPEED_CAP + 0.01
		and p1.anim.speed_scale > 1.0
		and p1.anim.current_animation_position < atk_len)
	print("PORT_TEST anim fit ", atk_clip, " len=", atk_len, " speed=", p1.anim.speed_scale, " lock=", p1.lock)
	# repeated same clip force-restarts from frame 0
	p1.anim.seek(atk_len * 0.6, true)
	p1.lock = 0.0; p1.chain = 0; p1.chain_timer = 0.0
	_attack(p1, cpu, false)
	_check("repeated clip restarts", p1.anim.current_animation == atk_clip
		and p1.anim.current_animation_position < atk_len * 0.35)
	# hurt/dodge/jump timed fits
	cpu.state = "Idle"; cpu.hp = 100.0
	_apply_hit(p1, cpu, 5.0, false)
	_check("hurt lock snappy", cpu.lock >= 0.35 and cpu.lock <= 0.60
		and cpu.anim.speed_scale <= ANIM_SPEED_CAP + 0.01)
	var dodge_lock := _play(cpu, "dodge", 0.07, 0.55, true)
	_check("dodge lock snappy", dodge_lock >= 0.5 and dodge_lock <= 0.6
		and cpu.anim.speed_scale <= ANIM_SPEED_CAP + 0.01)
	var jump_lock := _play(cpu, "jump", 0.07, 0.68, true)
	_check("jump clip timed to air time", jump_lock <= 0.7
		and cpu.anim.speed_scale <= ANIM_SPEED_CAP + 0.01)
	# walk/run speed-matched to move speed (no 1x foot slide)
	_play(cpu, "walk", 0.12, 0.0, false, WALK_SPEED)
	_check("walk speed matched", is_equal_approx(cpu.anim.speed_scale, _loco_speed(cpu, "walk", WALK_SPEED)))
	_play(cpu, "run", 0.12, 0.0, false, RUN_SPEED)
	_check("run speed matched", is_equal_approx(cpu.anim.speed_scale, _loco_speed(cpu, "run", RUN_SPEED)))
	# grounding eases instead of popping
	_play(cpu, "idle", 0.12, 0.0, true)
	cpu.ground_cur = float(cpu.ground_target) + 0.8
	cpu.model.position.y = cpu.ground_cur
	_process(0.016)
	_check("grounding eases, no pop", cpu.model.position.y < float(cpu.ground_target) + 0.8
		and cpu.model.position.y > float(cpu.ground_target) + 0.3)
	_process(1.0)
	_check("grounding settles after ease", absf(cpu.model.position.y - float(cpu.ground_target)) < 0.001)
	# web preload limited to the selected matchup, not all 25 fighters
	_claim_preloads(); _preload_matchup()
	_check("preload matchup only (%d paths)" % _preload_requested.size(),
		_preload_requested.size() <= 5
		and not _preload_requested.has(_fighter_path("Jeremy")))
	# stale _strike across a fight restart must not touch freed fighters
	p1.lock = 0.0; cpu.hp = 100.0
	_strike(p1, cpu, _move_set(p1.id).chain[0], false)
	_start_fight()  # frees both fighters mid-strike (old segfault)
	await get_tree().create_timer(0.4).timeout
	_check("stale strike guarded, new fight clean", mode == "fight" and cpu.hp == cpu.max_hp)
	# winner plays a win pose instead of freezing
	p1_rounds = 1; cpu_rounds = 0; round_over = false; match_over = false
	_end_round(true, "K.O.")
	_check("winner win pose plays", p1.state == "Win" and p1.anim.current_animation != ""
		and p1.anim.speed_scale > 0.0)
	# --- 2026-12-28 playtest fix regressions ---
	# pause freezes timer/locks and blocks touch attacks
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4; game_mode = "Versus"
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	timer_left = 50.0; p1.lock = 0.5; cpu.hp = cpu.max_hp
	_toggle_pause()
	var frozen_timer := timer_left
	for i in 12: await get_tree().process_frame
	_touch("light", true)
	_check("pause freezes timer + touch attack blocked",
		paused_game and get_tree().paused and timer_left == frozen_timer
		and cpu.hp == cpu.max_hp and hud.center.text.begins_with("PAUSED"))
	_toggle_pause()
	_check("unpause resumes", not paused_game and not get_tree().paused)
	# touch set complete + usable size + block holds
	_check("touch buttons full set sized", hud.touch_btns.size() == 18
		and hud.touch_btns.light.size.x == 96 and hud.touch_btns.ult.size.y == 72  # round 12: 88x62 was 55x39 CSS px
		and hud.touch_btns.light.modulate.a > 0.9
		and (hud.touch_btns.light.get_theme_stylebox("normal") as StyleBoxFlat).bg_color.a > 0.28  # round 14: more translucent, fighters read through
		and (hud.touch_btns.light.get_theme_stylebox("normal") as StyleBoxFlat).bg_color.a < 0.45
		and hud.touch_btns.light.get_theme_color("font_color") == Color.WHITE
		and hud.touch_btns.has("back") and hud.touch_btns.has("mute")
		and hud.touch_btns.has("throw") and hud.has("next_btn")
		and hud.has("rematch_btn") and hud.has("select_btn"))
	p1.lock = 0.0
	_touch("block", true)
	_check("touch block holds", p1.state == "BlockHold" and touch_held.get("block", false))
	_touch("block", false)
	_check("touch block releases", p1.state == "Idle")
	# input flush drops queued keys
	queued_keys[KEY_J] = true; queued_keys[KEY_ESCAPE] = true
	_flush_input()
	_check("input flush clears queue", queued_keys.is_empty() and buffered_action == "")
	# story ladder resets after clear
	story_stage = 4; story_cleared = true
	_set_game_mode("Versus"); _set_game_mode("Story")
	_check("story resets to Milky after clear", story_stage == 0 and sel_cpu == "Milky")
	_set_game_mode("Versus")
	# AI chain continuation inside cancel window despite decision timer
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(1.8, 0, 0)
	p1.state = "Idle"; cpu.chain = 2; cpu.chain_timer = 0.5; cpu.lock = 0.0
	cpu.data = 0.0; cpu_brain = _new_brain(); cpu_brain.timer = 5.0; cpu_timer = 5.0
	var saw_chain := false
	for i in 30:
		cpu.chain = 2; cpu.chain_timer = 0.5; cpu_brain.plan = ""
		if _think().state == "chain": saw_chain = true
	_check("ai continues chain in window", saw_chain)
	# AI block plan executes immediately (not gated by decision timer)
	cpu.chain = 0; cpu.chain_timer = 0.0
	cpu_brain = _new_brain(); cpu_brain.plan = "block"; cpu_brain.plan_t = 0.45
	cpu_brain.timer = 5.0; cpu_timer = 5.0
	_check("ai block plan immediate", _think().state == "block")
	# ult facing + partial refund
	p1.data = 100.0; p1.facing = -1.0
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(1.5, 0, 0)
	cpu.hp = cpu.max_hp; p1.lock = 0.0
	_ult(p1, cpu)
	await get_tree().create_timer(0.55).timeout
	_check("ult whiff facing away refunds half", cpu.hp == cpu.max_hp and p1.data == 25.0)
	p1.facing = 1.0
	# blocked hits do not count combo
	combo = 0; cpu.state = "BlockHold"; cpu.hp = cpu.max_hp
	_apply_hit(p1, cpu, 6.0, false)
	_check("blocked hit no combo count", combo == 0)
	cpu.state = "Idle"
	# double KO = draw, no point
	p1_rounds = 0; cpu_rounds = 0; round_over = false; match_over = false
	p1.hp = 1.0; cpu.hp = 1.0
	_apply_hit(p1, cpu, 5.0, false)
	_apply_hit(cpu, p1, 5.0, false)
	_check("double KO draw no point", hud.banner.text == "DRAW!"
		and p1_rounds == 0 and cpu_rounds == 0)
	round_over = false; match_over = false; _reset_round_state()
	# draw replays same round number
	round_num = 2; _start_round(true)
	_check("draw replay keeps round number", round_num == 2)
	# wave does not persist across reset
	p1.data = 40.0; p1.special_cd = 0.0
	_delta_wave(p1, cpu)
	_reset_round_state()
	_check("wave cleared on round reset", waves.is_empty())
	# pushbox separates overlap
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(0.2, 0, 0)
	_physics_process(0.016)
	_check("pushbox separates fighters",
		absf(cpu.root.position.x - p1.root.position.x) >= 0.8)
	# per-fighter stat variation
	_check("fighter stats vary", _stats("Simon")[0] > _stats("Erica")[0]
		and _stats("Oscur")[1] > _stats("MaliceKing")[1]
		and _stats("Pink")[3] > _stats("Gina")[3])
	# heavy/special/ult use distinct clips
	_check("heavy special ult clips distinct",
		_clip_for({"id": "Jeremy"}, 4, ["x"]) != _clip_for({"id": "Jeremy"}, 3, ["x"])
		and _clip_for({"id": "Jeremy"}, 3, ["x"]) != _clip_for({"id": "Jeremy"}, 5, ["x"]))
	# grounding: MaliceKing walk no longer sinks by shared drop
	sel_p1 = "MaliceKing"; sel_cpu = "Gina"; _start_fight()
	await get_tree().create_timer(0.3).timeout
	_play_named(p1, "Walk", 0.0)
	_check("maliceking walk grounded by clip drop",
		absf(float(p1.ground_target) + float(CLIP_DROP.MaliceKing.Walk)) < 0.001
		and absf(float(p1.ground_target)) < 0.25)
	_check("gina gladius mounted", cpu.weapon != null)
	# speech throttle coalesces non-assertive lines
	test_mode = false; speech_on = true  # round 15: was speech_on=false, which encoded the silent-log bug
	last_speech_at = Time.get_ticks_msec() / 1000.0
	pending_speech = ""
	_speak("throttled line")
	_check("speech throttle coalesces", pending_speech == "throttled line")
	pending_speech = ""; speech_on = true; test_mode = true
	# --- 2026-12-28 second playtest regressions ---
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4; game_mode = "Versus"
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	# AI special gate: below cost must not choose special (stall bug)
	cpu_brain = _new_brain(2); cpu.data = 25.0; cpu.special_cd = 0.0; cpu.lock = 0.0
	cpu.root.position = Vector3(3.5, 0, 0); p1.root.position = Vector3(0, 0.05, 0)
	p1.state = "Idle"; cpu.chain = 0; cpu.chain_timer = 0.0
	var saw_special_35 := false
	for i in 30:
		cpu_brain.plan = ""; cpu_brain.bait_t = 0.0; cpu_brain.jump_cd = 99.0
		if _think().state == "special": saw_special_35 = true
	_check("ai no special stall at 25 data", not saw_special_35)
	cpu.data = 60.0
	var saw_special_60 := false
	for i in 40:
		cpu_brain.plan = ""; cpu_brain.bait_t = 0.0; cpu_brain.jump_cd = 99.0
		if _think().state == "special": saw_special_60 = true
	_check("ai specials at 60 data", saw_special_60)
	cpu.data = 0.0
	# chip cannot KO
	cpu.state = "BlockHold"; cpu.hp = 1.0
	_apply_hit(p1, cpu, 20.0, true)
	_check("chip cannot KO", cpu.hp == 1.0 and not round_over)
	cpu.state = "Idle"; cpu.hp = cpu.max_hp
	# crouch ducks wave, throw beats block
	cpu.state = "Crouch"; _set_crouch(cpu, true); cpu.hp = cpu.max_hp
	_apply_hit(p1, cpu, 8.0, false, 3.0, 0.5, "wave")
	_check("crouch ducks wave", cpu.hp == cpu.max_hp)
	_set_crouch(cpu, false); cpu.state = "BlockHold"
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(1.2, 0, 0)
	p1.lock = 0.0; p1.facing = 1.0
	_throw(p1, cpu)
	_check("throw has startup (not instant)", cpu.hp == cpu.max_hp)
	await get_tree().create_timer(0.4).timeout
	_check("throw beats block", cpu.hp < cpu.max_hp)
	cpu.state = "Idle"
	# combo counter counts CPU too
	combo = 0; combo_side = ""; cpu.hp = cpu.max_hp; p1.hp = p1.max_hp
	_apply_hit(cpu, p1, 5.0, false); _apply_hit(cpu, p1, 5.0, false)
	_check("cpu combo counted", combo == 2 and hud.combo.text == "2 HITS")
	combo = 0; combo_side = ""; hud.combo.text = ""
	# touch auto-hide toggle
	_set_touch_visible(false)
	var touch_hidden: bool = not hud.touch_btns.light.visible
	_set_touch_visible(true)
	_check("touch auto-hide toggle", touch_hidden and hud.touch_btns.light.visible)
	_set_touch_visible(false)
	# portraits for all 25 + Simon standing idle + guard poses
	var portraits := 0
	for r in ROSTER:
		if ResourceLoader.exists(_portrait_path(r[0])): portraits += 1
	_check("portraits 25", portraits == 25)
	_check("simon idle is standing guard", _anim_map("Simon").idle == "Block" and cpu.anim.get_animation("Block").loop_mode == Animation.LOOP_PINGPONG)
	_check("block guard poses not idle", _anim_map("MaliceKing").block != "Idle"
		and _anim_map("EricaCombat").block != "Idle"
		and _anim_map("ThemaBase").block != "Idle")
	# story label dynamic
	story_stage = 2; _refresh_select()
	_check("story label dynamic rival", sel_story_btn.text.contains("Damon"))
	story_stage = 0; _refresh_select()
	_check("story label back to Milky", sel_story_btn.text.contains("Milky"))
	# round intro holds then fights (non-test path exercised directly)
	test_mode = false; demo_mode = false
	_begin_intro()
	var intro_held: bool = intro_t > 0.0 and hud.center.text.begins_with("ROUND")
	intro_t = 0.01
	_physics_process(0.02)
	_check("round intro then FIGHT", intro_held and hud.center.text == "FIGHT!")
	test_mode = true
	# dodge equal for player and CPU
	p1.facing = 1.0; cpu.facing = -1.0
	_dodge(p1); var p1_dodge_vx: float = p1.dodge_vx
	_dodge(cpu)
	_check("dodge equal both sides", absf(p1_dodge_vx) == absf(cpu.dodge_vx) and p1.lock == cpu.lock)
	# HP scale: rounds last longer
	_check("hp scaled for 45-75s matches", p1.max_hp > 115.0 and p1.max_hp < 135.0 and cpu.max_hp < 150.0)
	# --- round-3 regressions ---
	_check("data economy tuned", DATA_GAIN_LIGHT <= 4.0 and SPECIAL_COST == 30.0 and DATA_TRICKLE < 0.3)
	_check("erica face yaw toward camera", _face_yaw({"id": "Erica", "facing": 1.0}) < -1.2
		and _face_yaw({"id": "Erica", "facing": -1.0}) > PI + 1.2)
	var saved_mode := game_mode; game_mode = "Story"; story_stage = 2
	_check("damon brain level 1", _ai_level("cpu") == 1)
	story_stage = 4
	_check("maliceking brain level 3", _ai_level("cpu") == 3)
	story_stage = 0
	_check("story brain ramp 0,1,1,2,3", _ai_level("cpu") == 0)
	game_mode = saved_mode; story_stage = 0
	# guard break: 6 blocked lights stagger the blocker
	cpu.state = "BlockHold"; cpu.hp = cpu.max_hp; cpu.guard_strain = 0.0; p1.data = 0.0
	for i in 6: _apply_hit(p1, cpu, 5.0, false)
	_check("guard break after 6 blocks", cpu.state == "Hurt" and cpu.guard_strain == 0.0)
	_check("blocked hits farm quarter data", p1.data < 6.0 * DATA_GAIN_LIGHT * 0.5)
	cpu.state = "Idle"; cpu.hp = cpu.max_hp
	# facing reset at round start
	p1.facing = -1.0; cpu.facing = 1.0; round_over = false; match_over = false
	_start_round()
	_check("facing reset round start", p1.facing == 1.0 and cpu.facing == -1.0)
	# --- round-4 playtest regressions ---
	_check("ult damage buffed", ULT_DMG >= 28.0)
	var erica_chain := 0.0
	for step in _move_set("Erica").chain: erica_chain += float(step[1])
	_check("erica chain competitive (%.1f)" % erica_chain, erica_chain >= 26.0)
	_check("ape scales differentiated", _fighter_scale("Mobius") > _fighter_scale("Simon")
		and _fighter_scale("Simon") > 1.85 and 1.35 * _fighter_scale("Milky") < 1.83 * _fighter_scale("Simon"))  # display heights: Mobius > Simon ~6ft > Milky
	_check("oscur scaled up", _fighter_scale("Oscur") >= 2.2)
	_check("maliceking idle stands", _anim_map("MaliceKing").idle == "Hit1")
	_check("select targets enlarged", sel_p1_btns["Erica"].size.y >= 38
		and sel_arena_btns[0].size.y >= 36)
	_check("sfx pool enlarged", SFX_POOL_SIZE >= 32)
	_check("legacy sfx in bank", "block" in SFX_BANK and "hit_light" in SFX_BANK
		and "hit_heavy" in SFX_BANK and "special" in SFX_BANK)
	# crouch takes less damage and ducks lower
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4; game_mode = "Versus"
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	cpu.state = "Crouch"; _set_crouch(cpu, true); cpu.hp = cpu.max_hp
	_apply_hit(p1, cpu, 10.0, false)
	_check("crouch reduces damage", cpu.max_hp - cpu.hp < 10.0 * float(p1.dmg_mul))
	_set_crouch(cpu, true)
	_check("crouch ducks lower", cpu.model.scale.y < float(cpu.base_scale) * 0.7)
	_set_crouch(cpu, false); cpu.state = "Idle"; cpu.hp = cpu.max_hp
	# ult whiffs behind / high above
	p1.data = 100.0; p1.lock = 0.0; p1.facing = 1.0
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(-2.0, 0, 0)
	_ult(p1, cpu)
	await get_tree().create_timer(0.6).timeout
	_check("ult whiffs behind", cpu.hp == cpu.max_hp and p1.data == 25.0)
	p1.data = 100.0; cpu.root.position = Vector3(2.0, 2.6, 0)
	_ult(p1, cpu)
	await get_tree().create_timer(0.6).timeout
	_check("ult whiffs far above", cpu.hp == cpu.max_hp)
	cpu.root.position = Vector3(2.0, 0, 0)
	# throw whiffs from the air
	p1.lock = 0.0; p1.root.position = Vector3(0, 1.8, 0); cpu.root.position = Vector3(1.2, 0, 0)
	_throw(p1, cpu)
	await get_tree().create_timer(0.5).timeout
	_check("throw whiffs airborne", cpu.hp == cpu.max_hp)
	p1.root.position = Vector3(0, 0.05, 0)
	# buffer outlives the swing; mid-air jump tap does not queue
	p1.lock = 0.6; buffered_action = ""
	_buffer("light")
	_check("buffer outlives lock", buffered_until - Time.get_ticks_msec() / 1000.0 > 0.6)
	buffered_action = ""; p1.lock = 0.0
	p1.root.position.y = 1.5
	_touch("jump", true)
	_check("mid-air jump tap not buffered", buffered_action == "")
	p1.root.position.y = 0.05
	# mute works in 2P
	two_player = true; bgm_muted = false
	_toggle_mute()
	_check("mute works in 2p", bgm_muted)
	_toggle_mute(); two_player = false
	_check("unmute works", not bgm_muted)
	# status speech plain whole numbers
	_check("status plain numbers", _status_readout().contains(" health, ") and not _status_readout().contains(".5"))
	# arena dressing present
	_build_arena(4)
	_check("burger dressing solid", arena_root.get_child_count() > 8)
	_build_arena(3)
	_check("warehouse dressing solid", arena_root.get_child_count() > 8)
	# Round 13: Chronos GLB repaired offline (panel shells removed);
	# in game he must load with his full clip set, no runtime filter.
	sel_p1 = "Chronos"; sel_cpu = "Oscur"; _start_fight()
	await get_tree().create_timer(0.3).timeout
	_check("chronos repaired mesh + clips load", p1.anim.has_animation("Idle")
		and p1.anim.has_animation("TimeStopSlam") and _mesh_tri_count(p1) > 30000
		and _mesh_tri_count(p1) < 46000)  # 44,528 after panel removal (was 50,000)
	# back / restart / advance meta paths
	_back_to_select()
	_check("back to select works", mode == "select" and select_layer.visible)
	sel_p1 = "Erica"; sel_cpu = "Simon"; _start_fight()
	await get_tree().create_timer(0.3).timeout
	p1_rounds = 2; match_over = true; round_over = true
	_advance_match()
	_check("advance rematches in versus", not match_over and p1_rounds == 0)
	# --- round-5 playtest regressions ---
	_build_arena(4)
	var burger_glb_present := false
	var menu_labels := 0
	var contact_shadows := 0
	for c in arena_root.get_children():
		# A loaded arena GLB is a plain Node3D instance with mesh children;
		# procedural dressing is MeshInstance3D/Label3D only.
		if not c.is_queued_for_deletion() and c is Node3D and not (c is MeshInstance3D) and not (c is Label3D) and not (c is StaticBody3D): burger_glb_present = true
		if c.has_meta("dress_label"): menu_labels += 1
		if c.has_meta("contact_shadow"): contact_shadows += 1
	_check("burger glb not loaded/shipped", not burger_glb_present)
	_check("burger menu boards labelled", menu_labels >= 12)
	_check("burger contact shadows", contact_shadows >= 6)
	_check("burger facade solid", arena_root.get_child_count() > 40)
	_check("rounds pill above roofline", hud.rounds.position.y < 100.0)
	var sel_bg_opaque := false
	var hint_fits := false
	for c in select_layer.get_children():
		if c.has_meta("select_bg"): sel_bg_opaque = (c as ColorRect).color.a >= 0.999
		if c.has_meta("select_hint"): hint_fits = c.position.y + c.size.y <= 720.0
	_check("select bg opaque", sel_bg_opaque)
	_check("select hint fits", hint_fits)
	var floor_front := 0.0
	for c in arena_root.get_children():
		if c.has_meta("floor_front_z"): floor_front = float(c.get_meta("floor_front_z"))
	_check("floor past frame bottom", floor_front >= 6.0)
	_check("help fits 720p", hud.help.position.y + hud.help.size.y <= 720.0
		and hud.help.text.split("\n")[1].length() < 110)
	sel_p1 = "Gina"; sel_cpu = "Thema"; sel_arena = 4; game_mode = "Versus"
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	_check("gina gladius short", float(p1.get("gladius_world_len", 9.0)) < 0.70)
	# Round 6: skin baked into textures; no whole-model tint on Gina/Thema
	# (gi stays white, Thema face/arms stay brown, armor stays gold).
	var skin_shader := 0
	for f2 in [p1, cpu]:
		var stack2: Array = [f2.model]
		while not stack2.is_empty():
			var n2: Node = stack2.pop_back()
			for c2 in n2.get_children(): stack2.append(c2)
			if n2 is MeshInstance3D and (n2 as MeshInstance3D).mesh and (n2 as MeshInstance3D).mesh.surface_get_material(0) is ShaderMaterial:
				skin_shader += 1
	_check("gina/thema bone-skin shader", skin_shader >= 2)
	_check("fighter blob shadows", is_instance_valid(p1.get("blob_shadow")) and is_instance_valid(cpu.get("blob_shadow")))
	_back_to_select()
	_check("select summary names fighters and arena", mode == "select" and select_info.text.contains("vs") and select_info.text.contains("@"))
	# --- round-7 regressions ---
	_build_arena(4)
	var ring_found := false
	var planters := 0
	for c in arena_root.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is TorusMesh: ring_found = true
		if c is MeshInstance3D and absf(c.position.x) > 7.0 and c.position.z > 2.0: planters += 1
	_check("centre ring not mustard disc", ring_found)
	_check("foreground planters in frame", planters >= 2)
	_check("blob shadow radial shader", p1.get("blob_shadow") != null and (p1.blob_shadow as MeshInstance3D).mesh is QuadMesh)
	_check("skin shader metallic/normal/alpha uniforms", SKIN_SHADER.contains("metallic_v") and SKIN_SHADER.contains("NORMAL_MAP") and SKIN_SHADER.contains("ALPHA"))
	_check("p2 gamepad device 1 wired", _joy_pressed(JOY_BUTTON_X, 1) == false)  # no pad in test: edge state only, no crash
	# --- round-8 regressions ---
	_build_arena(4)
	var planter_occludes := false
	var planter_count := 0
	for c in arena_root.get_children():
		if c is MeshInstance3D and c.has_meta("planter"):
			planter_count += 1
			var pm := (c as MeshInstance3D).mesh as BoxMesh
			# Camera-side (z>0) prop whose x-span enters the fight lane
			# and whose top is above ankle height hides a backed-up fighter.
			if c.position.z > 0.0 and absf(c.position.x) - pm.size.x * 0.5 < bound_x \
					and c.position.y + pm.size.y * 0.5 > 0.30:
				planter_occludes = true
	_check("planters present, none occlude fight lane", planter_count >= 4 and not planter_occludes)
	_check("skin shader full PBR", SKIN_SHADER.contains("EMISSION") and SKIN_SHADER.contains("metallic_tex")
		and SKIN_SHADER.contains("roughness_tex") and SKIN_SHADER.contains("AO =")
		and SKIN_SHADER.contains("uv1_scale_v") and SKIN_SHADER.contains("smoothstep(skin_mode == 3 ? 0.60 : 0.30, 0.85, skin_w)"))  # round 13 blend
	_check("thema gold armor gate", SKIN_SHADER.contains("col.b > col.r * 0.48") and SKIN_SHADER.contains("metallic < 0.35"))
	# Boneless / no-bone-array surface keeps original material (no white
	# recolor); no-surface mesh is skipped without crashing.
	var probe := MeshInstance3D.new()
	var quad := QuadMesh.new()
	var qmat := StandardMaterial3D.new()
	qmat.albedo_texture = PlaceholderTexture2D.new()
	quad.material = qmat
	probe.mesh = quad
	var empty_mi := MeshInstance3D.new()
	empty_mi.mesh = ArrayMesh.new()
	var probe_root := Node3D.new()
	probe_root.add_child(probe); probe_root.add_child(empty_mi)
	add_child(probe_root)
	_apply_skin_shader({"id": "Erica", "model": probe_root})
	_check("boneless white surface not recoloured", probe.mesh.surface_get_material(0) == qmat)
	probe_root.free()
	# Blob shadow shrinks + fades with jump height, floor-locked.
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4; game_mode = "Versus"
	_start_fight()
	await get_tree().create_timer(0.2).timeout
	p1.root.position.y = 0.0; _process(0.016)
	var blob_ground_scale: float = (p1.blob_shadow as MeshInstance3D).scale.x
	var blob_ground_alpha: float = (p1.blob_mat as ShaderMaterial).get_shader_parameter("alpha_v")
	p1.root.position.y = 1.4; _process(0.016)
	var blob_air: MeshInstance3D = p1.blob_shadow
	_check("blob shadow jump shrink/fade/floor", blob_air.scale.x < blob_ground_scale * 0.75
		and float((p1.blob_mat as ShaderMaterial).get_shader_parameter("alpha_v")) < blob_ground_alpha * 0.6
		and absf(blob_air.global_position.y - 0.03) < 0.01)
	p1.root.position.y = 0.0
	# --- round-9 pixel behavior (not node-valid): blob shadow actually
	# darkens floor pixels, centre ring is hollow (rim painted, centre
	# floor), portraits lit warm/readable. Reversed smoothstep made the
	# blob alpha 0 on Mesa while every node check passed.
	p1.root.position = Vector3(-2.4, 0, 0); cpu.root.position = Vector3(2.4, 0, 0)
	p1.facing = 1.0; cpu.facing = -1.0
	for i in 30: _update_camera(0.05)
	await get_tree().create_timer(0.35).timeout
	for i in 3: await get_tree().process_frame
	var shot := get_viewport().get_texture().get_image()
	# No silent pixel skip: an empty frame (headless dummy driver)
	# fails loud instead of the pixel checks passing by absence.
	_check("pixel frame actually rendered", shot != null and shot.get_width() > 100)
	var floor_lum := _lum_at(shot, Vector3(-3.7, 0, 0.75))
	var blob_lum := (_lum_at(shot, Vector3(-2.18, 0, 0.18)) + _lum_at(shot, Vector3(-2.62, 0, 0.18))) * 0.5
	var ring_centre := _lum_at(shot, Vector3(0, 0, -0.1))
	var ring_rim := _lum_at(shot, Vector3(0.85, 0.02, -0.1))
	print("PORT pixel floor=", floor_lum, " blob=", blob_lum, " ring_centre=", ring_centre, " ring_rim=", ring_rim)
	_check("blob shadow darkens floor pixels", blob_lum < floor_lum * 0.92)
	_check("centre ring hollow: rim painted, centre floor", ring_rim > ring_centre + 0.07 and absf(ring_centre - floor_lum) < 0.09)
	var erica_img: Image = (load(_portrait_path("Erica")) as Texture2D).get_image()
	var milky_img: Image = (load(_portrait_path("Milky")) as Texture2D).get_image()
	erica_img.resize(32, 32); milky_img.resize(32, 32)
	var e_sum := Vector3.ZERO; var m_lum := 0.0
	for yy in 32:
		for xx in 32:
			var ec := erica_img.get_pixel(xx, yy); e_sum += Vector3(ec.r, ec.g, ec.b)
			var mc := milky_img.get_pixel(xx, yy); m_lum += 0.2126 * mc.r + 0.7152 * mc.g + 0.0722 * mc.b
	m_lum /= 1024.0
	print("PORT portrait erica_rgb=", e_sum / 1024.0, " milky_lum=", m_lum)
	# Round 11: Erica's pure-black portrait lifted to a charcoal-green
	# studio backdrop (flood-to-light ate her hair — same near-black;
	# verified by eye and reverted). Warm modulate kept for skin.
	_check("erica portrait lifted studio bg + warm modulate", e_sum.x / 1024.0 > 0.28 and _portrait_modulate("Erica").r > 1.1 and _portrait_modulate("Erica").b < 1.0)
	_check("milky portrait readable, not black + modulate", m_lum > 0.30 and _portrait_modulate("Milky").r > 1.15)
	# Portrait consistency: every roster portrait in one luminance
	# band on the shared panel (no black/scene outliers).
	var portrait_band := true
	for r in ROSTER:
		var pimg: Image = (load(_portrait_path(r[0])) as Texture2D).get_image()
		pimg.resize(16, 16)
		var pl := 0.0
		for yy in 16:
			for xx in 16:
				var pc := pimg.get_pixel(xx, yy)
				pl += 0.2126 * pc.r + 0.7152 * pc.g + 0.0722 * pc.b
		pl /= 256.0
		if pl < 0.32 or pl > 0.92:
			portrait_band = false
			print("PORT portrait outlier ", r[0], " lum=", pl)
	_check("portraits one luminance band (25)", portrait_band)
	# Edge snapshot: repeated reads in one frame agree (no refire), and
	# flush clears any pending edge.
	# Round 13: was x == x (tautology). Real check: a queued key edge
	# fires exactly once, then the snapshot consumes it.
	queued_keys[KEY_J] = true
	input_polled_frame = -1  # force a fresh snapshot (next physics frame)
	var edge_first := _pressed(KEY_J)
	input_polled_frame = -1  # following frame: edge must be consumed
	var edge_second := _pressed(KEY_J)
	_check("key edge fires once, snapshot consumes", edge_first and not edge_second)
	_flush_input()
	_check("flush clears edges", not _joy_pressed(JOY_BUTTON_A) and not _pressed(KEY_ENTER))
	# --- round-10 regressions ---
	# Persistence round-trip on a scratch path (never the player's save):
	# story/settings/mute/speech/touch/2P all survive, tamper is clamped.
	var keep := [game_mode, sel_p1, sel_cpu, sel_arena, two_player, story_stage,
		story_cleared, bgm_muted, speech_on, touch_manual]
	game_mode = "Story"; sel_p1 = "Jeremy"; sel_arena = 2; two_player = true
	story_stage = 3; story_cleared = false; bgm_muted = true; speech_on = false; touch_manual = true
	_save_settings("user://dd-test-settings.cfg")
	game_mode = "Versus"; sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4
	two_player = false; story_stage = 0; bgm_muted = false; speech_on = true; touch_manual = false
	var loaded_ok := _load_settings("user://dd-test-settings.cfg")
	_check("persistence story/settings round-trip", loaded_ok and game_mode == "Story"
		and sel_p1 == "Jeremy" and sel_cpu == "Nefarious" and sel_arena == 2
		and two_player and story_stage == 3 and bgm_muted and not speech_on and touch_manual)
	var bad := ConfigFile.new()
	bad.set_value("game", "mode", "Bogus"); bad.set_value("game", "sel_p1", "Nobody")
	bad.set_value("game", "sel_arena", 999); bad.set_value("story", "stage", -5)
	bad.set_value("settings", "speech_on", "yes")
	bad.save("user://dd-test-settings.cfg")
	_load_settings("user://dd-test-settings.cfg")
	_check("persistence tamper clamped/ignored", game_mode == "Story" and sel_p1 == "Jeremy"
		and sel_arena == ARENAS.size() - 1 and story_stage == 0 and not speech_on)
	DirAccess.remove_absolute("user://dd-test-settings.cfg")
	game_mode = keep[0]; sel_p1 = keep[1]; sel_cpu = keep[2]; sel_arena = keep[3]
	two_player = keep[4]; story_stage = keep[5]; story_cleared = keep[6]
	bgm_muted = keep[7]; speech_on = keep[8]; touch_manual = keep[9]
	_check("simon ~6ft gorilla no staff", _roster_entry("Simon")[2] >= 1.80
		and _roster_entry("Simon")[2] <= 1.86 and _roster_entry("Simon")[3] == ""
		and _fighter_scale("Simon") < 1.95)
	_check("jeremy boombox hand-sized", float(WEAPON_FIT["JeremyBoombox"][1]) <= 0.80)
	# --- round-12 regressions (canon Dec 29) ---
	_check("cronos 8ft humanoid", _roster_entry("Chronos")[2] >= 2.40
		and 1.88 * _fighter_scale("Chronos") > 4.2)
	# Round 13: was _check(..., true) — a tautology. Real check:
	# Gina's material carries skin_mode 3 (black gi), GinaPurple's
	# carries mode 0 (purple data gi untouched by the gi rule).
	sel_p1 = "Gina"; sel_cpu = "GinaPurple"; _start_fight()
	await get_tree().create_timer(0.2).timeout
	_check("gina black gi shader mode, purple untouched",
		_skin_mode_of(p1) == 3 and _skin_mode_of(cpu) == 0)
	_set_touch_visible(true)
	var tb_left: Button = hud.touch_btns["left"]
	_check("touch targets >=96x72", tb_left.size.x >= 96 and tb_left.size.y >= 72)
	_touch_point(0, tb_left.position + tb_left.size * 0.5, true)
	var tb_light: Button = hud.touch_btns["light"]
	_touch_point(1, tb_light.position + tb_light.size * 0.5, true)
	_check("multitouch move+attack both held", touch_held.get("left", false) and _touch_points.get(1, "") == "light")
	_touch_point(0, tb_left.position + tb_left.size * 0.5, false)
	_touch_point(1, tb_light.position + tb_light.size * 0.5, false)
	_check("multitouch release clears", _touch_points.is_empty())
	_set_touch_visible(false)
	var roster_fit := sel_p1_btns.size() == 25 and sel_cpu_btns.size() == 25
	for b3 in sel_p1_btns.values() + sel_cpu_btns.values():
		if b3.position.x < 0 or b3.position.y < 0 or b3.position.x + b3.size.x > 1280 \
				or b3.position.y + b3.size.y > 720: roster_fit = false
	_check("roster 25 select buttons all on screen", roster_fit)
	_build_arena(2)  # OakTreePark
	var oak_path := false; var bench_legs := 0
	for c2 in arena_root.get_children():
		if c2.has_meta("oak_path"): oak_path = true
		if c2.has_meta("oak_bench_leg"): bench_legs += 1
	_check("oak seam path + bench legs", oak_path and bench_legs >= 12)
	# Touch speech/help live at match end; hiding clears stuck holds.
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4; game_mode = "Versus"
	_start_fight()
	await get_tree().create_timer(0.2).timeout
	round_over = true; match_over = true; speech_on = true
	_touch("speech", true)
	_check("touch speech works at match end", not speech_on)
	_touch("speech", true)
	touch_held["left"] = true
	_set_touch_visible(false)
	_check("touch hide clears stuck holds", touch_held.is_empty() and speech_on)
	# --- round-11 regressions ---
	# Duplicate REMATCH: versus match end shows REMATCH + SELECT only.
	_update_hud()
	_check("no duplicate REMATCH at versus match end", match_over
		and hud.rematch_btn.visible and hud.select_btn.visible
		and not hud.next_btn.visible and hud.next_btn.text == "NEXT RIVAL")
	# Touch crowd: fight cluster hides at match end, utility stays.
	_set_touch_visible(true)
	_check("touch fight cluster hides at match end",
		not hud.touch_btns.light.visible and not hud.touch_btns.left.visible
		and not hud.touch_btns.restart.visible and not hud.touch_btns.pause.visible
		and hud.touch_btns.speech.visible and hud.touch_btns.back.visible)
	match_over = false; round_over = false
	_update_hud()
	_check("touch cluster returns next round + buttons hide",
		hud.touch_btns.light.visible and not hud.rematch_btn.visible)
	_set_touch_visible(false)
	# --- round-13 regressions ---
	_check("malice cavern canon name, id stable",
		ARENAS[7][0] == "MaliCavern" and ARENAS[7][1] == "Malice Cavern"
		and not _select_summary().contains("Mali Cavern"))
	_set_touch_visible(true)
	var tb_bg: StyleBoxFlat = hud.touch_btns["left"].get_theme_stylebox("normal")
	_check("touch translucent, targets kept", tb_bg.bg_color.a < 0.60
		and hud.touch_btns["left"].size.x >= 96 and hud.touch_btns["left"].size.y >= 72
		and hud.touch_btns["back"].position.y >= 130)
	_set_touch_visible(false)
	_build_arena(4)  # BurgerBell menu boards: every label inside board y-range
	await get_tree().process_frame; await get_tree().process_frame  # flush queue_free'd old arena
	var menu_ok := true; var menu_n := 0
	for c3 in arena_root.get_children():
		if c3 is Label3D and str(c3.get_meta("dress_label", "")) != "":
			menu_n += 1
			if c3.position.y < 2.56 or c3.position.y > 3.20: menu_ok = false  # round 14 raised stack
	_check("burger menu labels inside boards", menu_ok and menu_n == 12)
	# --- round-14 regressions ---
	_check("gina/jeremy face yaw 3/4", absf(_face_yaw({"id": "Gina", "facing": 1.0}) + 0.75) < 0.001
		and absf(_face_yaw({"id": "Jeremy", "facing": -1.0}) + 0.55) < 0.001)
	_check("weapons 11 no staff remnant", WEAPONS.size() == 11 and not ("SimonStaff" in WEAPONS))
	_check("jeremy boombox waist hang", float(WEAPON_FIT["JeremyBoombox"][1]) <= 0.62
		and absf((WEAPON_FIT["JeremyBoombox"][3] as Vector3).z) < 0.05
		and (WEAPON_FIT["JeremyBoombox"][3] as Vector3).y < -0.40
		and (WEAPON_FIT["JeremyBoombox"][3] as Vector3).y > -0.55)  # round 15: -0.63 floated, -0.48 nearer hand
	_set_touch_visible(true)
	var ub: Button = hud.touch_btns["back"]
	var utility_hit := _touch_hit(ub.position + Vector2(-7, 26)) == "back"
	_check("touch utility small visual full hit", ub.size.x < 96 and ub.size.y < 72 and utility_hit
		and hud.touch_btns["left"].size == Vector2(96, 72)
		and (hud.touch_btns["left"].get_theme_stylebox("normal") as StyleBoxFlat).bg_color.a < 0.45)
	_set_touch_visible(false)
	var data_ok: bool = hud.data_labels.size() == 2
	for dl2 in hud.data_labels:
		if dl2.position.x < 30 or dl2.position.x + dl2.size.x > 1250 or dl2.position.y < 76: data_ok = false
	_check("data labels inset not clipped", data_ok)
	# --- round-15 regressions ---
	# Speech: off is silent (no log, no stale pending), focus+press
	# same line speaks once.
	speech_on = true; spoken_log.clear(); last_spoken = ""; last_speech_at = -10.0
	_speak("Player 1 Erica")
	_speak("Player 1 Erica")  # press right after focus
	_check("speech focus+press deduped", spoken_log.size() == 1)
	pending_speech = "stale line"
	speech_on = false
	_speak("should not speak")
	_check("speech off silent, pending cleared",
		spoken_log.size() == 1 and pending_speech == "" and last_spoken == "Player 1 Erica")
	speech_on = true
	# Portrait tap targets: 164x164, tap cycles the pick, spoken meta.
	game_mode = "Versus"; sel_p1 = "Erica"; sel_cpu = "Simon"; _refresh_select()
	_check("portrait tap targets 164 + spoken",
		sel_portrait_btn_p1.size == Vector2(164, 164)
		and sel_portrait_btn_cpu.size == Vector2(164, 164)
		and str(sel_portrait_btn_p1.get_meta("speak_text", "")).contains("Erica"))
	sel_portrait_btn_p1.pressed.emit()
	var portrait_cycled: bool = sel_p1 == "EricaCombat"
	sel_portrait_btn_cpu.pressed.emit()
	_check("portrait tap cycles picks", portrait_cycled and sel_cpu != "Simon")
	sel_p1 = "Erica"; sel_cpu = "Simon"; _refresh_select()
	# Freeze process/physics for pixel sections: live camera/AI
	# moved fighters out of the close-up crops (menu boards filled
	# the head crop, blonde 0.51). Probe harness does the same.
	set_process(false); set_physics_process(false)
	camera.near = 0.05  # close-up crops: default near plane clipped Gina/Jeremy torsos
	# Erica face/grip rendered pixels (close-up right side, idle +
	# combo): warm face/hair mass readable, green blade at the
	# hand, blade green kept out of the head crop (clearance).
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4; game_mode = "Versus"
	_start_fight()
	await get_tree().create_timer(0.3).timeout
	set_process(false); set_physics_process(false)
	hud_layer.visible = false
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(7, 0, 0)
	p1.facing = 1.0; p1.root.rotation.y = _face_yaw(p1)
	p1.model.scale = Vector3.ONE * float(p1.base_scale)  # AI crouch scale (0.62y) persisted into crops
	_play_named(p1, p1.map.idle, 0.0, 0.0, true); p1.anim.seek(0.8, true); p1.anim.speed_scale = 0.0  # force: _play idle early-returns, AI pose curled the crop
	camera.global_position = Vector3(0.35, 2.75, 2.2); camera.look_at(Vector3(0, 2.45, 0))
	await get_tree().process_frame; await get_tree().process_frame
	camera.global_position = Vector3(0.35, 2.75, 2.2); camera.look_at(Vector3(0, 2.45, 0))
	await get_tree().process_frame
	var eimg := get_viewport().get_texture().get_image()
	var e_head := _crop_stats(eimg, camera.unproject_position(_bone_world_pos(p1, "Head")), 70)
	var e_hand := _crop_stats(eimg, camera.unproject_position(_bone_world_pos(p1, "RightHand")), 80)
	print("PORT r15 erica head=", e_head, " hand=", e_hand)
	_check("erica face warm readable, blade clear of head crop",
		float(e_head.warm) > 0.25 and float(e_head.green) < 0.10)
	_check("erica grip hand on green blade", float(e_hand.green) > 0.05 and float(e_hand.warm) > 0.08)
	# Gina canon pixels: blonde hair + warm face, black gi, white belt.
	set_process(true); set_physics_process(true)
	sel_p1 = "Gina"; sel_cpu = "Chronos"; _start_fight()
	await get_tree().create_timer(0.3).timeout
	set_process(false); set_physics_process(false)
	hud_layer.visible = false
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(7, 0, 0)
	p1.facing = 1.0; p1.root.rotation.y = _face_yaw(p1)
	p1.model.scale = Vector3.ONE * float(p1.base_scale)  # AI crouch scale (0.62y) persisted into crops
	_play_named(p1, p1.map.idle, 0.0, 0.0, true); p1.anim.seek(0.8, true); p1.anim.speed_scale = 0.0  # force: _play idle early-returns, AI pose curled the crop
	camera.global_position = Vector3(0.35, 2.75, 2.4); camera.look_at(Vector3(0, 2.3, 0))
	await get_tree().process_frame; await get_tree().process_frame
	camera.global_position = Vector3(0.35, 2.75, 2.4); camera.look_at(Vector3(0, 2.3, 0))
	await get_tree().process_frame
	var gimg := get_viewport().get_texture().get_image()
	var g_head := _crop_stats(gimg, camera.unproject_position(_bone_world_pos(p1, "Head")), 70)
	var g_hips := _crop_stats(gimg, camera.unproject_position(_bone_world_pos(p1, "Hips")), 90)
	print("PORT r15 gina head=", g_head, " hips=", g_hips, " headpos=", _bone_world_pos(p1, "Head"), " headpx=", camera.unproject_position(_bone_world_pos(p1, "Head")), " root=", p1.root.position, " modely=", p1.model.position.y, " cam=", camera.global_position, " fov=", camera.fov)
	_check("gina blonde hair + warm face pixels",
		float(g_head.blonde) > 0.08 and float(g_head.warm) > 0.12)
	_check("gina black gi + white belt pixels",
		float(g_hips.black) > 0.12 and float(g_hips.white) > 0.02)
	# Chronos solid silver 8ft: rendered height + silver pixels.
	set_process(true); set_physics_process(true)
	sel_p1 = "Chronos"; sel_cpu = "Gina"; sel_arena = 7; _start_fight()
	await get_tree().create_timer(0.3).timeout
	set_process(false); set_physics_process(false)
	hud_layer.visible = false
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(7, 0, 0)
	p1.facing = 1.0; p1.root.rotation.y = _face_yaw(p1)
	p1.model.scale = Vector3.ONE * float(p1.base_scale)  # AI crouch scale (0.62y) persisted into crops
	_play_named(p1, p1.map.idle, 0.0, 0.0, true); p1.anim.seek(0.8, true); p1.anim.speed_scale = 0.0  # force: _play idle early-returns, AI pose curled the crop
	camera.global_position = Vector3(0, 2.4, 6.4); camera.look_at(Vector3(0, 2.0, 0))
	await get_tree().process_frame; await get_tree().process_frame
	camera.global_position = Vector3(0, 2.4, 6.4); camera.look_at(Vector3(0, 2.0, 0))
	await get_tree().process_frame
	var cimg := get_viewport().get_texture().get_image()
	var c_mid := _crop_stats(cimg, Vector2(640, 360), 180)
	var c_aabb := _model_aabb(p1.model)
	print("PORT r15 chronos mid=", c_mid, " aabb_h=", c_aabb.size.y)
	_check("chronos solid silver 8ft rendered",
		c_aabb.size.y > 3.6 and float(c_mid.silver) > 0.03)
	# Jeremy brown face + boombox mount not floating far from hand.
	set_process(true); set_physics_process(true)
	sel_p1 = "Jeremy"; sel_cpu = "Gina"; sel_arena = 4; _start_fight()
	await get_tree().create_timer(0.3).timeout
	set_process(false); set_physics_process(false)
	hud_layer.visible = false
	p1.root.position = Vector3(0, 0.05, 0); cpu.root.position = Vector3(7, 0, 0)
	p1.facing = 1.0; p1.root.rotation.y = _face_yaw(p1)
	p1.model.scale = Vector3.ONE * float(p1.base_scale)  # AI crouch scale (0.62y) persisted into crops
	_play_named(p1, p1.map.idle, 0.0, 0.0, true); p1.anim.seek(0.8, true); p1.anim.speed_scale = 0.0  # force: _play idle early-returns, AI pose curled the crop
	camera.global_position = Vector3(0.35, 2.75, 2.6); camera.look_at(Vector3(0, 2.2, 0))
	await get_tree().process_frame; await get_tree().process_frame
	camera.global_position = Vector3(0.35, 2.75, 2.6); camera.look_at(Vector3(0, 2.2, 0))
	await get_tree().process_frame
	var jimg := get_viewport().get_texture().get_image()
	var j_head := _crop_stats(jimg, camera.unproject_position(_bone_world_pos(p1, "Head")), 70)
	var bb_aabb := _model_aabb(p1.weapon)
	var bb_center := bb_aabb.position + bb_aabb.size * 0.5
	var hand_dist := _bone_world_pos(p1, "RightHand").distance_to(bb_center)
	var lhand_dist := _bone_world_pos(p1, "LeftHand").distance_to(bb_center)
	print("PORT r15 jeremy headpos=", _bone_world_pos(p1, "Head"), " headpx=", camera.unproject_position(_bone_world_pos(p1, "Head")), " root=", p1.root.position, " modely=", p1.model.position.y, " cam=", camera.global_position, " fov=", camera.fov, " head=", j_head, " bb_center=", bb_center,
		" hand_dist=", hand_dist, " lhand_dist=", lhand_dist)
	_check("jeremy brown face pixels, boombox at waist not face",
		float(j_head.warm) > 0.10 and bb_center.y > 1.2 and bb_center.y < 2.2
		and hand_dist < 0.40)  # round 15: was 0.476 detached
	# Streamed packs + IK (round 15 add-on): mapping truthful,
	# local GLBs ready, Erica left-hand IK node present.
	_check("pack names map to resources",
		_pack_name_fighter("Gina") == "fighter-Gina"
		and _pack_resource_path("fighter-Gina") == "res://assets/gina.glb"
		and _pack_resource_path("arena-MaliCavern") == "res://assets/port/arenas/MaliCavern.glb"
		and _pack_ready("fighter-Erica") and _pack_ready("arena-MaliCavern"))
	sel_p1 = "Erica"; sel_cpu = "Simon"; sel_arena = 4
	_check("matchup packs exclude procedural BurgerBell",
		_matchup_packs() == ["fighter-Erica", "fighter-Simon"] and _packs_ready())
	sel_p1 = "Erica"; sel_cpu = "Gina"; sel_arena = 7; _start_fight()
	await get_tree().create_timer(0.3).timeout
	var ik_found := false
	var skel := _find_skeleton(p1.model)
	if skel:
		for c in skel.get_children():
			if c.name == "LeftHandTsukaIK": ik_found = true
	_check("erica left-hand tsuka IK present", ik_found)
	hud_layer.visible = true
	set_process(true); set_physics_process(true)
	_back_to_select()
	print("PORT_TEST DONE failures=", test_failures)
	# Same exit cleanup as CPU matches (intermittent 2-ObjectDB leak).
	await _cleanup_exit()
	if is_instance_valid(hud_layer): hud_layer.free()
	if is_instance_valid(select_layer): select_layer.free()
	for i in 10:
		await get_tree().process_frame
		await get_tree().physics_frame
	get_tree().quit(1 if test_failures > 0 else 0)


func _win_shot() -> void:
	await get_tree().create_timer(0.4).timeout
	p1.root.position = Vector3(-1.1, 0.05, 0); cpu.root.position = Vector3(1.0, 0, 0)
	p1.facing = 1.0; cpu.facing = -1.0
	p1.root.rotation.y = _face_yaw(p1); cpu.root.rotation.y = _face_yaw(cpu)
	_play(p1, "idle"); _play(cpu, "idle")
	for i in 30: _update_camera(0.05)
	p1_rounds = 1
	_end_round(true, "K.O.")
	await _save_shot("res://screenshot-win.png")
	await _quit_clean(0)

func _idle_lineup() -> void:
	# Shared-bank cast in the new Meshy Fighting_Idle, facing camera.
	select_layer.visible = false; hud_layer.visible = false
	_build_arena(4)  # BurgerBell
	var ids := ["Ramon", "Simon", "Thema", "Jeremy", "Nate", "MaliceKing"]
	for i in ids.size():
		var f := _make_fighter(ids[i], Vector3(-5.0 + i * 2.0, 0, 0), i % 2 == 0)
		f.root.rotation.y = 0.0
		_play(f, "idle")
		if f.anim: f.anim.seek(0.7, true)
		_update_board(f, 1.0, true)
	camera.global_position = Vector3(0, 1.9, 7.6)
	camera.look_at(Vector3(0, 1.35, 0))
	await _save_shot("res://screenshot-idle-lineup.png")
	await _quit_clean(0)

func _run_reel() -> void:
	# 1280x720 movie-capture sequence: idle -> combo -> win banner.
	p1.root.position = Vector3(-1.4, 0.05, 0); cpu.root.position = Vector3(1.2, 0, 0)
	p1.facing = 1.0; cpu.facing = -1.0
	p1.root.rotation.y = _face_yaw(p1); cpu.root.rotation.y = _face_yaw(cpu)
	for i in 30: _update_camera(0.05)
	_play(p1, "idle"); _play(cpu, "idle")
	await get_tree().create_timer(2.2).timeout
	p1.root.position = Vector3(-0.8, 0.05, 0)
	for i in 3:
		p1.lock = 0.0; _attack(p1, cpu, false)
		await get_tree().create_timer(0.85).timeout
	_play(p1, "idle"); _play(cpu, "idle")
	await get_tree().create_timer(1.2).timeout
	p1_rounds = 1; round_over = false
	_end_round(true, "K.O.")
	await get_tree().create_timer(2.0).timeout
	print("REEL DONE")
	get_tree().quit(0)

func _select_shot() -> void:
	await _save_shot("res://screenshot-select.png")
	await _quit_clean(0)

func _run_board_demo() -> void:
	# Thema Meshy skate chain with board tracking, for movie capture.
	p1.root.position = Vector3(-0.6, 0.05, 0); cpu.root.position = Vector3(2.6, 0, 0)
	p1.facing = 1.0; cpu.facing = -1.0
	p1.root.rotation.y = _face_yaw(p1); cpu.root.rotation.y = _face_yaw(cpu)
	camera.global_position = Vector3(-0.5, 1.15, 4.1)
	camera.look_at(Vector3(-0.5, 1.0, 0))
	for clip in ["BoardDraw", "GrindDash", "KickflipStrike", "RailUpper", "ShieldSpin", "CometSlam"]:
		hud.move.text = "Thema: " + clip
		var clen: float = p1.anim.get_animation(clip).length
		_play_named(p1, clip, 0.05, clen / 1.5, true)  # 1.5x via timed fit
		var t := 0.0
		while t < clen / 1.5:
			await get_tree().process_frame
			t += get_process_delta_time()
			camera.global_position = Vector3(-0.5, 1.15, 4.1)
			camera.look_at(Vector3(-0.5, 1.0, 0))
			_update_hud()
	print("BOARD DEMO DONE")
	await _quit_clean(0)

func _run_demo() -> void:
	await get_tree().create_timer(1.0).timeout
	for i in 30: _update_camera(0.05)
	_play(p1, "idle"); _play(cpu, "idle")
	await _save_shot("res://screenshot-demo.png")
	if "--shot-only" in OS.get_cmdline_user_args():
		await _quit_clean(0); return
	p1.root.position = Vector3(-1.0, 0.05, 0); cpu.root.position = Vector3(1.0, 0, 0)
	p1.facing = 1.0
	_attack(p1, cpu, false)
	await get_tree().create_timer(1.2).timeout
	p1.lock = 0.0; _attack(p1, cpu, true)
	await get_tree().create_timer(1.2).timeout
	print("DEMO DONE")
	await _quit_clean(0)
