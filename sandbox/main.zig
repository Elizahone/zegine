const std = @import("std");
const zg = @import("zegine");

pub fn main(init: std.process.Init) !void {
    zg.print_hello();
    var safe = std.heap.SafeAllocator.init(init.gpa, .{});
    defer _ = safe.deinit();
    var app = try zg.Application.init(safe.allocator());
    defer app.deinit();
    try app.run();
}
