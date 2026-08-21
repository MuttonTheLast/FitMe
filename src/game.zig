const std = @import("std");
const rl = @import("raylib");
const common = @import("engine/common.zig");
const resource_loader = @import("engine/resource_loader.zig");

const TextureAtlas = @import("engine/TextureAtlas.zig");
const Storage = @import("gameplay/Storage.zig");

const allocator = std.heap.smp_allocator;
const cam: rl.Camera2D = .{
    .target = .{ .x = 0, .y = 0 },
    .zoom = 0.4,
    .offset = .{ .x = 0, .y = 0 },
    .rotation = 0,
};
var storage: Storage = undefined;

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

    // load
    storage = try .init(allocator, 10, 7);

    while (!rl.windowShouldClose()) {
        update(rl.getFrameTime());
        render();
    }
}

pub fn update(delta: f32) void {
    _ = delta;
}

pub fn render() void {
    rl.beginDrawing();
    defer rl.endDrawing();
    rl.clearBackground(.dark_gray);
    if (rl.isKeyDown(.d)) {
        rl.drawTexture(common.texture_atlas.atlas.texture, 0, 0, .white);
    } else {
        rl.beginMode2D(cam);

        storage.Draw(1, 1) catch {};
        rl.endMode2D();
    }
}
