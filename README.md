# Mumbai Dash

Mumbai Dash is an offline-first endless runner built in Godot 4. It is set in a stylized interpretation of Mumbai and is designed for Windows development/playtesting with Android as the intended primary release platform.

## Game direction

- Grounded, stylized 3D visuals: between cartoonish and photorealistic.
- Mumbai-inspired streetscapes: market streets, railway-side stretches, flyovers and coastal roads.
- Variable one-to-five-lane routes with gradual road-width transitions.
- Seasonal atmosphere based on Mumbai's climate: winter, summer, monsoon and post-monsoon.
- Original characters and game assets.
- No ads, in-app purchases, loot boxes or pay-to-win systems.
- Core gameplay is offline and does not require an account or network connection.

## Implemented gameplay systems

- Endless forward running with increasing speed.
- Smooth lane changes, jumping and sliding.
- Procedural road segments with collision surfaces and tapered width transitions.
- Procedurally arranged hazards, coins and power-ups, with a safe lane kept open in generated obstacle rows.
- Layered shopfront windows, awnings, rooftop details and a suburban-train/track set piece in railway-side sections.
- Low overhead obstacles that require sliding beneath.
- Running-shoe speed boost, one-hit helmet protection and temporary monsoon-gear protection.
- Four selectable runner looks: commuter, street photographer, cricket fan and delivery rider, with simple outfit accessories.
- Follow camera with adjustable field of view.
- Score, distance, speed, coins and personal-best HUD.
- Run-end summary with Run Again and Main Menu options, pause/resume and keyboard restart.
- Career statistics: total runs, total distance, lifetime coins and best coins in one run.
- Persistent local progress using Godot ConfigFile: best score, runner selection, settings, lifetime coins, career statistics and achievements.
- Eleven distance, coin, exploration, first-run and seasonal achievements, with an in-game achievement collection screen.
- Per-run goals for distance, coins and survival time.
- Keyboard controls and on-screen mobile buttons that appear only during an active run.

## Controls

| Action | Keyboard | Mobile |
|---|---|---|
| Move left | A / Left Arrow | LEFT |
| Move right | D / Right Arrow | RIGHT |
| Jump | Space / Up Arrow | JUMP |
| Slide | S / Down Arrow | SLIDE |
| Pause / resume | Esc | PAUSE |
| Restart after a run | Enter | RUN AGAIN |

## Run locally

1. Install Godot 4.3 or a compatible Godot 4.x version.
2. Clone this repository with GitHub Desktop or Git.
3. Open the repository folder in Godot Project Manager.
4. Import the project and run `scenes/main.tscn`.

When updates are pushed, use **Fetch origin → Pull origin** in GitHub Desktop. Keep the same local project folder; do not download a new ZIP for every update.

## Current development status

The project has a playable prototype foundation, but it is **not yet a release-ready finished game**. The current world and runner are procedural placeholder art. Before release, the project still needs:

- Full playtesting and gameplay balancing on actual Windows and Android devices.
- More detailed authored Mumbai environments, vehicles, trains, signage and background landmarks.
- Higher-quality character models, animation polish and visual effects.
- Original procedural gameplay sound effects are generated in-engine; a composed background soundtrack, ambient city layers and final audio mixing remain to be added.
- Expanded missions, unlock progression and a proper collection screen.
- Android export configuration, performance profiling, device compatibility testing and store-ready assets.
- Accessibility checks, save-data testing and bug fixing.

The repository changes are not a substitute for running the project in Godot. No claim is made that the latest scripts have been runtime-tested on the user's machine or on Android hardware. Test each pulled update in Godot before treating it as a completed release milestone.

## Development principles

- Keep the game playable offline.
- Preserve readable obstacle timing and a safe route through generated patterns.
- Prefer performance-friendly procedural geometry until final art assets are added.
- Keep the controls responsive and consistent across keyboard and touch.
- Use original content and maintain the project's no-monetization direction.
