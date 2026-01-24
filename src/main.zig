const std = @import("std");
const rl = @import("raylib");

const types = @import("types.zig");
const Game = @import("game.zig").Game;
const World = @import("world.zig").World;
const Tile = @import("tile.zig").Tile;

pub fn main() anyerror!void {
    // Initialization
    //--------------------------------------------------------------------------------------

    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var seed: u64 = std.crypto.random.int(u64);

    var args = try std.process.argsWithAllocator(allocator);
    defer args.deinit();

    _ = args.skip(); // Skip program name
    while (args.next()) |arg| {
        if (std.mem.eql(u8, arg, "--map")) {
            if (args.next()) |seed_hex| {
                seed = std.fmt.parseInt(u64, seed_hex, 16) catch |err| {
                    std.debug.print("Invalid hex seed provided: {s}. Error: {}. Using random seed.\n", .{ seed_hex, err });
                    continue;
                };
            }
        }
    }

    std.debug.print("Initializing map with seed: {x}\n", .{seed});

    const screen_size = types.IntVector2.init(800, 650);

    var world = try World.init(.{
        .screen_size = screen_size,
        .tile_size = 5,
        .seed = seed,
    });
    
    std.debug.print("Map stats - Water: {} Grass: {} Soil: {}\n", .{
        world.water_count,
        world.grass_count,
        world.soil_count,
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
        const stats_text = try std.fmt.bufPrintZ(&buffer, "Map: {x} Water: {} Grass: {} Soil: {}", .{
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
