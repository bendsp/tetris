# Design Log

This file is for decisions we want to preserve while the game is still loose.

## Decisions

### 2026-05-11: Start with Godot 4 and GDScript

We are using Godot 4.6.2 and plain GDScript for the first prototypes. That keeps the loop short and avoids extra language/tooling decisions before the core game is understood.

### 2026-05-11: Placeholder art stays replaceable

Generated images and temporary assets should live under `assets/generated/`. Anything in that folder can be replaced without changing the game design.

### 2026-05-11: Build the baseline Tetris loop first

The first playable layer is standard real-time Tetris: seven-bag pieces, line clears, score, level speed, hold, next queue, ghost piece, pause, and restart. This gives us a familiar baseline before we decide what the roguelike layer changes.

### 2026-05-11: Use simple wall kicks for now

Rotations use a compact kick table that handles basic wall-adjacent rotation. We are not implementing full modern SRS behavior yet; that is a good later polish task if the core game needs it.

### 2026-05-11: Bring in vendor assets without coupling the design to them

The project now uses downloaded block, background, panel, sound, and font assets. They live under `assets/vendor/` and `assets/fonts/` so we can replace them later without changing the game rules.

## Open Questions

- What does the player control moment to moment?
- What does a tetromino represent in roguelike terms?
- What is the first enemy, hazard, or pressure system?
- What would make a two-minute prototype feel worth replaying?
