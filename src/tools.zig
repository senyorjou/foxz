const std = @import("std");
const math = std.math;
const rand = std.rand;

// Simple hash function for consistent random values based on coordinates and seed
fn hash_coords(x: i32, y: i32, seed: u64) u64 {
    // A common way to combine coordinates and seed into a hash
    var combined_seed: u64 = seed;
    combined_seed = combined_seed * 31 + @as(u64, @intCast(x));
    combined_seed = combined_seed * 31 + @as(u64, @intCast(y));
    return combined_seed;
}

// Cosine interpolation for smoother noise
fn interpolate(a: f32, b: f32, weight: f32) f32 {
    const t = (1.0 - math.cos(weight * math.pi)) * 0.5;
    return a * (1.0 - t) + b * t;
}

// 2D Value Noise function
pub fn value_noise_2d(x: f32, y: f32, seed: u64) f32 {
    // Get integer coordinates
    const ix = @as(i32, @floor(x));
    const iy = @as(i32, @floor(y));

    // Get fractional parts
    const fx = x - @as(f32, @intToFloat(f32, ix));
    const fy = y - @as(f32, @intToFloat(f32, iy));

    // Generate pseudo-random values for the 4 corners of the grid cell
    var rng_00 = rand.DefaultPrng.init(hash_coords(ix, iy, seed));
    var rng_10 = rand.DefaultPrng.init(hash_coords(ix + 1, iy, seed));
    var rng_01 = rand.DefaultPrng.init(hash_coords(ix, iy + 1, seed));
    var rng_11 = rand.DefaultPrng.init(hash_coords(ix + 1, iy + 1, seed));

    const v00 = rng_00.float(f32);
    const v10 = rng_10.float(f32);
    const v01 = rng_01.float(f32);
    const v11 = rng_11.float(f32);

    // Interpolate along x-axis
    const i1 = interpolate(v00, v10, fx);
    const i2 = interpolate(v01, v11, fx);

    // Interpolate along y-axis
    return interpolate(i1, i2, fy);
}


// Original random functions (using std.crypto.random)
pub fn getRandomMax(max: u8) u8 {
    const r = std.crypto.random; // Renamed to 'r' to avoid conflict with 'rand' module
    return r.intRangeAtMost(u8, 0, max);
}

pub fn getRandomMaxT(comptime T: type, max: T) T {
    const r = std.crypto.random; // Renamed to 'r' to avoid conflict with 'rand' module
    return r.intRangeAtMost(T, 0, max);
}

test "crypto random numbers" {
    const r = std.crypto.random; // Renamed to 'r' to avoid conflict with 'rand' module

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
