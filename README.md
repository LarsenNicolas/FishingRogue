# Fishing Rogue — Godot starter

A small, code-first Godot 4 starter project for a cartoon 3D fishing roguelite.

## Open it

1. Extract this folder.
2. In Godot, choose **Import** (or **Scan**), then select `project.godot`.
3. Open the project and press **F6** or click **Run Project**.
4. Controls: `W` accelerate, `S` reverse, `A/D` steer, `Space` brake.

The first prototype deliberately uses primitive meshes. They are temporary blockout geometry, not purchased assets.

## Structure

- `scenes/world/` — main playable world
- `scenes/boat/` — player boat scene
- `scripts/boat/` — boat movement
- `scripts/world/` — ocean animation
- `docs/` — design and visual direction
- `AGENTS.md` — instructions for Codex

## Important

This starter targets Godot 4.x and uses GDScript. If your installed Godot version is older than 4.3, open the project and let Godot update project feature metadata if prompted.
