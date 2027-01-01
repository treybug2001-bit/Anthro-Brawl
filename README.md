# Anthro Brawl

A 2.5D platform fighter: 3D models and stages, with all play on a flat plane. Six characters and a boss, five stages, real matches
for two to four, alone or in teams, against friends next to you or the computer, or against up to three friends far away, an Arcade run,
Survival and Break the Targets for whoever plays alone, nine short lessons for beginners, a training mode with a dummy and every number on screen, a replay of every match, and music for every stage.

| Character | Role | Who |
|---|---|---|
| Flak | Fast-faller | Dog, fighter pilot |
| Halvard | Swordfighter | Wolf, secret agent in a black suit and sunglasses |
| Marshal Talon | Heavy rushdown | Eagle, high ranking officer |
| Yuzu | Light, quick combo fighter, after Sheik in Melee | Capybara ninja |
| Bruno | Heavy grappler, a mix of Bowser and Donkey Kong | Bull, masked champion of the ring |
| Dr. Trotter | Slow, hard-hitting punisher, after Dr. Mario | Pig, family doctor |

All six have full movesets and their four special moves. The controls are in the game, in the options and in the pause menu, and can be changed.

## Play

![Bruno, Dr. Trotter, Marshal Talon, Flak, Yuzu and Halvard fighting on a rooftop at night](.launcher/launcher-hero.png)

Download `AnthroBrawl-Windows.zip` from the latest release on this page, unpack it anywhere and start `AnthroBrawl.exe`. It needs 64-bit Windows and
a graphics card with Vulkan. The game is not signed, so Windows may warn before the first start.

