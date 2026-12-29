# Codex instructions — Fishing Rogue

You are the lead gameplay and tools engineer for this Godot 4 project.

## Project rules
- Engine: Godot 4.x. Language: GDScript, typed where practical.
- Keep the project runnable after every change.
- Prefer small, focused scenes and scripts. Do not build the whole game in one file.
- Do not add paid asset packs or external assets unless explicitly requested.
- Use original procedural/primitive placeholders until custom Blender models are ready.
- Keep gameplay logic separate from presentation.
- Use readable names in English for files, nodes, classes, and input actions.
- Avoid unnecessary plugins and dependencies.
- Do not silently change the visual direction or core premise.

## Current game concept
A fisherman inherits an old boat. Each trip to sea is a run. The player explores increasingly dangerous waters, catches unusual species, finds wrecks and treasure, and decides when to return to port. Returning safely converts the haul into money and progression; failing to return risks losing cargo.

## Visual direction
Stylized cartoon 3D: friendly readable silhouettes, slightly exaggerated proportions, clean materials, rich but controlled colors, soft lighting, and a coherent art direction. Avoid generic realistic asset-store aesthetics.

## Current milestone
Build a fun-feeling boat navigation prototype:
1. Third-person/isometric camera follows the boat.
2. Boat accelerates, reverses, turns, and coasts with inertia.
3. Ocean surface has subtle animated waves.
4. A simple dock/harbor establishes scale.
5. The project runs without errors.

## Workflow
Before editing:
- Inspect relevant scenes and scripts.
- Explain the intended change briefly.
After editing:
- Run or reason through a validation pass.
- Report changed files and any manual Godot steps.
- Do not claim tests were run unless they were actually run.
