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

pub const Vector2 = struct {
    x: f32,
    y: f32,

    pub fn init(x: f32, y: f32) Vector2 {
        return .{ .x = x, .y = y };
    }
};

pub const TerrainType = enum {
    Soil,
    Grass,
    Water,
};

pub const TerrainColors = struct {
    pub const brown_base = rl.Color.init(139, 69, 19, 255); // A standard brown
    pub const brown_light = rl.Color.init(160, 82, 45, 255); // Lighter brown
    pub const brown_dark = rl.Color.init(101, 67, 33, 255); // Darker brown
    pub const brown_shades = [_]rl.Color{ brown_dark, brown_base, brown_light };

    pub const green_base = rl.Color.init(34, 139, 34, 255); // A standard forest green
    pub const green_light = rl.Color.init(60, 179, 113, 255); // Lighter green
    pub const green_dark = rl.Color.init(0, 100, 0, 255); // Darker green
    pub const green_shades = [_]rl.Color{ green_dark, green_base, green_light };

    pub const blue_base = rl.Color.init(65, 105, 225, 255); // A standard royal blue
    pub const blue_light = rl.Color.init(100, 149, 237, 255); // Lighter blue
    pub const blue_dark = rl.Color.init(0, 0, 128, 255); // Darker blue
    pub const blue_shades = [_]rl.Color{ blue_dark, blue_base, blue_light };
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
