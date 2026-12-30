/// renderer interface

const std = @import("std");
const options = @import("renderer_options");
const Backend = @import("types.zig");

pub fn render() void {
    if (options.backend == .opengl) std.debug.print("opengl", .{});
}
