const std = @import("std");
const rl = @import("raylib");
const Slot = @import("Slot.zig");
const Object = @import("../engine/Object.zig");
const ObjectTypes = @import("../engine/ObjectTypes.zig");
const Rotation = Object.Rotation;
const common = @import("../engine/common.zig");
const grid = @import("../engine/grid.zig");

// statics

var invalid_texture: ?rl.Rectangle = null;
var case_body: ?rl.Rectangle = null;
var case_body_t_l: ?rl.Rectangle = null;
var case_body_t: ?rl.Rectangle = null;
var case_body_t_r: ?rl.Rectangle = null;
var case_body_l: ?rl.Rectangle = null;
var case_body_d_l: ?rl.Rectangle = null;
var case_body_d: ?rl.Rectangle = null;
var case_body_d_r: ?rl.Rectangle = null;
var case_body_r: ?rl.Rectangle = null;

const TextureAtlas = @import("../engine/TextureAtlas.zig");
// errors
pub const InitError = error{
    CreateSlots,
};

// struct data
allocator: std.mem.Allocator,
sizeX: i32,
sizeY: i32,
slots: []Slot,
const Self = @This();

pub fn init(allocator: std.mem.Allocator, sizeX: i32, sizeY: i32) InitError!Self {
    const slots = allocator.alloc(Slot, @intCast(sizeX * sizeY)) catch {
        return InitError.CreateSlots;
    };
    for (slots, 0..) |slot, i| {
        slots[i] = .{};
        _ = slot;
    }
    loadBodyTextures();
    return .{
        .allocator = allocator,
        .sizeX = sizeX,
        .sizeY = sizeY,
        .slots = slots,
    };
}

pub fn deinit(self: *Self) void {
    self.allocator.free(self.slots);
}

pub fn getPositionIndex(self: *Self, x: i32, y: i32) !usize {
    if (x < 0 or x > self.sizeX or y < 0 or y > self.sizeX)
        return error.OutOfBounds;
    const index: usize = @intCast(y * self.sizeX + x);
    if (index >= self.slots.len)
        return error.OutOfBounds;
    return index;
}
pub fn indexToPosition(self: *Self, index: usize) !rl.Vector2 {
    if (index >= self.slots.len) {
        return error.OutOfBounds;
    }
    return .{
        .x = @floatFromInt(@mod(index, @as(usize, @intCast(self.sizeX)))),
        .y = @floatFromInt(@divFloor(index, @as(usize, @intCast(self.sizeX)))),
    };
}

pub fn fits(self: *Self, object: Object, pos_x: i32, pos_y: i32, rotation: Object.Rotation) bool {
    var object_width: i32 = 1;
    var object_height: i32 = 1;
    object.rotatedSize(rotation, &object_width, &object_height);

    var x: i32 = 0;
    var y: i32 = 0;
    while (x < object_width and y < object_height) : ({
        x += 1;
        y += 1;
    }) {
        const index = self.getPositionIndex(pos_x + x, pos_y + y) catch return false;
        if (!self.slots[index].empty) {
            return false;
        }
    }
    return true;
}

pub fn putItem(self: *Self, object: Object, pos_x: i32, pos_y: i32, rotation: Object.Rotation) bool {
    var object_width: i32 = 1;
    var object_height: i32 = 1;
    object.rotatedSize(rotation, &object_width, &object_height);

    if (!self.fits(object, pos_x, pos_y, rotation)) {
        return false;
    }
    var index = self.getPositionIndex(pos_x, pos_y) catch return false;

    var parent: ?*Slot = null;

    var x: i32 = 0;
    var y: i32 = 0;
    while (x < object_width and y < object_height) : ({
        x += 1;
        y += 1;
    }) {
        index = self.getPositionIndex(pos_x + x, pos_y + y) catch return false;
        const slot: Slot = .{
            .empty = false,
            .rotation = rotation,
            .itemType = ObjectTypes.getHash(object.name),
            .prent = parent,
        };
        if (x == 0 and y == 0) {
            parent = &self.slots[index];
        }
        self.slots[index] = slot;
    }

    return true;
}

pub fn Draw(self: *Self, posX: i32, posY: i32) !void {
    const pos = grid.gridToPos(posX, posY);
    const size = grid.gridToPos(self.sizeX, self.sizeY);
    const texture = common.texture_atlas.atlas.texture;
    try drawBody(pos, size, texture);

    for (self.slots, 0..) |slot, i| {
        if (slot.empty or slot.prent != null)
            continue;
        const object = common.object_types.getObject(slot.itemType) orelse continue;
        var rotated_x: i32 = 0;
        var rotated_y: i32 = 0;
        object.rotatedSize(slot.rotation, &rotated_x, &rotated_y);
        const item_size = grid.gridToPos(rotated_x, rotated_y);
        const t_rect = common.texture_atlas.getTextureBounds(object.texture_id.?) catch continue;
        const item_pos = self.indexToPosition(i) catch continue;
        const item_real_pos = grid.gridToPos(@intFromFloat(item_pos.x), @intFromFloat(item_pos.y));
        const rot: f32 = if (slot.rotation == ._0) 0 else 270;
        rl.drawTexturePro(
            texture,
            t_rect,
            .{
                .x = pos.x + grid.grid_size + item_real_pos.x,
                .y = pos.y + grid.grid_size + item_real_pos.y,
                .width = item_size.x,
                .height = item_size.y,
            },
            .zero(),
            rot,
            .white,
        );
    }
}

