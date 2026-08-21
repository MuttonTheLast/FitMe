pub const Rotation = enum {
    _0,
    _90,
};

name: []const u8,
texture: ?[]const u8,
texture_id: ?usize = null,
size_x: i32,
size_y: i32,

const Self = @This();

pub fn rotatedSize(self: Self, rotation: Rotation, size_x: *i32, size_y: *i32) void {
    if (rotation == ._0) {
        size_x.* = self.size_x;
        size_y.* = self.size_y;
    } else {
        size_x.* = self.size_y;
        size_y.* = self.size_x;
    }
}
