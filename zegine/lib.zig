const std = @import("std");

pub fn print_hello() void {
    std.debug.print("Hello Zig\n", .{});
}
