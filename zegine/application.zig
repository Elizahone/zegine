const std = @import("std");
const Window = @import("window.zig").Window;

/// Application owns the platform-independent window.
pub const Application = struct {
    window: *Window,

    pub fn init() !Application {
        return .{ .window = try Window.init(.{}) };
    }

    pub fn deinit(self: *Application) void {
        self.window.deinit();
    }

    pub fn run(self: *Application) !void {
        try self.window.run();
    }
};
