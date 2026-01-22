# Project Plan

This document outlines the tasks for developing the terrain generation project.
Commit work done after each subtask.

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
3. Randomly Assign Terrain Types and Colors: - Within the grid generation loop in `World.init`, randomly select one of the three defined `TerrainType` for each tile. - Assign the corresponding base color to the tile.
   Done: true

---

Task: Group similar terrain tiles
Details:

- Modify the terrain generator to ensure similar terrain types (soil, grass, water) appear in contiguous groups.
- Avoid completely random distribution of tile types; instead, aim for a more organic, clustered appearance for different terrain features.
Sub-tasks:
1. Implement Noise Generation Algorithm:
    - Introduce a noise generation algorithm (e.g., Perlin noise, Simplex noise, or a basic cellular automaton) to create a more organic distribution pattern.
    - Consider adding a new utility module for noise generation, or extending `tools.zig`.
2. Map Noise Values to Terrain Types:
    - Divide the range of possible noise values into thresholds, each corresponding to a `TerrainType`.
    - Example: noise < 0.3 = Water, 0.3 <= noise < 0.6 = Grass, noise >= 0.6 = Soil.
3. Integrate Noise into World.init:
    - In the grid generation loop within `World.init`, calculate the noise value for each tile's (x, y) coordinates.
    - Use the noise value and defined thresholds to assign the `TerrainType` and its corresponding base color.
4. Remove Random Terrain Assignment:
    - Remove the previous random selection logic for `TerrainType` from `World.init`.
Done: true

---

Task: Implement varied color shades for terrain
Details:

- Enhance each terrain type (brown, green, blue) by introducing multiple shades of its base color.
- The goal is to make the terrain look less uniform and more visually diverse, reflecting natural variations within soil, grass, and water areas.
Sub-tasks:
1. Define Shade Variations:
    - For each `TerrainType` (Soil, Grass, Water), define an array or slice of `rl.Color` values representing different shades (e.g., 3-5 shades per type).
    - These shade arrays should be placed in `src/types.zig` alongside `TerrainColors`.
2. Integrate Shade Selection into World.init:
    - In the grid generation loop within `World.init`, after determining the `TerrainType` for a tile, select one of its defined shades.
    - This selection could be a simple random choice from the shade array for that terrain type.
3. Assign Selected Shade to Tile:
    - Assign the randomly selected shade to the tile's color.
Done: true

---

Task: Verify Terrain Distribution with Tests
Details:

- Ensure the terrain generation produces a diverse distribution of `Water`, `Grass`, and `Soil` tiles.
- The distribution should roughly match target percentages (e.g., 20% Water, 40% Grass, 40% Soil).
- Tests will be used to validate the generated distribution.
Sub-tasks:
1. Create a Test Function for `World.init`:
    - Write a new test function in `src/world.zig` to test the terrain distribution.
    - Initialize a `World` instance with a known `screen_size` and `tile_size`.
    - Iterate through the `world.tiles` to count the occurrences of each `TerrainType`.
2. Assert Distribution Percentages:
    - Calculate the percentage of each `TerrainType` based on the counts.
    - Use `std.testing.expectApproxEqAbs` or similar to assert that these percentages are close to the target distribution.
3. Adjust Noise Thresholds:
    - Based on the test results, adjust the `noise_val` thresholds in `World.init` (0.3, 0.6) until the desired distribution is achieved.
Done: true

---

Task: Distribute terrain using Perlin Noise distribution
Details:

- Replace the current `simpleHash` based noise with a proper Perlin Noise algorithm.
- The goal is to achieve a more natural and less "blocky" or "patterned" distribution of terrain types.
Mandatory Routine for this Task:
- Research first: Understand the algorithm and how to implement it.
- Test before code: Implement tests for the Perlin noise function before integrating it into `World.init`.
Sub-tasks:
1. Research Perlin Noise Algorithm:
    - Study the mathematical principles behind Perlin noise (gradient vectors, dot products, interpolation, permutation tables).
    - Understand how 2D Perlin noise is typically implemented.
    - Identify key components needed: Permutation table, Gradient vectors, Interpolation function.
    - Determine the input and output range/behavior of the Perlin noise function.
Done: true
2. Design Perlin Noise Implementation in `tools.zig`:
    - Based on research, outline the structure of the `perlinNoise2d(x: f32, y: f32, seed: u64) f32` function signature.
    - Define helper functions/data needed (e.g., permutation table, gradient vectors).
    - Consider how the `seed` will be used to initialize these.
Done: true
3. Implement Perlin Noise Unit Tests in `tools.zig`:
    - Before writing the full `perlinNoise2d` implementation, create tests for its expected properties (Range, Continuity, Determinism).
    - (Optional) Check for basic visual patterns by generating a small grid of values.
Done: false
4. Implement Perlin Noise Function in `tools.zig`:
    - Write the actual `perlinNoise2d(x: f32, y: f32, seed: u64) f32` function based on the design and research.
    - Ensure it passes the unit tests created in the previous step.
5. Integrate Perlin Noise into `World.init`:
    - In `src/world.zig`, replace the call to `tools.simpleNoise2d` with `tools.perlinNoise2d`.
    - Adjust `noise_scale` and/or thresholds (`0.15`, `0.55`) in `World.init` as `perlinNoise2d` will likely have a different output range and distribution.
Done: false
6. Verify Terrain Distribution with Existing Tests:
    - Run the existing `world.test.terrain distribution` test.
    - Adjust `noise_scale` and terrain thresholds in `World.init` until the desired 20/40/40 distribution is achieved and the test passes.
Done: Deferred
Note: Implementation of Perlin Noise and related sub-tasks are deferred due to persistent compiler errors with float-to-int conversions in Zig 0.15.2 environment. Reverting to `simpleHash` for now.
