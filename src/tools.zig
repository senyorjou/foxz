const std = @import("std");
const types = @import("types.zig"); // Import types for Vector2
const math = std.math; // For floating point operations like floor, cos

// --- Perlin Noise Components ---

const PERM_TABLE_SIZE = 256;
const PERMUTATION_TABLE: [2 * PERM_TABLE_SIZE]u8 = blk: {
    var p_base: [PERM_TABLE_SIZE]u8 = .{
        151, 160, 137, 91, 90, 15, 131, 13, 201, 95, 96, 53, 194, 233, 7, 225, 140, 36, 103, 30, 69, 142, 8, 99, 37, 240, 21, 10, 23, 190, 6, 148, 247, 120, 234, 75, 0, 26, 197, 62, 94, 252, 219, 203, 117, 35, 11, 32, 57, 177, 33, 88, 237, 149, 56, 87, 179, 106, 150, 228, 207, 78, 118, 195, 254, 235, 123, 67, 241, 102, 122, 212, 164, 115, 189, 79, 104, 157, 64, 138, 238, 113, 85, 116, 105, 155, 192, 255, 243, 89, 196, 133, 153, 34, 143, 9, 74, 129, 236, 58, 132, 185, 199, 124, 180, 144, 181, 114, 172, 136, 171, 59, 109, 173, 187, 126, 163, 200, 125, 215, 147, 40, 217, 22, 49, 44, 188, 108, 175, 231, 60, 107, 198, 73, 184, 183, 4, 170, 146, 76, 191, 145, 202, 12, 220, 100, 193, 42, 127, 39, 66, 205, 17, 169, 134, 161, 135, 245, 178, 244, 128, 2, 204, 229, 208, 239, 165, 43, 227, 209, 130, 159, 174, 246, 213, 248, 206, 45, 152, 65, 38, 70, 121, 250, 50, 249, 18, 111, 176, 16, 242, 214, 166, 61, 77, 211, 46, 182, 162, 139, 20
    };
    var result: [2 * PERM_TABLE_SIZE]u8 = undefined;
    std.mem.copy(u8, result[0..PERM_TABLE_SIZE], &p_base);
    std.mem.copy(u8, result[PERM_TABLE_SIZE..], &p_base);
    break :blk result;
};

// Gradient vectors for 2D noise (8 directions)
// These are not unit vectors, but common Perlin gradients.
// Will be normalized if needed.
const GRADIENTS: [8]types.Vector2 = .{
    types.Vector2.init(1, 1), types.Vector2.init(-1, 1),
    types.Vector2.init(1, -1), types.Vector2.init(-1, -1),
    types.Vector2.init(1, 0), types.Vector2.init(-1, 0),
    types.Vector2.init(0, 1), types.Vector2.init(0, -1),
};

// Quintic smoothing curve (6t^5 - 15t^4 + 10t^3)
fn fade(t: f32) f32 {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

// Linear interpolation
fn lerp(a: f32, b: f32, t: f32) f32 {
    return a + t * (b - a);
}

// Calculates dot product between chosen gradient and distance vector
fn grad(hash: u8, x: f32, y: f32) f32 {
    const v = GRADIENTS[hash & 0x7]; // Use lower 3 bits to choose from 8 gradients
    return x * v.x + y * v.y;
}

// Simple hash function for consistent pseudo-random values
fn simpleHash(x: i32, y: i32, seed: u64) u64 {
    // A very simple coordinate hash
    var h = seed;
    h += @as(u64, @intCast(x)) * 73856093; // Large prime
    h += @as(u64, @intCast(y)) * 19349663; // Another large prime
    h += 5; // offset
    return h;
}

// Simple deterministic noise function returning a float between 0.0 and 1.0
pub fn simpleNoise2d(x: i32, y: i32, seed: u64) f32 {
    const hashed_value = simpleHash(x, y, seed);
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


// Placeholder for Perlin Noise
pub fn perlinNoise2d(x: f32, y: f32, seed: u64) f32 {
    _ = x;
    _ = y;
    _ = seed;
    return 0.5; // Always return 0.5 for now
}

test "perlinNoise2d range and determinism" {
    const seed: u64 = 12345;
    const x1: f32 = 1.23;
    const y1: f32 = 4.56;
    const x2: f32 = 1.24; // Slightly different coordinate
    const y2: f32 = 4.57;

    // Test determinism
    const noise1a = perlinNoise2d(x1, y1, seed);
    const noise1b = perlinNoise2d(x1, y1, seed);
    try std.testing.expect(noise1a == noise1b);

    // Test range (for a placeholder, this will always be 0.5)
    try std.testing.expect(noise1a >= -1.0 and noise1a <= 1.0); // Perlin typically outputs -1 to 1

    // Test that slightly different inputs produce different (or at least, not identical) outputs
    // This will initially fail with the placeholder, but will be useful later
    const noise2 = perlinNoise2d(x2, y2, seed);
    try std.testing.expect(noise1a != noise2); // Placeholder will make this fail

    // Test a few specific values to confirm implementation details later
    // These values will be magic numbers for the final implementation
    // For now, this just verifies the placeholder is called
    try std.testing.expect(perlinNoise2d(0.0, 0.0, seed) == 0.5);
    try std.testing.expect(perlinNoise2d(10.0, 10.0, seed) == 0.5);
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
