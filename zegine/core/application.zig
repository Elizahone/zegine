const std = @import("std");
const Window = @import("window.zig").Window;

/// Application owns the platform-independent window.
const Application = @This();


window: *Window,
is_running: bool,
is_suspended: bool,

pub fn init() !Application {
    return .{
        .window = try Window.init(.{}),
        .is_running = true,
        .is_suspended = false,
    };
}

pub fn deinit(self: *Application) void {
    self.window.deinit();
}

pub fn run(self: *Application) !void {
    while ( self.is_running ) {
        if ( self.is_suspended ) continue;
        if (self.window.closed) break;

        self.window.update(0);
        // do rendering thing.
    }
}
