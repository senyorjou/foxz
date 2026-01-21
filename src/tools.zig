const std = @import("std");

// Simple hash function for consistent pseudo-random values
fn simple_hash(x: i32, y: i32, seed: u64) u64 {
    // A very simple coordinate hash
    var h = seed;
    h += @as(u64, @intCast(x)) * 73856093; // Large prime
    h += @as(u64, @intCast(y)) * 19349663; // Another large prime
    h += 5; // offset
    return h;
}

// Simple deterministic noise function returning a float between 0.0 and 1.0
pub fn simple_noise_2d(x: i32, y: i32, seed: u64) f32 {
    const hashed_value = simple_hash(x, y, seed);
    // Scale the u64 hash to f32 between 0.0 and 1.0
    const scaled_hash_u64: u64 = hashed_value % 65536;
    const scaled_hash_f32: f32 = @floatFromInt(scaled_hash_u64); // This should be correct
    return scaled_hash_f32 / 65536.0;
}

// Original getRandomMax functions
pub fn getRandomMax(max: u8) u8 {
    const r = std.crypto.random;
    return r.intRangeAtMost(u8, 0, max);
}

pub fn getRandomMaxT(comptime T: type, max: T) T {
    const r = std.crypto.random;
    return r.intRangeAtMost(T, 0, max);
}

test "crypto random numbers" {
    const r = std.crypto.random;

    const a = r.float(f32);
    const b = r.boolean();
    const c = r.int(u8);
    const d = r.intRangeAtMost(u8, 0, 255);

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
