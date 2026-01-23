const std = @import("std");
const types = @import("types.zig");

// --- Perlin Noise Components ---

pub const Perlin = struct {
    perm: [512]u8,

    pub fn init(seed: u64) Perlin {
        var p: [256]u8 = undefined;
        for (0..256) |i| {
            p[i] = @intCast(i);
        }

        var prng = std.Random.DefaultPrng.init(seed);
        const random = prng.random();

        // Fisher-Yates shuffle
        var i: usize = 255;
        while (i > 0) : (i -= 1) {
            const j = random.intRangeAtMost(usize, 0, i);
            const temp = p[i];
            p[i] = p[j];
            p[j] = temp;
        }

        var perm: [512]u8 = undefined;
        for (0..256) |k| {
            perm[k] = p[k];
            perm[k + 256] = p[k];
        }

        return Perlin{ .perm = perm };
    }

    pub fn noise(self: Perlin, x: f32, y: f32) f32 {
        const X: i32 = @intFromFloat(@floor(x));
        const Y: i32 = @intFromFloat(@floor(y));

        const ix = @as(usize, @intCast(X & 255));
        const iy = @as(usize, @intCast(Y & 255));

        const fx = x - @floor(x);
        const fy = y - @floor(y);

        const u = fade(fx);
        const v = fade(fy);

        const a  = self.perm[ix];
        const aa = self.perm[a + iy];
        const ab = self.perm[a + iy + 1];
        const b  = self.perm[ix + 1];
        const ba = self.perm[b + iy];
        const bb = self.perm[b + iy + 1];

        const res = lerp(
            lerp(grad(aa, fx, fy), grad(ba, fx - 1.0, fy), u),
            lerp(grad(ab, fx, fy - 1.0), grad(bb, fx - 1.0, fy - 1.0), u),
            v
        );

        return res;
    }
};

const PERM_TABLE_SIZE = 256;
// Hardcoded permutation table (doubled) for performance
const PERMUTATION_TABLE: [512]u8 = blk: {
    const p = [_]u8{
        151, 160, 137, 91, 90, 15, 131, 13, 201, 95, 96, 53, 194, 233, 7, 225, 140, 36, 103, 30, 69, 142, 8, 99, 37, 240, 21, 10, 23, 190, 6, 148, 247, 120, 234, 75, 0, 26, 197, 62, 94, 252, 219, 203, 117, 35, 11, 32, 57, 177, 33, 88, 237, 149, 56, 87, 179, 106, 150, 228, 207, 78, 118, 195, 254, 235, 123, 67, 241, 102, 122, 212, 164, 115, 189, 79, 104, 157, 64, 138, 238, 113, 85, 116, 105, 155, 192, 255, 243, 89, 196, 133, 153, 34, 143, 9, 74, 129, 236, 58, 132, 185, 199, 124, 180, 144, 181, 114, 172, 136, 171, 59, 109, 173, 187, 126, 163, 200, 125, 215, 147, 40, 217, 22, 49, 44, 188, 108, 175, 231, 60, 107, 198, 73, 184, 183, 4, 170, 146, 76, 191, 145, 202, 12, 220, 100, 193, 42, 127, 39, 66, 205, 17, 169, 134, 161, 135, 245, 178, 244, 128, 2, 204, 229, 208, 239, 165, 43, 227, 209, 130, 159, 174, 246, 213, 248, 206, 45, 152, 65, 38, 70, 121, 250, 50, 249, 18, 111, 176, 16, 242, 214, 166, 61, 77, 211, 46, 182, 162, 139, 20, 200, 218, 101, 84, 54, 17, 253, 5, 2, 86, 25, 68, 156, 130, 71, 141, 27, 168, 119, 210, 83, 96, 15, 24, 216, 110, 12, 19, 93, 48, 21, 80, 2, 112, 63, 92, 224, 232, 13, 29, 169, 102, 122, 212, 164, 115, 189, 79, 104, 157, 64, 138, 238, 113, 85, 116, 105, 155, 192, 255, 243, 89, 196, 133, 153, 34, 143, 9, 74, 129, 236, 58, 132, 185, 199, 124, 180, 144, 181, 114, 172, 136, 171, 59, 109, 173, 187, 126, 163, 200, 125, 215, 147, 40, 217, 22, 49, 44, 188, 108, 175, 231, 60, 107, 198, 73, 184, 183, 4, 170, 146, 76, 191, 145, 202, 12, 220, 100, 193, 42, 127, 39, 66, 205, 17, 169, 134, 161, 135, 245, 178, 244, 128, 2, 204, 229, 208, 239, 165, 43, 227, 209, 130, 159, 174, 246, 213, 248, 206, 45, 152, 65, 38, 70, 121, 250, 50, 249, 18, 111, 176, 16, 242, 214, 166, 61, 77, 211, 46, 182, 162, 139, 20
    };
    var result: [512]u8 = undefined;
    for (0..256) |i| {
        result[i] = p[i];
        result[i + 256] = p[i];
    }
    break :blk result;
};

