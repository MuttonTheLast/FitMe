const std = @import("std");
const common = @import("common.zig");
const rl = @import("raylib");

pub fn loadAllTextures() !void {
    const path_list = rl.loadDirectoryFiles("assets/textures");
    var i: usize = 0;
    while (i < path_list.count) : (i += 1) {
        const c_path = path_list.paths[i];
        const path = std.mem.span(c_path);
        _ = std.mem.replace(u8, path, "\\", "/", path); // fix for windows
        std.debug.print("{s}\n\n", .{path});
        if (!std.mem.endsWith(u8, path, ".png") and !std.mem.endsWith(u8, path, ".jpg")) continue;
        _ = try common.texture_atlas.addTexture(path);
    }
}

pub fn loadAllObjects() !void {
    const path_list = rl.loadDirectoryFiles("assets/objects");
    var i: usize = 0;
    while (i < path_list.count) : (i += 1) {
        const c_path = path_list.paths[i];
        const path = std.mem.span(c_path);
        if (!std.mem.endsWith(u8, path, ".object.json")) continue;
        _ = try common.object_types.addObjectFromPath(path);
    }
}

pub fn loadAll() !void {
    try loadAllTextures();
    try loadAllObjects();
}
