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
                const noise_scale: f32 = 0.1; // Adjust this value to change noise frequency
                const noise_val = tools.value_noise_2d(
                    @as(f32, @intToFloat(f32, x_idx)) * noise_scale,
                    @as(f32, @intToFloat(f32, y_idx)) * noise_scale,
                    self.noise_seed,
                );

                var terrain_type: types.TerrainType = undefined;
                var color: rl.Color = undefined;

                if (noise_val < 0.3) {
                    terrain_type = types.TerrainType.Water;
                    color = types.TerrainColors.blue;
                } else if (noise_val < 0.6) {
                    terrain_type = types.TerrainType.Grass;
                    color = types.TerrainColors.green;
                } else {
                    terrain_type = types.TerrainType.Soil;
                    color = types.TerrainColors.brown;
                }

                try tiles.append(Tile.init(
                    types.IntVector2.init(x_idx, y_idx), // Index in grid
                    origin.x + (x_idx * tile_size), // Screen x
                    origin.y + (y_idx * tile_size), // Screen y
                    tile_size - 1, // width (side)
                    tile_size - 1, // height (side)
                    color,
                ));
            }
        }

        return World{
            .origin = origin,
            .width = @intCast(map_width),
            .height = @intCast(map_height),
            .tile_size = tile_size,
            .tiles = tiles,
            .noise_seed = 12345, // Initializing noise_seed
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
