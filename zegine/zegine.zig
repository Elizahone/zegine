const std = @import("std");

pub fn print_hello() void {
    std.debug.print("Hello Zig\n", .{});
}

pub const Window = @import("core/window.zig").Window;
pub const Application = @import("core/application.zig");
pub const Clock = @import("core/clock.zig");
pub const Renderer = @import("renderer/renderer.zig");

test {
    _ = Window;
    _ = Application;
    _ = Clock;
    _ = Renderer;
}
