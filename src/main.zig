const std = @import("std");
const game = @import("game.zig");
const Io = std.Io;

pub fn main(init: std.process.Init) !void {
    try game.run(init);
}
