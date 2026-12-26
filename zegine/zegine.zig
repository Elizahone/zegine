const std = @import("std");

pub fn print_hello() void {
    std.debug.print("Hello Zig\n", .{});
}

pub const Window = @import("core/window.zig").Window;
pub const Application = @import("core/application.zig");

test {
    _ = Window;
    _ = Application;
}
