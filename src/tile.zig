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
        rl.drawRectangle(self.x, self.y, self.width, self.height, self.color);
    }

    pub fn setColor(self: *Tile, color: rl.Color) void {
        self.color = color;
    }
};
