# foxsz

A procedural terrain generation simulation written in Zig using Raylib.

## Overview

**foxsz** is a project focused on creating and rendering procedurally generated terrain. It simulates a natural environment by distributing different biome types—Water, Grass, and Soil—using noise algorithms to create organic, contiguous features.

## Features

- **Procedural Generation**: Utilizes Perlin Noise to generate natural-looking terrain patterns.
- **Biomes**: Distinct terrain types including:
  - **Water** (Blue shades)
  - **Grass** (Green shades)
  - **Soil** (Brown shades)
- **Varied Aesthetics**: Tiles within each biome have varied shades to prevent visual monotony.
- **Raylib Integration**: Renders the world grid efficiently using Raylib bindings for Zig.

## How it Works

The world is generated as a grid of tiles. Each tile's biome is determined by a noise value calculated from its coordinates. 
- **Noise Algorithm**: Custom implementation of 2D Perlin Noise.
- **Distribution**: 
  - Low noise values -> Water
  - Mid noise values -> Grass
  - High noise values -> Soil
- **Scale**: The noise scale is tuned to create large, coherent landmasses and bodies of water rather than scattered noise.

## Building and Running

To build and run the simulation, you need [Zig](https://ziglang.org/) (version 0.15.x recommended) and the project dependencies.

1. **Build the project:**
   ```bash
   zig build
   ```

2. **Run the simulation:**
   ```bash
   zig build run
   ```

3. **Run tests:**
   ```bash
   zig build test
   ```

## Project Structure

- `src/main.zig`: Entry point, handles the game loop and Raylib window management.
- `src/world.zig`: Core logic for world generation, tile management, and noise integration.
- `src/tools.zig`: Utility functions, including the Perlin Noise implementation and random number generators.
- `src/types.zig`: Shared data structures (Vectors, Enums) and color definitions.
- `src/tile.zig`: Definition of the individual `Tile` struct and its drawing logic.

## Agents & Plan

- See `AGENTS.md` for an overview of the code agents and their responsibilities.
- See `PLAN.md` for the development roadmap and task history.
