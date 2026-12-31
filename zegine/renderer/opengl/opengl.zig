
const std = @import("std");
const c = @import("c");

pub fn render() void {
    std.debug.print("opengl\n", .{});
}

pub fn beginFrame() void {
    c.glClearColor(1.0, 0, 0, 1.0);
    c.glClear(c.GL_COLOR_BUFFER_BIT);
}

pub fn endFrame() void {}

