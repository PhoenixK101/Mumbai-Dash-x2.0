# Mumbai Dash

A free, offline-first endless runner inspired by the streets, roads and railway environments of Mumbai.

## Project direction

- **Engine:** Godot 4
- **Initial target:** Android, with Windows support
- **Visual style:** balanced stylized 3D / 2.5D — detailed and atmospheric, neither overly cartoonish nor photorealistic
- **World:** Mumbai streets, markets, railway stations, roads, flyovers, coastal areas and neighbourhoods
- **Gameplay:** endless running, jumping, sliding, lane changes, obstacles, coins and seasonal environments
- **Lanes:** environment-dependent layouts from 1 to 5 lanes
- **Seasons:** Mumbai's real seasonal pattern, especially winter, summer, monsoon and post-monsoon
- **Business model:** completely free; no ads, purchases, loot boxes or pay-to-win systems

## Current status

This is the initial playable-foundation scaffold. It is not the complete game. Placeholder geometry is used so gameplay and performance can be developed before final art assets are added.

## Open in Godot

1. Install Godot 4.x.
2. Clone or download this repository.
3. Open the project folder in Godot Project Manager.
4. Import the project and run the main scene.

## Controls

- **A / Left Arrow:** move one lane left
- **D / Right Arrow:** move one lane right
- **Space / Up Arrow:** jump
- **S / Down Arrow:** slide

Touchscreen controls and device testing are part of the Android implementation milestone.

## Development milestones

1. Core runner movement and camera.
2. Variable-width road segments and 1–5 lane layouts.
3. Obstacles, collectibles, collision and run restart.
4. Android touch controls and performance profiling.
5. Mumbai environment art, lighting and seasonal system.
6. Characters, outfits, achievements and progression.
7. Optional online leaderboards; core gameplay remains offline.

## Design principles

- Never require an internet connection for a normal run.
- Network problems must not interrupt offline gameplay.
- Use original characters, art and branding.
- Keep obstacles readable and provide fair reaction time when lane layouts change.
- Represent Mumbai's climate realistically; winter should not look like a snowy climate.
