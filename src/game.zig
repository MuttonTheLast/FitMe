const std = @import("std");
const rl = @import("raylib");
const common = @import("engine/common.zig");
const resource_loader = @import("engine/resource_loader.zig");

const Level = @import("gameplay/Level.zig");
const LevelData = @import("gameplay/LevelData.zig");

const allocator = std.heap.smp_allocator;
var level: Level = undefined;

pub fn run(init: std.process.Init) !void {
    _ = init;

    rl.initWindow(800, 600, "FitMe");
    if (!rl.isWindowReady()) {
        std.debug.print("Couldnt initialize window!", .{});
        return error.InitWindow;
    }
    defer rl.closeWindow();

    common.texture_atlas = try .init(allocator, 4096);
    defer common.texture_atlas.deinit();

    common.object_types = try .init(allocator, &common.texture_atlas);
    defer common.object_types.deinit();

    try resource_loader.loadAll();
    rl.setTargetFPS(60);

    level = try Level.loadFromPath(allocator, "assets/levels/02_tutorial.level.json");
    defer level.unload();

    while (!rl.windowShouldClose()) {
        update(rl.getFrameTime());
        render();
    }
}

pub fn update(delta: f32) void {
    level.update(delta);
}

pub fn render() void {
    rl.beginDrawing();
    defer rl.endDrawing();
    rl.clearBackground(.dark_gray);
    if (rl.isKeyDown(.d)) {
        rl.drawTexture(common.texture_atlas.atlas.texture, 0, 0, .white);
        return;
    }
    level.draw();
}
