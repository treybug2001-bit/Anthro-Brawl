# Platform Fighter Prototype: stage 2, step 5, plus Halvard's, Talon's and Yuzu's moves and the specials of Yuzu, Flak and Halvard

A 2.5D platform fighter: 3D models and stage, with all play on a flat plane. Four characters,
one stage, full movement, debug tools, and all five parts of combat: ground attacks with the hit sequence,
aerials, DI, SDI and crouch canceling, shields and grabs, then techs. All four have full movesets, and Yuzu, Flak and
Halvard have their four special moves.

| Character | Role | Who |
|---|---|---|
| Flak | Fast-faller | Dog, fighter pilot |
| Halvard | Swordfighter | Wolf, secret agent in a black suit and sunglasses |
| Marshal Talon | Heavy rushdown | Eagle, high ranking officer |
| Yuzu | Light, quick combo fighter, after Sheik in Melee | Capybara ninja |

Press 9 to change character. Set `character` in `data/settings.json` to choose who you start as.
Press H in the game for controls.

## Layout

| Folder | Contents |
|---|---|
| `data/` | Every number: characters, moves, shared rules, state table, animation table, stage, settings |
| `sim/` | The 60 Hz simulation. No nodes, no delta time, no engine physics |
| `view/` | 3D drawing, camera, device input, debug tools. Reads the simulation, never drives it |
| `models/` | Characters and stage, exported from Blender |
| `art/blender/` | Scripts that build the models, rigs and animations, plus editable `.blend` files |
| `tests/` | Headless mechanic tests |

Opening the project in the Godot editor once imports the models. From the command line:

    Godot_console.exe --headless --path . --import

Run the tests (movement, combat, shields and grabs, techs, Halvard's, Talon's and Yuzu's moves, his specials, Flak's and Halvard's specials, drawing, camera, random play):

    Godot_console.exe --headless --path . --script res://tests/run_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_combat_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_shield_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_tech_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_halvard_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_talon_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_yuzu_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_specials_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_flak_specials_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_halvard_specials_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_view_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_camera_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_random_tests.gd

Add `-- 1/3`, `-- 2/3` or `-- 3/3` to any but the last to run a third of the tests, so the thirds can run side by side.

Rebuild a model, from `art/blender` (`flak`, `halvard`, `talon` or `yuzu`), or the stage:

    blender -b --factory-startup --python export.py -- flak
    blender -b --factory-startup --python stage.py

What every full moveset must pass, whoever it belongs to, is in `tests/moveset_base.gd`.

After changing only animations in `anims.py` or an `anims_<character>.py`, this is quicker and keeps the model:

    blender -b --factory-startup --python export.py -- flak clips

This overwrites the `.glb` and the `.blend`. If you edit a `.blend` by hand, export it from Blender instead.
A new character's `.glb.import` needs `animation/fps=60`. Godot's default of 30 draws fast swings away from their hitboxes.

`data/states.json` holds each state's duration, interrupts (rule, first frame allowed, in priority
order) and allowed transitions. An unlisted transition is refused and shown in red on screen.

`data/moves/<character>.json` holds the moves. A hitbox `at` a body point follows that point, and `pos` is
its offset (forward, up). Without `at`, `pos` is measured from the feet. `data/poses/` is written by the
Blender export and tells the simulation where each body point is on every frame. Do not edit it by hand.

Halvard has two more points to hang hitboxes on, `blade` (its middle) and `tip`. `"sweet": true` marks a sweetspot. It only
changes the spark and the readout: the box wins because it has the lowest ID. A tip gets a lilac star and TIP, any other
sweetspot a brass star and SWEETSPOT.

His sword sits at a fixed 36 degrees to the forearm (`LEAN` in `halvard.py`), and the rig never bends that wrist. His hand is sculpted
around the hilt, and hand and sword keep one size even when the arm stretches. `BLADE` is the length: after changing it, rebuild the model
and set `blade` in `data/characters/halvard.json` to match. His cuts are written as arcs of the whole arm: `swing_at` is the place on the
circle, the other `swing_` fields in `rig.py` tip the circle over, and `swing_twist` 180 leads a cut with the knuckles instead of the thumb.
The colours of his trail are in `SWORD` in `view/swing_trail.gd`. His clips are blended with `flow` in `rig.py`: parts keep their
speed through the poses of a swing and only slow down where they turn back, so a cut is one motion.

`head` in a pose is an angle in the world, not against the chest: `(0, 0, 0)` looks straight at the target however the body turns.
With `neck_limit` 1, as in all attacks of Halvard, Talon and Yuzu, the head gets as close to that as a neck can (`NECK` in `rig.py`: 72 degrees to
a side, 58 up, 46 down, 26 tipped).

A hitbox with `"grab": true` catches instead of hitting. `throw` in a move says when the victim is let go, with what
damage, angle and knockback, which hand holds them (`grip`) and which half of the animation they play (`victim_clip`).
`pummel` holds a pummel's frame and damage.

