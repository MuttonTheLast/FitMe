const std = @import("std");
const rl = @import("raylib");
const TextureAtlas = @import("../engine/TextureAtlas.zig");
const Object = @import("Object.zig");

const Allocator = std.mem.Allocator;
const XxHash32 = std.hash.XxHash32;
const HashToObject = std.AutoHashMap(u32, Object);

const Self = @This();

_allocator: Allocator,
_texture_atlas: *TextureAtlas,
_objects: HashToObject,

pub fn init(allocator: Allocator, texture_atlas: *TextureAtlas) !Self {
    const objects = HashToObject.init(allocator);
    return .{
        ._allocator = allocator,
        ._objects = objects,
        ._texture_atlas = texture_atlas,
    };
}

pub fn deinit(self: *Self) void {
    self._objects.deinit();
}

pub fn addObject(self: *Self, object: Object) !void {
    const hash = getHash(object.name);
    if (object.texture_id == null) return error.TextureID;
    try self._objects.put(hash, object);
}

pub fn addObjectFromPath(self: *Self, path: [:0]const u8) !void {
    const data = rl.loadFileText(path);
    defer rl.unloadFileText(data);

    var object = try std.json.parseFromSlice(Object, self._allocator, data, .{
        .ignore_unknown_fields = true,
    });
    defer object.deinit();

    const hash = TextureAtlas.getPathHash(object.value.texture.?);
    object.value.name = try self._allocator.dupe(u8, object.value.name);
    object.value.texture = null;
    object.value.texture_id = self._texture_atlas.getIdFromHash(hash);
    return addObject(self, object.value);
}

pub fn getHash(path: []const u8) u32 {
    // im using same hash so we always have same result
    return XxHash32.hash(77777777, path);
}

pub fn getObject(self: Self, hash: u32) ?Object {
    return self._objects.get(hash);
}

pub fn getObjectByName(self: Self, name: []const u8) ?Object {
    const hash = getHash(name);
    return self.getObject(hash);
}
