const std = @import("std");
const rl = @import("raylib");

pub const IntVector2 = struct {
    x: i32,
    y: i32,

    pub fn init(x: i32, y: i32) IntVector2 {
        return .{ .x = x, .y = y };
    }

    pub fn equal(self: IntVector2, other: IntVector2) bool {
        return self.x == other.x and self.y == other.y;
    }
};

pub const TerrainType = enum {
    Soil,
    Grass,
    Water,
};

pub const TerrainColors = struct {
    pub const brown = rl.Color.init(139, 69, 19, 255); // A standard brown
    pub const green = rl.Color.init(34, 139, 34, 255); // A standard forest green
    pub const blue = rl.Color.init(65, 105, 225, 255); // A standard royal blue
};

test "expect both declarations of IntVector2 to be equal" {
    const a = IntVector2{
        .x = 1,
        .y = 2,
    };
    const b = IntVector2.init(1, 2);

    try std.testing.expect(a.x == b.x);
    try std.testing.expect(a.y == b.y);

    try std.testing.expect(a.equal(b));
    try std.testing.expect(b.equal(a));
}
