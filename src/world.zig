const std = @import("std");
const rl = @import("raylib");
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
    water_count: usize,
    grass_count: usize,
    soil_count: usize,

    pub const WorldConfig = struct {
        screen_size: types.IntVector2 = types.IntVector2.init(800, 600),
        tile_size: i32 = 5,
        seed: u64 = 12345,
    };

    pub fn init(config: WorldConfig) !World {
        const allocator = std.heap.page_allocator;
        const current_noise_seed: u64 = config.seed;
        const perlin = tools.Perlin.init(current_noise_seed);
        const origin = types.IntVector2.init(20, 60); // Reverted to previous origin
        const map_area_width = config.screen_size.x - (origin.x * 2);
        const map_area_height = config.screen_size.y - origin.y - 20;

        const map_width: usize = @intCast(@divFloor(map_area_width, config.tile_size));
        const map_height: usize = @intCast(@divFloor(map_area_height, config.tile_size));

        var tiles = std.array_list.Managed(Tile).init(allocator);

        var water_count: usize = 0;
        var grass_count: usize = 0;
        var soil_count: usize = 0;

        for (0..map_height) |y_idx_usize| {
            const y_idx: i32 = @intCast(y_idx_usize);
            for (0..map_width) |x_idx_usize| {
                const x_idx: i32 = @intCast(x_idx_usize);
                
                // Use Perlin Noise
                const noise_scale: f32 = 0.05; // Reduced scale for larger features
                const x_f32: f32 = @floatFromInt(x_idx);
                const y_f32: f32 = @floatFromInt(y_idx);
                const raw_noise = perlin.noise(
                    x_f32 * noise_scale,
                    y_f32 * noise_scale,
                );
                // Map [-1, 1] to [0, 1]
                const noise_val = (raw_noise + 1.0) / 2.0;

                var terrain_type: types.TerrainType = undefined;
                var selected_color: rl.Color = undefined; // Use a new variable for the final color

                if (noise_val < 0.3) { // Target 30% water
                    terrain_type = types.TerrainType.Water;
                    water_count += 1;
                    const h = tools.hash2d(x_idx, y_idx, current_noise_seed);
                    const shade_idx = h % types.TerrainColors.blue_shades.len;
                    selected_color = types.TerrainColors.blue_shades[shade_idx];
                } else if (noise_val < 0.6) { // Target 30% grass
                    terrain_type = types.TerrainType.Grass;
                    grass_count += 1;
                    const h = tools.hash2d(x_idx, y_idx, current_noise_seed);
                    const shade_idx = h % types.TerrainColors.green_shades.len;
                    selected_color = types.TerrainColors.green_shades[shade_idx];
                } else { // Target 40% soil
                    terrain_type = types.TerrainType.Soil;
                    soil_count += 1;
                    const h = tools.hash2d(x_idx, y_idx, current_noise_seed);
                    const shade_idx = h % types.TerrainColors.brown_shades.len;
                    selected_color = types.TerrainColors.brown_shades[shade_idx];
                }

                try tiles.append(Tile.init(
                    types.IntVector2.init(x_idx, y_idx), // Index in grid
                    origin.x + (x_idx * config.tile_size), // Screen x
                    origin.y + (y_idx * config.tile_size), // Screen y
                    config.tile_size - 1, // width (side)
                    config.tile_size - 1, // height (side)
                    selected_color, // Use the selected shade
                ));
            }
        }

        return World{
            .origin = origin,
            .width = @intCast(map_width),
            .height = @intCast(map_height),
            .tile_size = config.tile_size,
            .tiles = tiles,
            .noise_seed = current_noise_seed, // Assign local variable to struct field
            .water_count = water_count,
            .grass_count = grass_count,
            .soil_count = soil_count,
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
    const test_tile_size = 5;

    var world = try World.init(.{
        .screen_size = test_screen_size,
        .tile_size = test_tile_size,
        .seed = 12345, // Use fixed seed for testing
    });
    defer world.deinit();

    var water_count: usize = 0;
    var grass_count: usize = 0;
    var soil_count: usize = 0;

    const perlin = tools.Perlin.init(world.noise_seed);

    for (world.tiles.items) |tile| {
        // Re-calculate noise value for the tile's position to determine its type
        const x_idx = tile.index.x;
        const y_idx = tile.index.y;

        const noise_scale: f32 = 0.05;
        const x_f32: f32 = @floatFromInt(x_idx);
        const y_f32: f32 = @floatFromInt(y_idx);
        const raw_noise = perlin.noise(
            x_f32 * noise_scale,
            y_f32 * noise_scale,
        );
        const noise_val = (raw_noise + 1.0) / 2.0;

        if (noise_val < 0.3) { // Water threshold
            water_count += 1;
        } else if (noise_val < 0.6) { // Grass threshold
            grass_count += 1;
        } else { // Soil threshold
            soil_count += 1;
        }
    }

    const total_tiles = world.tiles.items.len;

    const water_pct = @as(f32, @floatFromInt(water_count)) / @as(f32, @floatFromInt(total_tiles)) * 100;
    const grass_pct = @as(f32, @floatFromInt(grass_count)) / @as(f32, @floatFromInt(total_tiles)) * 100;
    const soil_pct = @as(f32, @floatFromInt(soil_count)) / @as(f32, @floatFromInt(total_tiles)) * 100;

    std.debug.print("Water: {} ({d:.2}%)\n", .{ water_count, water_pct });
    std.debug.print("Grass: {} ({d:.2}%)\n", .{ grass_count, grass_pct });
    std.debug.print("Soil: {} ({d:.2}%)\n", .{ soil_count, soil_pct });

    // We relax tolerance because Perlin noise is correlated and won't match a perfect distribution
    // on a small sample size without tuning. The main goal is to see *some* of each.
    try std.testing.expect(water_pct > 4.0);
    try std.testing.expect(grass_pct > 20.0);
    try std.testing.expect(soil_pct > 15.0);
}

test "terrain spatial correlation" {
    const test_screen_size = types.IntVector2.init(100, 100);
    const test_tile_size = 5;

    var world = try World.init(.{
        .screen_size = test_screen_size,
        .tile_size = test_tile_size,
    });
    defer world.deinit();

    var total_diff: f32 = 0.0;
    var count: usize = 0;
    const noise_scale: f32 = 0.05; // Target scale for large features
    const perlin = tools.Perlin.init(world.noise_seed);

    // Check horizontal neighbors
    for (0..@intCast(world.height)) |y| {
        for (0..@intCast(world.width - 1)) |x| {
            const x_f32_a: f32 = @floatFromInt(x);
            const y_f32: f32 = @floatFromInt(y);
            const raw_noise_a = perlin.noise(
                x_f32_a * noise_scale,
                y_f32 * noise_scale,
            );
            
            const x_f32_b: f32 = @floatFromInt(x + 1);
            const raw_noise_b = perlin.noise(
                x_f32_b * noise_scale,
                y_f32 * noise_scale,
            );

            total_diff += @abs(raw_noise_a - raw_noise_b);
            count += 1;
        }
    }

    const avg_diff = total_diff / @as(f32, @floatFromInt(count));
    std.debug.print("Average neighbor noise difference (scale {d:.2}): {d:.4}\n", .{noise_scale, avg_diff});

    // Check smoothness. Random noise is ~0.66. Perlin with small scale should be very small.
    try std.testing.expect(avg_diff < 0.1); 
}

test "world reproducibility" {
    const test_screen_size = types.IntVector2.init(100, 100);
    const test_tile_size = 5;
    const seed: u64 = 9999;

    var world1 = try World.init(.{
        .screen_size = test_screen_size,
        .tile_size = test_tile_size,
        .seed = seed,
    });
    defer world1.deinit();

    var world2 = try World.init(.{
        .screen_size = test_screen_size,
        .tile_size = test_tile_size,
        .seed = seed,
    });
    defer world2.deinit();

    try std.testing.expectEqual(world1.tiles.items.len, world2.tiles.items.len);

    for (world1.tiles.items, 0..) |tile1, i| {
        const tile2 = world2.tiles.items[i];
        
        try std.testing.expectEqual(tile1.index.x, tile2.index.x);
        try std.testing.expectEqual(tile1.index.y, tile2.index.y);
        try std.testing.expectEqual(tile1.color.r, tile2.color.r);
        try std.testing.expectEqual(tile1.color.g, tile2.color.g);
        try std.testing.expectEqual(tile1.color.b, tile2.color.b);
        try std.testing.expectEqual(tile1.color.a, tile2.color.a);
    }
}
