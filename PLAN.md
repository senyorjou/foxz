# Project Plan

This document outlines the tasks for developing the terrain generation project.

---
Task: Create an initial terrain map
Details:
- Generate a map filled entirely with tiles, leaving no empty spaces.
- Tiles should be of three types: brown (soil), green (grass), and blue (water).
- Use random distribution for now, ensuring all map spaces are covered.
Sub-tasks:
1. Define Terrain Types and Colors:
    - Create an enum or similar structure (e.g., `TerrainType`) to represent `Soil`, `Grass`, and `Water` terrain types.
    - Define base `rl.Color` constants for each of these terrain types (brown, green, blue).
2. Modify World.init for Grid-Based Map:
    - Revert `World.init` from generating random irregular tiles to generating a grid-based map.
    - Ensure all cells in the grid are filled with a tile.
    - Re-introduce `tile_size` parameter to `World.init` and its call in `main.zig`.
3. Randomly Assign Terrain Types and Colors:
    - Within the grid generation loop in `World.init`, randomly select one of the three defined `TerrainType` for each tile.
    - Assign the corresponding base color to the tile.
Done: false

---
Commit work done after each subtask.

---
Task: Group similar terrain tiles
Details:
- Modify the terrain generator to ensure similar terrain types (soil, grass, water) appear in contiguous groups.
- Avoid completely random distribution of tile types; instead, aim for a more organic, clustered appearance for different terrain features.
Done: false

---
Task: Implement varied color shades for terrain
Details:
- Enhance each terrain type (brown, green, blue) by introducing multiple shades of its base color.
- The goal is to make the terrain look less uniform and more visually diverse, reflecting natural variations within soil, grass, and water areas.
Done: false
