# Tetris Roguelike

A slow-build Godot 4 project for exploring a Tetris-inspired roguelike.

## Current State

- Godot 4.6.2 project scaffold.
- Playable core Tetris prototype.
- Seven tetrominoes with seven-bag randomization.
- Movement, rotation, soft drop, hard drop, hold, ghost piece, next queue, lock delay, line clears, score, level, pause, and restart.
- Imported placeholder visual/audio assets and bitByBit_ pixel font.

## Running Locally

Open this folder in Godot, or run:

```sh
godot --path .
```

## Debug Loop

Run the basic project check with:

```sh
./tools/check.sh
```

This runs Godot headlessly, loads the main scene, writes `logs/check.log`, and fails if the project has script or scene errors.

Useful direct commands:

```sh
godot --path .
godot --headless --path . --debug --log-file logs/check.log --quit-after 2
godot --path . --debug --scene res://scenes/main.tscn
```

## Controls

- Move: Left/Right arrows or A/D
- Soft drop: Down arrow
- Hard drop: Space
- Rotate clockwise: Up arrow or X
- Rotate counter-clockwise: Z
- Hold: C
- Pause: P
- Restart: R

## Collaboration Approach

We will build in small prototypes and make one design decision at a time.

1. Keep the game playable after each change.
2. Write down major design choices before implementing them.
3. Use generated art only as replaceable placeholder assets.
4. Prefer simple Godot scenes and GDScript until the game shape is clearer.
5. Add tests or debug tooling when a mechanic becomes important enough to protect.

Shared notes live in:

- `docs/collaboration.md`
- `docs/design-log.md`
- `docs/assets.md`

## Near-Term Questions

- Does each falling piece represent an attack, room, item, or move?
- What makes the roguelike run escalate over time?
- What is the smallest fun loop we can prove first?
