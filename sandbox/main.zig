const std = @import("std");
const zg = @import("zegine");

pub fn main(init: std.process.Init) !void {
    zg.print_hello();
    var safe = std.heap.SafeAllocator.init(init.gpa, .{});
    defer {
        const leak_count: usize = safe.deinit();
        std.debug.print("Ops, {d} bytes memeory are leaked in total\n", .{ leak_count });
    }
    var app = try zg.Application.init(safe.allocator(), init.io);
    defer app.deinit();
    try app.run();
}
