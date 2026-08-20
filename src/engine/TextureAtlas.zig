const std = @import("std");
const rl = @import("raylib");
const Xxhash32 = std.hash.XxHash32;

const RectList = std.ArrayList(rl.Rectangle);
const HashToID = std.AutoHashMap(u32, usize);

_allocator: std.mem.Allocator,
_atlas_data: RectList,
_hash_to_id: HashToID,
atlas: rl.RenderTexture2D,
_current_x: u16 = 0,
_current_y: u16 = 0,
_row_max_height: u16 = 0,
_counter: u16 = 1,
full: bool = false,

const Self = @This();

pub fn init(allocator: std.mem.Allocator, atlasSize: u16) !Self {
    const size = if (atlasSize < 128) 128 else atlasSize;
    const atlas_data = try RectList.initCapacity(allocator, 10);
    const atlas = try rl.RenderTexture2D.init(size, size);
    const hash_to_id = HashToID.init(allocator);
    return .{
        ._allocator = allocator,
        .atlas = atlas,
        ._atlas_data = atlas_data,
        ._hash_to_id = hash_to_id,
    };
}

pub fn deinit(self: *Self) void {
    const allocator = self._allocator;
    rl.unloadRenderTexture(self.atlas);
    self._atlas_data.deinit(allocator);
    self._hash_to_id.deinit();
}

pub fn addTexture(self: *Self, path: [:0]const u8) !usize {
    if (self.full)
        return error.Full;
    var pos: rl.Vector2 = undefined;
    var image = try rl.loadImage(path);
    rl.imageFlipVertical(&image); // uv is upside down so i shold flip something :|
    defer image.unload();
    const texture = try rl.loadTextureFromImage(image);
    defer texture.unload();

    // if current row is full load next one
    if (self._current_x + texture.width > self.atlas.texture.width) {
        self._current_y += self._row_max_height;
        self._current_x = 0;
        self._row_max_height = 0;
    }

    // i want biggest height as this row height
    self._row_max_height = @max(self._row_max_height, @as(u16, @intCast(texture.height)));

    pos.x = @floatFromInt(self._current_x);
    pos.y = @floatFromInt(self._current_y);

    // If we decide height, then we can't write to this anymore
    if (@as(i32, @intFromFloat(pos.y)) + texture.height > self.atlas.texture.height) {
        self.full = true;
        return 0;
    }

    rl.beginTextureMode(self.atlas);

    // render texture origin is buttom left but uv should be top left
    // so we have this freaking algorithm
    pos.y = @as(f32, @floatFromInt(self.atlas.texture.height - texture.height)) - pos.y;
    rl.drawTextureV(texture, pos, .white);
    rl.endTextureMode();

    try self._atlas_data.append(self._allocator, .{
        .x = self._current_x,
        .y = self._current_y,
        .width = @floatFromInt(texture.width),
        .height = @floatFromInt(texture.height),
    });
    errdefer _ = self._atlas_data.orderedRemove(self._atlas_data.items.len - 1);

    const index: u16 = @intCast(self._atlas_data.items.len - 1);
    const hash = getPathHash(path);
    try self._hash_to_id.put(hash, index);
    self._current_x += @intCast(texture.width);
    return self._atlas_data.items.len - 1;
}

pub fn getPathHash(path: []const u8) u32 {
    // im using same hash so we always have same result
    return Xxhash32.hash(77777777, path);
}

pub fn getIdFromHash(self: *Self, hash: u32) ?usize {
    return self._hash_to_id.get(hash);
}

pub fn getTextureBounds(self: *Self, id: usize) !rl.Rectangle {
    if (self._atlas_data.items.len <= id) {
        return error.OutOfBounds;
    }
    return self._atlas_data.items[id];
}