Specials are moves too, named `nspecial`, `sspecial`, `uspecial` and `dspecial` (Flak's is `shine`). What they do beyond hitting is a
record in the move: `stock`, `needles`, `chain`, `vanish`, `leap`, `follow`, `bounce`, `shots`, `rush`, `reflect`, `wind`, `wound`, `counter`, `answer`, `hop` or `step`. `sim/specials.gd`
explains and runs them. Things in flight live in `sim/projectiles.gd`. `view/gear.gd` draws needles, chain and shots, `view/gale.gd` the wind of
the roll, and `view/burner.gd` the fire. A character without such a move does nothing on that button.
`pull` in a chain says which hit hooks the target (`hit`), where it ends up (`to`, forward and up from him), in how many `frames`, how much
knockback that counts as, how far DI can `steer` it in degrees, the `hop` it gets at the end, and the `move` he goes on with.
`follow` with `"early": true` remembers a press made before its time, and `up` and `down` name the moves the stick can choose instead.
`trail_frames` is how long the mark of a sword stays in sight, and `blend_frames` how quickly a move takes over from the pose before it.
`blade` in a character file says where the sword is in his hand. `view/blade_light.gd` lights it. In a pose, `both` puts the left hand on it too.
`"flinch": false` on a hitbox makes it only do damage. `"ahead": true` sends the target the way the attacker faces, even once he has passed.

Flak's hands come in two shapes each, open and fist, and he has a pistol. `fist.L`, `fist.R` and `gun` in a pose choose between them, and `point.L`
and `point.R` say which way the fingers point in the world. `FISTS` and `ARMED` in `anims.py` set the shapes for whole clips.
Whatever swings by itself (ears, scarves, coats, tails) is listed by bone name in `CLOTH` in `view/fighter_view.gd`.

`"mirrored": true` in a character file draws him as his own mirror image when he faces left, so his chest faces the camera both ways. Without it
a fighter turns around and shows more of his back. It changes only the picture, never a hitbox. His surfaces must be closed, as the insides are not drawn.

## Assumptions

Your table gives six values for each of the first three characters. Everything else here was my choice and is editable in the game.

**Movement values**
- Halvard and Talon follow your table. Their jump, dash, traction and ledge values are my first guesses:

  | | Jumpsquat | Full hop | Short hop | Dash | Traction |
  |---|---|---|---|---|---|
  | Flak | 3 | 3.68 | 2.1 | 2.02 | 0.08 |
  | Halvard | 4 | 2.4 | 1.4 | 1.5 | 0.06 |
  | Talon | 4 | 3.1 | 1.9 | 2.0 | 0.08 |

- Yuzu has Sheik's Melee values: weight 90, gravity 0.12, fall 2.13, fast fall 3, run 1.8, dash 1.7, air speed 0.8, walk 1.2,
  traction 0.08, jumpsquat 3, landing 4, and her exact jump heights (34.1 full, 20.2 short, 38 in midair). I found no numbers for
  his sideways jump speeds, dash length, dash back, skid, ledge moves and rolls, so those are my guesses.
- Traction is doubled above walk speed, as I understand Melee does. Set `over_walk_traction_mult` to 1 to turn it off.
- Initial dash is 21 frames for Flak (24 Halvard, 28 Talon). It becomes a run from frame 12 (15 for the others) if the stick is held forward.
- Moonwalking uses its own pull-back acceleration, `dash_back_accel`.

**Short hop**
- Let go of jump within 8 frames of pressing it for a short hop. Your first spec closed the window when
  jumpsquat ended (3 frames for Flak).
- Every release inside the window gives exactly the same height. If jump is still held on frame 8, the
  character speeds up to reach the normal full hop height.
- `short_hop_window_frames` is per character. Set it to the jumpsquat length for the strict rule.

**Input**
- Smash: 0.8 stick within 2 frames of leaving neutral. Tap jump and fast fall: 0.6625 within 4 frames.
- Any dash reversal is instant. There is no one-frame turn first.
- Shield cannot start during initial dash or skid. It can from a run.
- Analog triggers count as a full press at 35%.
- The optional buffer covers jump, shield and air dodge buttons, not stick flicks.

**Air dodge**
- It decays for 29 frames, then gravity returns until helpless fall at frame 50. Intangible on frames 4-29.
- Helpless fall also lands with 10 frames of lag.
- An air dodge always lands on platforms, even with down held. Other falls pass through while down is held.

**Ledge**
- 37 frames of invincibility, 30 frames before the same character can regrab. You can face either way,
  and grabbing turns you toward the stage. Holding down skips the ledge.
- An air dodge grabs the ledge too, unlike in Melee. While the dodge is still carrying you (29 frames) it also grabs on
  the way up, and as soon as your feet are below the edge (`airdodge_ledge_low`), so a level dodge does not stop at
  the wall. Dodging away from the ledge or straight down past it does not grab. A dodge aimed down and in does,
  even with the stick held. A dodge that reaches the stage still lands on it, so wavedashing is unchanged.
- Climb, roll, jump and release are included. A stick already held when you grab does nothing until moved.

**Other**
- The collision diamond keeps a fixed shape. Melee's changes with the animation.
- Spot dodge and ground rolls were not in the spec, so they are absent. The stick tilts the shield instead, so adding
  them will need a decision about which push does what.
- Replays are exact on the same build and platform. Across different CPUs is untested.
- Animation and cloth advance once per simulation frame, so pause and frame advance freeze them too.

**Combat (stage 2, step 1)**
- Hits send away from the attacker, by position, and turn the victim to face them.
- `d` in your knockback formula is the damage after staling and charge.
- Set knockback uses Melee's method, so weight still counts. Shine is set to 80 and invincible on frame 1.
  It knocks Flak down, but Halvard and Talon stay on their feet.
- Launch speed fades by 0.051 a frame on the ground too. Landing without tumble keeps the remaining hitstun.
- A 9% damage difference still counts as a clash. Whoever clashes recoils for 14 frames.
- Angle 361 on the ground: 0 degrees below 32 knockback, 44 from there up. In the air: 45.
- Jab, up smash and shine use your table. The tilts, other smashes and the dash attack are my values.
- Up smash can come out of jumpsquat, because tap jump would otherwise eat it.
- A smash needs attack within 6 frames of the flick.
- Up tilt with the stick up and behind turns the character around on frame 1. This is a rule for every character,
  and only for up tilt: up smash keeps its facing. The stick counts as up from 40 degrees (`up_attack_angle`).
- Jab, tilts and smash attacks work on every frame of a skid and of a skid turn, and the slide carries on under them.
  Shine still waits for the skid to end. In the slide after letting go of a dash, tilts and smashes work, and attack
  with the stick at rest stays a dash attack.
- With the stick still held forward in a dash or run, attack and the right stick give a dash attack as before.
- On the keyboard, Shift + up + side now points steeply up (56 degrees), so it is an up tilt and not a dash.
  Upward air dodges with Shift are steeper too. Shift + down + side, for wavedashes, is unchanged.
- Hurtboxes and hitboxes hang on the animated body, but ignore blending between clips. That keeps them exact.
- A tumbling character that lands without a tech is knocked down. See step 5 below.

**Aerials (stage 2, step 2)**
- Neutral air and back air use your table. Neutral air drops to 9 damage from frame 8. The rest are my values:

  | | Active | Damage | Landing lag | Lands clean on frames | Can act again |
  |---|---|---|---|---|---|
  | Neutral air | 4-31 | 12, then 9 | 6 | 1-3, 33 on | 36 |
  | Forward air | 6-8, 15-17, 24-27 | 5, 5, 8 | 8 | 1-5, 29 on | 32 |
  | Back air | 4-19 | 15 | 9 | 1-3, 21 on | 26 |
  | Up air | 8-9, 11-14 | 5, 13 | 7 | 1-7, 16 on | 24 |
  | Down air | 5-25, up to 7 hits | 3 each, 2 higher up | 8 | 1-4, 27 on | 32 |

- There is no L-cancel. Landing lag is short by itself, and shield or grab on landing changes nothing.
  "Lands clean" means the normal 4-frame landing instead of the lag. This replaces the lag in your first table.
- Every hitbox is 1.2 to 1.7 times its first size. Each attack also stretches the hitting limb and leans the body
  away from it, so the hit reaches at least 6.5 units past the head and body. The tests check that for every attack.
- Limb stretch is part of the pose (`arm.R`, `leg.L` and so on in `anims.py`), so hurtboxes stretch with the limb too.
- The fading streak behind a kick or punch is decoration (`view/swing_trail.gd`). Hitboxes decide what lands.
- One use of a move fills one slot of the staling queue, however often it hits, and does not weaken its own later hits.
- Attacking after takeoff never changes the jump: the short or full hop still follows the button. Pressing jump and
  attack together is the exception, below.
- Aerials always land on platforms, even with down held, and cannot grab the ledge. Sliding off an edge ends landing lag.
- Meteors: a move with `meteor_cancel` true that sends an airborne target downward. From the 9th frame after
  the freeze, a midair jump cancels it and wipes the launch speed. Pressing too early is not punished.
  False makes it a spike. Flak's down air is a meteor, the tip of Halvard's is a spike.
- Downward hits on a grounded target: below 80 knockback it stays on its feet, from 80 up it bounces at 0.8 of the speed.

**DI, SDI, crouch cancel (stage 2, step 3)**, values under "DI and crouch cancel" in the editor
- Crouch cancel: works in `squat` and `crouch`, from the first frame, and not while standing back up. The reduced
  knockback also decides hitstun, tumble and which way angle 361 sends.
- Both steer the flight path. They barely move the point it starts from, by your request after testing.
- DI: read on the last freeze frame. 18 degrees with the stick straight across the launch, 9 at 45 degrees to it, 0 along it.
  Launch speed never changes. It works on every launch, tumbling or not, except ground slides. It cannot aim a grounded
  victim into the floor.
- SDI: each new push bends the launch up to 4 degrees (`sdi_turn`), by the same rule as DI, and moves the victim 1 unit
  (your spec said 6). DI and SDI together never turn a launch more than 18 degrees.
- A new push is one past 0.7 (`sdi_stick`) after the stick came back below 0.5, or a roll of 40 degrees or
  more (`sdi_new_angle`). A stick already held when the hit lands is not one. Only the left stick, and only the victim.
- ASDI: 1 unit toward the held stick on the last freeze frame (your spec said 3). The right stick goes first, so it can
  do ASDI while the left does DI.
- SDI and ASDI move the victim 3 units per hit at most (`sdi_max_distance`), never toward the attacker, and stop at floors,
  platforms, walls and ceilings. A grounded victim can be pushed up off the floor, except by a hit that only slides it.
- Nobody can steer back past the attacker. A launch that heads away can be bent to straight up or down at most. If the
  attacker is moving toward the victim, as in a dash attack, it also cannot be bent to go forward slower than they do.
  Moves built to launch backward (over 90 degrees) still do. Nobody has one yet.
- Flak's dash attack slides him 29 to 36 units, so a target hit at low percent lands behind him even if it does nothing.

- Holding down through a hit too weak to tumble keeps a grounded victim on the floor (`floor_hold_y`), as in Melee.
  It slides instead of flying. Together with crouch cancel this is the strong defense at low percent.
- The dummy's "Best for survival" DI tries both full turns and takes the one that stays further from the blast lines.

**Shield and grabs (stage 2, step 4)**
- From your spec: 60 health, shrinks as it drains, tilt, pokes, shieldstun, pushback on both, 15 frames to lower it with jump
  and grab skipping that, grabs beating shields, pummel, mashing, four throws with DI. The rest below is my choice.
- The shield loses 0.28 per frame while it is up (`shield_drain`), 0.7 of a blocked hit's damage (`shield_damage_mult`) plus the
  hitbox's own `shield_damage` (0 everywhere so far), and gets 0.07 back per frame while down. Held up, a full one lasts 3.6 seconds.
- At 60 health it covers the whole body of every character. Empty, it would be 0.4 of that size (`shield_empty_size`).
- The stick moves it up to 4 units. Flicking up jumps while tap jump is on, so raise it slowly, or with Shift held.
  Flicking down on a platform still drops through.
- Pokes: an attack is blocked when its middle reaches the shield. One that only grazes the shield with its edge gets through if
  it also reaches a part of the body outside. So low attacks get under a worn or raised shield. `shield_poke_core`
  above 0 makes pokes rarer.
- Shieldstun starts after the freeze, like hitstun. Blocking pushes the defender away and the attacker back, both more with more damage.
  A push that reaches an edge carries the defender over it, off platforms and the stage alike ("slip" in `states.json`).
  They leave the shield and can act at once, even in the middle of the shieldstun. The attacker's own slide back, and running
  into a shield, still stop at the edge.
- At 0 the shield breaks: the owner pops up, untouchable, lands dizzy for 280 frames less 1 per percent (at least 80), and
  mashing shortens it. The shield comes back at 30.
- Grab: the grab button, or attack while shielding. From standing, walking, crouching, dashing, running, skidding, the jump squat
  and the shield, not from the air. It reaches about as far as a jab, a little further than Melee's.
- An attack that lands on the same frame beats a grab. Two grabs at once push both back. Knocked down fighters and ones on
  the ledge cannot be grabbed.
- A hold lasts 75 frames plus 1.2 per percent. Every new button press or stick push takes 7 off. Holding buttons down does nothing.
  After an escape both stumble back for 30 frames.
- Throws need a push of the stick made after the grab was pressed, so running in with the stick held does not throw by itself.
  A throw that has begun cannot be escaped.
- Throws use the normal knockback formula and staling. DI bends them, SDI does not move the victim. The rule that nobody steers
  back past the attacker holds here too, so up and down throw can be bent forward by 18 degrees, but back only to straight up. A back throw sends
  behind on purpose, and DI cannot bring the victim back in front.
- Up throw and down throw let Flak act early (frames 24 and 26), so aerials follow. Forward and back throw send away;
  back throw KOs from the middle of the stage from about 155 to 180% without DI.
- Throw animations play frame for frame on both bodies, and the victim hangs by the collar from the
  actual hand (`collar_height`, and `collar_depth` per character).

**Techs and getting up (stage 2, step 5)**
- Your spec only names techs, so all of this is my choice, close to Melee. The values are under "Techs", "Wall and ceiling techs"
  and "Knocked down" in the editor.
- Tech: press shield at most 20 frames before a tumbling body touches the floor, a wall or a ceiling (`tech_window_frames`).
  Only hits of 80 knockback or more tumble. A weaker one just lands on its feet.
- One press counts per try. After it, more presses do nothing for 40 frames (`tech_lockout_frames`), so mashing shield fails.
  A press in the hit freeze counts, and the window stands still until the freeze ends. A press before the hit does not count.
- The stick on landing picks the tech: centered stays in place (26 frames, untouchable for 20), a side rolls that way
  (40 frames, untouchable for 20). After the press, a flick of the stick picks the roll and no longer leaves the tumble.
- Wall tech: clings for 14 frames, untouchable, then falls. With up or jump held it leaps off after 5 frames and keeps the
  midair jump. Ceiling tech: stops there and falls.
- Missed walls and ceilings bounce the body off at 0.8 of its speed (`bounce_mult`), only while hitstun lasts.
- Missed floor: 26 frames knocked down, then lying for up to 120. A side rolls (35 frames, untouchable for 20), up, jump or
  shield stands up (30, untouchable for 22), attack kicks in front and then behind (6 damage, untouchable for 20). A held
  side counts. Lying down you can be hit, but not grabbed. Techs, rolls and getups can be grabbed once they are not untouchable.
- A character without a getup attack stands up instead. All four have one now.
- "True combo" is stricter: a victim who could have teched in between was not in a combo. Catching them afterwards reads "tech chase".
- KO effects count a tech as an escape. Slow motion does not play if a wall or ceiling on the way could be teched.

**Flak's stance, run, ears and specials**
- Stance and run follow your picture: low and wide on a bent rear leg, the front palm open, the rear fist at his chest. He runs low and
  drives an open palm and a fist forward in turn. Walk, dash, skid and crouch match. His attacks and all movement values are unchanged.
- Facing left he is his own mirror image: the open palm leads and his chest faces the camera both ways. So he shoots with the other hand, and
  his shoulder patch changes sides. The other three still turn around.
- He stands lower than before, so high swings can pass over him at the very edge of their reach. Talon's first neutral air punch now stays
  out one frame longer (5 to 9), because it missed him at one distance. That is the only number of another character that changed.
- His ears never swung because the game looked for them under the wrong name. They now trail, flop and stand up as he moves.
- The specials follow Fox in Melee: 3 damage without a flinch for the shot, 7 at 80 degrees for the dash, 14 at 80 degrees for the flight,
  and the Shine reflects on frames 4 to 21 at 1.5 times the damage. Names, speeds, distances, hitbox sizes and landing lag are mine.
- Tracer: first shot on frame 7, then one every 9 frames while special is held or tapped. Two fit in a short hop if you press within 3 frames of
  leaving the ground. Every shot counts for staling. Attacks knock shots down, and shots cancel out with needles and other shots.
- Barrel Roll: goes on frame 22 and covers about 80 units, slide included. Special again cuts it to about 25, 40, 55 or 70. It hits everyone it
  passes and sends them ahead of him. On the ground it stops at edges. In the air he is helpless afterwards.
- Afterburner: four small burns while it builds up (Melee has seven), then a flight of about 70 units on frames 43 to 72. The stick picks the
  way on frame 43, any angle, straight up without one. Helpless afterwards in the air. Landing costs 8 frames, or 4 once helpless.
- In flight his fist and body point exactly where he goes. For a while he was drawn punching steeply up whatever the direction, because the
  still flight pose was never faded in all the way. Only the picture was wrong, not the hits.
- The wind of the roll is only a picture: it winds round him while he coils, a twisting tunnel stays where he flew, long gusts curl up at the
  end, and dust rises off the floor. It is gone half a second after he stops.
- Recovery with no jumps left: Afterburner from about 70 units out and 40 below the edge, Barrel Roll from about 80 out at the height of the edge.
- KO percents from mid-stage without DI: Afterburner 165 on Flak, 170 on Halvard and Yuzu, 195 on Talon. The roll KOs nobody there up to 255.
- The Shine sends back needles and shots, not the blast of Vanish. What he sends back makes none of his own moves stale.

**Halvard's moves**
- You gave no numbers for him, so all of them are mine, in the style of Marth and Roy.
- His look: he is still the wolf, now in a one-piece black suit with white shirt, violet tie and pocket square, sunglasses and an earpiece.
  Violet picks up his sword trails. The sword is the same steel blade with a gold guard, a little longer.
- His animations follow Marth's in Melee, studied from the hitbox pictures on
  [SmashWiki](https://www.ssbwiki.com/Marth_(SSBM)/Hitboxes): he coils the other way, makes one long cut with the arm all the way out, then holds
  the finish in a deep lunge with the free arm flung out. He fences one-handed throughout. No thrusts: where Marth pokes, Halvard cuts.
  The run still follows your picture. Every attack has a new animation.
- Frame counts, damage and knockback are unchanged. The tip now counts only once the blade is out in front of him, one or two frames into
  jab, forward smash and most specials, so close hits no longer get the bonus by accident.
- All sword trails are dark purple and get lighter toward the tip, smashes included. Kicks and throwing hands keep the pale trail.
- He keeps his eyes on the target through every attack and never turns his head further than a neck can. In spins his head stays on
  the target as long as possible, then whips round. Up air is a flip and back air looks behind him, so those two look elsewhere.
- Up tilt and up air cover front and back alike: the sword is as far, as high and as long on one side as on the other. Up tilt
  reaches about 23 units each way on the ground. It comes up from a deep fold and ends in a lunge turned after the sword. Up air is a
  backflip under the blade, and he is upright again before he can act.
- The tip of his sword is the sweetspot of every attack but the getup attack: more damage, more knockback, a lilac star
  in a purple ring, and TIP in the hit panel. The rest of the blade and the sword arm hit too, for less, so nothing passes
  through a target standing right next to him.
- On the ground he reaches further than Flak with everything but up smash, which goes straight up. In return 10 of his 13 attacks
  recover later than Flak's (1 to 6 frames), 8 start later (1 to 4), and his close hits KO late. Down tilt, forward smash,
  forward air and up air are the quick ones. Forward smash from mid-stage KOs Flak from about 80% with the tip, 145% without.
- Balance pass: the forward smash tip is weaker (it was 70%), and jab, up tilt, down tilt, forward smash, down smash, back air
  and down air recover 2 to 5 frames sooner. Up close, down tilt pops the target up and leads into aerials from about 30%,
  jab from about 60%. The tip of the down tilt still pushes away. The size of the tip is unchanged.
- Neutral air leans into the direction he faces: a cut across the front, then a full turn with a second cut that also covers
  his back. The first pops the target up into the second.
- Down air is one swipe from high in front, down under him, to behind. The tip spikes on every hitting frame (9 to 13) and
  cannot be canceled like a meteor. Higher up the blade it sends up and away.
- Back air turns him around: he looks at what he cuts, then turns back. He still faces the same way afterwards.
- Up throw and down throw let him act on frames 30 and 27, so aerials follow. Forward throw is a boot, back throw goes overhead.
  He grabs with his free hand and holds by the collar, like Flak.
- His special moves came later and have their own section below.

**Marshal Talon's moves**
- You gave no numbers for him, so all of them are mine: a heavy who hits hard at arm's length. No projectile, no special move.
- He boxes and kicks in boots, and his wings open and beat with every blow. Every attack is led by hips and back, his eyes stay
  on the target, and his neck obeys the same limits as Halvard's. Up air is a flip and back air looks behind him.
- His gloves are fists now, not open hands. That changed his model everywhere, also when he only stands or runs.
- Jab is a stiff left. Forward tilt is a backhand, up tilt brings both fists together over his cap from the front and the back,
  down tilt is a parade-ground stamp. Dash attack is a charge behind the elbow.
- Forward smash is a door-breaking kick. It takes 6 more from a shield than its damage. Up smash swings both fists in a half
  circle from in front, over his head, to behind. Down smash slams a fist down on each side.
- Forward air, the eagle strike: both heels at full stretch on frames 10 to 12 are the sweetspot (18 damage, brass star). Closer in
  it does 12, later 8.
- Neutral air is a one-two. The left holds the target for the right, best on the way down from a short hop.
- Down air drives both fists down. It is a meteor, so it can be canceled. The arms and head send away instead.
- KO percents from mid-stage without DI, on Flak: forward smash 70 (close 90), forward air sweetspot 75, up smash 95, down smash 95,
  back air 105, forward tilt 130, neutral air 150, up air 150. On Halvard they are 5 to 10 higher, up smash and up air 10 lower.
- What he pays for it: forward smash hits on frame 15 and he is stuck until 52. A blocked tilt or smash leaves him behind:
  10 frames after a jab, 14 to 18 after a tilt, 23 to 26 after a smash.
- What leads into what: up throw into most aerials at most percents, down throw into neutral air, up tilt and down tilt at
  around 60%. Jab leads into nothing before 100%, and forward throw into nothing at any percent I tried (0 to 100).
- Landing lag is 7 (neutral, up), 9 (forward, back) and 11 (down).

**Yuzu's moves**
- The name is mine. Look and stance follow your picture. Damage, angles, knockback and most frames follow Sheik in Melee.

- What I changed from her: landing lag is 7 (neutral, forward), 8 (back, up) and 9 (down), as there is no L-cancel. The second kick of
  forward smash has more knockback growth (88, hers is 70), because at 70 it KOd Flak only at 165%. Hitboxes are as generous as
  everyone's here. The animations are my own, with the same idea behind each move.
- Claws are on the right hand and leave three violet stripes, unlike Halvard's single dark band. He grabs with the bare left hand.
  Jab is a chop with that hand, up smash uses both, everything else is a kick or a claw slash.
- Forward smash is two kicks. Whenever the first lands, the second does too. From the very edge of his reach only the second arrives.
- Up smash at the peak, both hands together, is the sweetspot (17 damage). On the way down at the sides it does 13.
- Up tilt lifts one leg in a standing split over his head and brings it down again. It hits in front, above and behind, twice.
- Forward air is out on frame 5 and he can act on frame 33. Neutral air stays out until frame 30.
- KO percents from mid-stage without DI, on Flak: up smash 85 (sides 130), forward and back air 105, neutral air 115,
  down smash 115, forward smash 125, up air 130, dash attack 175, tilts 200 or more. He wins by hitting often, not hard.
- What leads into what: down throw into neutral air, up tilt into neutral air at low percents, forward tilt into aerials at
  around 60 to 100% if they do not DI away. Forward throw leads into nothing I tried.
- A blocked attack leaves him behind: 10 frames after a jab, 12 after forward smash, 16 to 18 after a tilt, 20 to 33 after the other smashes.
- He stands low with his arms spread, so the tip of Halvard's up tilt meets him from about 12 units away. On the others it is 14 to 16.

**Yuzu's specials**
- Needles, chain and Vanish are Sheik's from Melee. Her fourth, Transform, turns her into Zelda, and there is no Zelda here. Down special is
  Bouncing Fish instead, which Sheik has in Smash Ultimate.
- Needle Storm: hold special to gather one needle every 8 frames, up to six, and hold them as long as you like. Letting go throws them all.
  Shield puts them away for later: the next tap throws just those, holding gathers more. A hit while gathering loses them, a KO loses the
  ones put away. 3 damage each, straight ahead from the ground, 45 degrees down from the air. The rules and the damage are Melee's.
  I found no frame data, so speed, range (about 70 units), knockback and timing are mine.
- Needles stop at floors, platforms, walls and shields. Any attack knocks them down, and two that meet cancel out. The thrower does not freeze
  when they hit. A whole throw counts once for staling. A needle that hits someone already frozen by a stronger hit only adds its damage.
- Chain: stays out while special is held, 27 units long, and follows the stick like a whip, each link a little later than the one before.
  It hits only while it moves: 5 with the crackling end, 3 along the rest, at most once every 10 frames. It swats needles, passes through
  platforms and rests on the floor. It never clashes with attacks. He cannot move meanwhile, and in the air he falls with it. The idea is
  Melee's, all numbers are mine.
- The second hit hooks the target and pulls it in. It ends up about 10 units in front of him, a little off the floor, and he can act 15 frames
  before it can. Up tilt, jab and up smash then connect for certain on all four characters at 0, 60 and 130%. A tap of side special is enough.
  Neither DI nor SDI can take the target behind him. A shield is never hooked. In the air the first hit usually comes alone unless you aim
  the second. Let go of forward after the pull, or he walks past the target.
- Vanish: 12 damage straight up on frames 36 to 42, untouchable on 18 to 55, 94 frames in all, and helpless afterwards in the air. Landing
  costs 30 frames, or 4 if he was already falling helpless. All that is Melee's. The size of the blast and the distance (65 units) are mine.
- The stick picks the direction on frame 37, just as he disappears. Without one he goes straight up. Aimed at the ledge he grabs it. From up
  to 40 units below the edge he makes it back from about 65 units out, with no jumps left.
- Bouncing Fish: a leap with a somersault, then a heel kick. The kick comes by itself on frame 25, or from frame 16 with attack or special.
  When it lands, also on a shield, he bounces up and back, and one more kick is possible from frame 21 of that. Damage (11, then 13), angle
  and base knockback are Ultimate's. The second kick grows a little less than hers. Landing lag is lower than hers: 24, or 12 after a bounce.
  The leap itself is mine. Once per airtime. It can catch the ledge, and he is not helpless afterwards.
- KO percents from mid-stage without DI, on Flak: first kick 125, second kick 115, Vanish 190, or 150 from the top platform.
- On a shield: six needles take 19 of its 60 health and leave both free at about the same time. Vanish takes 34, less than breaking it, and he
  is stuck for about 55 frames after that.

**Halvard's specials**
- They follow Marth's in Melee: Shield Breaker, Dancing Blade, Dolphin Slash and Counter. The names are mine, and so is every number not
  called Marth's here. All of them are full cuts with a straight wrist. Where Marth thrusts, in the low flurry, Halvard cuts.
- Gatebreaker: hold special to wind it up, let go to strike. Damage 7 on a tap, then 12, 17, 22 and 28 for each half second held, which are Marth's.
  Full, it strikes by itself. A tap takes more than half of a fresh shield, a full one breaks it. A hit while he winds up loses it all.
  It does not grow in knockback as fast as Marth's: with his numbers a full one would KO at 0%.
- Pack Hunt: up to four cuts, one for each press of special or attack. Pressing early is remembered, so mashing works. Stick up or down picks
  the second to fourth cut (the second has no low one). Ahead: most damage, sends them away. Up: sends them up. Down: a flurry of five.
  Once the first cut hits, prompt presses make the rest certain on everyone at any percent I tried, for the ahead and up routes. The low
  flurry can let another Halvard slip, and a low cut can miss somebody an up cut has just lifted.
- He stops stepping forward once somebody is close, so the target stays in front of him, whatever it does with the stick.
- In the air each cut catches his fall, once per jump. The first one lifts him a little.
- Moonrise: untouchable for the first 6 frames and strongest right as he takes off, 13 with the tip and 10 with the rest, both Marth's. Later on the
  way up it does 7 or less. The stick leans it, and pulled back it turns him around. Then he can only fall, and landing costs 18 frames, not
  Marth's 34. He makes it back to the ledge from 45 units below.
- Bite Back: from frame 5 to 30 any blow or shot does nothing to him, and he answers with a cut for 1.2 times its damage, at least 7. The timing is
  Marth's from Melee, but his always does 7 there. The 1.2 is how Smash Ultimate does it. Grabs go through it, and he turns around for a hit in the back.
- KO percents from mid-stage without DI, on Flak, with the tip and without: Gatebreaker 120 and 185 on a tap, 90 and 135 held for a second, 60 and 95
  full. Last cut ahead 100 and 165, up 115 and 160. Moonrise 165 and 225. Bite Back 165 and 195 after a hit of 12. His forward smash, to
  compare: 80 and 145. The figures that stood here before were far too low: they counted targets that drifted off stage without recovering.
- Talon has no special moves.

**Added from other games**
- Jump and attack within 2 frames of each other (`hop_attack_window_frames`), in either order: a short hop with the
  aerial on the first frame in the air, however long jump is held. No damage penalty, unlike Smash Ultimate.
  Only jump buttons count, not flicking up. The stick on takeoff picks the aerial, or the stick at the press if it is
  centered by then. A jab or tilt that began at most 2 frames earlier and has not hit gives way.
- Reverse aerial rush: flick back out of a run and jump within 11 frames, or out of a dash and jump within 3
  (`rush_run_frames`, `rush_dash_frames`; both count the flick's own frame). The character faces the new way at once
  and takes off at the speed of a normal running jump, wherever the stick is. Later than that, a dash dance jumps back as
  before. Flicking back on the same frame as jump, or after it, does not turn, so retreating jumps are unchanged.
- Hitfalling: down on the stick at any point in the freeze of an aerial that hit starts a fast fall when the freeze
  ends, even while rising. The down that chose a down air must be let go and pressed again. Air shine cannot do it.
- KO effects: `will_be_ko()` follows the launch frame by frame, through hitstun only. The red lightning plays on hits that
  KO without DI ("KO if no DI" in the hit panel). Slow motion plays only when `is_doomed()`: no DI saves the victim ("KO").
  SDI and ASDI move the victim after that is decided, so on a very close call they can still change the outcome.
- A knockout sends a plume of fire in from the exact spot where the fighter crossed the blast line. It lasts 58 frames
  and is only a picture: it hits nobody.
- Slow motion waits 4 ticks per frame in the freeze and 3 for the next 8 frames. The simulation is identical with it
  on or off. There are no stocks yet, so it plays on every sure KO. Once there are, it should be the last stock only.

**Camera** (`view/camera_rig.gd`, sizes under "Camera (looks only)" in the editor)
- It follows both fighters. The view is at least 134 units tall (`camera_near_height`; it was fixed at 102), so two
  fighters side by side have about a third more room around them. It grows as far as it needs to keep both in the picture.
- While anyone is sent flying it is at least 160 tall (`camera_launch_height`) and looks 14 frames ahead along the launch.
  It opens up quickly and closes in slowly. Both bodies are always kept on screen, right up to the blast line.
- It never shows anything past the blast lines. A launched fighter leaves the screen exactly where the line is, and the
  fire comes in from that edge, which stays put for 42 frames. The camera looks straight ahead and shifts the
  picture instead of tilting, so the lines are exactly level with the screen edges.
- Only on a screen wider than 16:9 can it pass the side lines, on high launches, to keep the fighter on the ground in view.
  The fire still starts off screen there.
- The slow-motion zoom on KO hits closes in less than before (84 units, `camera_ko_height`), and only during the hit freeze.
- Panels turn see-through while a fighter or a KO fire is behind them.

Not in yet: special moves for Talon, and stocks.

## Checklist

Pause with P, step with N. "Last states" on the left lists how many frames each state lasted.

Numbers are for Flak, except in the lists of the other characters.

### Halvard the agent, Flak's wind and fist, Yuzu's chain

Press 9 to change character, and T for the dummy. Special is B on a pad and I on the keyboard.

- [ ] Halvard standing, walking and running, facing both ways: suit, tie, sunglasses, sword. Is he the agent you had in mind?
- [ ] His hand on the hilt: pause with P and step with N through a few attacks. Fist closed round the grip, wrist straight, sword always the same size?
- [ ] All tilts, smashes and aerials: one long cut, then a held finish. Close enough to Marth? Does one of them still look stiff, or held too long?
- [ ] His specials again: Gatebreaker, the four cuts with W and S, Moonrise, Bite Back.
- [ ] Forward smash from right next to the dummy and from sword's length: the tip bonus comes only at the far end now.
- [ ] Do the jacket or his tail go through his legs anywhere?
- [ ] Flak: W and I, then hold D, or D and W, or A: his fist and body point where he flies, facing right and left.
- [ ] Flak: D and I. Wind winds round him, then a twisting tunnel, long gusts and dust stay behind. Strong enough? Too much to see through?
- [ ] Yuzu standing still, both ways: the shoulder plates lie on the shoulders without cutting in.
- [ ] Yuzu: D and I next to the dummy or a chain's length away. The second hit pulls it in. Then Shift + W + U, U, or W + U: true combo.
- [ ] The same at 0, 60 and 130%, with the dummy's DI in and out, and against its shield. Is it too easy to get, or does the target land too close or far?

### Halvard's specials

Press 9 until you are Halvard, and T for the dummy. Special is B on a pad and I on the keyboard.

- [ ] Tap I: a big cut from above. Hold it: purple light gathers on the blade and flashes every half second.
- [ ] Hold it to the end, also against a dummy that shields: the shield breaks.
- [ ] D and I, then tap I three more times: four cuts, "true combo" in the hit panel. Then just mash I.
- [ ] The same with W held after the first cut, then with S held. Mix them. Does the stick pick what you meant?
- [ ] The same with the dummy's DI and SDI on "In, toward attacker": it should never end up behind you.
- [ ] D and I in the air: a small lift the first time only.
- [ ] W and I next to the dummy, and again with the tip. Then below the ledge, leaning toward the stage: far enough, or too far?
- [ ] "Hits you with" a jab or a smash, then S and I just before it lands: ring, freeze, and it comes back harder.
- [ ] Does he look like a swordsman in all of them, wrist straight, whole body behind it?
- [ ] All of it facing left. Does his head or a pose look wrong anywhere?
- [ ] Which one is too strong, and which too weak?

### Flak's stance, run, ears and specials

Press 9 until you are Flak, and T for the dummy. Special is B on a pad and I on the keyboard.

- [ ] Stand still, facing right, then left: the same stance both ways, chest to you?
- [ ] Turn back and forth, also in a run: does the change of side look clean?
- [ ] Walk, dash, run, skid, crouch: do they fit the stance?
- [ ] Watch the ears: run, stop, jump, double jump, fast fall. Too loose, too stiff, or right?
- [ ] Tap I: one shot, 3%, the dummy does not flinch. Hold I: a shot every 9 frames.
- [ ] Short hop and I at once: two shots before he lands.
- [ ] D and I: Barrel Roll through the dummy, which flies up ahead of him. I again during it cuts it short.
- [ ] The same toward an edge on the ground: he stops there. In the air: he is helpless afterwards.
- [ ] W and I, then hold a direction before he takes off. All directions, and none at all.
- [ ] Stand next to the dummy and use W and I: the fire burns it a few times first.
- [ ] Walk off the stage, use both jumps, then get back with Afterburner, and with Barrel Roll. Far enough, or too far?
- [ ] Dummy as Yuzu, "Hits you with" on neutral special: S and I as the needles arrive sends them back.
- [ ] Speed and damage of the shots: annoying in a good way, or too much?
- [ ] Talon's neutral air on Flak from up close: both punches land.

### Yuzu's specials

Press 9 until you are Yuzu, and T for the dummy. Special is B on a pad and I on the keyboard.

- [ ] Hold I: needles appear between his fingers one by one, with a ring at six. Let go: all six fly.
- [ ] Hold I for three needles, tap J. Three marks stay next to his percent. Tap I: those three fly.
- [ ] The same in the air: he throws them down at 45 degrees. They stick in platforms.
- [ ] Range, speed and damage of the needles: annoying in a good way, or too much?
- [ ] Hold D and I: the chain shoots out. Keep I held and circle the stick, or press W, A, S and D: it follows like a whip.
- [ ] Hit the dummy with the end (5, sparks) and with the middle (3). Let it hang still: it does nothing.
- [ ] W and I, then hold a direction before he disappears. Eight directions, and none at all.
- [ ] Walk off the stage, use both jumps, W and I, then toward the ledge: he grabs it. Is it far enough, or too far?
- [ ] Stand next to the dummy and use Vanish: the flash hits for 12.
- [ ] S and I from about three body widths away: he somersaults and kicks. Press U during the leap: he kicks sooner.
- [ ] After that kick lands, hold toward the dummy and press U again: a second kick. Does the bounce feel good?
- [ ] The same on a dummy that shields: he bounces off.
- [ ] "Hits you with" while the dummy is Yuzu now has all four. Knock its needles down with an attack.
- [ ] All of it facing left. Does his head or a pose look wrong anywhere?
- [ ] Halvard's and Talon's moves: nothing about them should be different, but for the one frame of Talon's neutral air.

### Yuzu's moves

Press 9 until you are Yuzu, and T for the dummy. Tilts are Shift + a direction + U, smashes a direction and U together.

- [ ] Stand, crouch, run and jump, facing both ways. Is this the capybara from your picture, in the style of this game?
- [ ] The ribbons swing behind his head and the claws glow violet, on his hand and on whatever is next to it.
- [ ] Movement: light and floaty next to Flak, high full hop, quick on the ground. Does it feel like Sheik?
- [ ] Every attack: U, the three tilts, the three smashes, U in a run, and the five aerials. Does one look stiff, or his head wrong?
- [ ] The same facing left.
- [ ] Claw attacks (forward air, dash attack, up smash) leave three violet stripes, kicks a pale streak.
- [ ] Forward smash next to the dummy and two body widths away: both kicks hit, 2 hits in the panel.
- [ ] Up smash right under the dummy: 17 damage and SWEETSPOT. With it at his side: 13.
- [ ] Up tilt with the dummy in front, then the same distance behind: his foot covers both sides.
- [ ] Shift + W + away from the dummy + U: he turns around first.
- [ ] Short hop, forward + U: the slash is out almost at once. Several in a row across the stage.
- [ ] Down air from a short hop: he drops on it with one leg straight down.
- [ ] O, then U: a stab with the claws for 3. Then D, A, W or S: four throws. Down throw, then jump and neutral air.
- [ ] Get knocked down and press U: a kick in front, then one behind.
- [ ] Forward smash KOs Flak from about 125%. Too weak, or right for him?
- [ ] "Hits you with" while the dummy is Yuzu: he uses his own attacks. It still turns into Flak for Shine.

### Marshal Talon's moves

Press 9 until you are Talon, and T for the dummy. Tilts are Shift + a direction + U, smashes a direction and U together.

- [ ] Every attack: U, the three tilts, the three smashes, U in a run, and the five aerials. Does he feel like the heavy?
- [ ] Is his whole body in each of them? Is there one that still looks stiff, or one where his head or wings look wrong?
- [ ] The same facing left.
- [ ] His new fists while he stands, runs and shields: better than the open hands?
- [ ] Up tilt and up smash with the dummy in front, then the same distance behind: they cover both sides.
- [ ] Shift + W + away from the dummy + U: he turns around and claps behind him.
- [ ] Forward smash next to the dummy: 17 damage. At the end of his leg: 20. It KOs Flak from about 70%. Too early?
- [ ] Jump at the dummy, forward + U: both heels at full stretch do 18, with a brass star and SWEETSPOT. Too easy or too hard?
- [ ] Short hop next to the dummy and press U on the way down: both punches hit, 2 hits in the panel.
- [ ] Back air: he looks behind him while he hits.
- [ ] Jump over the dummy, S + U: the fists drive it into the floor. The arms and head do not.
- [ ] O, then U: a punch to the stomach for 3. Then D, A, W or S: four throws.
- [ ] Up throw at 30 to 100%, jump, any aerial. Down throw, then neutral air. TRUE COMBO in the panel.
- [ ] Dummy on shield: forward smash takes a big bite out of it, but he can be hit back.
- [ ] Get knocked down and press U: a hook in front, then a kick behind.
- [ ] "Hits you with" while the dummy is Talon: he uses his own attacks. It still turns into Flak for Shine.


### Halvard's moves

Press 9 until you are Halvard, and T for the dummy. Tilts are Shift + a direction + U, smashes a direction and U together.

- [ ] Every attack: U, the three tilts, the three smashes, U in a run, and the five aerials. Do they feel as good as Flak's?
- [ ] Run, facing both ways: does it still match your picture?
- [ ] Every sword trail is dark purple and lighter at the tip, also on smashes. Dark enough? Light enough at the edge?
- [ ] Do the attacks look like cuts now, with a straight wrist? Slow motion or stepping frame by frame shows it best.
- [ ] Up tilt: he folds down, throws himself up with the sword and lands turned after it. Is all of him in it?
- [ ] Up air: a backflip under the blade. Too much, or right? Try it out of a short hop too, and land in the middle of it.
- [ ] Both of them with the dummy in front, then the same distance behind: they hit equally far on both sides.
- [ ] All other attacks: is the wind-up and follow-through strong enough, or is there one that still looks stiff?
- [ ] His head: does it look natural in every attack, facing left as well as right? Forward tilt, down tilt, dash attack, up smash
      and neutral air were the worst before.
- [ ] Back air: he looks at the target behind him while he cuts.
- [ ] Neutral air: his whole body leans the way he faces, through both cuts.
- [ ] Forward smash the dummy from right next to it, then from about two and a half body widths away: 14 damage, then 20
      with a lilac star, a purple ring and TIP in the panel. The tip KOs Flak from about 80%.
- [ ] Dummy at 40%. Down tilt next to it, jump, neutral or forward air. At 60% the same after a jab.
- [ ] The same with the tilts. Is the tip too easy or too hard to land?
- [ ] 1 shows the boxes: box 0 is the tip, and the red shapes stay on the sword for the whole swing.
- [ ] Shift + W + away from the dummy + U: he turns around and cuts behind him.
- [ ] Short hop next to the dummy and press U: both cuts hit, 2 hits in the panel.
- [ ] Dummy at 60%. Jump over it, S + U: the tip drives it into the floor and it bounces up. Lower down, the blade does not.
- [ ] O, then U: a headbutt for 3. Then D, A, W or S: four throws.
- [ ] Up throw at 30 to 100%, jump, up air: TRUE COMBO. Down throw, then neutral or forward air: the same.
- [ ] Get knocked down and press U: he spins on the floor and cuts on both sides.
- [ ] "Hits you with" now works while the dummy is Halvard. It still turns into Flak for Shine.
- [ ] Play Flak for a moment: his punches and kicks are now drawn exactly where they hit.

### Combat, step 5

Press T for the dummy. New options: Stands, Tech, On the floor, and "At the stage wall" under "Hits you with".

- [ ] Dummy at 30%, forward smash it mid-stage. It lands flat, and the hit panel says "missed, no press".
- [ ] Tech "In place", "Roll in" and "Roll out", same hit: it lands on its feet, or rolls that way, see-through while untouchable.
- [ ] Tech "Random, or miss", same hit: read what it does and catch it. The panel says "tech chase" if it was not a true combo.
- [ ] "Hits you with" forward smash, your percent 40. Tap J just before you land: you tech, and the panel says how many frames before.
      Hold A or D as well: you roll.
- [ ] Tap J twice, once far too early and once in time: no tech, "missed, locked". Tap once, more than 20 frames early: "missed" and the number.
- [ ] Do not tech. On the floor: A or D rolls, W stands up, U kicks both ways.
- [ ] "Hits you with" At the stage wall: stand still for a second and you are thrown at the right wall. J before you touch it: you
      stick to it. J with W or Space held: you leap off. No J: you bounce off.
- [ ] Stands "On the right ledge", percent 60. Walk off the right edge (Shift + D), then A + U at once: a back air into the wall.
      With Tech on it saves itself. With Tech "Never" it bounces out, and from about 120% that kills it.
- [ ] "On the floor" Getup attack: stand next to it after a knockdown and get kicked, or shield it.
- [ ] 9 for Halvard and Talon: they tech, roll and get up the same way, with their own roll lengths.

### Combat, step 4

Press T for the dummy. Its new options are Shield, Shield health, Mash out of grabs, and the grabs under "Hits you with".

- [ ] Your spec's 10 damage on shield, shieldstun 6, is in the automated tests, along with every rule below.
- [ ] Hold J: the bubble shrinks and turns red. Let go: 15 frames of "shield_off", then "wait". J then Space, or J then O: at once.
- [ ] Hold J and push A, S or D: the bubble moves that way. Shift + W moves it up. W alone jumps.
- [ ] Dummy Shield "Always up". Jab it: "4.0, blocked", shieldstun 3, advantage -10, no percent. Both slide apart.
- [ ] Forward smash it: -19, so it could punish you. Shine it: +2, so you go first. A neutral air that hits just before you land: about even.
- [ ] Shield with your back near the edge of a platform or the stage while the dummy hits you ("Hits you with" forward smash):
      you slide off and fall, and can jump, air dodge or attack right away.
- [ ] Shield health 14, stand about a body's width away and down tilt (Shift + S + U): it hits the feet under the shield.
- [ ] Shield health 5 and forward smash it: the shield bursts, the dummy flies up and lands dizzy with stars. Or hold your own J for 4 seconds.
- [ ] O next to the shielding dummy: you grab it anyway. J + U grabs too.
- [ ] While holding: U pummels for 3. D, A, W and S throw forward, back, up and down (facing right).
- [ ] Run at the dummy with D held and press O: you hold it, and only a new push throws.
- [ ] Do nothing after a grab: it gets out after 75 frames at 0%, 195 at 100%. With "Mash out of grabs" on: about 35 and 90. The panel counts it down.
- [ ] Set the dummy's DI to In, then Out, and throw it forward: the path bends, and it still flies away from you.
- [ ] "Hits you with" Grab and pummel: mash everything to get out. Then try to DI its four throws.
- [ ] Up throw at 40 to 100%, then jump and neutral air or up air: TRUE COMBO, and harder once the dummy's DI is on In or Out.
      Down throw at any percent, then neutral air or up tilt: the same, but with fewer timings that link.
- [ ] Shield "Up after each hit": your combo is real only if the next hit lands before the bubble.

### Combat, step 3

Press T for the dummy. "Hits you with" makes it attack you about once a second, so you can practice on yourself.
It changes character for that only if it does not have the attack you picked.

- [ ] Your spec's hit (10 damage to 50%, weight 100, KBG 100, BKB 20) is in the automated tests: 80 / 32 / 6 / 2.4 and
      tumble standing, 53.6 / 21 and no tumble crouching.
- [ ] Tick the dummy's Crouch box and hit it: the panel says "crouched KB", and it is 0.67 of the standing value.
- [ ] "Hits you with" forward tilt, your percent 30. Stand: you are launched. Hold S: you slide and stay on the ground.
- [ ] Your percent 60. Tap W twice in the freeze: "2 inputs, 2.0 units" and "turned 4". You start where you were hit.
- [ ] Hit the dummy from the front with its DI and SDI both on "In, toward attacker": it never ends up behind you.
      The exception is a dash attack at low percent, which slides you under it with DI and SDI off too.
- [ ] Your percent 80. Hold W + D in the freeze of a hit from the right: "turned 18", and you fly steeper. A + S: 18 the
      other way, flatter. Only A or only D: 11, 9 from DI and 2 from the push. Below 80 knockback A + S keeps you on the floor instead.
- [ ] Dummy at 110%, DI none, forward smash: "KO if no DI", lightning, and it dies. Set DI to "Best for survival": it lives.
- [ ] Dummy at 140%, forward smash: "KO" and slow motion, whatever its DI.
- [ ] Set the dummy's DI to Random and try to follow up on it.
- [ ] Down air it with SDI on Out: the later hits still land.

### Combat, step 2

Dummy weight 100 for the numbers. In the air, attack plus a direction, or the right stick or `;` plus a direction.

- [ ] Short hop each aerial and land in the middle of it: `landing_attack` lasts 6 frames for neutral air, 7 up, 8 forward
      and down, 9 back. Pressing shield as you land changes nothing.
- [ ] Attack 1-3 frames before landing, or land at the very end of an aerial: `landing`, 4 frames.
- [ ] Up air: Flak is upside-down, head to the ground, and both legs kick up. The second kick is the strong one.
- [ ] Boxes on (1): in every attack the red sticks out well past the yellow head and body.
- [ ] Attacks land more easily, close up and at the edge of their reach. If one now feels too big, change its
      `radius` in the editor (4).
- [ ] Neutral air at 0%: knockback 39.8 early, less after frame 7. Back air: 45.8.
- [ ] Hold jump and attack while rising: still a full hop. Tap jump and attack: still a short hop.
- [ ] Fast fall and drift work during an aerial.
- [ ] Down air onto the dummy, land, shine: TRUE COMBO.
- [ ] Up tilt at 40%, jump, up air: both hits land.
- [ ] Meteors: knock the dummy up, down air it with "Jump out of meteors" ticked: it jumps out 9 frames after
      the last hit.
      Untick `meteor_cancel` for Down air in the editor (4): now it cannot.

### Ledge dodges, camera and KO fire

- [ ] Fall off the right edge, then air dodge back toward the stage (A + J): Flak grabs the ledge. Also from below with W + A + J.
- [ ] Air dodge away from the ledge: no grab. Air dodge from just above the edge onto the stage: he slides in as before.
- [ ] Stand next to the dummy: both have room around them. Walk to the far end: both stay in the picture.
- [ ] Dummy at 60%, forward smash: the view opens up and follows him, and closes in slowly afterward.
- [ ] Dummy at 130%, forward smash: close-up in the freeze, then the view pulls back with him, and fire shoots in where he
      crosses the line. Try up smash for the top, and fall off the edge for the bottom.
- [ ] On every KO the fire comes straight out of the edge of the screen, with no sky behind its root.

### Hop aerials, reverse rush, hitfalls, KO effects

- [ ] Jump + attack together (Space + U), with and without a direction: a short hop, aerial out on the first air frame.
      Holding jump makes no difference.
- [ ] Run right, flick left, then jump: Flak faces left and keeps flying right. On the keyboard keep D down, tap A,
      then Space.
- [ ] The same with attack and jump together, stick forward: a back air that hits ahead of you.
- [ ] Dash back and forth, then jump late: he still jumps back the way he is dashing.
- [ ] Neutral air the dummy, holding down as it hits: he drops at once. Without down he does not.
- [ ] Set the dummy to 140% and land a forward smash: red lightning, slow motion, zoom, and "KO" in the hit panel.
      Untick "Slow motion on KO hits": only the lightning is left.
- [ ] Run, let go, and attack while `skid` shows: a jab, or a tilt with the stick tilted. Both keep sliding.

### Turnaround up tilt and skid smashes

- [ ] Stick up and behind plus attack (Shift + W + A + U facing right): `utilt` from frame 1, facing the other way.
- [ ] Up and in front, or straight up: no turn.
- [ ] Run, let go, then flick any way with attack while `skid` shows: that smash comes out and keeps sliding.
- [ ] The same after a short dash, while Flak is still sliding.
- [ ] Run and attack with the stick held forward: still `dash_attack`.

### Combat, step 1

The dummy starts mid-stage. For these numbers set its weight to 100. R puts both fighters back.
Attack is A or U, special is B or I. `;` with a direction is a smash on the keyboard.

| Move, fresh | Knockback at 0% | Hitstun | Hitlag | Knockback at 80% |
|---|---|---|---|---|
| Jab | 19.7 | 7 | 4 | 53.3 |
| Up tilt | 53.7 | 21 | 7 | 147.8, tumble |
| Up smash | 78.4 | 31 | 9 | 203.8, tumble |
| Shine | 75.4 | 30 | 4 | 75.4 |

- [ ] The hit panel shows the numbers above. R also makes every move fresh again.
- [ ] Jab 10 times in a row: damage falls from 4.0 to 2.2.
- [ ] Pause and step through a hit: both freeze for the hitlag, then the victim launches and hitstun counts down.
- [ ] Red hitboxes follow the hands and feet, and yellow hurtboxes follow the body.
- [ ] Forward tilt at 0% slides the dummy along the ground. At 80% it launches at 44 degrees.
- [ ] Hold attack on a smash: it charges up to 60 frames and does up to 1.37x damage.
- [ ] Shine, then jump: `shine` ends from frame 4. Advantage reads about +28.
- [ ] Land a second hit before the dummy can act: the panel says TRUE COMBO. Too late: it says by how many frames.
- [ ] Down smash at 40%: the dummy is launched, knocked down where it lands, and gets up. At 80% it flies off the stage.
- [ ] 4, then pick a move in the list: change its damage and hit again. Reload restores it.

Clashes need two attackers: change the dummy to Flak and play it with a second gamepad, or rely on the
automated test.

### Movement

**Ground**
- [ ] Shift + direction (or a slow stick push) walks. A flick dashes.
- [ ] Flick left and right during a dash: each reversal shows `dash` frame 1 at full speed.
- [ ] Hold a dash: `dash` lasts 11 frames, then `run`, reaching 2.2.
- [ ] Let go while running: `skid`. Reverse while running: `skid_turn`, not a dash.
- [ ] Flick forward again late in a dash with the stick released between: a new dash (foxtrot).
- [ ] Moonwalk: dash, roll the stick down and slowly to back, hold. Flak slides back while facing forward.
      Keyboard: tap a direction, hold Shift + the opposite for 3 or more frames, then release Shift.
- [ ] Dash off an edge falls. A standing slide stops at the edge.

**Jump**
- [ ] `jumpsquat` always lasts 3 frames.
- [ ] Tap jump, or hold it up to 7 frames: the same short hop each time. Hold longer: full hop.
      Flak rises 10.7 units on a short hop and 31.3 on a full hop.
- [ ] Paused: hold jump, press N seven times, let go, keep stepping. Still a short hop.
- [ ] Running jump goes further than a standing jump.
- [ ] Second jump works once and can reverse direction. No third jump.

**Fall**
- [ ] Flick down while rising: nothing. At or after the apex: velocity y becomes -3.4 at once.
- [ ] Down held since before the apex does not fast fall.

**Air dodge**
- [ ] In open air: speed starts at 3.1, times 0.9 each frame, then `helpless`.
- [ ] Wavedash: jump, then shield + down-diagonal on the first airborne frame.
      History reads `jumpsquat 3, jump 0, air_dodge 1`, then `landing_special` for 10 frames while sliding.
- [ ] Shallower angles slide further (hold Shift on keyboard).
- [ ] Waveland: air dodge down into a platform. Sliding off its edge cancels the lag.

**Platforms and shield**
- [ ] Flick down on a platform: drops on crouch frame 4. A slow tilt only crouches.
- [ ] Hold shield on a platform, flick down: drops at once, and you can jump right away.
- [ ] Hold down while falling: passes through platforms.
- [ ] Jump out of shield works.

**Ledge**
- [ ] Fall past a ledge facing the stage: grab. Again facing away: also grabs, and turns you around.
- [ ] Run off the edge and drift back: grab. Hold down while falling past: no grab.
- [ ] While hanging: hurtboxes blue for 37 frames.
- [ ] Toward climbs, shield rolls, jump jumps, away or down lets go.
- [ ] Ledgedash: let go, jump toward the stage, air dodge down onto it.
- [ ] Press 8, then try to grab the right ledge: you fall past it. Press 8 again and it works.

**Debug tools**
- [ ] 9 changes character. The state panel, hurtboxes and editor follow.
- [ ] 1, 2, 3 toggle the boxes, state panel and input display.
- [ ] P pauses. N steps one frame. Holding N repeats.
- [ ] To test inputs frame by frame: pause, hold the buttons you want, press N.
- [ ] 4 opens the editor. Change gravity and jump: it applies at once. Reload restores the file.
- [ ] 5 sets a buffer. With 5 frames, jump pressed just before landing lag ends comes out. With 0 it does not.
