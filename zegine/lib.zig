const std = @import("std");

pub fn print_hello() void {
    std.debug.print("Hello Zig\n", .{});
}

pub const Window = @import("window.zig").Window;
pub const Application = @import("application.zig").Application;

test {
    _ = Window;
    _ = Application;
}
