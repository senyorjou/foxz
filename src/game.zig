const World = @import("world.zig").World;

pub const Game = struct {
    world: World,

    pub fn init(world: World) !Game {
        return Game{
            .world = world,
        };
    }

    pub fn draw(self: Game) void {
        self.world.draw();
    }
};
