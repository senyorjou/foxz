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

    pub fn init(screen_size: types.IntVector2) !World {
        const allocator = std.heap.page_allocator;
        const origin = types.IntVector2.init(0, 0); // Tiles will be positioned relative to screen_size directly
        const max_width = screen_size.x;
        const max_height = screen_size.y;
        const num_tiles = 150;

        var tiles = std.array_list.Managed(Tile).init(allocator);

        for (0..num_tiles) |_| {
            const min_dim = 3;
            const max_dim = 30;

            const tile_width = tools.getRandomMaxT(i32, max_dim - min_dim) + min_dim;
            const tile_height = tools.getRandomMaxT(i32, max_dim - min_dim) + min_dim;

            const tile_x = tools.getRandomMaxT(i32, max_width - tile_width);
            const tile_y = tools.getRandomMaxT(i32, max_height - tile_height);

            const color = if (tools.getRandomMaxT(u8, 1) == 0) rl.Color.init(100, 200, 100, 255) else rl.Color.init(150, 100, 50, 255); // Green or Brown

            try tiles.append(Tile.init(
                types.IntVector2.init(tile_x, tile_y), // Position on screen
                tile_x,
                tile_y,
                tile_width,
                tile_height,
                color,
            ));
        }

        // The World struct's width, height, tile_size are no longer relevant for irregular tiles.
        // We'll keep them but they won't represent a grid.
        return World{
            .origin = origin,
            .width = screen_size.x, // Store screen_size for potential future use
            .height = screen_size.y,
            .tile_size = 1, // Not used
            .tiles = tiles,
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
