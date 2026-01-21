const std = @import("std");

pub fn getRandomMax(max: u8) u8 {
    const rand = std.crypto.random;
    return rand.intRangeAtMost(u8, 0, max);
}

pub fn getRandomMaxT(comptime T: type, max: T) T {
    const rand = std.crypto.random;
    return rand.intRangeAtMost(T, 0, max);
}

test "crypto random numbers" {
    const rand = std.crypto.random;

    const a = rand.float(f32);
    const b = rand.boolean();
    const c = rand.int(u8);
    const d = rand.intRangeAtMost(u8, 0, 255);

    std.debug.print("a: {}, b: {}, c: {d}, d: {d}\n", .{ a, b, c, d });

    //suppress unused constant compile error
    _ = .{ a, b, c, d };
}

test "getRandomMax" {
    for (0..100) |_| {
        const a = getRandomMax(10);
        try std.testing.expect(a <= 10);
        try std.testing.expect(a >= 0);
    }
}