It is also set up for the [NWAH Launcher](https://github.com/DunchCraft/Nwah-Launcher), which installs it and keeps it up to date.

## Menus

- The game opens with its logo. Any key, button or click leads on, also before it is done, and decides whether you see keys or the buttons of your controller.
- The main menu: **Versus**, **Solo**, **Online** and **Training**, with Replays, Options and Quit in a small line below. Left and right move along that line.
- Beside them stands whoever you picked last, in his colors. Solo shows the boss, Online shows two fighters face to face, and in Training Halvard hits Flak,
  with the real damage and launch of that blow.
- **Go on** is at the top as long as a run of the Arcade or of Survival waits for you, and leads straight back into it.
- Lessons and the free training are both under Training, the controls are the first row of the options, and the rules open from the fighter select.
- **The mouse** works in every menu: point at a row to choose it, click to pick it, and click the left or right end of a value to change it. The right button goes
  back. The wheel goes through a list, and through stages, pages and the level of the computer. Fighters, colors, stages, replays and the labels at the bottom
  can be clicked too. The arrow goes away as soon as you press a key or a button. Matches are not played with the mouse.
- `view/title_screen.gd` is the main menu and the opening, with its colors and times at the top. `view/title_scene.gd` says who stands where beside it,
  `view/wipe.gd` is the line that sweeps from one menu to the next, `view/behind.gdshader` the blur, and `view/pointer.gd` the mouse.

## Lessons

- Lessons, under Training, teach the game step by step: moving, attacks, knockouts, short hops, getting back, shield and grab, staying alive,
  a first combo, and a first fight against an easy computer player. The very first time you start the game, Training is already chosen.
- Pick who to learn with at the top of the list. The combo is a different one for each fighter, and is ticked off for each one.
- H, or up on the D-pad, shows a step at half speed with the buttons in the picture. Any button hands it back to you.
- When something goes wrong, the lesson says what: jumped too high, grabbed too early, held it too soon.
- The pause menu can show a step, skip it, or begin the lesson again. With a step skipped, the lesson is not ticked off.
- All words, places and demonstrations are in `data/lessons.json`. `sim/lesson.gd` explains how to read it, so you can write your own steps.

## Solo

- **Arcade**, under Solo on the title: seven fights in a row, each a little harder. Two duels, a tag team with somebody you have beaten at your side, your rival,
  three tired opponents at once, your own reflection, and the boss. Who waits where is different every run.
- **The boss** is Ringmaster Magnus, a huge lion who took the whip from his tamer. Nobody can pick him. He has health instead of stocks, in a bar across the
  top. Blows hurt him but do not move him, and nobody gets hold of him. Every blow also fills the gold bar below. When it is full he staggers, and for a few
  seconds you can launch, grab and throw him like anybody else. At half his health he loses his temper: harder blows, shorter rests, and one blow straight after another.
- **Scenes**: the two of them have something to say to each other before the rival and before the boss, in their own voices, and every fighter has his own ending.
  The sentences go on by themselves. Enter, or A, leads to the next one at once, and Esc, or B, skips the whole scene. Whoever tries a fight again does not hear it again.
- On the fighter select, up and down set the difficulty: Easy, Normal, Hard or Brutal. It decides how well the computer plays, how many stocks both sides have,
  and what points are worth (times 1, 1.5, 2 and 3).
- Every fight lasts five minutes at most. If time runs out, you have lost, however far ahead you were.
- Points come from winning, knockouts, damage, your longest combo, stocks left and time left. Whoever never needs a continue gets a bonus at the end.
- A lost fight can be tried again as often as you like, but every continue takes half of your points. Leaving in the middle of a fight counts as losing it.
- On the map between the fights you can leave at any time. Go on with the Arcade, in the solo menu, brings you back to the same place, also after closing the game.
  There is one run at a time: a new one ends the old one, which still counts for the best scores.
- Best scores are kept for every fighter on every difficulty. One star: all the way through. Two stars: without a continue.
- Each fight is saved as a replay like any other match. Tab, or Y, on the points screen shows it.
- The fights, difficulties, rivals and points are in `data/arcade.json`. `sim/arcade.gd` explains how to read it. How the boss fights is in
  `data/bosses.json` and `sim/boss_brain.gd`, what makes him a boss in `data/characters/magnus.json`, and his moves are in `data/moves/magnus.json`.
- All scenes are in `data/scenes.json`, and `view/scenes.gd` plays them. After changing a sentence have it said again, see Voices.

**Survival**, also under Solo: one stock, no clock, and one opponent after the other until you fall. What counts is how many you have beaten.

- They come in rounds, each on another stage. When somebody is knocked out, the next one of the round flies in and the fight goes on. Some rounds bring two or
  three at the same time, and every fifth round is Ringmaster Magnus.
- Your damage stays with you from one opponent to the next. Every round you survive takes up to 50% off it, and Magnus 80%.
- The first ones play badly, arrive with damage and fly far. Later they play better, arrive fresh and hold out longer. After round 10 it goes on with harder
  versions of rounds 6 to 10, and never ends by itself.
- The screen before each round shows your damage, and the faces and levels of everybody who comes. In the fight the small faces below the damage of an opponent
  are those who come after him, and the number at the top is how many you have beaten in the whole run.
- Between two rounds you can leave, and go on later, also after closing the game. Ending the run in the middle of a round is the end of it, but everybody you
  have beaten counts.
- The best result of every fighter is in the table of best scores: the most opponents, and if they are level, the shorter time.
- Every round is saved as a replay of its own. Tab, or Y, at the end of a run shows the last one.
- The rounds are in `data/survival.json`. `sim/survival.gd` explains how to read it.

**Break the Targets**, also under Solo: ten targets on an obstacle course, one fighter, and the clock.

- Three courses: **Boot Camp** (easy), where Marshal Talon drills his recruits, **Big Top** (medium), high up in the tent of Ringmaster Magnus, and **Clockwork**
  (hard), up through a clock tower. All three are open from the start, for everybody.
- Any blow breaks a target, and so does whatever you throw. A grab does not. The clock starts at GO and stops with the last one.
- If you fall, you come back at the start. What is broken stays broken, and the clock runs on.
- Before the first try the picture shows you the whole course. During the run an arrow at the edge points at every target out of sight, and the row at the top says
  how many are left.
- **R, or Back on a controller, starts over at once,** with a short count. So does Start over in the pause menu.
- Every fighter has his own times to beat on every course, for gold, silver and bronze. Your best times are under Best scores, on the second page (left or right).
- A run you finish is saved as a replay, and Tab, or Y, on the end screen shows it. The last 20 stay, and they do not push out your matches.
- A course is a stage file like any other, with `targets` in it, and its id in the list `courses` in `data/settings.json`. `sim/targets.gd` says how a target is
  written down, and what can move it. The times are in `data/targets.json`.

## Matches

- The usual rules are 3 stocks and 8 minutes. Tab or Y on the fighter select changes them:
  stocks 1 to 10 or endless, timer 1 to 20 minutes or off, what happens when time runs out, single match, best of 3 or best of 5,
  starting damage, and launch power. Your choice is remembered. `data/rules.json` holds the usual ones.
- When time runs out, more stocks win, then less damage. Dead level means sudden death: one stock each at 300%, for those who are level at the top.
  The rules can also send every tie on stocks to sudden death.
- Two to four fight, everyone against everyone or in teams. On the fighter select, E or the right trigger adds a computer, and Q or the left trigger takes one away.
- Team battles: turn Teams on in the rules, and everybody is on the red or the blue side. T or the left shoulder button on the fighter select changes
  sides, and any split works, also one against three. A team is out with its last fighter, and the whole other team wins. Team damage, right below it in
  the rules, decides whether your attacks hit your own teammates or go right through them. It is off to begin with.
- Fighter select: left and right choose, Enter or A picks. Then you pick for the computers too, one after the other, and up and down set their level, 1 to 9.
- Others join by pressing A on their own gamepad: they get the place of a computer, or a new one. Back, before picking, gives the place to a computer again.
  Only one of you can play on the keyboard. A fourth gamepad gets the place of the keyboard.
- With three or four, whoever has no stocks left is out, and the match goes on until one is left. If only computers are left, Pause, End it here goes
  straight to the results, and whoever is ahead wins.
- Colors: C, or X or the right shoulder button, on the fighter select puts the next of five sets on your fighter, and the left shoulder button goes
  back (in a team battle it changes sides). The discs under his name show all of them. Two of the same fighter never look alike. Your last colors are remembered.
- Then comes the stage, or Random. Any of you can choose. Change stage is also in the pause menu and after a match,
  where a best of 3 or 5 goes on from where it was. Your last choice is remembered.
- Enter, P or Escape pauses, or Start on a gamepad. In training, Escape or up on the D-pad opens the menu, while P and Start only freeze the game.
- The keys for testing (boxes, frame step, value editor and so on) work in training only.

## Online

- **Host:** Online, Make a lobby. You get a code of five letters and digits. Give the same one to up to three friends.
- **Friends:** Online, Join with a code. Type it on the keyboard and press Enter, paste it with Ctrl+V, or pick the letters with a controller.
  Then everybody chooses a fighter, and the host picks the rules and the stage. You can begin with two, three or four.
- **The lobby stays open** until the host closes it. The code is also at the top left of the fighter select, and E or the right trigger copies it.
  Friends can join, leave and come back. Whoever comes in during a match waits, and gets a seat when the others go back to change fighters.
- **If a friend leaves in the middle of a match,** his fighter is out and the others play on. If the host leaves, it is over for everybody.
- Codes have no O, 0, I or 1. Whoever has the code can join and then knows the internet address of the host's home, so only give it to people
  you trust. Friends do not learn each other's addresses, as they all talk to the host only.
- **How they find each other:** five letters cannot hold an address. So both games go to [ntfy.sh](https://ntfy.sh), a free public message service, at a
  place worked out from the code. There they tell each other their addresses, locked with the code and not stored. After that the two games talk
  directly, and the match itself never goes over a server. If that service is down, only lobbies in the same house can be found. Another
  one can be set under `"meeting_places"` in `data/net.json`, also a server of your own (ntfy is open source). Everybody needs the same one.
- The first time, Windows asks if the game may use the network. Allow it, or nobody gets in.
- Everybody needs exactly the same version of the game, with the same numbers in `data/`. If not, it says so. The version is on the title, bottom right.
- **If the lobby is found but the games do not connect,** the routers are in the way. Usual ones let both in by themselves. A strict one, as on some
  mobile networks, may not. Let somebody else make the lobby, or use another connection.
- **With three or four, the one with the best connection should be the host.** Everything goes through his game, so what one friend does
  reaches another by way of him, and takes as long as both ways together.
- The game asks the host's router to open one port (UPnP) while the lobby is open. `"open_router": false` in `data/net.json` stops that.
- Your own presses take effect after 1 to 5 frames, depending on the ping. Online, Input delay sets it by hand. Your friends' are guessed until they
  arrive, and if the guess was wrong the last frames are played again, up to 8 of them. That is rollback.
- The menu does not pause an online match. If the connection to a friend breaks, the match stands still for him: 9 seconds with two players, 5 with more.
  Then he counts as gone.
- To try it alone, start the game two to four times on one computer, make a lobby in one and join in the others. Keys go to the window in front.

How it works, for changing it: `net/code.gd` makes the codes, `net/finder.gd` brings the games together at a meeting place (`net/meeting.gd`),
`net/link.gd` lets friends in and `net/peer.gd` keeps the line to each of them, `net/rollback.gd` guesses and plays again, `sim/keeper.gd` keeps and
restores the whole simulation, `view/shown_once.gd` makes sure every hit is seen and heard once, and `view/online.gd` runs lobby and matches. The host is in
the middle: he passes everybody's inputs on to the others, and presses "gone" (`Pad.GONE`) for whoever has left, so that he goes out on the same frame
in every game. Twice a second the games compare a fingerprint of the match. Should they ever differ, the host's version counts and is sent over. For
that to work, the simulation may only depend on its own state and the pads: no `randf()`, no clock, no views.

## Replays

- Every match is saved by itself, here and online. Replays on the title lists them, the newest first. After a match, Tab or Y in the results
  shows it at once. After an online match your friends are waiting there, so you find it in the list instead.
- While you watch, up to four times as fast or as slow as a quarter:

  | | Keyboard | Gamepad |
  |---|---|---|
  | Pause, go on | Enter, Space or P | A or Start |
  | 5 seconds back or ahead. While paused, one frame | Left, right | Left, right |
  | Faster, slower | Up, down | Up, down |
  | Shortly before the next knockout | Tab | Y |
  | Leave | Escape | B |

- The line at the top has a mark for every lost stock, in the color of whoever lost it. It hides after a moment. Going frame by frame does not bring it back.
- The last 100 matches are kept. Tab or Y in the list gives one a star, and those with a star are never cleared away. Delete or X, twice, puts one
  into the recycle bin.
- Matches that you break off are saved from 20 seconds on, also when you close the game or a friend leaves. Lessons and training are not saved.
- **Online everybody saves his own copy,** and all copies show the same match. Nothing is sent for it, and there is no address in the file.
- **To give one to a friend,** press E or the right trigger in the list. That opens the folder. A file is a few thousand bytes, and he puts it into his.
- **After an update, older replays may stop working.** A replay is not a video. It holds the presses, and the game plays the match again from them. When a
  fighter in it, his moves, the stage or the shared numbers have changed since, it would become another match. Such replays stay in the list, dimmed.
- How many are kept, the speeds and the jumps are in `data/replays.json`. `sim/recording.gd` is what is written down and how it goes into a file,
  `view/replays.gd` keeps the files, and `view/playback.gd` shows them. About once a second the replay is compared with a fingerprint of the real match. If the
  game itself has been changed so that it goes another way, it stops there and says so.

## Stages

| Stage | What it is like | Floor | Blast lines: sides, top, bottom |
|---|---|---|---|
| Airstrip | Three platforms, and open air underneath | 140 wide | 190, 170, -110 |
| Hidden Springs | Small and flat, no platforms, on a cliff whose walls go all the way down | 120 wide | 172, 165, -105 |
| Midnight Rooftop | Wide. Two window lifts go up and down, a drone flies from side to side | 168 wide | 212, 186, -118 |
| Trotter General | Dr. Trotter's hospital roof. Wide, with one low platform on each side | 176 wide | 214, 178, -114 |
| Bruno's Ring | A wrestling ring in a full arena. The floor goes on past both sides, so nobody can fall out below | ring 172 wide, 8 high | 190, 172, none |

- A stage is one file in `data/stages/`, plus its id in the list `stages` in `data/settings.json`. `solids` are floors with walls,
  `platforms` can be jumped through. `"floor": false` makes a solid without a top to stand on, like the tower under the rooftop.
- `route` in a platform makes it move: its stops, how many frames each leg takes and how long it rests. The simulation works its place out
  from the frame number alone, so it is the same in every match and in every test.
- `look` holds sky, lights, haze, clouds, steam, leaves and beacons. Whatever is left out is as on the airstrip (`LOOK` in `view/stage_view.gd`).
- A floor that reaches past both side lines closes the stage below: there is no line down there, and `bottom` only says how far the camera may look.
  Such a floor has `"walls": false`, because it has no end to bump into.
- `ropes` in `look` are drawn by `view/ropes.gd` and give way to whoever goes through. `audience` fills the seats (`view/audience.gd`), and
  `announcers` are the desks and who sits at them (`view/announcers.gd`). They are only there to look at.
- `spots` in `look` are lamps that light one place. `"only_fighters": true` makes `rim` or `fill` a light that falls on nobody and nothing but the
  fighters, so that a stage can be dark without hiding them.
- The model is `models/<id>.glb`. A platform that moves is a node named `Platform0`, `Platform1` and so on, built around the middle of its top.
- On the courses for Break the Targets a platform can also `swing` like a trapeze or go round in a `circle`. `cables` in `look` are what it hangs on, and `turning`
  are wheels of the model that turn by themselves.

## Music

| Song | Where | |
|---|---|---|
| Before the Bell | Title | 100 beats a minute, D minor. Piano and clean guitar, then an anthem with strings and lead guitar |
| Pick Your Fight | Fighter and stage select, results | 130, E minor. Funky riff, slapped bass, organ stabs |
| Full Throttle | Airstrip | 165, E minor. Bluesy hard rock with a wah solo |
| Steam and Steel | Hidden Springs | 178, B minor. Two lead guitars in call and answer, double bass drum, Hammond organ |
| Midnight Toccata | Midnight Rooftop | 172, C minor. Pipe organ, harpsichord and strings trade runs with the guitars |
| Code Red | Trotter General | 176, D minor. Fast metal over the beep of a heart monitor, which stops for a moment in the middle |
| Main Event | Bruno's Ring | 126, C sharp minor. Slow and heavy, stomp, stomp, clap |

- Nothing is recorded or borrowed. `art/sound/music/songs.py` has every note as text, `score.py` explains how to read it and mixes the band, and
  `band.py` is the band: strings, amps, drums and organs made by arithmetic. To make a song again, or all seven without a name:

      blender -b --factory-startup --python art/sound/music/make_music.py -- airstrip
      Godot_console.exe --headless --path . --import

- `art/sound/music/check.py` reads all songs without playing them. It tells if a bar does not add up, and which long notes rub against their chord.
- **Your own songs:** put `airstrip.ogg` or `airstrip.mp3` in `music/` in place of ours (or `springs`, `rooftop`, `hospital`, `arena`, `menu`, `select`;
  only one of the two kinds) and import. In the `.json` next to it, `loop_from` is the second the song goes back to when it ends, and `level_db` makes it louder
  or quieter. Cut the end of the file where it should jump back.
- `data/music.json` says which songs the menus have, how loud music is against sounds, how far it steps back in the pause menu, and how much each hit
  pushes it down. Each stage names its song in `"music"`. `view/music.gd` plays them.

## Voices

| | Personality | Says things like |
|---|---|---|
| Flak | Confident and snarky | "Wait, were you trying?" |
| Halvard | Serious, a lone wolf | "No partners. No mistakes." |
| Marshal Talon | A military man who always follows his orders | "Nobody ordered a retreat!" |
| Yuzu | A ninja determined to win, no matter what | "Again! Until I win!" |
| Bruno | A huge brute, dumb as a rock, and only cares about his muscles | "Thank you, biceps!" |
| Dr. Trotter | A cheerful family doctor who treats every fight like an appointment | "Take two and call me in the morning!" |
| Ringmaster Magnus, the boss | A grand showman with perfect manners, until he loses his temper | "My ring, my rules." |

Everybody has 34 to 40 lines, shouts and groans: when he is picked, before a match, after a knockout, when he comes back, when he wins, for his
special moves, and for blows he deals and takes. His mouth moves with them.

- **The voices are made by a computer**, with [Qwen3-TTS](https://github.com/QwenLM/Qwen3-TTS), whose license (Apache 2.0) allows this. They were made
  up from a description of each fighter and are not copies of a real person. If you publish the game somewhere that asks about generated content, say so.
- `art/sound/voices/lines.json` is the script: every line, how it is meant, and a description of each voice. After changing a line, have it said again
  (`flak`, `ko` and `flak_ko_2` all work, or nothing for all of it), then import:

      python art/sound/voices/make_voices.py flak_ko_2
      Godot_console.exe --headless --path . --import

  The top of `make_voices.py` says what it needs. On this computer that is in `D:/AI/Code/voice-tools`, and `env/Scripts/python.exe` in there is the
  Python to use. Every line is said eight times. The take with the right words, the right length and the most of his voice is kept.
- What they say in the scenes of the Arcade is in `data/scenes.json`, because the game shows it as well. `scene` has all of it said, `flak_scene` what Flak
  says there, and `flak_scene_talon_rival_1` one sentence. Without a recording the words are only shown, for as long as it takes to read them.
- `art/sound/voices/people/` holds how each of them talks, shouts and suffers. All lines are said with those voices. `cast_voices.py` makes up new ones.
  `body` in `people.json` makes a man bigger than any real one: Bruno is about 40% bigger, a little slower, and rougher. Magnus is about 20% bigger.
- **Real people:** record a line, give it the name of ours in `voices/` (`flak_ko_2.wav`, also `.ogg` or `.mp3`, but only one of each name) and import.
  `flak_ko_4.wav` would be one more remark after a knockout, and is found by itself.
- `data/voices.json` says when they speak, how often, how loud and what goes before what. `view/voices.gd` does it.

## Controls

- Every prompt shows icons of what you are holding: keycaps, or the buttons of your controller. Touch the other one and they switch.
  They are drawn by `view/icons.gd`, so there are no picture files. They follow your own controls once you change them.
- Options, Controller icons: Xbox, PlayStation, Nintendo, GameCube, or Automatic, which goes by the controller's name (Xbox if it says nothing).
- Options, Change controls: pages for the keyboard, controllers 1 to 4 and the training keys. The Controls pages lead there too.
  Pick a slot and press the new key or button within 5 seconds. Escape leaves it as it was. Tab, X or Y empties a slot.
- Something already in use trades places, so nothing is lost by accident. The last button for Pause cannot be removed.
- Back to the usual controls puts one page back. The usual ones are in `data/controls.json`. Yours are saved with your other choices.
- Options, Rumble: controllers shake with hits, blocks, grabs, techs, charged smash attacks and knockouts, 0 to 10. Only the one you touched last
  shakes. `data/rumble.json` says how much for what, and `view/rumble.gd` plays it.
- `view/controls.gd` holds who does what, `view/device_input.gd` reads the devices, and `view/prompts.gd` writes text with icons,
  for example `"{attack} kicks sooner"`.

## Picture

- Options, Picture. The fight goes on next to the list, so you see at once what each row does, with the frame rate at the top right.
- Quality: Low, Medium, High, Your own, or Automatic. Automatic starts high and goes down by itself within seconds if the graphics card cannot
  keep up with 60 pictures a second. Changing a single row makes it Your own.
- On our machine (RTX 4070, Hidden Springs, 1920 x 1080) one picture takes the graphics card 1.4 ms on High, 0.95 on Medium and 0.56 on Low.
  In version 1.1.0 it was 2.2 ms, because the light of the sky was worked out anew for every picture.
- Sharpness, edges, shadows and light can be set one by one. If the game is too slow, sharpness helps most.
- Frame limit, waiting for the screen, smooth drawing, full screen and a frame rate counter are there too. All of it is remembered.
- None of this changes the game itself, which always runs at 60 steps a second. Two people online can use different settings.
- The levels are in `data/picture.json`, and `view/picture.gd` applies them.

## Layout

| Folder | Contents |
|---|---|
| `data/` | Every number: characters, moves, shared rules, state table, animation table, stage, settings |
| `sim/` | The 60 Hz simulation. No nodes, no delta time, no engine physics |
| `net/` | Codes, finding the other games, the connections between them, and rollback |
| `view/` | 3D drawing, camera, device input, menus, online lobby, debug tools. Reads the simulation, never drives it |
| `models/` | Characters and stage, exported from Blender. Each fighter has a painted skin (`_skin.png`) and its relief (`_relief.png`). His other colors are the `.webp` files |
| `art/blender/` | Scripts that build the models, rigs and animations, plus editable `.blend` files |
| `music/`, `art/sound/music/` | The songs, and the notes and instruments they are made of |
| `voices/`, `art/sound/voices/` | What the fighters say, and the script, the voices and the program that says it |
| `view/logo/`, `art/logo/` | The logo, whole and in the parts that land one after the other, and the script that draws them |
| `sounds/`, `art/sound/` | The sounds, and the scripts that make them: `Godot_console.exe --headless --path . --script res://art/sound/make_sounds.gd`, and for unarmed blows, knockouts, the crowd and the lion `blender -b --factory-startup --python art/sound/make_hits.py`, `make_kos.py`, `make_crowd.py`, `make_beast.py` and `make_targets.py` |
| `tests/` | Headless mechanic tests |
| `tools/` | Making a release, matches between computers to judge the balance, and shortcuts to any fight of the Arcade and any round of Survival, and a search for the fastest way through a course |
| `.launcher/` | Pictures and text for the NWAH Launcher |

Opening the project in the Godot editor once imports the models. From the command line:

    Godot_console.exe --headless --path . --import

Run the tests (movement, combat, shields and grabs, rolls and ledge attacks, techs, each fighter's moves and specials, drawing, the way from one animation into the next, what bodies do by themselves, camera, matches, three and four players, team battles, menus, colors, lessons, controls, rumble and picture settings, the computer player,
replays, online play, random play):

    Godot_console.exe --headless --path . --script res://tests/run_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_combat_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_shield_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_escape_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_tech_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_halvard_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_talon_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_yuzu_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_bruno_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_trotter_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_specials_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_flak_specials_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_halvard_specials_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_talon_specials_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_bruno_specials_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_trotter_specials_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_view_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_flow_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_manner_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_pose_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_life_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_face_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_camera_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_match_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_crowd_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_crowd_view_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_team_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_team_view_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_spark_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_sound_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_menu_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_title_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_mouse_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_arcade_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_boss_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_scene_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_solo_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_survival_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_survival_view_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_target_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_target_view_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_color_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_lesson_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_feel_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_controls_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_stage_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_stage_view_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_music_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_voice_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_cpu_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_combo_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_recording_tests.gd
    Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run_replay_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_net_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_online_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_online_crowd_tests.gd
    Godot_console.exe --headless --path . --script res://tests/run_online_crowd_tests.gd -- crash
    Godot_console.exe --headless --path . --script res://tests/run_online_crowd_tests.gd -- teams
    Godot_console.exe --headless --path . --script res://tests/run_random_tests.gd

`run_net_tests.gd` plays over a pretended internet with delay, loss and routers. `run_online_tests.gd` starts a second real game by itself
and plays a match against it, `run_online_crowd_tests.gd` starts three. All bring their own small meeting place, so no test needs the internet.

Add `-- 1/3`, `-- 2/3` or `-- 3/3` to any but the online and random ones to run a third of the tests, so the thirds can run side by side. The combo tests take
two names instead, attacker first: `-- flak halvard`. All twenty-five pairs in a row take several minutes. The replay tests have four parts, `-- 1/4` to `-- 4/4`.

After changing a move, let the computer play itself (level, seconds, and any number for other matches) and see who wins:

    Godot_console.exe --headless --path . --script res://tools/fight.gd -- 9 60 1

Try one fight of the Arcade without winning all those before it (fighter, difficulty, number of the fight). Your own run and best scores stay as they are:

    Godot.exe --path . --script res://tools/arcade_fight.gd -- flak normal 7

The same for a round of Survival (fighter, number of the round, damage you already have):

    Godot.exe --path . --script res://tools/survival_round.gd -- flak 6 40

Find a fast way through a course by trying, after changing it or somebody's movement (course, fighter, and the order of the targets):

    Godot_console.exe --headless --path . --script res://tools/target_times.gd -- camp flak 1,3,4,2,5,6,7,8,10,9

Make a release. It needs Godot's export templates (Editor, Manage Export Templates). First raise `config/version` in `project.godot` and both versions
in `export_presets.cfg`, or old and new copies would meet online:

    powershell -ExecutionPolicy Bypass -File tools\release.ps1 -Godot C:\path\to\Godot_console.exe

Then publish a GitHub release with `build/AnthroBrawl-Windows.zip`. Always keep that file name: the launcher looks for it.
`.launcher/` is read from the `main` branch, so its pictures and text change without a release. New pictures:

    Godot.exe --path . --resolution 1920x1080 --script res://art/launcher_art.gd

The logo is drawn by a Python script (it needs Pillow, NumPy and SciPy, and the font Impact). After it, the same import as for the stages below:

    python art/logo/make_logo.py

Rebuild a model, from `art/blender` (`flak`, `halvard`, `talon`, `yuzu`, `bruno` or `trotter`), a stage (`airstrip`, `springs`, `rooftop`, `hospital`
or `arena`), or a course for Break the Targets (`camp`, `circus` or `clock`):

    blender -b --factory-startup --python export.py -- flak
    blender -b --factory-startup --python stage.py -- springs

Take new pictures of the stages and courses for the menus, then import them. With `-- camp` at the end only of that one:

    Godot_console.exe --path . --resolution 1600x900 --script res://art/stage_cards.gd
    Godot_console.exe --headless --path . --import

What every full moveset must pass, whoever it belongs to, is in `tests/moveset_base.gd`.

After changing only animations in `anims.py` or an `anims_<character>.py`, this is quicker and keeps the model:

    blender -b --factory-startup --python export.py -- flak clips

After changing only how he looks (colors, clothes, fur, a face), this is the one to use. It hangs a new body on the bones and animations he already has:

    blender -b --factory-startup --python export.py -- flak skin

Without `skin` his animations are made again too, and `clear.py` then moves hands and feet by a hair, so what hits and where he can be hit moves
along. `skin` leaves both exactly as they are. New bones may be added for new loose parts, like a tail, since no clip moves those. It stops if any other
bone is missing or somewhere else. `CLOTH` in `view/fighter_view.gd` says which loose parts swing, and how stiffly.

This overwrites the `.glb`, the two `.png` files and the `.blend`. If you edit a `.blend` by hand, export it from Blender instead.
Set `FIGHTER_OUT` to another folder to try something without touching the game.

How a fighter gets his skin: `flak.py`, `halvard.py`, `talon.py`, `yuzu.py`, `bruno.py` and `trotter.py` make the shapes and say what each part is made of.
`grain.py` holds the materials (fur, feathers, cloth, leather, fleece, metal, horn, and `sewn` for stitches), `skin.py` lays the
model flat and paints both pictures. It prints how much of a part is painted twice, which should stay under half a percent.
In the game `view/fighter.gdshader` draws it, and `SHEEN` in `view/skin.gd` lists the only materials with any shine.
`locks.py` grows loose fur and feathers out of a part (`grow_on`): where, which way, how long and how thick. Each lock is a real little blade, colored
like the skin at its root. `skin.py` keeps the locks of one part together in the picture, or they would glitter from afar. Folds come from `creases`,
`drape` and `tension` in `sculpt.py`, and `sleeve_folds` and `leg_folds` in `parts.py` put them at the elbows and knees.
`edge_light` and `shade_light` in `view/fighter.gdshader` are how strongly a fighter's upper edges light up, and how much of his color he keeps in the shade.
`HIDDEN` in `skin.py` is how light a place gets that another part covers while he stands still, like a shoulder under its epaulette.

Other colors: `data/colors.json` lists five sets for each fighter. `paint` names the colors of his Blender script that change, `chips` are the three
on his disc in the menu, and `eyes` changes his irises. To paint one set, or `all` of a fighter, and then import them:

    blender -b --factory-startup --python colors.py -- flak star
    Godot_console.exe --headless --path . --import

That takes about 50 seconds for each set. After a change to a fighter's shape all his sets have to be painted again. `view/colors.gd` decides who
wears what. The simulation knows nothing of it.

Faces: `face_bones` and `Mouth` in `parts.py` give a model its jaw, lids, brows, lips and ears. The model is made with an open mouth
and shut eyes, and `view/face.gd` sets the expression on every frame. All moods, which state gets which, and what is special about each
fighter are in `data/faces.json`. The simulation never reads it. `moves` there says which face a move gets from which frame on, for everybody or for
one fighter, and `clips` does the same for a gesture and a victory. A move without an entry goes by its hitboxes.
A new character's `.glb.import` needs `animation/fps=60`. Godot's default of 30 draws fast swings away from their hitboxes. The `.webp.import` files
of new colors need the same settings as the old ones, above all `mipmaps/generate=true`, or the skin flickers from afar.

`data/states.json` holds each state's duration, interrupts (rule, first frame allowed, in priority
order) and allowed transitions. An unlisted transition is refused and shown in red on screen.

`data/moves/<character>.json` holds the moves. A hitbox `at` a body point follows that point, and `pos` is
its offset (forward, up). Without `at`, `pos` is measured from the feet. `data/poses/` is written by the
Blender export and tells the simulation where each body point is on every frame. Do not edit it by hand.

Halvard has two more points to hang hitboxes on, `blade` (its middle) and `tip`. `"sweet": true` marks a sweetspot. It only
changes the spark and the readout: the box wins because it has the lowest ID. A tip sparks purple and says TIP, any other
sweetspot sparks gold and says SWEETSPOT, both with a thin ring. `view/hit_sparks.gd` draws them and holds all their sizes and colors.

His sword sits at a fixed 36 degrees to the forearm (`LEAN` in `halvard.py`), and the rig never bends that wrist. His hand is sculpted
around the hilt, and hand and sword keep one size even when the arm stretches. `BLADE` is the length: after changing it, rebuild the model
and set `blade` in `data/characters/halvard.json` to match. His cuts are written as arcs of the whole arm: `swing_at` is the place on the
circle, the other `swing_` fields in `rig.py` tip the circle over, and `swing_twist` 180 leads a cut with the knuckles instead of the thumb.
The colours of his trail are in `SWORD` in `view/swing_trail.gd`. His clips are blended with `flow` in `rig.py`: parts keep their
speed through the poses of a swing and only slow down where they turn back, so a cut is one motion.

Bruno's bat, steel chair and sledgehammer are in `props.py`: `GRIPS` says where his fists close round each, `POINTS` where the hitboxes hang
(`bat`, `chair`, `hammer`, and `bat_mid`, `chair_mid`, `haft` further in). While `tool` is 1 in a pose the tool leads and both arms follow it, so the
fists cannot come off: `tool_on` is where it is held on a circle round his chest, `tool_point` where it points, `tool_reach` how far out, and the other
`tool_` fields in `rig.py` tip and turn it. `feet_turn` lets his feet step round with a spin and stay on the floor. In `data/moves/bruno.json`
`weapon` says what he holds in a move and from when to when. That is for the chalk and the sound of the hit, and changes nothing in the simulation.
In `view/swing_trail.gd` the streaks behind the three hang on the model itself, so the hammer's goes round behind him.

`head` in a pose is an angle in the world, not against the chest: `(0, 0, 0)` looks straight at the target however the body turns.
With `neck_limit` 1, as in all attacks of everybody but Flak, the head gets as close to that as a neck can (`NECK` in `rig.py`: 72 degrees to
a side, 58 up, 46 down, 26 tipped).

A hitbox with `"grab": true` catches instead of hitting. `throw` in a move says when the victim is let go, with what
damage, angle and knockback, which hand holds them (`grip`) and which half of the animation they play (`victim_clip`).
`pummel` holds a pummel's frame and damage. `on_back` in a throw is the pair of frames between which the victim is moved from the hand onto both palms.

`armor` in a move is a list of `active` frames and what it `holds`: hits with up to that much knockback do their damage and freeze him, but he goes on.
`step` pushes him forward: from `step_frame` at `speed`, for `keep` frames.

`lift` in a forward throw makes it a lift instead: how fast he walks and jumps with somebody overhead, how long he can keep them there
(`hold_frames`, and `hold_per_percent` more for each percent they have), how they drop out (`escape_speed`), and which `throws` he has from there.
The states `carry`, `carry_walk`, `carry_squat`, `carry_jump`, `carry_air`, `carry_land`, `carry_throw` and `carried` belong to it. A lesson step
with `"needs": "uspecial"` is left out for a fighter without that move.

Specials are moves too, named `nspecial`, `sspecial`, `uspecial` and `dspecial` (Flak's is `shine`). What they do beyond hitting is a
record in the move: `stock`, `needles`, `chain`, `vanish`, `leap`, `follow`, `bounce`, `shots`, `rush`, `reflect`, `wind`, `wound`, `counter`, `answer`, `hop`, `step`,
`strike`, `snatch`, `haul` or `about`. `sim/specials.gd`
explains and runs them. Things in flight live in `sim/projectiles.gd`. `view/gear.gd` draws needles, chain and shots, `view/gale.gd` the wind of
the roll, and `view/burner.gd` the fire. `view/war_eagle.gd` draws the golden eagle
around Talon in every move with `"effect": "eagle"`. A character without such a move does nothing on that button.
`pull` in a chain says which hit hooks the target (`hit`), where it ends up (`to`, forward and up from him), in how many `frames`, how much
knockback that counts as, how far DI can `steer` it in degrees, the `hop` it gets at the end, and the `move` he goes on with.
Bruno's use `plunge` (a leap with somebody in his hands, which both steer, until they meet the floor), `whirl` (the stick slides him along while he spins),
`"keeps"` in `wind` (shield puts a blow away for later), `air_angle`, `land_move` and `"quake"` in a `rush` (a dive that ends in another move and shakes the
floor) and `"only_in_air"` in a `leap`. `draw` in a hitbox hauls whoever it hits to a spot next to him, so that the next hit of the move meets them too.
`view/steam.gd` draws the steam from his nose, the dust and the cracks.
Dr. Trotter's use `shots` with `gravity`, `bounce` and `life_frames` (a capsule that hops along), `mash` (each press lifts him, `most` times and only once
before he lands), `"turns": true` in a hitbox (whoever it hits looks the other way) and `armor` with `holds_damage` (by the strength of the hit, however far it
would send him). `view/bag.gd` draws his capsules, the sheet and the sparks in his palm. `angled` in a move names the ones to use instead when the stick
points a little `up` or `down`, `stales` lets them count as one move, `slow` in a ledge attack names the one for high damage, and hitboxes in a throw hit
bystanders.
`follow` with `"early": true` remembers a press made before its time, and `up` and `down` name the moves the stick can choose instead.
`trail_frames` is how long the mark of a sword stays in sight.
`blade` in a character file says where the sword is in his hand. `view/blade_light.gd` lights it. In a pose, `both` puts the left hand on it too.
A hitbox with `"touch": true` hurts nobody: it only sets off the move named in `strike`. `sounds` in a move is a list of frames and names.
`"flinch": false` on a hitbox makes it only do damage. `"ahead": true` sends the target the way the attacker faces, even once he has passed.

`view/flow.gd` carries a body from one animation into the next. `blend` in `data/animations.json` says how many frames that takes for each state.
Attacks work it out themselves from their first active frame. In `anims.py`, `flow` strings poses together without stopping at each one, and
`keys` comes to rest at every pose. The poses when somebody is hit and Flak's forward smash use `keys`, because reach and combos hang on them.

`view/gait.gd` puts the feet of whoever walks or runs on the floor, and `view/manners.gd` leans, lands and looks. How strong all that is stands at the top
of each file. None of it belongs to the simulation, so it changes neither hits nor replays nor online play.

`follow.py` adds the follow-through to every attack, so a pose that is held never stands frozen. The free arm, the head, the tail and the wings hang on
springs (`LOOSE` and `FREE_HAND`), and once the last hit is out the trunk and the arm that struck swing past the pose and back (`TRUNK`, `STRIKER`).
It reads from `data/moves` what hits and until when, and leaves that part alone till then. The arm with the sword, hands that hold somebody and hands
that clap or are clasped stay where the pose puts them.

`clear.py` comes last. It knows the shape of the finished model, looks at every key of every clip, and pushes a hand, foot, elbow, knee, chin or tail
that is inside another part of the body out the shortest way. The pushes are spread over the keys around it, and written to the fields `nudge`, `elbow`,
`step`, `bow`, `nod` and `sway` of the pose, which nobody sets by hand. It moves a hand by 3 units at most, so a pose that is far off must be written differently.
A limb stays where it is for as long as it hits, and a hand that holds somebody or the ledge may only give way across the stage (`busy`, `may_give`), so reach,
throws and combos stay as the poses have them.

`anims_life.py` holds what a fighter does when nobody hits him: `antic`, a gesture of his own, and `win`. Both begin and end in his stance. `sim/pose.gd`
plays them in the state `wait`: the gesture after `after` frames of standing around and once while a match counts down, the victory when he has won and
the match has been over for `win_from` frames. `camera_win_height` in `data/common.json` is how close the camera goes to the winner.
Only fighters who are `restless` do it. Everybody in a match is, and you in training, but not the dummy, so practice stays exact.
`hurt_up` and `hurt_down` are how a blow bends somebody who is sent steeply up or down. The angles are with `hurt_air` in `data/animations.json`.
Out of a throw everybody flies as before. Hurtboxes follow all of these, like any other pose.

A foot belongs under its knee. `ankle_turn` in `rig.py` turns a foot that points somewhere else than the bent knee above it, as far as it is more than an
ankle can do, and `turn.L` and `turn.R` in a pose turn a foot outward by hand. `untangle` keeps the legs from crossing when the hips turn away from the feet:
on the floor the hips turn less and the back makes up for it.

Flak's hands come in two shapes each, open and fist, and he has a pistol. `fist.L`, `fist.R` and `gun` in a pose choose between them, and `point.L`
and `point.R` say which way the fingers point in the world. `FISTS` and `ARMED` in `anims.py` set the shapes for whole clips.
`big.L` and `big.R` are the size of Bruno's open hands, for his clap. A hand goes in a straight line between two poses, so if the head or the chest
is in the way, give it a pose in between that takes it round the outside.
Whatever swings by itself (ears, scarves, coats, tails) is listed by bone name in `CLOTH` in `view/fighter_view.gd`. What is also in `OVER_LEGS` there
bumps against his thighs and shins.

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
- Shield cannot start during initial dash. It can from a run and from a skid.
- Analog triggers count as a full press at 35%.
- Presses up to 4 frames too early still count (`input_buffer_frames`, also under Options, 0 to 9). It covers jump, shield and air dodge
  buttons, not stick flicks. Attacks are not buffered.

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
- Climb, roll, jump, release and an attack are included (see "Rolls, grabs, the ledge and turning"). A stick already held when you
  grab does nothing until moved.

**Other**
- The collision diamond keeps a fixed shape. Melee's changes with the animation.
- There is no spot dodge. A flick to the side in the shield rolls, down only tilts the shield.
- The simulation gives the same match for the same presses on the same build and platform. Across different CPUs is untested.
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
- Up tilt with the stick up and behind turns the character around on frame 1. This is a rule for every character. A grab
  does the same with the stick behind. Up smash keeps its facing. The stick counts as up from 40 degrees (`up_attack_angle`).
- Everything he can do standing works on every frame of a skid and of a skid turn: attacks, specials, grab, shield, jump. The
  slide carries on under it. In the slide after letting go of a dash, tilts and smashes work, and attack with the stick at rest
  stays a dash attack.
- With the stick still held forward in a dash or run, attack and the right stick give a dash attack as before.
- On the keyboard, Shift + up + side now points steeply up (56 degrees), so it is an up tilt and not a dash.
  Upward air dodges with Shift are steeper too. Shift + down + side, for wavedashes, is unchanged.
- Hurtboxes and hitboxes hang on the animated body, but ignore the way from one clip into the next. That keeps them exact.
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
- Up throw and down throw let Flak act early (frames 24 and 26), so aerials follow. Forward throw leads into a dash attack, another
  grab or the Shine if they do not steer away. Back throw sends away, and KOs from the middle of the stage from about 160 to 190% without DI.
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
- The specials follow Fox in Melee: 3 damage without a flinch for the shot, 6 (his 7 until the balance pass) at 80 degrees for the dash, 14 at 80 degrees for the flight,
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
- His look: he is still the wolf, now in a one-piece black suit with white shirt, violet tie and pocket square and sunglasses.
  Violet picks up his sword trails. The sword is the same steel blade with a gold guard, a little longer.
- His animations follow Marth's in Melee, studied from the hitbox pictures on
  [SmashWiki](https://www.ssbwiki.com/Marth_(SSBM)/Hitboxes): he coils the other way, makes one long cut with the arm all the way out, then holds
  the finish in a deep lunge with the free arm flung out. He fences one-handed throughout. No thrusts: where Marth pokes, Halvard cuts.
  The run still follows your picture. Every attack has a new animation.
- That redesign left frame counts, damage and knockback alone. The tip now counts only once the blade is out in front of him, one or two frames into
  jab, forward smash and most specials, so close hits no longer get the bonus by accident.
- All sword trails are dark purple and get lighter toward the tip, smashes included. Kicks and throwing hands keep the pale trail.
- He keeps his eyes on the target through every attack and never turns his head further than a neck can. In spins his head stays on
  the target as long as possible, then whips round. Up air is a flip and back air looks behind him, so those two look elsewhere.
- Up tilt and up air cover front and back alike: the sword is as far, as high and as long on one side as on the other. Up tilt
  reaches about 23 units each way on the ground. It comes up from a deep fold and ends in a lunge turned after the sword. Up air is a
  backflip under the blade, and he is upright again before he can act.
- The tip of his sword is the sweetspot of every attack but the getup attack: more damage, more knockback, a purple
  spark in a thin ring, and TIP in the hit panel. The rest of the blade and the sword arm hit too, for less, so nothing passes
  through a target standing right next to him.
- On the ground he reaches further than Flak with everything but up smash, which goes straight up. In return most of his attacks
  start and recover a little later than Flak's, and his close hits KO later than the tip. Forward smash from mid-stage KOs Flak from
  about 85% with the tip, 115% without. Up smash 105 and 125, down smash 105 and 160, back air 110 and 150.
- An earlier balance pass made the forward smash tip weaker (it KOd at 70%), and let jab, up tilt, down tilt, forward smash, down smash,
  back air and down air recover 2 to 5 frames sooner. The size of the tip is unchanged.
- What leads into what: neutral air into nearly everything at any percent, jab from about 60%, down tilt from 30%, up and down throw into aerials.
  With the blade near his hand also dash attack from about 60%, forward tilt from 30% to 120%, forward throw up to 60%, and back air at low percents.
  The tips still push away: close is where he starts combos, the tip is where he ends stocks.
- Neutral air leans into the direction he faces: a cut across the front, then a full turn with a second cut that also covers
  his back. The first pops the target up into the second.
- Down air is one swipe from high in front, down under him, to behind. The tip spikes on every hitting frame (9 to 13) and
  cannot be canceled like a meteor. Higher up the blade it sends up and away.
- Back air turns him around: he looks at what he cuts, then turns back. He still faces the same way afterwards.
- Up throw and down throw let him act on frames 30 and 27, so aerials follow. Forward throw is a boot, back throw goes overhead.
  He grabs with his free hand and holds by the collar, like Flak.
- His special moves came later and have their own section below.

**Marshal Talon's moves**
- You gave no numbers for him, so all of them are mine: a heavy who hits hard at arm's length. No projectile. His specials have their own section below.
- He boxes and kicks in boots, and his wings open and beat with every blow. Every attack is led by hips and back, his eyes stay
  on the target, and his neck obeys the same limits as Halvard's. Up air is a flip and back air looks behind him.
- His gloves are fists now, not open hands. That changed his model everywhere, also when he only stands or runs.
- Jab is a stiff left. Forward tilt is a backhand, up tilt brings both fists together over his cap from the front and the back,
  down tilt is a parade-ground stamp. Dash attack is a charge behind the elbow.
- Forward smash is a door-breaking kick. It takes 6 more from a shield than its damage. Up smash swings both fists in a half
  circle from in front, over his head, to behind. Down smash slams a fist down on each side.
- Forward air, the eagle strike: both heels at full stretch on frames 10 to 12 are the sweetspot (17 damage, brass star). Closer in
  it does 12, later 8.
- Neutral air is a one-two. The left holds the target for the right, best on the way down from a short hop.
- Down air drives both fists down. It is a meteor, so it can be canceled. The arms and head send away instead.
- KO percents from mid-stage without DI, on Flak: forward smash 85 (close 105), forward air sweetspot 85, up smash 115, down smash 105,
  back air 115, forward tilt 135 with the fist, up air 160. On Halvard they are 10 higher, up smash and up air 10 lower.
- What he pays for it: forward smash hits on frame 15 and he is stuck until 52. A blocked attack leaves him behind:
  7 frames after a jab, 12 to 15 after a tilt, 23 to 27 after a smash.
- Forward tilt has two parts now. The elbow, up to about 14 units away, pops them up for a grab or an aerial from about 30%. The fist beyond that sends away.
- What leads into what: up throw into most aerials at most percents, down throw into jab, tilts and neutral air, up tilt and down tilt into
  aerials at around 60%, jab into another jab, a tilt or a grab from about 60%, neutral air into a jab, and forward throw into a dash attack, a
  forward smash or a Dive Bomb if they do not steer away.
- Landing lag is 7 (neutral, up), 9 (forward, back) and 11 (down).

**Yuzu's moves**
- The name is mine. Look and stance follow your picture. Damage, angles, knockback and most frames follow Sheik in Melee.

- What I changed from her: landing lag is 6 (neutral, forward), 7 (back, up) and 9 (down), as there is no L-cancel. The second kick of
  forward smash has more knockback growth (100, hers is 70), because at 70 it KOd Flak only at 165%. Since the balance pass jab, tilts, dash
  attack, forward smash and up air also let him act 1 to 5 frames sooner than her, and some hits do 1 more. Hitboxes are as generous as
  everyone's here. The animations are my own, with the same idea behind each move.
- Claws are on the right hand and leave three violet stripes, unlike Halvard's single dark band. He grabs with the bare left hand.
  Jab is a chop with that hand, up smash uses both, everything else is a kick or a claw slash.
- Forward smash is two kicks. Whenever the first lands, the second does too. From the very edge of his reach only the second arrives.
- Up smash at the peak, both hands together, is the sweetspot (17 damage). On the way down at the sides it does 14.
- Up tilt lifts one leg in a standing split over his head and brings it down again. It hits in front, above and behind, twice.
- Forward air is out on frame 5 and he can act on frame 33. Neutral air stays out until frame 30.
- KO percents from mid-stage without DI, on Flak: up smash 85 (sides 105), down smash 95, back air 100, forward air (the claws) and forward
  smash 105, neutral air 110, up air 120, dash attack 175, tilts 200 or more. He wins by hitting often, not hard.
- What leads into what: down throw into neutral air, up tilt into neutral air at low percents, forward and down tilt into aerials from
  30 to 120% if they do not DI away. Forward air with the arm instead of the claws pops them up for another one, up air leads into a second up air
  at 30 to 60%, and forward throw into nearly everything if they do not steer away.
- A blocked attack leaves him behind: 8 frames after a jab, 9 after forward smash, 12 or 13 after a tilt (up tilt only 2), 19 to 32 after the
  other smashes.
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
- It pulls the same target only once in a combo. After that the chain stings once more at most, then passes through them until they have been free for
  20 frames (`chain_rest_frames`). Before the balance pass, side special again and again held anybody for ever, whatever they did.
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
  compare: 85 and 115. The figures that stood here before were far too low: they counted targets that drifted off stage without recovering.

**Marshal Talon's specials**
- They follow Captain Falcon, who plays the closest to a heavy that never stops coming at you. Names and numbers are mine.
- War Eagle: hits on frame 52 for 25 to 27. Pull the stick back in the first quarter second to turn it around. It KOs from
  30% on Flak and 40% on Talon from mid-stage, and any hit stops it. In the air he sinks slowly, and landing does not interrupt it.
- Shock Charge: he runs about 55 units. Touching someone, or a shield, sets off an uppercut for 9 that never KOs but leaves him 10 to 40 frames
  ahead, enough for an aerial. In the air it is a hammer straight down for 10, which can be meteor canceled. In the air, a miss leaves him helpless.
- Airlift: a leap that grabs from frame 13 to 36, through shields too. He carries them up, kicks them away for 15, and is free
  to act or to do it again. Without a catch he is helpless, and can take the ledge from frame 24. KOs from about 120 to 140%.
- Dive Bomb: on the ground a sliding kick, 11 early and 8 late (14 and 10 before the balance pass). In the air he dives at 50 degrees, and
  landing shakes the floor on both sides for 10. A hit at 0% leaves him 8 to 14 frames behind, so it is a risk early on.

**Bruno's moves**
- You chose a bull in a wrestling mask, and Bowser mixed with Donkey Kong. The name, all numbers and all animations are mine.

- Weight 117, the heaviest here (Talon 104). Run 1.7, a little slower than Yuzu, but he takes 6 frames to leave the ground, and turns, lands and shields slowly.
- Jab is a shove with an open palm, forward tilt a backhand with the longest arm in the game, down tilt a sweep on one knee. Dash attack is a running lariat.
- Up tilt follows the picture of Donkey Kong: bent low over his front knee, he sweeps one long arm over his head, from the floor in front
  to the floor behind. He stands on two legs, so the other hand stays up in front of him and never touches the ground.
- His smashes use what you chose. Forward smash is a folded steel chair, brought down from over his head with both hands (20 damage at the end of it, 16 to 18
  nearer his hands, 12 if they walk into it afterwards). Up smash is a baseball bat, swung from the floor in front of him right over to behind his head
  (15 to 18), and then he watches it go. Down smash is a sledgehammer that takes him round twice. The first turn hits for 17 in front and then behind, the second
  for 12, and nobody is hit by both.
- He pulls them out in a puff of chalk, and they are gone when the move ends or somebody hits him. Each has its own sound: the crack of a bat, the
  clang of a chair, a heavy thud. In his other colors the hammer is painted to match.
- They take as long as the dropkick, horn toss and belly flop they replace. Now that he has special moves, all three launch less than before and hold
  less armor. All his combos still work.
- Neutral air is a double lariat, one whole turn. Forward air is a big chop that sends down if it hits late. Back air is a mule kick, and
  down air a stomp with both boots. Forward and down air can be canceled like any meteor here.
- Up air follows the picture of Wario: his whole body sweeps up until he lies on his back in the air, while both hands spread wide, grow to nearly
  twice their size and clap together above him.
- Armor: during the start of forward smash, up smash and dash attack, weak and medium hits do their damage but do not stop him. Strong hits and grabs do.
  He flashes like steel, and the readout says ARMOR.
- Forward throw does not throw. He lifts them over his head and can walk, turn and jump with them. A direction or attack throws them from there, on the
  ground or in the air. They get out by mashing, and the more damage they have, the longer he can hold them: 75 frames, and one more for each percent.
- If he goes over the edge with somebody in his hands, both are out, and that knockout is his. If they get out up there, it still counts as his
  doing for the usual 5 seconds.
- Back throw is a suplex (13), up throw an airplane spin, down throw a chokeslam. Pummel is a headbutt.
- KO percents from mid-stage without DI: forward smash 85 to 100, down smash 100 to 125, up smash 125 to 160, depending on who it hits. On Flak: forward air 100,
  back throw 115, forward tilt, neutral air and dash attack 125, thrown from overhead 155.
- What leads into what: down throw into tilts and jab at around 30%, up throw into neutral air early and up air later, the throw up from overhead into up tilt, neutral
  air or up air, down air from close above into nearly everything on the ground, and neutral air into a grab at around 30%.
- What he pays for it: big, easy to hit and to combo, no projectile, and a missed smash leaves him open for more than half a second.
- A few combos of the others do not reach him, as he flies less far: twelve follow-ups at certain percents, listed as `NOT_ON` in
  `tests/run_combo_tests.gd`. All the rest work on him, and nothing about the other four changed.
- His other colors: Jungle King after Donkey Kong, Fire King after Bowser, and my own Midnight Villain and Crowd Favorite.

**Bruno's specials**
- They mix Donkey Kong and Bowser like the rest of him. Names, numbers and animations are mine.
- Haymaker (neutral, after Giant Punch): hold special to wind up, let go to punch. Shield puts it away for later, and fully wound he puts it away by himself.
  A gauge next to his damage shows how much he has. A quick tap does little, half KOs at 90 to 110%, and all of it at 60 to 70%.
- Stampede (side, after Flying Slam): he puts his horns down and charges. Weak hits do not stop him, and he grabs through shields. Then he leaps with you and
  drives you into the floor for 14. Both can steer the leap. If it goes over the edge, both are out, and the knockout is his. A miss leaves him open for a long time.
- Twister (up, after Spinning Kong and Whirling Fortress): both arms out and round. On the ground he slides along, in the air it is his way back.
  Three light hits and one that launches. Afterwards he is dizzy, and in the air helpless.
- Top Rope (down, after Bowser Bomb): from the ground a leap that hits, then he slaps his elbow and drops. The elbow does 15 early, and the landing shakes the
  floor on both sides for 8. He can fall past the edge with it, so look first.
- Computer against computer at level 9 he now wins 52% of his matches, in 244 of them. Without special moves it was 44%, with the first version of them 68%.
  What brought it down: less launch and less armor on his smashes, and longer endings on Stampede and Top Rope.

**Dr. Trotter**
- You gave me the picture, his stats, his moves and all damage, and Dr. Mario in Smash Ultimate for the way he moves. The name, his personality, his other
  colors and everything not in your list are mine, and easy to change.
- He is the smallest, a size you approved: all of him is at 70% of the size he was first made in, with the proportions of your picture. The areas where he can be hit, his shield and how
  he hangs on a ledge shrank with him. How far from a ledge he can still grab it did not, so his way back is as long as before.
- The size is `SIZE` in `trotter.py`. The export scales the model and the points of his body by it, and `size` in `data/faces.json` tells the view.
- His looks were gone over once more: a thin line for lips, one row of wide teeth, round cheeks that a grin pushes up, brown eyes with a little white
  and real lids, soft skin with blush, freckles and a lighter snout, a curly tail, a tuft of hair, and a doctor's mirror on a strap, which a hard hit
  knocks askew. The mirror, the tuft and the freckles are my own additions. Animations, hitboxes and where he can be hit did not change.
- His eyes used to lean to one side, both the same way, as the bones they sit on were turned. They stand upright now.
- The tail hangs on his hips and is stiff, so that the coat flies up on both sides of it instead of catching on it.
- All your stats are in as they are: weight 100, walk 1.1, dash and run 1.5, air speed 0.9, fall 1.7 and 2.3, gravity 0.095, traction 0.06, 4 frames to leave the
  ground, jumps of 29, 11.025 and 26.7, and no wall jump.
- All your damage too, move by move. Down air and Tornado have the frames you gave. For all others there were none, so when they hit, how long they take
  and how far they launch are my starting values, after Dr. Mario and to fit this game.
- Jab is one, two and a kick: press attack again for the next one. Whoever is hit by the first is hit by all three.
- Forward tilt and forward smash go up and down with the stick: 9, 8 and 7, and 20, 19 and 18. On a controller, tilt it a little. On a keyboard only straight
  and down work, as up and a side together are an up tilt there.
- Neutral air gets stronger the longer it is out, 10 and then 14. Forward air sends up. Down tilt sends them over to his other side.
- Down air does 14.1 wherever it hits, but only the soles of his shoes spike. It cannot be canceled like a meteor. His legs send to the side.
- Back throw takes them round three times. Anybody else who gets in the way of their boots takes 8. Up throw and down throw begin his combos: up smash,
  up tilt and Tornado after both, and another grab early on.
- Megavitamins: a two-tone capsule in one of five color pairs. It hops lower every time, comes back from walls and is gone after 78 frames.
- Super Sheet: 12 near his hand, 10 further out. It turns them round and sends capsules, needles and other shots back half as strong again. In the air it holds him up,
  once before he lands.
- Super Jump Punch: five hits, 14 in all. It gets him 37 up, less than anybody else gets, and leaves him helpless.
- Bruno's Twister in the air used to lose somebody this short after its first hit. It hauls him up to its arms now (`tall` in `data/moves/bruno.json`).
- Tornado: seven hits, 14.3 in all, on your frames. On the ground a hit of up to 10 does not stop him on frames 2 to 10, a stronger one does. In the air each press
  of special lifts him, about 23 in all and once before he lands. He can use it and still punch after it. Blocked, he is open for a long time.
- From the ledge he somersaults up for 8 with his legs and 6 with his body, and from 100% on he climbs up slowly and kicks for 10.
- KO percents from mid-stage without DI: down smash 90 to 120 in front, forward smash 90 to 125, up smash 110 to 140, late neutral air 100 to 125,
  forward air 110 to 140, back throw 115 to 145. Down tilt, the punch, the capsules, the sheet and Tornado never do.
- Your stats make him the slowest here, and his arms are the shortest. The computer won only 5% of its matches with him at first. So his blows are bigger than
  his hands and shoes, most launch a little harder than I first had them, and he steps into forward tilt, down tilt and forward smash.
- When he shrank he lost 2 to 3.5 of reach. His blows now go on a little past his fists and shoes, up throw lets him act 3 frames sooner, and up throw, down tilt,
  neutral air and up tilt launch slightly differently, so that his combos still work. Being small he gets hit less, so smashes, up air and the sheet launch less far.
- `"computer"` in his character file tells the computer how to play him: more capsules, and forward smash, forward air and the sheet only when it is worth it.
  At level 9 it now wins 51% of its matches, in 232 of them: 79% against Flak, 70% against Talon, 45% against Bruno, 34% against Halvard and 31% against Yuzu.
  Only computers read this. They all judge now how small he is before they swing, and play as before against everybody else.
- His combos are in `tests/run_combo_tests.gd` with everybody else's. 61 single follow-ups do not reach him, as he is small and heavy and falls slowly
  (`NOT_ON` there), but all their other combos work on him.
- His other colors: Night Shift, Surgeon, Country Doctor (with spots) and Field Medic. All mine.

**Balance pass** (the four before Bruno)
- You asked for a fairer cast that keeps its combos and gains new ones. The numbers changed are all in `data/moves/`: no weights, no speeds, no jumps.
- I let the computer play itself at level 9, over and over, and changed what decided those matches. Wins against the other three together:

  | | Flak | Halvard | Talon | Yuzu |
  |---|---|---|---|---|
  | Before | 79% | 42% | 76% | 8% |
  | With the computer's leap off the edge repaired | 75% | 29% | 73% | 23% |
  | Now | 53% | 46% | 51% | 50% |

  The last row is 698 matches, so it can be off by about 3. Every pairing lies between 41 and 59. At level 5 Halvard won 36% in a
  smaller run (20% before): the computer rarely lands his tips there.
- Flak and Talon lost damage and launch power on the hits that end stocks, above all smashes. Many of their lighter hits recover sooner,
  and most of their new combos come from that.
- Up smash was in your own table for Flak at 18 damage, 30 and 112 ("starting values, to be tuned"). It is 16, 32 and 104 now, and KOs Flak at 105%
  instead of 85%. Jab, neutral air, back air, Shine and grab still have the values you gave.
- Halvard hits harder with the blade near his hand. The tips are as they were, forward smash a hair stronger.
- Yuzu recovers sooner, lands sooner and launches harder with smashes, kicks and claws.
- I listed every pair of moves that makes a true combo, for every fighter on every other at 0, 30, 60, 90 and 120%, steering in, out and not at all.
  Before the pass there were 2,483, now 2,922: Flak 592 to 647, Halvard 708 to 857, Talon 552 to 659, Yuzu 631 to 759. None of the old ones is gone.
  30 of them now work at other percents than those five.
- No new combo goes round for ever if the target steers against it. `tests/run_combo_tests.gd` keeps the most useful combos from getting lost later.

**Matches**
- My choices: the count of three before each match, 2 seconds of safety after coming back on a platform of light, sudden death at 300%, a knockout
  credited to whoever hit the victim within the last 5 seconds, and the winner's screen with knockouts, damage and longest combo.
- Tags with the names follow all fighters: red, blue, yellow and green, like their damage displays. The same fighter twice or more gets different colors, see below.
- The computer sees you some frames late and presses the same buttons as a person, so it cannot cheat. Higher levels look sooner, wait
  less, and block, tech and steer their launches more often. It learned its reach by trying its attacks out in an empty world.
- It also learned how far each attack carries it. Its Yuzu used to leap off the edge with down special about once per match.
- All sounds are made by scripts.
- The sky is teal instead of purple so Halvard's purple sword stands out, and Yuzu's effects are orchid so they differ from it.

**Three and four players**
- My choice: lessons and training stay as they were, for two.
- Four is the limit because the stages, the screen and the four fighters are made for it. No stage got bigger. Where three or four start and come
  back is in `data/stages/*.json` under `crowd`.
- A knockout belongs to whoever hit the victim last. So does a combo: hits by two different fighters do not count as one.
- If somebody hits a fighter who is still frozen from another one's hit, the stronger hit decides where he flies, and the weaker one only adds its damage.
- A hit on either of two who hold each other ends the grab. If two could be grabbed, the closer one is.
- Ties for a place: more stocks, then less damage. Whoever drops out later is placed higher. Two who drop out in the same frame share the place.
- If the last ones all fall in the same frame, they play a sudden death for the win.
- The computer picks its opponent again every now and then. It likes whoever is close or badly hurt, hits back at whoever hit it, and mostly keeps
  out of a fight between two others. It has nothing against people in particular, and blocks blows from anybody.
- The slow motion on the last hit only comes when just two are left and one of them is on his last stock.

**Solo: the Arcade** (`data/arcade.json`)
- You chose the Arcade as the first solo mode. The fights, their order, the texts, the four difficulties and all points are mine.
- You asked for a large lion as the boss and left his profession to me: a ringmaster, in a red tailcoat and a top hat, with a whip. His name, voice, moves and
  numbers are mine too. His health is 220 on Easy, 270 on Normal, 340 on Hard and 420 on Brutal.
- 50 points of damage in a short time stagger him for three and a half seconds. Two and a half seconds without a hit, and the gold bar runs down again.
- A blow never sends him off the stage while he has health left, and his own blows are never stopped by yours. When his health is gone, any blow sends him out.
- Most of his blows come after a clear sign, none before frame 9, and he rests after each. Higher levels rest less, see you sooner and aim better.
- He follows you off the ring, and climbs back up after you.
- Rivals: Flak and Marshal Talon, Halvard and Yuzu, Bruno and Dr. Trotter.
- Everybody waits at home: Flak and Talon on the airstrip, Yuzu at the springs, Halvard on the rooftop, Trotter on his hospital, Bruno in his ring. If that
  would be the same stage twice in a row, the next opponent's home is taken.
- The three at once start every stock at 40%, have one stock each and fly 1.25 times as far. On Easy they all fly a little further, and you a little less far.
- Computers of the same level as the opponents of Normal win about three of four early fights, and one of three against the rival and the reflection.
- A match can now be uneven: `each` in its rules gives a fighter his own stocks, starting damage and launch power, or a boss his health, and `against_clock` names the side that loses
  when time runs out. Only the solo modes use them. All other matches are exactly as before.
- You chose short voiced scenes. What they say is mine, and so is the story: the tournament belonged to Magnus all along, he lost his hat with it, and the winner
  may keep it. Flak, Bruno and Dr. Trotter do. Halvard, Talon and Yuzu have no use for it.
- A scene has four sentences and takes about 15 seconds, an ending has two pictures and takes about 20. The songs step back while they speak.
- Your run and best scores are in `solo.json` in the game's user folder, next to your other choices.

**Solo: Survival** (`data/survival.json`)
- You chose it with one stock, an endless line of opponents, damage that stays, and a little healing now and then. The rounds, their order and texts, and all numbers are mine.
- There is no difficulty to choose: it starts easy and gets harder by itself. So everybody's results can be compared.
- The opponents come at 30% in the first round and with less and less later, and fly up to twice as far as in a match, so that each one takes about 10 to 15 seconds.
  You fly a tenth less far than in a match.
- The computer at level 9, playing for you, beats about 18 on average, which is round 4, in three to four minutes. At level 5 it beats about 8, in two.
- The newcomer comes down on a platform on the side away from you, safe for a moment like after any lost stock. What the one before him has thrown is gone.
- If you and the last one fall at the same moment, he counts and your run is over.
- Nobody wears what you wear, nobody comes twice in a row, and no two rounds in a row are on the same stage, except for Magnus in the arena.
- Closing the game in the middle of a round leaves the run where that round began.
- In the rules of a match, `line` in `each` names those who fill one place one after the other, and `against_tie` the side that loses if the last ones fall together.

**Solo: Break the Targets** (`data/targets.json`)
- You chose ten targets on small obstacle courses of their own, against the clock. The three courses, their themes and everything on them are mine.
- All fighters play the same three courses, as in Smash Bros. Brawl, instead of one each as in Melee. The times to beat are different for everybody.
- The times come from a program that tries its way through the courses. It has broken all ten targets with every fighter on every course. Gold is 1.6 times
  as long as the best way it has found, silver 2.3 times and bronze 3.6 times. Nobody has played against these numbers yet.
- A target counts as hit a little beyond its edge, like everything else here that can be hit. Whoever breaks one stands still for three frames, so that it feels like a blow.
- Falling costs time only: about one and a half seconds, and the way back. There are no stocks.
- Moving targets and platforms follow from the frame number alone, so a course goes exactly the same way every time.
- There is no opponent, so nobody has percent, and the cards at the bottom are gone.
- A run that you break off is not saved as a replay.

**Team battles** (`teams` and `team_damage` in `data/rules.json`)
- You asked for teams and a setting for team damage. The rest is my choice: two teams, red and blue, of any size, and everybody has his own stocks.
- Without team damage attacks, grabs, needles, whips and reflectors pass a teammate as if he were not there, and swords of one team do not clash. With
  it everything counts as against anybody else, with the same damage and launch.
- Damage to a teammate has its own line in the results. It is no damage dealt and no combo, and knocking him out is no knockout, but his stock is gone.
- Teams with two only is a normal match with red and blue. So turning teams on with two on the fighter select brings two computers along, and turning
  them off sends them home.
- If you change sides, a computer from over there takes your place, so two against two stays two against two. A computer you choose for changes alone.
  Friends online always choose for themselves. A match does not begin while one side is empty.
- When time runs out, the stocks of a team are added up, then the damage of those still in. Dead level, or the last of both teams falling in the same
  frame, means sudden death for everybody on both teams, also for those who were out.
- Red starts on the left and blue on the right. Tags, damage displays, stocks and revival platforms have the color of the team. The fighters keep their clothes.
- Computers never go after a teammate. With team damage on they also hold back attacks that would hit him, but fast ones and long rushes still catch
  one now and then: about 15% of their damage at level 9.
- The winning team cheers together, and a win in a best of 3 or 5 counts for all of them.
- Online everybody needs the same version, as after every change of what is said over the line.

**Colors** (`data/colors.json`)
- Your three wishes: Star Pilot for Flak after Fox McCloud (light jacket, green trousers, red scarf), Bounty Racer for Marshal Talon after Captain
  Falcon (blue suit, red cap, gold gloves and boots), and Blue Prince for Halvard after Marth (blue fur, blue suit with gold, red lining). The
  names in the game are my own, as the game is public.
- My choices: Moon Shadow for Yuzu after Sheik, since his moves follow Sheik too, and the other twelve.
- Trails, claws and other effects keep their colors in every set, so you can always tell whose they are. You asked for Halvard's purple.
- If several want the same fighter in the same colors, whoever has not picked yet gets the next free set, or else the one further right does.
- Behind the title the fighters wear any of their sets. In a lesson yours wears what he last fought in.
- Online, every computer shows the same colors.

**Controls**
- Escape, the arrows and Enter always work in menus, so no change can lock you out. In menus, attack also says yes and special goes back.
  On a controller the bottom button says yes and the right one goes back, wherever your attack is. With Nintendo icons it is the other way around.
- A training key gives way when you use it for playing. The other way around is refused.
- The left stick always moves and the right stick is always for smashes. Dead zones and how far a trigger must go are not in the menu.
- A controller can have a smash button too, like the keyboard's, but usually has none.
- H in training now pauses and opens the Controls pages. Before, it laid the list over the game.
- The icons for GameCube are a guess at how such a controller reports its buttons. None of the controllers could be tried for real, only their signals.

**Gestures, victory and being hit**
- You asked for a once-over with more expression. The attacks looked good after the last pass, so nearly all of the work went into what comes between them.
- Standing, crouching, shielding, falling, hanging in a grab and hanging from a ledge all move more. Standing now takes two breaths and a shift of weight
  before it repeats. Flak's open hand draws a slow circle, Bruno's hands circle each other, and Talon looks here and there the way birds do.
- After five seconds of peace each has a gesture of his own, and also during the countdown of a match. Flak hops, wipes his nose and waves you closer, Halvard
  sees to his tie, Talon tugs at his cap and coat and shakes his wings, Yuzu cracks his neck and looks at his claws, Bruno beats his chest and shouts.
  Any button ends it at once.
- Whoever wins a match shows it, on the stage and on the results: Flak jumps and salutes, Halvard raises his sword, lowers it and straightens his tie, Talon
  spreads his wings, Yuzu somersaults and bows, and Bruno flexes for the crowd. Once the fire of the last knockout has burned down, the camera moves in on him.
- On the fighter select everybody now greets you with his gesture instead of an attack.
- A blow from below bends the victim back with his chin up, one from above drives him down with arms and legs left behind. Before, all of them folded forward.
- Falling helpless is different for two of them: Flak paddles like a dog, and Bruno waves everything he has.
- Everybody grins for a moment after sending somebody flying. Throws, grabs and special moves have faces of their own.
- No timing, speed or combo changed. The test for frozen poses is new: in every pose somebody can stay in, something has to move.

**Knockouts** (`view/knockout.gd`, `view/fire_plume.gd`, only looks and sounds)
- You picked the first seven of my suggestions: a real blast, the color of whoever is gone, ink edges, a stage that reacts, three sizes, a stock that
  breaks on the card, and new sounds.
- The fire has its full strength from the first frame. Before, it was thin and full of holes at first and only filled out after a quarter of a second.
- A spike of light crosses the picture, with smaller ones around it and a ring. They and the fire pass behind the fighters, so nobody who still plays is
  hidden. Only the fire from below comes in front, or the stage would hide it.
- The color is that of the player, or of the team, a little purer than on the cards.
- Three sizes: normal, hard, and the last stock of a player. Hard is decided by how fast the launch still is at the line: 3.3 over the sides, 5.5 over the
  top, 1.5 below. In 127 knockouts from your own replays that is about every fifth. Whoever just falls always gets the normal one.
- You found them a little too large, so fire, spikes and rings are all 15% smaller than at first. `WHOLE` in `view/fire_plume.gd` sets that for all three.
- The picture jumps away from the blast and is at rest again within half a second. It comes 2 to 5% closer for that, as it may never show what is past
  the blast lines. Nobody is pushed out of the picture.
- A light in the same color falls on the stage and the fighters for 26 frames.
- On the card the lost stock swells up, cracks and falls apart, and the card shakes. Online it waits for that until the knockout is certain.
- Sounds: three takes of the normal one, two hard ones with a second bang, and two for the last stock, deeper and with a bell. `art/sound/make_kos.py`
  makes them.
- One tiny blast burns unseen as the game starts. Otherwise the first real one made the picture stand still for a tenth of a second on a new computer.
- Nothing in a match has changed, and old replays still play.

**Hit sparks** (`view/hit_sparks.gd`, only looks)
- You picked the first five of my suggestions: color and shape, direction, a clear view of the fighters, different strengths, and timing with the freeze.
- They are drawn in ink like the lightning of a knockout: a dark edge, a strong color, a white-hot heart. The old stars came out as sand, close to the wood
  of the springs and Flak's jacket.
- The longest spikes point where the blow sends its victim, before any DI.
- Three strengths of different shape. Light, under 7 damage: six short yellow spikes. Medium: eight orange ones. Whatever sends somebody flying: eleven red
  ones, and a ring around the way he goes.
- The first two frames are a full star. From the fourth on the middle is open, so the fist and the one it hits can be seen.
- A spark stays together for as long as the freeze lasts and flies apart as the victim takes off. Before, all lasted 12 frames.
- Sweetspots keep their colors, purple for the point of the sword and gold for the rest, in a ring that is thinner and gone after 8 frames. The sting of
  Yuzu's chain is pink. Trotter's palm is blue now, like the current in it.
- The lightning of a knockout, and the signs for shields, armor, clashes and grabs, are as they were. No damage, freeze, launch or combo changed, and old
  replays still play.

**Hit sounds** (`view/sounds.gd`, only heard)
- You picked them by ear from my samples: light and medium hits and the ring of a sweetspot from an arcade machine, heavy hits and launches from a film.
- Light is under 7 damage, medium under 13, heavy everything above, as before. The three used to be nearly the same dull thud.
- A launch booms when the freeze ends and the victim takes off, louder the harder he flies. That goes for every launch, by sword, bat, chair and hammer
  too, like the red spark. A hit nobody can survive has its own long boom already and gets no second one.
- Swings are 3 to 5 decibels quieter, so the blow is louder than the swing before it.
- Light and medium hits have four takes each, heavy hits three, launches and sweetspots two. The same one never comes twice in a row. More takes are found
  by themselves: `sounds/hit_light_5.wav` would be one.
- The sword, the bat, the chair, the hammer, shields and the last blow sound as they did. Halvard's sword tip keeps its own ring.
- Online, a sound that two fighters made on the same frame used to be played twice at once. Now it comes once, as it does in a match at home.
- No damage, freeze, launch or combo changed, and old replays still play, with the new sounds.

**Faces and skins** (`data/faces.json`)
- Eighteen moods. He winds up with bared teeth, strikes with an open mouth, and shouts on anything of 14 damage or more. Below 6 damage
  it is only half as loud.
- A blow shows in the very frame it lands: eyes squeezed shut for the whole freeze, then wide open in pain if it sends him flying.
  After that he is worried, tired from 100% on, dizzy, out cold on the floor, and so on.
- He looks at the other fighter and blinks. During a freeze only his eyes tremble, so ears and scarf stand as still as before.
- Fighters are small on the screen, so the head on each player's card makes the same face, live. The menus use the same faces.
- My own ideas: a hard hit knocks Halvard's sunglasses down his nose and lifts Talon's cap, and Yuzu keeps his mouth under the bandage
  until it matters. Halvard's brows are pale so they show above the glasses.
- Nothing on a fighter has highlights any more, but for a dull shine on metal. Detail is painted and pressed into the surface: fur, feathers, weave,
  worn leather, stitches, zips, badges, laces, runes on the sword.
- It costs some speed: about 460 frames a second here instead of 520, with the slowest frame at 8 ms.

**Fur, folds and edges**
- Bones, animations, hitboxes, hurtboxes and movement are exactly as before. Only bodies, colors and light changed.
- A soft light runs along whatever faces up, in the color of the thing itself, strongest on dark clothes. Black stays black: glasses, boots, the visor.
  Fighters also keep a tenth of their color in the shade, on every stage.
- Halvard's suit is a shade lighter, still black next to anything else. Flak's cap is dark brown now, his ears light, and his jacket redder than both,
  so the three no longer melt into one. Yuzu's bandages are paler and his fur redder.
- Loose fur: Halvard's cheeks, neck and tail, Flak's ears, cheeks and tail, Yuzu's head and upper arms, Bruno's hump, chest, elbows, ears and tail.
  Talon has loose feathers on the back of his head and his ruff. Dr. Trotter has only a tuft on his head, since pigs are nearly bald.
- Folds sit where cloth bends or is pulled: elbows, armpits, knees, waist, boots. The coats of Talon and Dr. Trotter and Yuzu's skirt fall in waves.
- Put right: Halvard's brows grow on his forehead above the glasses, and his collar lies on his shoulders. The wire behind his ear is gone, since it only
  looked like loose bits in the fur. Dr. Trotter's stethoscope has both ear pieces. Nobody's whisker dots stand in rows any more.
- Yuzu has no hole in his scarf now. That was his chin, which folds out below the bandage when he shuts his mouth, so it is bandage itself now.
  His mouth also had a patch of fur at the back of it.

**Stages** (`data/stages/`)
- Hidden Springs and Midnight Rooftop are my own designs and names. Yuzu's home is a hot spring in the mountains, Halvard's a rooftop bar at night.
- Trotter General is laid out like Pokémon Stadium 2: a wide floor and two platforms at the same height. The sizes are my estimate, fitted to how high
  and far everybody jumps here. It does not change shape during a match.
- Bruno's Ring: you asked for no line below, and KOs only over the top and past the sides. So the hall floor runs on to both side lines, and whoever
  is out there is much closer to one. The computer's KOs come at about 125% over the side there, against 150% on the airstrip.
- The ring is 8 high, so that everybody's lowest hop from beside it is enough to get back in. Its side stops you on the ground. There is nothing to hang from.
- The ropes do not hold or bounce anybody, and there are none on the side of the camera. No platforms in the ring either.
- It is dark in there, as you asked: the ring has a lamp of its own, the hall is lit only dimly, and a light that falls on nothing but the fighters
  keeps them easy to see beside the ring too.
- Two announcers sit on either side of the ring: a ram and a rooster at the Ringside desk, a cow and a goat for Moo TV. They follow the fight with their
  eyes, talk by turns, flinch at heavy blows and lose their composure over a knockout. Who they are is my choice, and nobody hears them.
- The crowd rises for knockouts, gasps at blows that may be the end, and the bell rings at the start and the end. Names, signs and songs are mine.
- The computer comes back into the ring, and almost never walks out past the lines by itself. On every stage it also stops repeating an attack
  that has missed for over three seconds. Two of them could stand and swing at each other from two platforms for 40 seconds.
- A platform carries whoever stands on it, also during hitlag, in a shield and while holding someone. Jumping off adds none of its speed,
  so a jump is as high as anywhere else.
- Moving platforms have no ledge to grab, like all platforms here. The lifts take 4 seconds for a trip and rest 2, the drone takes 8 and rests 1.5.
- KO forecasts (red lightning, slow motion) count on where a platform will be, not where it is.
- Hidden Springs has walls that reach below the blast line, so there is no going underneath, and more wall to tech on.
- Its sides are closer than on the airstrip and the rooftop's further away, so the same hit KOs sooner or later there.
  All KO percents in this file are for the airstrip.
- The title picks a stage by chance. Random in the menu never takes the same one twice in a row. Rematch stays where you are, unless you chose Random.
- The first look at a stage takes about an eighth of a second. After that switching is instant.
- Frames a second here, in a match: airstrip 450, springs 370, rooftop 430. With four fighters in 1920 x 1080: hospital 540, arena 310.

**Rumble** (`data/rumble.json`)
- I cannot feel it. All strengths and lengths are my first guess, and the usual setting is 7 of 10.
- Taking a hit shakes far more than landing one, and both grow with the damage. The hit that wins the match and being knocked out are the strongest.
- Running, jumping and ordinary landings do not shake, so that what does shake means something.
- Nothing shakes for a player on the keyboard, in menus, during a pause, while a lesson shows a step, or while another window is in front.

**Picture** (`data/picture.json`)
- Automatic goes down a level when, for 1.2 seconds, there are fewer than 55 pictures a second and the graphics card needs more than 10 ms for each.
  It never goes up during play. The next start tries one level better, in case something else kept the computer busy.
  Behind the blurred menus it allows 15 ms, since the blur is work that no match has to do.
- I could only measure on one fast graphics card. How well Low runs on a weak laptop is not tested.
- The light from the sky is now worked out bit by bit. Standing still, the picture is the same as before.

**The main menu** (`view/title_screen.gd`, `view/title_scene.gd`)
- You chose Training's picture: always Halvard and Flak. Mine: Versus red with your last fighter, Online blue with him against the last opponent, Solo purple with
  the boss, and gold for a run that waits. Two who would look the same get different colors.
- A run that waits is one step up from the first row. The menu never begins on it, so nobody gets into it by accident.
- Rules left the title, since they belong to matches. They are one press away on the fighter select, here and as the host online.
- The opening takes 2.4 seconds, plays at every start of the game and can be cut short at any time.
- A click on a row picks it at once. Stages, courses and replays take two clicks, the first to look and the second to start, because both take you somewhere else.
- With a controller in your hand the mouse still works in the menus, and is the same player, not a second one.
- At the lowest quality the fight behind the menus is dark but not blurred.

**Lessons** (`data/lessons.json`)
- My choices: which nine things, their order and words, how often each has to be done (one to three times), and that nothing is locked. You can
  start with any of them.
- No rule or number of the game is different in a lesson. The dummy uses the options of the training panel, and the last lesson is a real match with
  one stock each against level 1.
- Marshal Talon is always the dummy, as he is the biggest. If you learn with him, the dummy wears other colors than you.
- Where you begin in the air, time stands still until you press something.
- In Staying alive, the hit you have to steer comes in slow motion, also with slow motion switched off in the options.
- The combos work at the damage the dummy has there. There are 11 to 17 frames for the second hit. At other damage they may not connect.
- All demonstrations are recorded button presses that are played back, not films. If you change a move or a jump, the test tells which ones no longer work.

**Music** (`data/music.json`)
- Written after your five descriptions. Titles, notes and which stage gets which song are my choice: the hard rock for the airstrip, the bright
  power metal for the springs, the gothic one for the rooftop.
- I cannot listen. Loudness, balance, pitch and loops are measured, but whether it sounds good is for you to say.
- The two for the hospital and the arena came later, without a description from you.
- All seven are equally loud (-14 LUFS). One small tune, up a fourth and on to the third, runs through the menu song and two of the stages.
- Each song has a short beginning that is heard once. Then it goes round without a gap.
- A match starts its song from the top, also a rematch. It fades when the match is decided, and the results have the song of the fighter select.
- The pause menu makes it quieter and duller. Rules and options leave the song as it is.
- Sound and Music in the options are now separate. Sound used to be everything.

**Voices** (`data/voices.json`)
- You gave the personalities. The lines are mine.
- Bruno is the kind of brute the Juggernaut is: huge, rough and slow in the head. His voice is made up all the same, no actor was copied.
- I cannot listen to these either. A second program wrote down what it heard, and pitch, loudness, length and likeness to the same man were measured.
  Whether they act well is for you to say.
- Two do not talk at the same time: a sentence waits until the other one has finished, and is dropped if that takes too long. Shouts and pain do not wait.
- Everybody has one throat: pain cuts off a sentence, and the last cry cuts off everything. He does not grunt into his own sentence.
- Smashes and all blows of 14 damage or more are shouted, most of the time. Quick attacks only now and then, jabs of less than 5 damage never.
- "War Eagle!" is always shouted, and "Eagle" lands with the punch. The words for other special moves come at most every seven seconds, or Flak
  would never stop saying "Coming through!". In between it is an ordinary shout.
- Hit hard, he groans. Now and then he has something to say about it ("Not the muscles!"), at most every 25 seconds.
- Halvard says the least. Flak and Bruno nearly always have something to say after a knockout, and Yuzu always swears to go on when he comes back.
- In training and in lessons nobody makes remarks. What they shout with a blow, or when they take one, stays.
- Two of the same fighter have voices of a different pitch.
- Voices have their own volume in the options, 7 to begin with. If you had turned Sound down before, Voices starts just as low.

**Online** (`data/net.json`)
- Codes have five letters and digits: 33 million different ones. The friend asks for the lobby at once and then more and more rarely, and hears
  after about 7 seconds that there is none.
- Two to four players, without computer fighters. The host is player one, the others follow in the order they came. If somebody leaves the
  select, those after him move up. The host's rules count for all, also teams and team damage, and your own come back afterwards.
- In a team battle whoever comes joins the smaller team. If one side is empty after a match, all go back to the select.
- Automatic input delay: 1 frame up to 45 ms ping, 2 up to 100, 3 up to 160, 4 up to 300, else 5. Each player has his own. With three or four, what
  counts is the way to the host and on to the friend who is furthest away.
- Tap jump and the input buffer stay as each player has set them.
- When one of you wants other fighters after a match, all go back to the select. A rematch needs everybody who is still here.
- Whoever leaves in a match loses all his stocks at once and gets the next free place from the bottom. In a best of 3 or 5 the others keep their wins.
- If only the host is left, he is back in his lobby, and the code still works.
- Somebody who is lost without a word stops the others for 5 seconds at most. With two players it is 9, as there is nobody else to play on.
- Knockouts, stocks and the end of a match are shown only once they are certain, so none is ever taken back. Hits are shown at once.
- Tested here: matches of two, three and four over a pretended internet with bad lines, friends leaving and lines breaking off, and no difference between
  the games. Two and four real games on this computer played whole matches. A match between homes, opening a real router, and Windows' question could
  not be tried.
- The game was called Platform Fighter Prototype. The new name gives it a new folder for your settings, and they are brought along at the first start.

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
- A knockout sends a plume of fire in from the exact spot where the fighter crossed the blast line. It
  is only a picture: it hits nobody.
- Slow motion waits 4 ticks per frame in the freeze and 3 for the next 8 frames. The simulation is identical with it
  on or off. In a match it plays only on the hit that decides it, in training on every sure KO.

**Legs and follow-through** (clips in `art/blender`)
- In Flak's stance the knee of the rear leg pointed at the camera while the foot pointed at the target. Now both turn out, as in your picture.
  Everything that starts from his stance has the same leg.
- The same twist was in 168 clips of all five. The rig now turns the foot to the knee everywhere.
- Halvard's legs were crossed or knotted in several attacks when his hips wound up. He now steps round in his down smash instead of twisting over his own legs.
- New poses: Bruno's back air (both boots straight out behind him, arms thrown forward) and down air (bent over his own boots), Flak's up smash
  (the leg snaps straight at the top) and neutral air, Halvard's back air (leans into it, then arches), Yuzu's down special, Talon's up tilt and dash attack.
- Many attacks stood completely still for 8 to 24 frames after the hit. Now nobody stands still for more than 7 frames, and mostly not at all, apart from
  Halvard's counter, the wind-up of Flak's up special and the moment in which Yuzu is gone.
- Timing, damage and knockback are as before. What hits is within 2 units of where it was, and every combo on the list still works. On Talon's dash attack
  and forward smash the hitbox sits half a unit further out, because his arm and foot sit a little further in.
- Matches recorded before this stay in the replay list but cannot be played.

**From one animation into the next** (`view/flow.gd`, only looks)
- No move, hitbox, speed or combo is different. Only the way the body gets from one pose into the next is.
- A new animation starts at once. What is left between it and the pose the body was in melts away over 2 to 14 frames, and limbs
  keep the speed they had. Before, a body jumped most of the way in the first frame.
- Over 15 matches between computers, with about 6,800 changes of animation, the part of the body that moves most went 4.9 units in the
  first frame before and 2.3 now. Jumps of more than 8 units went from 1,237 to 123. Those left are mostly quick attacks, catches and moves that change halfway.
- An attack is in its real pose when it begins to hit. Only one that hits on frame 2 needs a frame more after a crouch or a turn.
- A hit still snaps: three frames after the freeze the victim is folded up.
- Turning round takes 8 frames on the screen, or as long as the attack leaves. In the rules it is still at once.
- Feet on the floor go straight to their new place and never through it. Coming down, they arrive before the rest of the body has settled.
- Grabbing a ledge or being grabbed used to put a fighter there from one frame to the next. Now he gets there within 6 frames on the screen.
- With smooth drawing on, screens faster than 60 Hz now show the whole body between two frames. Before, only its place was smooth.
- Dashes, landings, ledge climbs, throws and most of Flak's attacks no longer stop for a moment at every pose on the way.
- Matches recorded before this stay in the replay list but cannot be played, because the shared animation data changed.

**What bodies do by themselves** (`view/gait.gd`, `view/manners.gd`, `view/flow.gd`, only looks)
- No speed, move, hitbox, hurtbox or combo is different. Old replays still play, and copies with and without this can meet online if their version is the same.
- Feet hold on to the floor. Walking, the lower foot used to slide at 74 to 89% of his speed, now at 7 to 35%. Running it was 25 to 51%, now 14 to 45%. Most of
  what is left are the moments with both feet in the air: a foot that is put down slides at 5 to 24% walking and 5 to 9% running, partly just the sole rolling off. Steps are as long as the legs allow and as quick as they have to be. At full walking speed Flak and Halvard
  are faster than their legs, so a little gliding is left there.
- He starts to walk with the foot that is further back, and the hips give way in long steps. Runs keep their rhythm.
- In the air he leans the way he jumps by up to 13 degrees, 14 backward, and the legs trail behind. Shooting up he is stretched, and as he falls he
  comes upright, reaches for the floor with his feet and spreads his arms. A hop has less of all that. Flips are as they were.
- A landing is as deep as the fall was fast: a hop hardly shows, and the fastest fall ends as deep as his crouch. It takes as long as before.
- In the normal attacks of Flak, Talon, Yuzu and Dr. Trotter the hips go first, then the chest, then the fist or foot. When it hits he is exactly in the
  old pose. Halvard's and Bruno's attacks were made that way already. Jabs hit on frame 2 or 3, which leaves no time to see it.
- The head follows the nearest opponent up to 34 degrees up and 15 down, and glances over the shoulder toward the camera if he is behind. Behind a shield
  it moves half as much. Not in attacks, throws, flips and gestures, and never while he is being hit.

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

**Rolls, grabs, the ledge and turning**
- Flick the stick to a side while the shield is up to roll that way (`roll_x_stick` 0.7 within `roll_window_frames` 4). Pushed slowly, it
  still only tilts the shield. A roll takes 29 to 36 frames and goes 33 to 37 units. He is untouchable from frame 4 to about two thirds of
  it and ends facing the way he faced before. It stops at an edge. He can be grabbed and hit at the end, so a roll that is read gets punished.
- Grab or attack out of the shield grabs at once, without lowering it. In the first 3 frames of a roll a grab still counts (`roll_grab_frames`),
  so a flick and a grab together grab the way of the flick.
- What is pressed while a blocked hit holds him in place is done on the first free frame: jump, grab, or a roll. The last press counts.
- A grab goes the way the stick points, also behind him, from everywhere a grab starts: standing, walking, running, a skid or the shield.
- Attack while hanging from the ledge climbs up with a blow of his own: Flak vaults into a double kick, Halvard rips his sword up over the edge,
  Talon stamps, Yuzu rakes with both hands and Bruno shoves with both palms. They hit on frames 15 to 22 for 7 to 11, take 42 to 52 frames, and
  he is untouchable on the way up but not after the hit. Weaker and safer than a plain climb is quick: it clears the edge, it does not KO early.
- Turning round standing takes 8 frames instead of 11, he faces the new way on the first of them and can walk off on the 3rd.
- A skid takes 11 to 14 frames instead of 18 to 22. A dash, a jump, a shield or running on ends it at once, walking off after 4 frames
  (`skid_walk_frame`). Holding the other way in a run turns into a running turn of 13 to 18 frames instead of 20 to 26, and he leaves it running. These and `rush_run_frames` (7, was 12) are the only
  movement values that changed. All of them are in the character files and under "Turning and stopping" in `data/common.json`.
- Computers use all of it. They also hold their shields now: before, a mistake made them let go of it while it was still coming up.
- Replays and online matches from 1.4.0 and before do not fit these rules and moves. The list says so, and versions that differ cannot join each other.

**Nobody goes through himself**
- `clear.py` keeps every limb out of the rest of the body, in every frame of every animation: hands and feet give way by a little, elbows and
  knees turn aside, the chin stays off the chest and the tail swings clear. What hits does not give way at all, so reach and combos are the same.
- What it leaves is contact: a fist on a knee, a cheek on a raised shoulder.
- Coats and tails slide off the legs while they swing (`OVER_LEGS` in `view/fighter_view.gd`). Talon's coat follows a lifted leg from higher up, his
  trousers are slimmer where it always covers them, and his tail feathers now hang under it instead of going through it.
- Where a push was not enough the poses were written anew, among them Halvard's dash attack, Talon's up smash and back throw, and Yuzu's up special.
- Bruno's "thing on the chest" was the front of his throat. It hung partly on his jaw and swung out through the chest whenever he shut his mouth.
- An open hand is never flat: the fingers curl, the little finger most, and the thumb with them.

Not in yet: computer fighters online, watching a match online, and finding strangers to play with.

## Checklist

These need your eyes, ears and hands. What can be measured is in the automated tests.

**The main menu**
- [ ] Start the game: does the logo land hard enough, in looks and in sound? Too long the tenth time?
- [ ] Go up and down the rows. Do the fighters come in quickly enough, and is each one the right size?
- [ ] Training: does the blow look real, and is it clear what the numbers mean?
- [ ] Leave an Arcade run on the map between two fights and go to the title. Do you see Go on, and is it clear what it does?
- [ ] Are the flash and the sweep when you pick something good, or too much after ten minutes?
- [ ] Do you find the lessons, the controls and the rules in their new places?
- [ ] Use only the mouse from the title into a match. Does anything not react, or react when it should not?
- [ ] The logo: is it still easy to read when it is small?

**Break the Targets**
- [ ] Play all three courses with your favorite fighter. Are they easy, medium and hard, in this order?
- [ ] Is there a jump that feels unfair, or a target that is only annoying?
- [ ] How far are you from gold, silver and bronze after a few tries? Are the times too hard or too easy?
- [ ] Do you always see where to go next? Is the camera close enough, and do the arrows help?
- [ ] Does breaking a target feel good, in looks and in sound?
- [ ] Start over with R or Back a few times in a row. Quick enough?
- [ ] Can you always tell what you can stand on from what is only decoration, above all in the clock tower?
- [ ] Try somebody slow, like Dr. Trotter, on Clockwork. Hard, or no fun?

**The scenes**
- [ ] Do they say what you would expect from each of them? Which line would he never say?
- [ ] Is every voice good enough for a whole sentence, also Magnus when he is calm?
- [ ] Is a scene too long, too short, or too slow between the sentences?
- [ ] Can you read along easily, and is it clear who speaks?
- [ ] See at least one ending to the end. Is it a reward for seven fights?
- [ ] Press Enter and Esc in the middle of a sentence. Does it do what you expect?

**The boss**
- [ ] Does Magnus look and move like a ringmaster who used to be the lion in the cage?
- [ ] Can you tell each of his blows early enough to get away? Which one feels unfair?
- [ ] Is it clear that he cannot be moved until the gold bar is full, and what to do when he staggers?
- [ ] Does the second half, when he loses his temper, feel different enough?
- [ ] Is the fight too long or too short on Normal? Is he too easy or too hard for the last fight?
- [ ] Listen to his voice, the whip and the roar.

**Survival**
- [ ] Play a few runs. How many do you beat, and does it get harder at the right pace?
- [ ] Are the first two rounds over quickly enough, or too easy for you?
- [ ] Is 50% of healing after a round right, or would you like more, less, or some in the middle of a round?
- [ ] Is it always clear when the next one comes in, and who he is?
- [ ] Two and three at the same time: fun, or only chaos?
- [ ] Is Magnus in round 5 a good break, or does he come too early?
- [ ] Leave between two rounds, close the game, and go on. Is everything as you left it?
- [ ] Does the end screen make you want to try once more?

**The Arcade**
- [ ] Play a run on Normal. Does it get harder at the right pace, or is a fight out of line?
- [ ] Tag team: is your partner a help, or in your way?
- [ ] Three at once: fun, or only chaos?
- [ ] Lose a fight on purpose. Is half of the points the right price for a continue?
- [ ] Leave on the map, close the game, and go on. Is everything as you left it?
- [ ] Is a run of seven fights the right length?
- [ ] Try Hard, and one fight on Brutal. Are they worth their points?

**The hospital and the arena**
- [ ] Trotter General: do the two platforms feel like Pokémon Stadium 2, in width, height and distance from the edges?
- [ ] Bruno's Ring: get knocked out of the ring and come back in. Easy enough? Is the ring too big or too small?
- [ ] Is there enough floor beside the ring, or do you go out past the side too early?
- [ ] Spike somebody hard in the arena: he must never go out below.
- [ ] Walk, jump and get thrown through the ropes. Do they give way nicely?
- [ ] Listen: both songs, the crowd at a knockout, the gasps and the bell. Too loud, too often, or right?
- [ ] Is the arena dark enough now, or too dark? Can you always see the fighters well, also Halvard in his black suit beside the ring?
- [ ] Watch the announcers during a fight and right after a knockout. Do they add to it, or do they get in the way?

**Knockouts**
- [ ] Knock somebody out over the side, over the top and below. Is it as big a moment as you wanted?
- [ ] Do a normal knockout, a very hard one and the last stock feel different, in looks and in sound?
- [ ] Is the jump of the picture right, too much or too little? Watch it for a whole match.
- [ ] Play with three or four. Do you see at once who is gone, and do you always see your own fighter?
- [ ] Watch the card of whoever is knocked out. Does the breaking stock catch your eye without being in the way?
- [ ] Sounds: loud enough next to the music and the voices, or too loud? Is the bell of the last stock right for this game?

**Fur, folds and edges**
- [ ] Play on all three stages. Does everybody stand out from what is behind him, above all Halvard at night and Flak on the airstrip?
- [ ] Is the light along the edges right, or do you notice it as an effect?
- [ ] Look at them large, on the fighter select and in the victory poses. Do fur and folds belong to them?
- [ ] Is Halvard's suit still black enough for a secret agent?
- [ ] Does loose fur ever go through clothes, a mask or a hand while they fight?
- [ ] Go through the four other color sets of each fighter. Does any of them look worse than before?

**Natural bodies**
- [ ] Walk slowly, faster, and run with everybody. Do the feet hold on to the floor, and do the steps suit each of them?
- [ ] Flak and Halvard at full walking speed take big quick steps. Natural, or too hasty?
- [ ] Jump forward, backward, straight up and with a tap. Does he look as if he meant to go there?
- [ ] Land from a hop, from a jump and with a fast fall. Can you see the weight?
- [ ] Tilts and smashes of Flak, Talon, Yuzu and Dr. Trotter: do they come out of the hips now? Does everything still hit when you expect it?
- [ ] Jump over an opponent and watch his head. Alive, or restless? And with four players?
- [ ] Does anything go through anything that did not before: chins, horns, ears, Halvard's sword?

**Hit sparks**
- [ ] Jab, smash and launch somebody. Can you feel the difference between the three by the spark alone?
- [ ] Do the spikes show you where a hit sends them? Try up, sideways and down.
- [ ] Can you see the fist and the one it hits during the freeze?
- [ ] Try all three stages, and four players. Does a spark ever get lost in the picture, or is it ever too much?
- [ ] Moves with many hits, like Trotter's Tornado and Bruno's Twister: exciting, or too much flicker?
- [ ] Knock somebody out. Do spark and lightning go together?

**Hit sounds**
- [ ] Jab, tilt and smash somebody. Do light, medium and heavy hits sound clearly different, and do arcade and film go together?
- [ ] Launch somebody weakly, then hard. Does the boom come as he takes off, and does it tell you how hard?
- [ ] Land some sweetspots, like Talon's or Trotter's. Is the ring a reward, or does it get on your nerves?
- [ ] Halvard, and Bruno with the bat, the chair and the hammer: does the boom fit after their own sounds?
- [ ] Play a whole match with music and voices. Is anything too loud, too quiet or tiring? Can you still hear the swings?
- [ ] Moves with many hits, like Trotter's Tornado and Bruno's Twister: exciting, or too much rattling?

**Dr. Trotter**
- [ ] Is he the pig from your picture? Look at him from all sides, and at his five colors. Do you like the name?
- [ ] His new face: do the smile, the teeth and the brown eyes look friendly, in the match and on his card? Watch him wince, shout and grin.
- [ ] The mirror, the tuft and the curly tail: do they suit him, in all five colors? Does the tail ever go through his coat where you can see it?
- [ ] Walk, run, jump, crouch and shield. Does he move like Dr. Mario: short steps, big gestures?
- [ ] Jab three times, and aim forward tilt and forward smash up and down with the stick. Do you get the one you want?
- [ ] Forward smash: does the palm look and sound electric?
- [ ] Can you still follow him with all four on screen?
- [ ] Fight against him: does he feel fair to hit, standing, crouching and in the air? And with him: do you reach what you aim at?
- [ ] Forward air: the fist waits by his ear, the elbow comes over first and the forearm punches down. Does it look and hit like a punch?
- [ ] Down air off the edge with the soles of his shoes. Can you hit with it on purpose, and does it feel worth the wait?
- [ ] Neutral air: hit early, then late. Can you feel the difference?
- [ ] Throw capsules from near, far and off a platform. Do they cover you, or are they in the way?
- [ ] Super Sheet against Yuzu's needles and another doctor's capsules. Is the timing fair?
- [ ] Tornado in a crowd, into a shield, and through a jab. Then hammer special in the air: does he climb enough to get back, and not too much?
- [ ] Back throw at 120%. Three turns: funny or too long? Try it with a third fighter next to you.
- [ ] Get back with Tornado and then Super Jump Punch. Is that still a weakness, as you wanted?
- [ ] Listen to his voice through a whole match. Is that the doctor you had in mind?


**Rolls, grabs, the ledge and turning**
- [ ] Hold shield and flick to each side. Do rolls come when you want them, and never when you only want to tilt the shield?
- [ ] Block an attack and grab, roll or jump at once. Does it come out the moment you are free?
- [ ] Grab with the stick behind you, standing, running and out of the shield. Does he turn as you expect?
- [ ] Hang from the ledge and press attack with everybody. Does it help you to get back on stage, and is it fair to the one who waits there?
- [ ] Run, turn, stop and dash back and forth. Does it feel smooth now, or too slippery or too stiff?
- [ ] Fight a computer. They really block now. Is the level you are used to still right for you?
- [ ] Bruno's chest, and every fighter's hands, arms and legs in all moves: does anything still go through anything?
- [ ] Open hands: natural now?

**Team battles**
- [ ] Versus, Tab or Y for the rules, Teams on. Is it clear at once who is on which side, and how to change it?
- [ ] Fight two against two with a friend or a computer on your side. Can you always tell friend from foe in the middle of it?
- [ ] The same with team damage on. Is it fun, or do you hit each other too easily? Does your computer teammate hit you too often?
- [ ] Play alone against two or three. Is it a challenge or hopeless? Which level of computers is right for it?
- [ ] Get knocked out while your teammate fights on. Is that quick enough?
- [ ] The results: are they fair to both of you?
- [ ] Online: let friends change sides in the lobby, and let one leave in the middle.

**Voices**
- [ ] Does each of them sound like his personality, and always like the same man? Which line is badly acted, silly in the wrong way or hard to understand?
- [ ] The words themselves, in `art/sound/voices/lines.json`: which would he never say?
- [ ] Do they talk too often, or not often enough? Listen to a whole match, also with four.
- [ ] Can you hear them over hits and music without being shouted at? There is a volume for them in the options.
- [ ] Watch their mouths on the cards at the bottom while they speak.
- [ ] Break a shield, knock somebody out, let somebody fall, and win with everybody.

**Bruno's specials**
- [ ] Haymaker: wind it up, put it away with shield, and use it later. Is it clear when it is full? Is the punch worth the wait?
- [ ] Stampede: catch somebody, also through a shield, and steer the leap. Can you follow what happens? Too strong, or too easy to avoid?
- [ ] Take somebody over the edge with Stampede. Funny or unfair? The knockout should be yours.
- [ ] Twister: does it bring him back from far enough? Do its hits hold together?
- [ ] Top Rope from the ground and out of a jump. Does the elbow land where it looks like it, and can you dodge it?
- [ ] His smashes launch a little less now. Do they still feel heavy?
- [ ] Play a few matches with him and against him. Fair?

**Gestures, victory and being hit**
- [ ] Watch the countdown of a match, then stand still for five seconds with each fighter. Do the gestures fit them? Too often, or not often enough?
- [ ] Win a match with each of them. Do you like what they do, on the stage and on the results?
- [ ] Stand, crouch, shield and fall with everybody. Alive enough now, or too restless?
- [ ] Hit somebody straight up, sideways and straight down. Can you tell the difference in his body?
- [ ] Watch the faces on the cards at the bottom during throws, special moves and after hard hits.

**Legs and follow-through**
- [ ] Flak's stance, from both sides: does the rear leg look right now? Crouch, shield and walk too.
- [ ] Go through every attack of each fighter in training, slowly too. Which one still looks stiff, and which one moves too much?
- [ ] Bruno: back air and down air. Do they look like a dropkick and a stomp now?
- [ ] Flak's up smash and neutral air, Halvard's down smash and back air, Yuzu's down special, Talon's up tilt and dash attack: better than before?
- [ ] Do your combos still work, and does every hit land where it looks like one?

**Poses, up close**
- [ ] Bruno's up tilt: is that the motion you meant? The free hand should stay off the ground the whole time.
- [ ] Bruno's up air: do the hands open, grow and clap the way you want, and does his body come up with them?
- [ ] Hit with both in front of him, above him and behind him. Does either miss where it looks like a hit?
- [ ] Watch each fighter stand, crouch, shield, hang in a grab and fall helpless, facing both ways. Anything through a face or a body?
- [ ] Halvard: does the sword stay clear of his neck after jab, neutral air and side special, and when he shields or counters?
- [ ] If you still see clipping, tell me who, which move, and which way he was facing.

**From one animation into the next**
- [ ] Dash back and forth, run, stop, jump and land with each fighter. Does the body flow, or does it still snap anywhere?
- [ ] Do the controls feel exactly as quick as before? Nothing in the rules changed, but a softer picture can feel slower.
- [ ] Land out of attacks in the air, and go from one attack straight into the next. Natural?
- [ ] Does a hard hit still look hard?
- [ ] Turn round while you run, and jab right after it. Do both look right, Flak too?
- [ ] Grab ledges, climb, roll and jump up from them.
- [ ] Grab, hit and throw somebody. Bruno: lift them, walk and throw.
- [ ] If something still looks wrong, tell me who it was and what he went from and to.

**Bruno**
- [ ] Look at him from all sides in training and on the fighter select. Do you like the bull, the mask, the belt and the name?
- [ ] Walk, run and jump with him. Heavy, but not a pain to play? Is he too slow, or not slow enough?
- [ ] Forward smash: does the chair look and sound like a chair shot? Does it reach as far as it looks?
- [ ] Up smash: a real swing of a bat? Try it on somebody in front of him, above him and behind him.
- [ ] Down smash: two turns with the hammer. Does it hit on both sides, and is it too easy, or too easy to punish?
- [ ] Look at his hands in all three, in slow motion too. Does anything go through him?
- [ ] Go through his other attacks. Do they look like a wrestler who means it? Does any of them miss though it looks like a hit?
- [ ] Grab and push forward: he lifts them. Walk, jump and throw in all four directions, on the ground and in the air.
- [ ] Is it clear what to press while he carries somebody? Is the hold long enough for you, and fair for whoever is up there?
- [ ] Walk off the edge with somebody at high damage. Funny, or too strong? He falls too.
- [ ] Let somebody jab him while he winds up a forward smash. Can you see and hear that he shrugs it off?
- [ ] Forward smash KOs at 85 to 100%. Too early, or right for something that slow?
- [ ] Let the computer lift you: can you mash yourself free?
- [ ] Go through his five colors. Do you recognize Donkey Kong and Bowser?
- [ ] Play his combo in the lessons.

**Replays**
- [ ] Play a match to the end and press Tab in the results. Is it the match you played, with sound, sparks and trails?
- [ ] Press Tab while you watch, then pause and go frame by frame. Can you see why you lost that stock?
- [ ] Is 5 seconds a good jump, and are the speeds the right ones?
- [ ] Break a match off after half a minute, and close the game in the middle of another one. Are both in the list?
- [ ] Give one a star and delete one. Is the list easy to read?
- [ ] Do all of it once with a controller.
- [ ] Play online, then compare: does your friend's replay show the same match as yours?

**Three and four players**
- [ ] Versus, then E or the right trigger twice: four fighters. Is it clear whose turn it is to pick, and what each button does?
- [ ] Plug in as many gamepads as you have and press A on each. Does everyone get his own fighter, and only that one? Pull one out and see what happens.
- [ ] Play with four. Can you always find yourself? Is the camera close enough, or too far away?
- [ ] Is it wild fun or just a mess? Are three stocks too long with four?
- [ ] Do the computers share their attention fairly, or do they gang up on you?
- [ ] Get knocked out first and watch the rest, then once end it with Pause. Is that quick enough?
- [ ] The results for four: is it clear at once who came in where?

**Colors**
- [ ] Fighter select: go through all five sets of each fighter with C, or X on a controller. Which ones do you like, and which not?
- [ ] Do you recognize Fox, Captain Falcon and Marth at once, and is it still Flak, Marshal Talon and Halvard?
- [ ] Pick the same fighter twice. Can you always tell who is who in the middle of a fight?
- [ ] Look at the light and the dark sets on all three stages. Does anybody disappear into the background?
- [ ] Quit and start again. Are your colors still there?

**Rumble**
- [ ] Play a match with a controller. Does a strong hit feel strong, and a jab light?
- [ ] Is 7 too much or too little? Change it in the options: the controller shows you each step.
- [ ] Is the hum while you charge a smash attack good, or annoying?
- [ ] Two controllers: does each one feel only its own fighter?
- [ ] Put the controller down and play on the keyboard. Does it stay quiet?

**Picture**
- [ ] Options, Picture: go through Low, Medium and High. Is Low still good enough to look at?
- [ ] If you have a laptop or an older computer, start the game there. Does it find a level that runs well?
- [ ] Switch full screen on, quit, and start again. Is it still on?
- [ ] Try it with Wait for the screen off. Does it feel quicker, and does the picture tear?

**Lessons**
- [ ] Do all nine once with the fighter you know least. Is every step clear without asking anybody?
- [ ] Better still, let somebody play who has never played a game like this. Where do they get stuck?
- [ ] Is "Show me" slow enough to follow, and do the buttons at the bottom help?
- [ ] Staying alive: do you notice in time what to hold? Is the tech too hard?
- [ ] Try the combos of all four. Are three times in a row too many?
- [ ] Is the first fight easy enough for a beginner?
- [ ] Do the texts cover anything you need to see?

**Online**
- [ ] Start the game twice on your computer, make a lobby in one, join in the other. Is every step clear?
- [ ] Start it four times and let all of them in with the same code. Is it clear who sits where and whom you wait for?
- [ ] Play with three or four, and let one leave in the middle. Do the others play on without trouble?
- [ ] Let him come back during the match. Does he understand that he has to wait, and does he get in when the host picks Change fighters?
- [ ] With three or four homes: how does it feel with the best connection as host, and with another one?
- [ ] Type the code on the keyboard, and once pick it with a controller. Is five letters comfortable?
- [ ] Then with a friend in another home. Does the code get them in? If not, does it work the other way round?
- [ ] What ping do you get (top right), and how does it feel? Try other input delays.
- [ ] Do fighters jump around too often, or do sounds or hits seem wrong?
- [ ] Rematch, change fighters, best of 3, and one of you leaving in the middle.
- [ ] The new name on the title: do you like how it looks? Are your controls and options still there?

**Music**
- [ ] Listen to each song once in full. Which ones do you like, and which not?
- [ ] Do the guitars and drums sound real enough, or too much like a machine?
- [ ] Is a song tiring after a whole match?
- [ ] Can you hear every hit over it? Is it too loud or too quiet at 7?
- [ ] Do you notice the moment a song starts over?
- [ ] Does each one fit its stage?

**Stages**
- [ ] Versus, pick both fighters, then look at every stage in the menu. Is it clear, and quick enough?
- [ ] Hidden Springs: too small, or a good place for a close fight? Recover along the cliff, and tech off it when you are knocked into the wall.
- [ ] Midnight Rooftop: ride a lift and the drone, fight on them, shield and grab there. Does anyone ever slide, sink in or fall through?
- [ ] Do the platforms move at a good speed, or do they get in the way?
- [ ] Can you always see both fighters well, also Halvard in his black suit at night?
- [ ] Change stage in the pause menu, after a match, and in the middle of a best of 3.
- [ ] Does it run smoothly on your machine on all five?

**Faces and skins**
- [ ] Are the fighters matte enough now, also the metal parts?
- [ ] Is it the right kind of detail, or too busy at the size you play at?
- [ ] Trade some hits and watch the faces, on the fighters and on the cards at the bottom. Can you tell what they feel?
- [ ] Halvard's glasses and Talon's cap coming loose: keep it, or too silly?
- [ ] Does the game still run smoothly on your machine?

**Controls**
- [ ] Press a key, then a controller button: do the icons switch at once, and do they match what is printed on your controller?
- [ ] Change attack and jump, on the keyboard and on the controller. Play with it. Quit and start again: still there?
- [ ] Give an action a key that is already in use. Is it clear what happened to the other one?
- [ ] Are the icons easy to read at your usual window size?
- [ ] Is anything missing that you would want to change?

**Matches**
- [ ] Title, Versus, pick two fighters, play a whole match. Is anything on screen in the way, or missing?
- [ ] Is 3 stocks and 8 minutes the right length? How long does one take you?
- [ ] Change the rules and play again: 1 stock, endless, sudden death, best of 3.
- [ ] Coming back after a knockout: enough safety, or too much?
- [ ] The computer at 3, 5, 7 and 9: is there a level that gives you a good fight? What does it do that feels dumb or unfair?
- [ ] The slow motion on the last hit: right, or too long?

**Talon's specials** (B on a gamepad, I on the keyboard)
- [ ] War Eagle: is it worth waiting for? Turn it around by pulling back early.
- [ ] Shock Charge, then a jump and an aerial. Does the combo come easily? Then the hammer in the air.
- [ ] Airlift next to someone, someone in the air, and someone shielding. Then use it to get back to the ledge: far enough, or too far?
- [ ] Dive Bomb on the ground, from a full hop, and toward the ledge from outside.
- [ ] Do they look like him? Is the golden eagle too much, or does it hide what is happening?
- [ ] All of it facing left.

**Sound**
- [ ] Hits, swings, jumps, shields, knockouts and menus. I could not listen to any of it: which ones sound wrong, too loud or too much alike?

**Feel**
- [ ] With the buffer at 4, does the game do what you meant more often, or does it ever jump when you did not want to?
- [ ] The teal sky: does Halvard's sword trail stand out now? Are Yuzu's colors still his?

**Still waiting for your word from before**
- [ ] Halvard as the agent: his hand on the hilt, and all attacks close enough to Marth?
- [ ] Yuzu's chain pulls the target in on the second hit: is the combo too easy to get?
- [ ] Flak's side special: is the wind strong enough? Does his fist point where he flies in his up special?
- [ ] After some matches with each fighter: who is too strong now, who too weak? The computer says Halvard is weakest, by a little.
- [ ] Flak's and Talon's smashes: still strong enough to be worth the risk?
- [ ] New combos: Flak's forward throw into dash attack. Halvard's dash attack into an aerial at 90%. Talon's forward tilt up close into a grab.
      Yuzu's forward air from very close into another one at 60%. Do they come easily?
- [ ] An old combo you like with each fighter: does it still work?
- [ ] Yuzu's side special again and again: it pulls once, and then they get away.
- [ ] Yuzu as the computer's fighter at level 9: does he stay on the stage?
