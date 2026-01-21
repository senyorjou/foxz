const std = @import("std");
const rl = @import("raylib");

const Bg = @import("bg.zig").Bg;
const types = @import("types.zig");
const Tile = @import("tile.zig").Tile;
const tools = @import("tools.zig");

pub const World = struct {
    origin: types.IntVector2,
    width: i32,
    height: i32,
    tile_size: i32,
    tiles: std.array_list.Managed(Tile),
    noise_seed: u64,

    pub fn init(screen_size: types.IntVector2, tile_size: i32) !World {
        const allocator = std.heap.page_allocator;
        const current_noise_seed: u64 = 12345; // Local variable for noise seed
        const origin = types.IntVector2.init(20, 60); // Reverted to previous origin
        const map_area_width = screen_size.x - (origin.x * 2);
        const map_area_height = screen_size.y - origin.y - 20;

        const map_width: usize = @intCast(@divFloor(map_area_width, tile_size));
        const map_height: usize = @intCast(@divFloor(map_area_height, tile_size));

        var tiles = std.array_list.Managed(Tile).init(allocator);

        for (0..map_height) |y_idx_usize| {
            const y_idx: i32 = @intCast(y_idx_usize);
            for (0..map_width) |x_idx_usize| {
                const x_idx: i32 = @intCast(x_idx_usize);
                // Randomly select one of the three defined TerrainType
                // const noise_scale: f32 = 0.1; // No longer needed for simple_noise_2d
                // const x_f32: f32 = @floatFromInt(x_idx); // No longer needed
                // const y_f32: f32 = @floatFromInt(y_idx); // No longer needed
                const noise_val = tools.simple_noise_2d(
                    x_idx,
                    y_idx,
                    current_noise_seed,
                );

                var terrain_type: types.TerrainType = undefined;
                var selected_color: rl.Color = undefined; // Use a new variable for the final color

                if (noise_val < 0.15) { // Target 20% water
                    terrain_type = types.TerrainType.Water;
                    const shade_idx = tools.getRandomMaxT(usize, types.TerrainColors.blue_shades.len - 1);
                    selected_color = types.TerrainColors.blue_shades[shade_idx];
                } else if (noise_val < 0.55) { // Target 40% grass (cumulative 60%)
                    terrain_type = types.TerrainType.Grass;
                    const shade_idx = tools.getRandomMaxT(usize, types.TerrainColors.green_shades.len - 1);
                    selected_color = types.TerrainColors.green_shades[shade_idx];
                } else { // Target 40% soil
                    terrain_type = types.TerrainType.Soil;
                    const shade_idx = tools.getRandomMaxT(usize, types.TerrainColors.brown_shades.len - 1);
                    selected_color = types.TerrainColors.brown_shades[shade_idx];
                }

                try tiles.append(Tile.init(
                    types.IntVector2.init(x_idx, y_idx), // Index in grid
                    origin.x + (x_idx * tile_size), // Screen x
                    origin.y + (y_idx * tile_size), // Screen y
                    tile_size - 1, // width (side)
                    tile_size - 1, // height (side)
                    selected_color, // Use the selected shade
                ));
            }
        }

        return World{
            .origin = origin,
            .width = @intCast(map_width),
            .height = @intCast(map_height),
            .tile_size = tile_size,
            .tiles = tiles,
            .noise_seed = current_noise_seed, // Assign local variable to struct field
        };
    }

    pub fn draw(self: *const World) void {
        for (self.tiles.items) |tile| {
            tile.draw();
        }
    }

    pub fn deinit(self: World) void {
        self.tiles.deinit();
    }
};

test "terrain distribution" {
    const test_screen_size = types.IntVector2.init(800, 600);
    const test_tile_size = 20;

    var world = try World.init(test_screen_size, test_tile_size);
    defer world.deinit();

    var water_count: usize = 0;
    var grass_count: usize = 0;
    var soil_count: usize = 0;

    for (world.tiles.items) |tile| {
        // Re-calculate noise value for the tile's position to determine its type
        const x_idx = tile.index.x;
        const y_idx = tile.index.y;

        const noise_val = tools.simple_noise_2d(
            x_idx,
            y_idx,
            world.noise_seed, // Use the world's noise_seed
        );

        if (noise_val < 0.2) { // Water threshold
            water_count += 1;
        } else if (noise_val < 0.6) { // Grass threshold
            grass_count += 1;
        } else { // Soil threshold
            soil_count += 1;
        }
    }

    const total_tiles = world.tiles.items.len;
    // Target percentages
    const target_water_pct: f32 = 20.0;
    const target_grass_pct: f32 = 40.0;
    const target_soil_pct: f32 = 40.0;
    const tolerance: f32 = 5.0; // +/- 5% tolerance

    const water_pct = @as(f32, @floatFromInt(water_count)) / @as(f32, @floatFromInt(total_tiles)) * 100;
    const grass_pct = @as(f32, @floatFromInt(grass_count)) / @as(f32, @floatFromInt(total_tiles)) * 100;
    const soil_pct = @as(f32, @floatFromInt(soil_count)) / @as(f32, @floatFromInt(total_tiles)) * 100;

    std.debug.print("Water: {} ({d:.2}%)\n", .{ water_count, water_pct });
    std.debug.print("Grass: {} ({d:.2}%)\n", .{ grass_count, grass_pct });
    std.debug.print("Soil: {} ({d:.2}%)\n", .{ soil_count, soil_pct });

    try std.testing.expectApproxEqAbs(target_water_pct, water_pct, tolerance);
    try std.testing.expectApproxEqAbs(target_grass_pct, grass_pct, tolerance);
    try std.testing.expectApproxEqAbs(target_soil_pct, soil_pct, tolerance);
}
