/// Event subsystem
/// refer to `https://docs.vulkan.org/tutorial/latest/Building_a_Simple_Engine/Engine_Architecture/06_event_systems.html`

const std = @import("std");

const log = std.log.scoped(.event_system);


pub const Type = enum(u8) {
    none = 0,

    window_close,
    window_resize,

    app_quit,

    key_pressed,
    key_released,

    mouse_moved,
    mousebutton_pressed,
    mousebutton_released,
    mouse_scrolled,
};

pub const Event = union(Type) {
    none:                   void,
    window_close:           void,
    window_resize:          struct { width: u32, height: u32 },

    app_quit:               void,

    key_pressed:            struct { keycode: u32, repeat: bool },
    key_released:           struct { keycode: u32 },

    mouse_moved:            struct { x: f32, y: f32 },
    mousebutton_pressed:    struct { button: u32 },
    mousebutton_released:   struct { button: u32 },
    mouse_scrolled:         struct { x_offset: f32, y_offset: f32 },

};


pub const Listener = struct {
    context: ?*anyopaque,
    onEvent: *const fn(event: Event, ctx: ?*anyopaque) bool,
};

var instance: ?EventBus = null;
// TODO: now it is a immediate mode, make it a queued mode in the future.
pub const EventBus = struct {
    listeners: std.ArrayList(Listener),
    allocator: std.mem.Allocator,

    pub fn tick(self: EventBus, delta_time: f32) void {
        _ = self;
        _ = delta_time;
        process();
    }

    pub fn init(allocator: std.mem.Allocator) void {
        instance = .{
            .listeners = .empty,
            .allocator = allocator,
        };
    }

    pub fn deinit() void {
        instance.?.listeners.deinit(instance.?.allocator);
    }
    pub inline fn getInstance() *EventBus {
        return &(instance.?);
    }


    // for listeners
    pub fn addListener(self: *EventBus, listener: Listener) !void {
        try self.listeners.append(self.allocator, listener);
    }

    // for senders
    pub fn publishEvent(self: EventBus, event: Event) void {
        for (self.listeners.items) |listener| {
            _ = listener.onEvent(event, listener.context);
        }
    }
    fn process() void {}
};

test "event handle without context"{
    var bus = EventBus.init(std.testing.allocator);
    defer bus.deinit();
    // listener
    const listener = Listener{
        .context = null,
        .onEvent = struct {
            pub fn handler(event: Event, _: ?*anyopaque) bool {
                std.debug.print("hello\n{any}\n", .{ event });
                return true;
            }
        }.handler,
    };
    try bus.addListener(listener);

    const event1: Event = .{ .none = {} };
    const event2: Event = .{ .window_close = {} };
    const event3: Event = .{ .window_resize = .{ .width = 1, .height = 2 } };
    const event4: Event = .{ .app_quit = {} };
    const event5: Event = .{ .key_pressed = .{ .keycode = 32, .repeat = false } };
    const event6: Event = .{ .key_released = .{ .keycode = 23 } };
    const event7: Event = .{ .mouse_moved = .{ .x = 32.1, .y = 32.1 } };
    const event8: Event = .{ .mousebutton_released = .{ .button = 23 } };
    const event9: Event = .{ .mousebutton_pressed = .{ .button = 23 } };
    const event10: Event = .{ .mouse_scrolled = .{ .x_offset = 23, .y_offset = -12.2 } };
    bus.publishEvent(event1);
    bus.publishEvent(event2);
    bus.publishEvent(event3);
    bus.publishEvent(event4);
    bus.publishEvent(event5);
    bus.publishEvent(event6);
    bus.publishEvent(event7);
    bus.publishEvent(event8);
    bus.publishEvent(event9);
    bus.publishEvent(event10);
}

test "event handle with context" {

    var bus = EventBus.init(std.testing.allocator);
    defer bus.deinit();

    const Counter = struct {
        counter: i32,
        const Self = @This();
        pub fn onEvent(event: Event, ctx: ?*anyopaque) bool {
            if (event == .none) {
                std.debug.print("none\n", .{});
            }
            const c:*Self = @alignCast( @ptrCast(ctx) );
            c.counter += 1;
            return true;
        }
    };
    var counter: Counter = .{ .counter = 0 };

    // listener
    const listener = Listener{
        .context = &counter,
        .onEvent = Counter.onEvent,
    };
    try bus.addListener(listener);

    const event1: Event = .{ .none = {} };
    const event2: Event = .{ .window_close = {} };
    const event3: Event = .{ .window_resize = .{ .width = 1, .height = 2 } };
    const event4: Event = .{ .app_quit = {} };
    const event5: Event = .{ .key_pressed = .{ .keycode = 32, .repeat = false } };
    const event6: Event = .{ .key_released = .{ .keycode = 23 } };
    const event7: Event = .{ .mouse_moved = .{ .x = 32.1, .y = 32.1 } };
    const event8: Event = .{ .mousebutton_released = .{ .button = 23 } };
    const event9: Event = .{ .mousebutton_pressed = .{ .button = 23 } };
    const event10: Event = .{ .mouse_scrolled = .{ .x_offset = 23, .y_offset = -12.2 } };
    bus.publishEvent(event1);
    bus.publishEvent(event2);
    bus.publishEvent(event3);
    bus.publishEvent(event4);
    bus.publishEvent(event5);
    bus.publishEvent(event6);
    bus.publishEvent(event7);
    bus.publishEvent(event8);
    bus.publishEvent(event9);
    bus.publishEvent(event10);

    try std.testing.expectEqual(10, counter.counter);

}
