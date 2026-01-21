# Agents

This document describes the main functional components or "agents" within the project.

## Game

The `Game` agent is responsible for orchestrating the overall game logic, managing game state, and handling updates and drawing operations. It likely interacts with other agents like `World` to render the game environment and `Tile` to manage individual game elements.

## World

The `World` agent manages the game environment. This includes creating and storing tiles, managing their properties, and providing an interface for the `Game` agent to interact with the game world.

## Tile

The `Tile` agent represents an individual tile within the game world. It likely holds information about the tile's type, position, and any specific properties or states.

## BG (Background)

The `BG` agent (from `bg.zig`) is responsible for managing and rendering the background elements of the game. It specifically handles the creation and storage of background `Tile` objects, defines color palettes (e.g., for water), and implements logic for dynamically selecting and changing these colors to create visual effects.

## Tools

The `Tools` agent (likely `tools.zig`) provides utility functions and helper modules that are used across different parts of the game.

## Types

The `Types` agent (likely `types.zig`) defines common data structures, enums, and constants used throughout the game to ensure type safety and consistency.

## How to Run

To build and run this project, ensure you have Zig installed. Then, navigate to the project's root directory in your terminal and execute the following commands:

```bash
zig build
zig build run
```

## Code Formatting

To ensure consistent code style across the project, use the `zig fmt` tool. Run the following command from the project's root directory:

```bash
zig fmt src/
```

This will automatically format all `.zig` files in the `src/` directory. It is recommended to run this command before committing any changes.
