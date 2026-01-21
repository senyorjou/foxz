const std = @import("std");
const rand = std.crypto.random;
const rl = @import("raylib");
const tools = @import("tools.zig");

const types = @import("types.zig");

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

const Water = struct {
    colors: []const rl.Color = &WaterColors,

    pub fn getColor(self: *const Water) IndexedColor {
        const array_len: u8 = @intCast(self.colors.len);
        const index = rand.intRangeAtMost(u8, 0, array_len - 1);
        return .{ .index = index, .color = self.colors[index] };
    }
    pub fn getNextColor(self: *const Water, index: u8) IndexedColor {
        const array_len: u8 = @intCast(self.colors.len);

        if (index == 0) {
            return .{ .index = 1, .color = self.colors[1] };
        } else if (index == array_len - 1) {
            return .{ .index = array_len - 2, .color = self.colors[array_len - 2] };
        } else {
            // Randomly choose one of the three options
            const random_choice = rand.intRangeAtMost(u8, 0, 2); // Random value: 0, 1, or 2
            switch (random_choice) {
                0 => return .{ .index = index, .color = self.colors[index] }, // 33% chance to return the same index
                1 => return .{ .index = index + 1, .color = self.colors[index + 1] }, // 33% chance to return index + 1
                2 => return .{ .index = index - 1, .color = self.colors[index - 1] }, // 33% chance to return index - 1
                else => unreachable, // Should never happen
            }
        }
    }
};

pub const xTile = struct {
    x: i32,
    y: i32,
    color: rl.Color,

    pub fn init(x: i32, y: i32, color: rl.Color) Tile {
        return Tile{
            .x = x,
            .y = y,
            .color = color,
        };
    }

    pub fn draw(self: Tile, side: i32) void {
        rl.drawRectangle(self.x, self.y, side, side, self.color);
    }

    pub fn setColor(self: *Tile, color: rl.Color) void {
        self.color = color;
    }
};

pub const Tile = struct {
    index: types.IntVector2,
    x: i32,
    y: i32,
    width: i32,
    height: i32,
    color: rl.Color,

    pub fn init(index: types.IntVector2, x: i32, y: i32, width: i32, height: i32, color: rl.Color) Tile {
        return Tile{
            .index = index,
            .x = x,
            .y = y,
            .width = width,
            .height = height,
            .color = color,
        };
    }

    pub fn draw(self: Tile) void {
        rl.drawRectangle(self.x, self.y, self.width + 1, self.height + 1, self.color);
    }

    pub fn setColor(self: *Tile, color: rl.Color) void {
        self.color = color;
    }
};