// Gradient vectors for 2D noise
const GRADIENTS = [_]types.Vector2{
    types.Vector2.init(1, 1),   types.Vector2.init(-1, 1),
    types.Vector2.init(1, -1),  types.Vector2.init(-1, -1),
    types.Vector2.init(1, 0),   types.Vector2.init(-1, 0),
    types.Vector2.init(0, 1),   types.Vector2.init(0, -1),
};

fn fade(t: f32) f32 {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

fn lerp(a: f32, b: f32, t: f32) f32 {
    return a + t * (b - a);
}

fn grad(hash: u8, x: f32, y: f32) f32 {
    const v = GRADIENTS[hash & 7];
    return x * v.x + y * v.y;
}

pub fn perlinNoise2d(x: f32, y: f32, seed: u64) f32 {
    _ = seed; // Seed integration would require shuffling PERMUTATION_TABLE, skipped for static implementation

    const X: i32 = @intFromFloat(@floor(x));
    const Y: i32 = @intFromFloat(@floor(y));
    
    // We mask with 255 to keep the index within 0-255 for the permutation table lookup
    // Since PERMUTATION_TABLE is 512 size and duplicated, we don't strictly need masking for lookups 
    // IF we are within bounds, but X and Y grow indefinitely.
    // Standard Perlin uses & 255.
    const ix = @as(usize, @intCast(X & 255));
    const iy = @as(usize, @intCast(Y & 255));

    const fx = x - @floor(x);
    const fy = y - @floor(y);

    const u = fade(fx);
    const v = fade(fy);

    // Hash coordinates
    const a  = PERMUTATION_TABLE[ix];
    const aa = PERMUTATION_TABLE[a + iy];
    const ab = PERMUTATION_TABLE[a + iy + 1];
    const b  = PERMUTATION_TABLE[ix + 1];
    const ba = PERMUTATION_TABLE[b + iy];
    const bb = PERMUTATION_TABLE[b + iy + 1];

    const res = lerp(
        lerp(grad(aa, fx, fy), grad(ba, fx - 1.0, fy), u),
        lerp(grad(ab, fx, fy - 1.0), grad(bb, fx - 1.0, fy - 1.0), u),
        v
    );
    
    return res;
}

// --- Simple Noise (Old) ---

fn simpleHash(x: i32, y: i32, seed: u64) u64 {
    var h = seed;
    h += @as(u64, @intCast(x)) * 73856093;
    h += @as(u64, @intCast(y)) * 19349663;
    h += 5;
    return h;
}

pub fn simpleNoise2d(x: i32, y: i32, seed: u64) f32 {
    const hashed_value = simpleHash(x, y, seed);
    const scaled_hash_u64: u64 = hashed_value % 65536;
    const scaled_hash_f32: f32 = @floatFromInt(scaled_hash_u64);
    return scaled_hash_f32 / 65536.0;
}

// --- Utils ---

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
    _ = a;
}

test "type conversions" {
    // Verify @floatFromInt
    const i_val: u64 = 100;
    const f_val: f32 = @floatFromInt(i_val);
    try std.testing.expectApproxEqAbs(100.0, f_val, 0.001);

    // Verify @intFromFloat
    const f_input: f32 = 123.456;
    const i_result: i32 = @intFromFloat(f_input);
    try std.testing.expect(i_result == 123);

    // Verify floor + cast pattern
    const f_floor_input: f32 = 5.9;
    const floor_val = @floor(f_floor_input);
    const i_floor_res: i32 = @intFromFloat(floor_val);
    try std.testing.expect(i_floor_res == 5);
}

test "perlinNoise2d basic" {
    const val = perlinNoise2d(10.5, 20.5, 0);
    try std.testing.expect(val >= -1.0 and val <= 1.0);
}
