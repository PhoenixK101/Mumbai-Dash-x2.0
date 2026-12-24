# Mumbai Dash

Mumbai Dash is an offline-first endless runner set in a stylized interpretation of Mumbai. The project is being built in Godot 4 with Android as the primary target and Windows as a development/playtest target.

## Design direction

- Stylized 3D with grounded proportions: not overly cartoonish and not photorealistic.
- Mumbai-inspired streetscapes, shopfronts, roadside details and changing neighbourhood palettes.
- Variable road layouts from one to five lanes.
- Smoothly tapered road widths between segment layouts.
- Mumbai's climate pattern: winter, summer, monsoon and post-monsoon. No snow-winter or festival-themed environments.
- Entirely free design: no ads, in-app purchases, loot boxes or pay-to-win systems.

## Current prototype features

- Endless forward running, eased lane switching, jumping and sliding.
- A closer third-person follow camera.
- Procedurally generated road segments with collision sections and gradual width transitions.
- Safe-lane-aware obstacle rows, coins and slide-under low-clearance beams.
- Temporary running-shoe speed boost, one-hit helmet protection and monsoon-gear protection.
- Gradually increasing running speed as distance increases.
- Stylized procedural runner model with a simple running animation.
- Procedural building palettes, shop signs, streetlights and roadside planters.
- Rotating Mumbai-inspired market, railway-side, flyover and coastal streetscape zones.
- Current-season label and season-appropriate ambient lighting based on the device date.
- Score, distance, coin count, locally saved best score, lifetime coin count and permanent offline achievements for distance, coins and seasonal/area exploration.
- Keyboard controls on Windows and on-screen touch controls on Android/iOS.

## Controls

| Action | Keyboard | Mobile |
|---|---|---|
| Move left | A / Left Arrow | LEFT |
| Move right | D / Right Arrow | RIGHT |
| Jump | Space / Up Arrow | JUMP |
| Slide | S / Down Arrow | SLIDE |
| Pause / resume | Esc | PAUSE button |\n| Restart after a run | Enter | RUN AGAIN |

## Run the project

1. Install Godot 4.x.
2. Clone or download this repository.
3. Open the project folder in Godot Project Manager.
4. Import the project and run the main scene at scenes/main.tscn.

## Important development status

This is an evolving prototype, not a finished commercial game. The procedural geometry and character are placeholders for gameplay development. The project still needs hands-on Godot validation, Android export/device testing, visual polish, richer and more recognizable location-specific art, final character art/animation, audio, accessibility settings, a full character/outfit selection system and expanded progression.

No claim is made that the current code has been runtime-tested on every device. Test the project in Godot after pulling updates and report parser errors, visual issues or control problems before treating a milestone as complete.

## Development principles

- A normal run must work offline; network availability must never be required for core gameplay.
- Keep the game responsive on a broad range of Android hardware through profiling and optimization.
- Make hazards readable and keep a safe route through generated obstacle patterns.
- Use original art, characters and branding.
- Keep seasonal representation consistent with Mumbai's real climate.
