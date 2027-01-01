const std = @import("std");
const Window = @import("window.zig").Window;
const EventSystem = @import("event.zig");
const log = std.log.scoped(.app);
const Clock = @import("clock.zig");
const Renderer = @import("../renderer/renderer.zig").Renderer;

/// Application owns the platform-independent window.
const Application = @This();


window: *Window,
renderer: Renderer,
clock: Clock,
is_running: bool,
is_suspended: bool,
allocator: std.mem.Allocator,
io: std.Io,

pub fn init(allocator: std.mem.Allocator, io: std.Io) !Application {
    EventSystem.EventBus.init(allocator);
    errdefer EventSystem.EventBus.deinit();

    try Window.init();
    errdefer Window.deinit();
    const window = try Window.create(allocator, .default);

    const renderer = Renderer.init(window);

    return .{
        .allocator = allocator,
        .window = window,
        .clock = .init(io),
        .is_running = true,
        .is_suspended = false,
        .io = io,
        .renderer = renderer,
    };
}

pub fn deinit(self: *Application) void {
    self.renderer.deinit();
    self.window.destroy(self.allocator);
    self.clock.deinit(self.io);
    Window.deinit();
    EventSystem.EventBus.deinit();
}

pub fn run(self: *Application) !void {

    const app_listener :EventSystem.Listener = .{
        .context = self,
        .onEvent = Application.onEvent,
    };
    try EventSystem.EventBus.addListener(app_listener);
    var last_time: f32 = self.clock.toSecond();

    while ( self.is_running ) {
        @branchHint(.likely);
        if ( !self.is_suspended ) {
            @branchHint(.likely);

            const current_time: f32 = self.clock.toSecond();
            const delta_time: f32 = (current_time - last_time);

            // logical tick
            if (self.window.shouldClose()) break;
            self.clock.tick(self.io);
            EventSystem.EventBus.tick(delta_time);


            // render tick
            self.window.pollEvent();
            self.renderer.beginFrame();
            self.renderer.endFrame();

            last_time = current_time;
        }
    }
}

fn onEvent(event: EventSystem.Event, ctx: ?*anyopaque) bool {
    var self: *Application = @alignCast(  @ptrCast(ctx) );
    switch (event.payload) {
        .app_quit => {
            self.is_running = false;
            std.debug.print("receive a app_quit event\n", .{});
        },
        .key_pressed => |key|{
            log.info("key {t} is pressed", .{key.keycode});
        },
        .key_released => |key| {
            log.info("key {t} is released", .{key.keycode});
        },
        .key_hold => |key| {
            log.info("key {t} is holding", .{key.keycode});
        },
        else => {
            std.debug.print("{any}: \n", .{ event.payload });
        },
    }
    return true;
}
