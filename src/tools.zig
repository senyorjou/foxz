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

pub fn hash2d(x: i32, y: i32, seed: u64) u64 {
    var h = seed;
    // Simple mixing
    h = h *% 6364136223846793005 +% @as(u64, @bitCast(@as(i64, x)));
    h = h *% 6364136223846793005 +% @as(u64, @bitCast(@as(i64, y)));
    h = h ^ (h >> 33);
    h = h *% 0xff51afd7ed558ccd;
    h = h ^ (h >> 33);
    h = h *% 0xc4ceb9fe1a85ec53;
    h = h ^ (h >> 33);
    return h;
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
    const seed: u64 = 12345;
    const perlin = Perlin.init(seed);
    const val = perlin.noise(10.5, 20.5);
    try std.testing.expect(val >= -1.0 and val <= 1.0);
}