pub const World = struct {
    origin: types.IntVector2,
    width: i32,
    height: i32,
    tile_size: i32,
    tiles: std.ArrayList(Tile),
    lands: std.ArrayList(std.ArrayList(Tile)), // Array of land arrays

    pub fn init(screen_size: types.IntVector2, tile_size: i32) !World {
        const origin = types.IntVector2.init(20, 60);
        const map_size = types.IntVector2.init(screen_size.x - (origin.x * 2), screen_size.y - origin.y - 20);
        const map_width: i32 = @divFloor(map_size.x, tile_size);
        const map_height: i32 = @divFloor(map_size.y, tile_size);
        const tiles = try createMap(origin, map_width, map_height, tile_size); // Creates a 10x10 grid of 20x20 blue tiles

        return World{
            .origin = origin,
            .width = map_width,
            .height = map_height,
            .tile_size = tile_size,
            .tiles = tiles,
            .lands = undefined,
            // .lands = std.ArrayList(std.ArrayList(Tile)).init(allocator), // Initialize the lands array

        };
    }

    fn createMap(origin: types.IntVector2, width: i32, height: i32, tile_size: i32) !std.ArrayList(Tile) {
        const allocator = std.heap.page_allocator;
        var tiles = std.ArrayList(Tile).init(allocator);

        var current_y: i32 = 0;

        const water = Water{};
        var color = water.getColor();

        while (current_y < height) {
            var current_x: i32 = 0;
            while (current_x < width) {
                try tiles.append(Tile.init(
                    types.IntVector2.init(current_x, current_y),
                    origin.x + (current_x * tile_size),
                    origin.y + (current_y * tile_size),
                    tile_size - 1,
                    tile_size - 1,
                    color.color,
                ));
                current_x += 1;
                if (rand.intRangeAtMost(u8, 0, 150) == 0) {
                    // Randomly change the color for the next tile
                    color = water.getNextColor(color.index);
                }
            }
            current_y += 1;
        }

        return tiles;
    }

    pub fn shiftRowColors(self: *World) void {
        if (self.width <= 0) return;
        const row = tools.getRandomMaxT(i32, self.height - 1);
        // const max_val: u2 = 1;
        const direction = tools.getRandomMaxT(u2, 1); // Randomly choose 0 (left) or 1 (right)

        if (direction == 0) {
            // Move colors left
            const first_tile_color = self.getTile(0, row).?.color;

            var col: i32 = 0;
            while (col < self.width - 1) : (col += 1) {
                const current_tile = self.getTile(col, row).?;
                const next_tile = self.getTile(col + 1, row).?;
                current_tile.setColor(next_tile.color);
            }

            // Set the color of the last tile to the first tile's color
            const last_tile = self.getTile(self.width - 1, row).?;
            last_tile.setColor(first_tile_color);
        } else {
            // Move colors right
            const last_tile_color = self.getTile(self.width - 1, row).?.color;

            var col: i32 = self.width - 1;
            while (col > 0) : (col -= 1) {
                const current_tile = self.getTile(col, row).?;
                const previous_tile = self.getTile(col - 1, row).?;
                current_tile.setColor(previous_tile.color);
            }

            // Set the color of the first tile to the last tile's color
            const first_tile = self.getTile(0, row).?;
            first_tile.setColor(last_tile_color);
        }
    }

    pub fn draw(self: *World) void {
        for (self.tiles.items) |tile| {
            tile.draw();
        }
        const bg_rows_moving = 25;
        for (0..bg_rows_moving) |_| {
            self.shiftRowColors();
        }
        // for (self.lands.items) |land| {
        //     for (land.items) |tile| {
        //         tile.draw();
        //     }
        // }
    }

    pub fn createIsland(self: *World, x: i32, y: i32, radius: i32) void {
        // Create an island at (x, y) with the given radius
        var delta_y: i32 = y - radius;
        while (delta_y < y + radius) : (delta_y += 1) {
            var delta_x: i32 = x - radius;
            while (delta_x < x + radius) : (delta_x += 1) {
                const distance: i32 = @intCast((delta_x - x) * (delta_x - x) + (delta_y - y) * (delta_y - y));
                // if (@sqrt(distance) <= radius) {
                if (@divFloor(distance, 2) <= radius) {
                    const tile = self.getTile(delta_x, delta_y);
                    if (tile) |t| {
                        t.setColor(rl.Color.init(255, 255, 0, 255)); // Set color to yellow
                    }
                }
            }
        }
    }

    pub fn createLandX(self: *World, x: i32, y: i32, size: i32) !void {
        const allocator = std.heap.page_allocator;
        var land_tiles = std.ArrayList(Tile).init(allocator);
        defer land_tiles.deinit(); // Ensure memory is freed if an error occurs

        // Calculate the bounds of the land
        const half_size: i32 = @divTrunc(size, 2);
        var delta_y: i32 = y - half_size;

        while (delta_y < y + half_size) : (delta_y += 1) {
            var delta_x: i32 = x - half_size;
            while (delta_x < x + half_size) : (delta_x += 1) {
                // Create a new tile for the land
                const new_tile = Tile.init(types.IntVector2.init(delta_x, delta_y), delta_x * self.tile_size, delta_y * self.tile_size, self.tile_size - 1, self.tile_size - 1, rl.Color.init(0, 255, 0, 255) // Set color to green
                );

                // Add the new tile to the land_tiles array
                try land_tiles.append(new_tile);
            }
        }

        // Add the land_tiles array to the lands array in the World struct
        try self.lands.append(land_tiles);
    }

    pub fn createLand(self: *World, x: i32, y: i32, size: i32) void {
        // Create land at (x, y) with the given size
        const half_size: i32 = @divTrunc(size, 2);
        var delta_y: i32 = y - half_size;
        while (delta_y < y + half_size) : (delta_y += 1) {
            var delta_x: i32 = x - half_size;
            while (delta_x < x + half_size) : (delta_x += 1) {
                const tile = self.getTile(delta_x, delta_y);
                if (tile) |t| {
                    t.setColor(rl.Color.init(0, 255, 0, 255)); // Set color to green
                }
            }
        }
    }

    pub fn getTile(self: *World, x: i32, y: i32) ?*Tile {
        // Ensure the coordinates are within bounds
        if (x < 0 or x >= self.width or y < 0 or y >= self.height) {
            return null; // Out of bounds
        }

        // Calculate the index in the 1D tiles array
        const index: usize = @intCast(y * self.width + x);

        // Return a pointer to the tile
        return &self.tiles.items[index];
    }

    pub fn getNeighbors(self: *World, x: i32, y: i32, buffer: []?*Tile) usize {
        var index: usize = 0;

        const directions = [_]types.IntVector2{
            types.IntVector2{ .x = -1, .y = -1 }, // Top-left
            types.IntVector2.init(0, -1), // Top
            types.IntVector2.init(1, -1), // Top-right
            types.IntVector2.init(-1, 0), // Left
            types.IntVector2.init(1, 0), // Right
            types.IntVector2.init(-1, 1), // Bottom-left
            types.IntVector2.init(0, 1), // Bottom
            types.IntVector2.init(1, 1), // Bottom-right
        };

        for (directions) |dir| {
            const neighbor_x = x + dir.x;
            const neighbor_y = y + dir.y;

            // Use getTile to retrieve the neighbor
            buffer[index] = self.getTile(neighbor_x, neighbor_y);
            index += 1;
        }

        return index; // Return the number of neighbors added to the buffer
    }

    pub fn deinit(self: World) void {
        // for (self.lands.items) |land| {
        //     land.deinit(); // Deinitialize each land array
        // }
        // self.lands.deinit(); // Deinitialize the lands array
        self.tiles.deinit(); // Deinitialize the tiles array
    }
};