fn drawBody(pos: rl.Vector2, size: rl.Vector2, texture: rl.Texture) !void {
    const grid_size = grid.grid_size;

    const v2_zero = rl.Vector2.zero();

    var tpos: rl.Rectangle = .{
        .x = pos.x,
        .y = pos.y,
        .width = @floatFromInt(grid_size),
        .height = @floatFromInt(grid_size),
    };

    // border anchors
    if (case_body_t_l) |t_rect| { // top left
        rl.drawTexturePro(texture, t_rect, tpos, v2_zero, 0, .white);
    }
    if (case_body_t) |t_rect| { // top
        tpos.x = pos.x + grid_size;
        tpos.y = pos.y;
        tpos.width = size.x;
        rl.drawTexturePro(texture, t_rect, tpos, v2_zero, 0, .white);
    }
    if (case_body_t_r) |t_rect| { // top right
        tpos.x = pos.x + size.x + @as(f32, @floatFromInt(grid_size));
        tpos.width = grid_size;
        rl.drawTexturePro(texture, t_rect, tpos, v2_zero, 0, .white);
    }
    if (case_body_r) |t_rect| { // right
        tpos.y = pos.y + grid_size;
        tpos.height = size.y;
        rl.drawTexturePro(texture, t_rect, tpos, v2_zero, 0, .white);
    }
    if (case_body_d_r) |t_rect| { // down  right
        tpos.y = pos.y + size.y + @as(f32, @floatFromInt(grid_size));
        tpos.height = grid_size;
        rl.drawTexturePro(texture, t_rect, tpos, v2_zero, 0, .white);
    }
    if (case_body_d) |t_rect| { // right
        tpos.x = pos.x + grid_size;
        tpos.width = size.x;
        rl.drawTexturePro(texture, t_rect, tpos, v2_zero, 0, .white);
    }
    if (case_body_d_l) |t_rect| { // down left
        tpos.x = pos.x;
        tpos.width = grid_size;
        rl.drawTexturePro(texture, t_rect, tpos, v2_zero, 0, .white);
    }

    if (case_body_l) |t_rect| { // left
        tpos.y = pos.y + grid_size;
        tpos.height = size.y;
        rl.drawTexturePro(texture, t_rect, tpos, v2_zero, 0, .white);
    }

    if (case_body) |t_rect| {
        tpos = .{
            .x = pos.x + grid_size,
            .y = pos.y + grid_size,
            .width = size.x,
            .height = size.y,
        };
        rl.drawTexturePro(texture, t_rect, tpos, v2_zero, 0, .white);
    }
    tpos = .{
        .x = pos.x + grid_size,
        .y = pos.y + grid_size,
        .width = size.x,
        .height = size.y,
    };
    grid.drawGrid(tpos);
}

fn loadBodyTextures() void {
    var hash: u32 = undefined;
    var tid: usize = 0;
    var invalid_tid: usize = undefined;
    if (invalid_texture == null) {
        hash = TextureAtlas.getPathHash("assets/textures/00_invalid.png");
        invalid_tid = common.texture_atlas.getIdFromHash(hash) orelse 0;
        invalid_texture = common.texture_atlas.getTextureBounds(invalid_tid) catch rl.Rectangle{
            .x = 0,
            .y = 0,
            .width = 0,
            .height = 0,
        };
    }

    if (case_body == null) {
        hash = TextureAtlas.getPathHash("assets/textures/case_body.png");
        tid = common.texture_atlas.getIdFromHash(hash) orelse invalid_tid;
        case_body = common.texture_atlas.getTextureBounds(tid) catch invalid_texture;
    }

    if (case_body_t_l == null) {
        hash = TextureAtlas.getPathHash("assets/textures/case_body_t_l.png");
        tid = common.texture_atlas.getIdFromHash(hash) orelse invalid_tid;
        case_body_t_l = common.texture_atlas.getTextureBounds(tid) catch invalid_texture;
    }

    if (case_body_t == null) {
        hash = TextureAtlas.getPathHash("assets/textures/case_body_t.png");
        tid = common.texture_atlas.getIdFromHash(hash) orelse invalid_tid;
        case_body_t = common.texture_atlas.getTextureBounds(tid) catch invalid_texture;
    }

    if (case_body_t_r == null) {
        hash = TextureAtlas.getPathHash("assets/textures/case_body_t_r.png");
        tid = common.texture_atlas.getIdFromHash(hash) orelse invalid_tid;
        case_body_t_r = common.texture_atlas.getTextureBounds(tid) catch invalid_texture;
    }

    if (case_body_l == null) {
        hash = TextureAtlas.getPathHash("assets/textures/case_body_l.png");
        tid = common.texture_atlas.getIdFromHash(hash) orelse invalid_tid;
        case_body_l = common.texture_atlas.getTextureBounds(tid) catch invalid_texture;
    }

    if (case_body_d_l == null) {
        hash = TextureAtlas.getPathHash("assets/textures/case_body_d_l.png");
        tid = common.texture_atlas.getIdFromHash(hash) orelse invalid_tid;
        case_body_d_l = common.texture_atlas.getTextureBounds(tid) catch invalid_texture;
    }

    if (case_body_d == null) {
        hash = TextureAtlas.getPathHash("assets/textures/case_body_d.png");
        tid = common.texture_atlas.getIdFromHash(hash) orelse invalid_tid;
        case_body_d = common.texture_atlas.getTextureBounds(tid) catch invalid_texture;
    }

    if (case_body_d_r == null) {
        hash = TextureAtlas.getPathHash("assets/textures/case_body_d_r.png");
        tid = common.texture_atlas.getIdFromHash(hash) orelse invalid_tid;
        case_body_d_r = common.texture_atlas.getTextureBounds(tid) catch invalid_texture;
    }

    if (case_body_r == null) {
        hash = TextureAtlas.getPathHash("assets/textures/case_body_r.png");
        tid = common.texture_atlas.getIdFromHash(hash) orelse invalid_tid;
        case_body_r = common.texture_atlas.getTextureBounds(tid) catch invalid_texture;
    }
}
