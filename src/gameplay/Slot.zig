const Rotation = @import("../engine/Object.zig").Rotation;

itemType: u32 = 0,
rotation: Rotation = ._0,
prent: ?*Self = null,
empty: bool = true,

const Self = @This();
