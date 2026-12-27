const std = @import("std");
const zg = @import("zegine");

pub fn main(init: std.process.Init) !void {
    zg.print_hello();
    var app = try zg.Application.init(init.arena.allocator());
    defer app.deinit();
    try app.run();
}
