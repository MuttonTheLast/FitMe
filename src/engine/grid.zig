const std = @import("std");
const rl = @import("raylib");

pub const grid_size: i32 = 100;

pub fn drawGrid(rect: rl.Rectangle) void {
    var drawPos: rl.Vector2 = .{ .x = rect.x, .y = rect.y };
    var endPos: rl.Vector2 = .{ .x = rect.x, .y = rect.y };

    endPos.y = rect.y + rect.height;
    while (drawPos.x <= rect.x + rect.width) : ({
        drawPos.x += grid_size;
        endPos.x += grid_size;
    }) {
        rl.drawLineV(drawPos, endPos, .white);
    }

    drawPos.x = rect.x;
    endPos.y = rect.y;
    endPos.x = rect.x + rect.width;
    while (drawPos.y <= rect.y + rect.height) : ({
        drawPos.y += grid_size;
        endPos.y += grid_size;
    }) {
        rl.drawLineV(drawPos, endPos, .white);
    }
}

pub fn drawGridInViewPort(cam: rl.Camera2D) void {
    // dont show grid when highly zoomed out
    if (cam.zoom < 0.9) return;

    const top_left = rl.getScreenToWorld2D(.{ .x = 0, .y = 0 }, cam);
    const bottom_right = rl.getScreenToWorld2D(.{
        .x = @floatFromInt(rl.getScreenWidth()),
        .y = @floatFromInt(rl.getScreenHeight()),
    }, cam);

    const start = toGridPos(top_left);
    const start_x: i32 = @intFromFloat(start.x);
    const startY: i32 = @intFromFloat(start.y);

    const end = toGridPos(bottom_right);
    const end_x: i32 = @intFromFloat(end.x);
    const end_y: i32 = @intFromFloat(end.y);

    const color: rl.Color = .{ .r = 50, .g = 50, .b = 50, .a = 20 };

    var x = start_x;
    while (x <= end_x) : (x += grid_size) {
        rl.drawLine(x, startY, x, end_y, color);
    }

    var y = startY;
    while (y <= end_y) : (y += grid_size) {
        rl.drawLine(start_x, y, end_x, y, color);
    }
}

pub fn toGridPos(pos: rl.Vector2) rl.Vector2 {
    return .{
        .x = @floor(pos.x / grid_size) * grid_size,
        .y = @floor(pos.y / grid_size) * grid_size,
    };
}

pub fn gridToPos(x: i32, y: i32) rl.Vector2 {
    return .{
        .x = @floatFromInt(x * grid_size),
        .y = @floatFromInt(y * grid_size),
    };
}
