const std = @import("std");
const rl = @import("raylib");
const Tile = @import("tile.zig").Tile;
const types = @import("types.zig");
const tools = @import("tools.zig");

const WaterColors = [_]rl.Color{
    rl.Color.init(27, 127, 201, 255),
    rl.Color.init(26, 139, 219, 255),
    rl.Color.init(36, 149, 229, 255),
    rl.Color.init(54, 158, 231, 255),
    rl.Color.init(72, 166, 234, 255),
    rl.Color.init(91, 175, 236, 255),
};

const IndexedColor = struct {
    index: u8,
    color: rl.Color,
};

pub const Bg = struct {
    origin: types.IntVector2,
    width: i32,
    height: i32,
    tile_size: i32,
    colors: []const rl.Color,
    tiles: std.ArrayList(Tile),

    pub fn init(origin: types.IntVector2, map_width: i32, map_height: i32, tile_size: i32) Bg {
        const allocator = std.heap.page_allocator;
        const tiles = std.ArrayList(Tile).init(allocator);

        return Bg{
            .origin = origin,
            .width = map_width,
            .height = map_height,
            .tile_size = tile_size,
            .colors = &WaterColors,
            .tiles = tiles,
        };
    }

    pub fn deinit(self: *Bg) void {
        std.debug.print("De-initing: {any}\n", .{self});
        self.tiles.deinit(); // Deinitialize the tiles array
    }

    pub fn getColor(self: *const Bg) IndexedColor {
        const array_len: u8 = @intCast(self.colors.len);
        const index = tools.getRandomMaxT(u8, array_len - 1);
        return .{ .index = index, .color = self.colors[index] };
    }

    pub fn getNextColor(self: *const Bg, index: u8) IndexedColor {
        const array_len: u8 = @intCast(self.colors.len);

        if (index == 0) {
            return .{ .index = 1, .color = self.colors[1] };
        } else if (index == array_len - 1) {
            return .{ .index = array_len - 2, .color = self.colors[array_len - 2] };
        } else {
            // Randomly choose one of the three options
            const random_choice = tools.getRandomMaxT(u8, 2); // Random value: 0, 1, or 2
            switch (random_choice) {
                0 => return .{ .index = index, .color = self.colors[index] }, // 33% chance to return the same index
                1 => return .{ .index = index + 1, .color = self.colors[index + 1] }, // 33% chance to return index + 1
                2 => return .{ .index = index - 1, .color = self.colors[index - 1] }, // 33% chance to return index - 1
                else => unreachable, // Should never happen
            }
        }
    }

    // pub fn createBg(origin: types.IntVector2, width: i32, height: i32, tile_size: i32) !std.ArrayList(Tile) {
    //     const allocator = std.heap.page_allocator;
    //     var tiles = std.ArrayList(Tile).init(allocator);

    //     var current_y: i32 = 0;

    //     const water = Water{};
    //     var color = water.getColor();

    //     while (current_y < height) {
    //         var current_x: i32 = 0;
    //         while (current_x < width) {
    //             try tiles.append(Tile.init(
    //                 types.IntVector2.init(current_x, current_y),
    //                 origin.x + (current_x * tile_size),
    //                 origin.y + (current_y * tile_size),
    //                 tile_size - 1,
    //                 tile_size - 1,
    //                 color.color,
    //             ));
    //             current_x += 1;
    //             if (rand.intRangeAtMost(u8, 0, 150) == 0) {
    //                 // Randomly change the color for the next tile
    //                 color = water.getNextColor(color.index);
    //             }
    //         }
    //         current_y += 1;
    //     }

    //     return tiles;
    // }
};
