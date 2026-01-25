const std = @import("std");
const rl = @import("raylib");
const World = @import("world.zig").World;

pub const Game = struct {
    world: World,

    pub fn init(world: World) !Game {
        return Game{
            .world = world,
        };
    }

    pub fn draw(self: Game) !void {
        try self.drawHeader();
        self.world.draw();
    }

    fn drawHeader(self: Game) !void {
        var buffer: [256]u8 = undefined;
        // First line: Map and Percentages
        const total_tiles = self.world.water_count + self.world.grass_count + self.world.soil_count;
        const water_pct = @as(f32, @floatFromInt(self.world.water_count)) / @as(f32, @floatFromInt(total_tiles)) * 100.0;
        const grass_pct = @as(f32, @floatFromInt(self.world.grass_count)) / @as(f32, @floatFromInt(total_tiles)) * 100.0;
        const soil_pct = @as(f32, @floatFromInt(self.world.soil_count)) / @as(f32, @floatFromInt(total_tiles)) * 100.0;

        const line1 = try std.fmt.bufPrintZ(&buffer, "Map: {x} Water: {d:.0}% Grass: {d:.0}% Soil: {d:.0}%", .{
            self.world.noise_seed,
            water_pct,
            grass_pct,
            soil_pct,
        });
        rl.drawText(line1, 10, 10, 20, .pink);

        // Second line: Parameters
        var buffer2: [256]u8 = undefined;
        const line2 = try std.fmt.bufPrintZ(&buffer2, "Scale: {d:.2} Detail: {d:.2} Strength: {d:.2}", .{
            self.world.noise_scale,
            self.world.detail_scale,
            self.world.detail_strength,
        });
        rl.drawText(line2, 10, 35, 20, .pink);
    }
};
