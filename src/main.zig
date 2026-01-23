const std = @import("std");
const rl = @import("raylib");

const types = @import("types.zig");
const Game = @import("game.zig").Game;
const World = @import("world.zig").World;
const Tile = @import("tile.zig").Tile;

pub fn main() anyerror!void {
    // Initialization
    //--------------------------------------------------------------------------------------

    const screen_size = types.IntVector2.init(800, 650);

    var world = try World.init(.{
        .screen_size = screen_size,
        .tile_size = 5,
    });
    defer world.deinit(); // Deinitialize world
    var game = try Game.init(world);

    rl.initWindow(screen_size.x, screen_size.y, "Some views");
    defer rl.closeWindow(); // Close window and OpenGL context

    rl.setTargetFPS(1); // Set our game to run at 60 frames-per-second
    //--------------------------------------------------------------------------------------

    // Main game loop
    while (!rl.windowShouldClose()) { // Detect window close button or ESC key
        // Update
        //----------------------------------------------------------------------------------
        // TODO: Update your variables here
        //----------------------------------------------------------------------------------

        // Draw
        //----------------------------------------------------------------------------------
        rl.beginDrawing();
        defer rl.endDrawing();

        rl.clearBackground(.dark_brown);

        var buffer: [256]u8 = undefined;
        const stats_text = try std.fmt.bufPrintZ(&buffer, "Map: {} Water: {} Grass: {} Soil: {}", .{
            game.world.noise_seed,
            game.world.water_count,
            game.world.grass_count,
            game.world.soil_count,
        });
        rl.drawText(stats_text, 10, 20, 20, .pink);
        //----------------------------------------------------------------------------------

        game.draw(); // Draw the world

    }
}
