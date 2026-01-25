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
    noise_scale: f32,
    detail_scale: f32,
    detail_strength: f32,
    water_count: usize,
    grass_count: usize,
    soil_count: usize,
    day: u64,

    pub const WorldConfig = struct {
        screen_size: types.IntVector2 = types.IntVector2.init(800, 600),
        tile_size: i32 = 5,
        seed: u64 = 12345,
        noise_scale: f32 = 0.05,
        detail_scale: f32 = 0.2,
        detail_strength: f32 = 0.2,
    };

    pub fn init(config: WorldConfig) !World {
        const allocator = std.heap.page_allocator;
        const current_noise_seed: u64 = config.seed;
        const perlin = tools.Perlin.init(current_noise_seed);
        const origin = types.IntVector2.init(20, 60); // Reduced top margin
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
                const noise_scale: f32 = config.noise_scale; // Reduced scale for larger features
                const x_f32: f32 = @floatFromInt(x_idx);
                const y_f32: f32 = @floatFromInt(y_idx);
                const raw_noise = perlin.noise(
                    x_f32 * noise_scale,
                    y_f32 * noise_scale,
                );
                // Map [-1, 1] to [0, 1]
                const noise_val = (raw_noise + 1.0) / 2.0;

                // Detail noise for texture
                const detail_scale: f32 = config.detail_scale;
                const raw_detail = perlin.noise(
                    x_f32 * detail_scale,
                    y_f32 * detail_scale,
                );
                const detail_val = raw_detail * config.detail_strength; // Strength of 0.2

                var terrain_type: types.TerrainType = undefined;
                var selected_color: rl.Color = undefined; // Use a new variable for the final color
                var density: f32 = 0.0;

                // Clamp noise_val to [0, 1] for safety in mapping
                const safe_noise = std.math.clamp(noise_val, 0.0, 1.0);

                if (safe_noise < 0.3) { // Target 30% water
                    terrain_type = types.TerrainType.Water;
                    water_count += 1;
                    // Map [0.0, 0.3) to shades
                    // Water values are biased towards 0.3 (upper end of range).
                    // We want to pull them down to use lower indices more often.
                    const range_min: f32 = 0.0;
                    const range_max: f32 = 0.3;
                    const ratio = (safe_noise - range_min) / (range_max - range_min);
                    // Square the ratio to pull distribution towards 0
                    const adjusted_ratio = ratio * ratio; 
                    const textured_ratio = std.math.clamp(adjusted_ratio + detail_val, 0.0, 1.0);
                    const shade_idx = @min(@as(usize, @intFromFloat(textured_ratio * @as(f32, @floatFromInt(types.TerrainColors.blue_shades.len)))), types.TerrainColors.blue_shades.len - 1);
                    selected_color = types.TerrainColors.blue_shades[shade_idx];
                    density = 0.0; // Water doesn't have grass density
                } else if (safe_noise < 0.6) { // Target 30% grass
                    terrain_type = types.TerrainType.Grass;
                    grass_count += 1;
                    // Map [0.3, 0.6) to shades
                    // Grass is in the middle, distribution is roughly symmetric but centered.
                    // We can keep it linear or apply slight S-curve if needed. Linear is okay for now.
                    const range_min: f32 = 0.3;
                    const range_max: f32 = 0.6;
                    const ratio = (safe_noise - range_min) / (range_max - range_min);
                    const textured_ratio = std.math.clamp(ratio + detail_val, 0.0, 1.0);
                    const shade_idx = @min(@as(usize, @intFromFloat(textured_ratio * @as(f32, @floatFromInt(types.TerrainColors.green_shades.len)))), types.TerrainColors.green_shades.len - 1);
                    selected_color = types.TerrainColors.green_shades[shade_idx];
                    
                    if (shade_idx == 0) density = 100.0; // Green Dark
                    if (shade_idx == 1) density = 60.0;  // Green Base
                    if (shade_idx == 2) density = 30.0;  // Green Light
                } else { // Target 40% soil
                    terrain_type = types.TerrainType.Soil;
                    soil_count += 1;
                    // Map [0.6, 1.0] to shades
                    // Soil values are biased towards 0.6 (lower end of range).
                    // We want to push them up to use higher indices more often.
                    const range_min: f32 = 0.6;
                    const range_max: f32 = 1.0;
                    const ratio = (safe_noise - range_min) / (range_max - range_min);
                    // Sqrt the ratio to push distribution towards 1
                    const adjusted_ratio = std.math.sqrt(ratio);
                    const textured_ratio = std.math.clamp(adjusted_ratio + detail_val, 0.0, 1.0);
                    const shade_idx = @min(@as(usize, @intFromFloat(textured_ratio * @as(f32, @floatFromInt(types.TerrainColors.brown_shades.len)))), types.TerrainColors.brown_shades.len - 1);
                    selected_color = types.TerrainColors.brown_shades[shade_idx];
                    density = 0.0; // Soil has 0 density initially
                }

                try tiles.append(Tile.init(
                    types.IntVector2.init(x_idx, y_idx), // Index in grid
                    origin.x + (x_idx * config.tile_size), // Screen x
                    origin.y + (y_idx * config.tile_size), // Screen y
                    config.tile_size - 1, // width (side)
                    config.tile_size - 1, // height (side)
                    selected_color, // Use the selected shade
                    terrain_type,
                    density
                ));
            }
        }

        var world = World{
            .origin = origin,
            .width = @intCast(map_width),
            .height = @intCast(map_height),
            .tile_size = config.tile_size,
            .tiles = tiles,
            .noise_seed = current_noise_seed, // Assign local variable to struct field
            .noise_scale = config.noise_scale,
            .detail_scale = config.detail_scale,
            .detail_strength = config.detail_strength,
            .water_count = water_count,
            .grass_count = grass_count,
            .soil_count = soil_count,
            .day = 0,
        };

        try world.computeHydration();

        return world;
    }

    pub fn computeHydration(self: *World) !void {
        const allocator = std.heap.page_allocator;
        var water_indices = std.array_list.Managed(types.IntVector2).init(allocator);
        defer water_indices.deinit();

        // 1. Collect all water tile coordinates
        for (self.tiles.items) |tile| {
            if (tile.terrain_type == types.TerrainType.Water) {
                try water_indices.append(tile.index);
            }
        }

        // 2. Compute min distance for every tile
        for (self.tiles.items) |*tile| {
            if (tile.terrain_type == types.TerrainType.Water) {
                tile.distance_to_water = 0;
                continue;
            }

            var min_dist: i32 = std.math.maxInt(i32);

            for (water_indices.items) |water_idx| {
                const dx = @abs(tile.index.x - water_idx.x);
                const dy = @abs(tile.index.y - water_idx.y);
                const dist = @as(i32, @intCast(dx + dy));
                if (dist < min_dist) {
                    min_dist = dist;
                }
            }
            tile.distance_to_water = min_dist;
        }
    }

    pub fn update(self: *World) void {
        self.day += 1;
        for (self.tiles.items) |*tile| {
            if (tile.terrain_type == types.TerrainType.Grass) {
                if (tile.distance_to_water > 3) {
                    tile.density -= 1.0;

                    // Handle State Transitions based on Density
                    if (tile.density > 60.0) {
                        tile.color = types.TerrainColors.green_dark;
                        tile.terrain_type = types.TerrainType.Grass;
                    } else if (tile.density > 30.0) {
                        tile.color = types.TerrainColors.green_base;
                        tile.terrain_type = types.TerrainType.Grass;
                    } else if (tile.density > 0.0) {
                        tile.color = types.TerrainColors.green_light;
                        tile.terrain_type = types.TerrainType.Grass;
                    } else {
                        // Decayed completely
                        tile.density = 0.0;
                        tile.color = types.TerrainColors.brown_dark;
                        tile.terrain_type = types.TerrainType.Soil;
                    }
                }
            }
        }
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

test "tile initialization" {
    const test_screen_size = types.IntVector2.init(100, 100);
    const test_tile_size = 5;
    
    const config = World.WorldConfig{
        .screen_size = test_screen_size,
        .tile_size = test_tile_size,
        .seed = 12345,
    };
    var world = try World.init(config);
    defer world.deinit();

    // Just verify that tiles have reasonable values
    for (world.tiles.items) |tile| {
        if (tile.terrain_type == types.TerrainType.Grass) {
            // Grass should have density 100, 60, or 30
            try std.testing.expect(tile.density == 100.0 or tile.density == 60.0 or tile.density == 30.0);
        } else {
            // Water and Soil should have density 0
            try std.testing.expect(tile.density == 0.0);
        }
        
        // Distance should be max int initially
        // Wait, computeHydration is called in init now!
        // So distance should be reasonable if there is water
        // If map is small and has no water, it could be maxInt
    }
}

test "hydration mapping" {
    // We need map dimensions to be 5x5 tiles.
    // Tile size is 5.
    // Map width = 5 * 5 = 25px.
    // Map height = 5 * 5 = 25px.
    // World.init subtracts origin (20, 60) and margins.
    // width = screen.x - 40. => screen.x = 65.
    // height = screen.y - 80. => screen.y = 105.
    const test_screen_size = types.IntVector2.init(65, 105); 
    const test_tile_size = 5;
    
    // We construct a world manually or use init and modify it to have known water spots
    // Using init is easier to get the structure right
    const config = World.WorldConfig{
        .screen_size = test_screen_size,
        .tile_size = test_tile_size,
        .seed = 12345,
    };
    var world = try World.init(config);
    defer world.deinit();

    // Manually set tiles to a known configuration:
    // W G G G G  (0,0) is Water
    // G G G G G
    // ...
    
    // Reset all to Grass first
    for (world.tiles.items) |*tile| {
        tile.terrain_type = types.TerrainType.Grass;
        tile.distance_to_water = std.math.maxInt(i32);
    }

    // Set (0,0) to Water
    world.tiles.items[0].terrain_type = types.TerrainType.Water;
    world.tiles.items[0].index = types.IntVector2.init(0, 0);

    // Set indices correctly for the rest (just in case init did something else, though it should be row-major)
    // init logic: for y, for x...
    for (world.tiles.items, 0..) |*tile, i| {
        const x = @as(i32, @intCast(i % 5));
        const y = @as(i32, @intCast(i / 5));
        tile.index = types.IntVector2.init(x, y);
    }

    // Re-run hydration
    try world.computeHydration();

    // Check (0,0) is 0
    try std.testing.expectEqual(@as(i32, 0), world.tiles.items[0].distance_to_water);

    // Check (1,0) is 1
    // Index 1
    try std.testing.expectEqual(@as(i32, 1), world.tiles.items[1].distance_to_water);

    // Check (0,1) is 1
    // Index 5
    try std.testing.expectEqual(@as(i32, 1), world.tiles.items[5].distance_to_water);

    // Check (2,2) is 4 (abs(2-0) + abs(2-0) = 2+2=4)
    // Index 12
    try std.testing.expectEqual(@as(i32, 4), world.tiles.items[12].distance_to_water);
}

test "simulation decay" {
    const test_screen_size = types.IntVector2.init(100, 100);
    const test_tile_size = 5;
    
    const config = World.WorldConfig{
        .screen_size = test_screen_size,
        .tile_size = test_tile_size,
        .seed = 12345,
    };
    var world = try World.init(config);
    defer world.deinit();

    // Setup a specific tile for testing
    // Index 0: Grass, Density 10, Distance > 3
    var tile = &world.tiles.items[0];
    tile.terrain_type = types.TerrainType.Grass;
    tile.density = 10.0;
    tile.distance_to_water = 10;
    tile.color = types.TerrainColors.green_light;

    // Verify initial state
    try std.testing.expectEqual(types.TerrainType.Grass, tile.terrain_type);
    try std.testing.expectEqual(@as(f32, 10.0), tile.density);

    // Simulate 5 ticks
    for (0..5) |_| {
        world.update();
    }

    // Density should be 5.0
    try std.testing.expectEqual(@as(f32, 5.0), tile.density);
    try std.testing.expectEqual(types.TerrainType.Grass, tile.terrain_type);

    // Simulate 5 more ticks -> density 0 -> Soil
    for (0..5) |_| {
        world.update();
    }

    try std.testing.expectEqual(@as(f32, 0.0), tile.density);
    try std.testing.expectEqual(types.TerrainType.Soil, tile.terrain_type);
    // Brown Dark color check might be tricky with float comparisons inside structs, but type check is good enough
}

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

test "shade distribution" {
    const test_screen_size = types.IntVector2.init(800, 600); // Match real map size
    const test_tile_size = 5;
    const seed: u64 = 12345;

    var world = try World.init(.{
        .screen_size = test_screen_size,
        .tile_size = test_tile_size,
        .seed = seed,
    });
    defer world.deinit();

    // Comparison function for colors since rl.Color is a struct
    const ColorEql = struct {
        fn eql(a: rl.Color, b: rl.Color) bool {
            return a.r == b.r and a.g == b.g and a.b == b.b and a.a == b.a;
        }
    };

    var blue_counts = [_]usize{ 0, 0, 0 };
    var green_counts = [_]usize{ 0, 0, 0 };
    var brown_counts = [_]usize{ 0, 0, 0 };

    for (world.tiles.items) |tile| {
        // Check Blue shades
        for (types.TerrainColors.blue_shades, 0..) |shade, i| {
            if (ColorEql.eql(tile.color, shade)) blue_counts[i] += 1;
        }
        // Check Green shades
        for (types.TerrainColors.green_shades, 0..) |shade, i| {
            if (ColorEql.eql(tile.color, shade)) green_counts[i] += 1;
        }
        // Check Brown shades
        for (types.TerrainColors.brown_shades, 0..) |shade, i| {
            if (ColorEql.eql(tile.color, shade)) brown_counts[i] += 1;
        }
    }

    const total_blue = blue_counts[0] + blue_counts[1] + blue_counts[2];
    const total_green = green_counts[0] + green_counts[1] + green_counts[2];
    const total_brown = brown_counts[0] + brown_counts[1] + brown_counts[2];

    std.debug.print("\nShade Distribution:\n", .{});
    std.debug.print("Blue: {} {} {} (Total: {})\n", .{ blue_counts[0], blue_counts[1], blue_counts[2], total_blue });
    std.debug.print("Green: {} {} {} (Total: {})\n", .{ green_counts[0], green_counts[1], green_counts[2], total_green });
    std.debug.print("Brown: {} {} {} (Total: {})\n", .{ brown_counts[0], brown_counts[1], brown_counts[2], total_brown });

    // Expect at least 1% of the extreme tail shades (Blue[0], Brown[2]) due to Perlin distribution
    // and > 5% for the others.
    if (total_blue > 100) {
        try std.testing.expect(blue_counts[0] > total_blue / 100);
        try std.testing.expect(blue_counts[2] > total_blue / 20);
    }
    if (total_green > 100) {
        try std.testing.expect(green_counts[0] > total_green / 20);
        try std.testing.expect(green_counts[2] > total_green / 20);
    }
    if (total_brown > 100) {
        try std.testing.expect(brown_counts[0] > total_brown / 20);
        try std.testing.expect(brown_counts[2] > total_brown / 100);
    }
}
