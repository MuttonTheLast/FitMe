const std = @import("std");
const rl = @import("raylib");
const common = @import("../engine/common.zig");
const grid = @import("../engine/grid.zig");
const LevelData = @import("LevelData.zig");
const Storage = @import("Storage.zig");
const Object = @import("../engine/Object.zig");

allocator: std.mem.Allocator,
storage: Storage,
camera: rl.Camera2D,
hint: [:0]u8,
objects: [][]u8,
counter: usize = 0,
current_object: ?Object = null,
currnt_rot: Object.Rotation = ._0,
won: bool = false,

const Self = @This();

pub fn load(allocator: std.mem.Allocator, data: LevelData) !Self {
    const storage: Storage = try .init(allocator, data.size_x, data.size_y);
    const camera: rl.Camera2D = .{
        .target = .{ .x = @floatFromInt(data.start_x), .y = @floatFromInt(data.start_y) },
        .zoom = data.zoom,
        .offset = rl.Vector2.zero(),
        .rotation = 0,
    };
    const hint = try allocator.dupeZ(u8, data.hint);

    errdefer allocator.free(hint);
    const objects = try allocator.alloc([]u8, data.objects.len);
    for (data.objects, 0..) |object, i| {
        objects[i] = try allocator.dupe(u8, object);
    }
    // FIXME: memory leak on error
    return .{
        .allocator = allocator,
        .storage = storage,
        .camera = camera,
        .hint = hint,
        .objects = objects,
    };
}

pub fn unload(self: *Self) void {
    self.allocator.free(self.hint);

    for (self.objects) |object| {
        self.allocator.free(object);
    }
    self.allocator.free(self.objects);
}

pub fn loadFromPath(allocator: std.mem.Allocator, path: [:0]const u8) !Self {
    const data = rl.loadFileText(path);
    defer rl.unloadFileText(data);

    var object = try std.json.parseFromSlice(LevelData, allocator, data, .{
        .ignore_unknown_fields = true,
    });
    defer object.deinit();

    return load(allocator, object.value);
}

pub fn update(self: *Self, delta: f32) void {
    if (self.won) {
        return;
    }
    if (self.current_object == null) {
        if (self.objects.len <= self.counter) {
            self.won = true;
            rl.showCursor();
            return;
        }
        self.current_object = common.object_types.getObjectByName(self.objects[self.counter]);
        self.currnt_rot = ._0;
        self.counter += 1;
    }
    if (rl.isKeyPressed(.e)) {
        self.currnt_rot = if (self.currnt_rot == ._0) Object.Rotation._90 else Object.Rotation._0;
    }
    if (rl.isMouseButtonPressed(.left)) {
        const casePos = grid.gridToPos(2, 3);
        const mp = rl.getScreenToWorld2D(rl.getMousePosition(), self.camera);
        const grid_pos = grid.toGridPos(mp.subtract(casePos));
        const placed = self.storage.putItem(
            self.current_object.?,
            @intFromFloat(grid_pos.x),
            @intFromFloat(grid_pos.y),
            self.currnt_rot,
        );
        if (placed) {
            self.currnt_rot = ._0;
            self.current_object = null;
        }
    }
    _ = delta;
}

pub fn draw(self: *Self) void {
    rl.drawText(self.hint, 0, 0, 32, .green);

    const mp = rl.getMousePosition();
    const mwp = rl.getScreenToWorld2D(mp, self.camera);
    const texture = common.texture_atlas.atlas.texture;
    rl.beginMode2D(self.camera);
    self.storage.Draw(1, 2) catch return;

    if (self.current_object) |object| {
        const rot: f32 = if (self.currnt_rot == ._0) 0 else 270;
        const trect = common.texture_atlas.getTextureBounds(object.texture_id.?) catch {
            return;
        };
        const size = grid.gridToPos(object.size_x, object.size_y);
        rl.drawTexturePro(texture, trect, .{
            .x = mwp.x,
            .y = mwp.y,
            .width = size.x,
            .height = size.y,
        }, .zero(), rot, .white);
    }
    rl.endMode2D();
}
