const std = @import("std");
const Window = @import("window.zig").Window;

/// Application owns the platform-independent window.
const Application = @This();


window: *Window,
is_running: bool,
is_suspended: bool,
allocator: std.mem.Allocator,

pub fn init(allocator: std.mem.Allocator) !Application {
    try Window.init();
    return .{
        .allocator = allocator,
        .window = try Window.create(allocator, .{}),
        .is_running = true,
        .is_suspended = false,
    };
}

pub fn deinit(self: *Application) void {
    self.window.destroy();
    Window.deinit();
}

pub fn run(self: *Application) !void {
    while ( self.is_running ) {
        if ( self.is_suspended ) continue;
        if (self.window.shouldClose()) break;

        self.window.update(0);
        // do rendering thing.
    }
}
