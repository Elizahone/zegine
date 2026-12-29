const std = @import("std");
const Window = @import("window.zig").Window;
const EventSystem = @import("event.zig");

/// Application owns the platform-independent window.
const Application = @This();


window: *Window,
event_bus: *EventSystem.EventBus,
is_running: bool,
is_suspended: bool,
allocator: std.mem.Allocator,

pub fn init(allocator: std.mem.Allocator) !Application {
    EventSystem.EventBus.init(allocator);
    errdefer EventSystem.EventBus.deinit();
    try Window.init();
    errdefer Window.deinit();
    return .{
        .allocator = allocator,
        .window = try Window.create(allocator, .{}),
        .event_bus = EventSystem.EventBus.getInstance(),
        .is_running = true,
        .is_suspended = false,
    };
}

pub fn deinit(self: *Application) void {
    self.window.destroy(self.allocator);
    Window.deinit();
    EventSystem.EventBus.deinit();
}

pub fn run(self: *Application) !void {

    const app_listener :EventSystem.Listener = .{
        .context = self,
        .onEvent = Application.onEvent,
    };
    try self.event_bus.addListener(app_listener);

    while ( self.is_running ) {
        @branchHint(.likely);
        if ( self.is_suspended ) continue;
        self.event_bus.tick(0);
        if (self.window.shouldClose()) break;

        self.window.update(0);
        // do rendering thing.
    }
}

fn onEvent(event: EventSystem.Event, ctx: ?*anyopaque) bool {
    var self: *Application = @alignCast(  @ptrCast(ctx) );
    if (event == .app_quit) {
        self.is_running = false;
        std.debug.print("receive a app_quit event\n", .{});
    }
    return true;
}
