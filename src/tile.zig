const std = @import("std");
const rl = @import("raylib");

const types = @import("types.zig");

pub const Tile = struct {
    index: types.IntVector2,
    x: i32,
    y: i32,
    width: i32,
    height: i32,
    color: rl.Color,
    terrain_type: types.TerrainType,
    density: f32,
    distance_to_water: i32,

    pub fn init(index: types.IntVector2, x: i32, y: i32, width: i32, height: i32, color: rl.Color, terrain_type: types.TerrainType, density: f32) Tile {
        return Tile{
            .index = index,
            .x = x,
            .y = y,
            .width = width,
            .height = height,
            .color = color,
            .terrain_type = terrain_type,
            .density = density,
            .distance_to_water = std.math.maxInt(i32), // Default to max distance
        };
    }

    pub fn draw(self: Tile) void {
        rl.drawRectangle(self.x, self.y, self.width, self.height, self.color);
    }

    pub fn setColor(self: *Tile, color: rl.Color) void {
        self.color = color;
    }
};
