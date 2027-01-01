/// Event subsystem
/// refer to `https://docs.vulkan.org/tutorial/latest/Building_a_Simple_Engine/Engine_Architecture/06_event_systems.html`

const std = @import("std");
const Keycode = @import("input.zig").Keycode;
const MouseButton = @import("input.zig").MouseButton;

const log = std.log.scoped(.event_system);


pub const Type = enum(u8) {
    none = 0,

    window_close,
    window_resize,
    window_focused,
    window_lostfocus,

    app_quit,

    key_pressed,
    key_released,
    key_hold,

    mouse_moved,
    mousebutton_pressed,
    mousebutton_released,
    mouse_scrolled,
};

pub const Event = struct {
    payload: Payload,
    hanlded: bool = false,

    const Payload = union(Type) {
        none:                   void,
        window_close:           void,
        window_resize:          struct { width: u32, height: u32 },
        window_focused:         void,
        window_lostfocus:       void,

        app_quit:               void,

        key_pressed:            struct { keycode: Keycode },
        key_released:           struct { keycode: Keycode },
        key_hold:               struct { keycode: Keycode },

        mouse_moved:            struct { x: f32, y: f32 },
        mousebutton_pressed:    struct { button: MouseButton },
        mousebutton_released:   struct { button: MouseButton },
        mouse_scrolled:         struct { x_offset: f32, y_offset: f32 },

    };

    inline fn init(payload: Payload) Event {
        return .{ .payload = payload };
    }

    pub fn none() Event {
        return .init(.{ .none = {} } );
    }

    pub fn window_close() Event {
        return .init(.{ .window_close = {} } );
    }

    pub fn window_resize(width: u32, height: u32) Event {
        return .init(.{ .window_resize = .{ .width = width, .height = height } } );
    }

    pub fn window_focused() Event {
        return .init(.{ .window_focused = {} } );
    }

    pub fn window_lostfocus() Event {
        return .init(.{ .window_lostfocus = {} } );
    }

    pub fn app_quit() Event {
        return .init(.{ .app_quit = {} } );
    }

    pub fn key_pressed(keycode: Keycode) Event {
        return .init(.{ .key_pressed = .{ .keycode = keycode } } );
    }

    pub fn key_released(keycode: Keycode) Event {
        return .init(.{ .key_released = .{ .keycode = keycode } } );
    }

    pub fn key_hold(keycode: Keycode) Event {
        return .init(.{ .key_hold = .{ .keycode = keycode } } );
    }

    pub fn mouse_moved(x: f32, y: f32) Event {
        return .init(.{ .mouse_moved = .{ .x = x, .y = y } } );
    }

    pub fn mousebutton_pressed(button: MouseButton) Event {
        return .init(.{ .mousebutton_pressed = .{ .button = button } } );
    }

    pub fn mousebutton_released(button: MouseButton) Event {
        return .init(.{ .mousebutton_released = .{ .button = button } } );
    }

    pub fn mouse_scrolled(x_offset: f32, y_offset: f32) Event {
        return .init(.{ .mouse_scrolled = .{ .x_offset = x_offset, .y_offset = y_offset } } );
    }

    pub fn cloneOwned(self: Event, allocator: std.mem.Allocator) !*Event {
        const cloned = try allocator.create(Event);
        cloned.* = self;
        return cloned;
    }
};

pub const Listener = struct {
    context: ?*anyopaque,
    onEvent: *const fn(event: Event, ctx: ?*anyopaque) bool,
    pub fn cloneOwned(self: Listener, allocator: std.mem.Allocator) !*Listener {
        const cloned = try allocator.create(Listener);
        cloned.* = self;
        return cloned;
    }
};


// TODO: now it is a immediate mode, make it a queued mode in the future.
pub const EventBus = struct {
    listeners: std.ArrayList(*Listener),
    allocator: std.mem.Allocator,

    var instance: ?EventBus = null;

    pub fn tick(delta_time: f32) void {
        _ = delta_time;
        process();
    }

    pub fn init(allocator: std.mem.Allocator) void {
        if (instance != null) return;
        instance = .{
            .listeners = .empty,
            .allocator = allocator,
        };
    }

    /// harmless if EventBus isn't initialized
    pub fn deinit() void {
        const self = if (instance) |*instance_| instance_ else return;
        for (self.listeners.items) |listener| {
            self.allocator.destroy(listener);
        }
        self.listeners.deinit(self.allocator);
    }

    // for listeners
    pub fn addListener(listener: Listener) !void {
        const self = if (instance) |*instance_| instance_ else return error.EventBusUninitialized;
        const _listener = try listener.cloneOwned(self.allocator);
        errdefer self.allocator.destroy(_listener);
        try self.listeners.append(self.allocator, _listener);
    }

    // for senders
    pub fn publishEvent(event: Event) !void {
        const self = if (instance) |*instance_| instance_ else return error.EventBusUninitialized;
        for (self.listeners.items) |listener| {
            _ = listener.onEvent(event, listener.context);
        }
    }
    fn process() void {}
};

test "event handle without context"{
    EventBus.init(std.testing.allocator);
    defer EventBus.deinit();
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
    try EventBus.addListener(listener);

    const event1: Event = .none();
    const event2: Event = .window_close();
    const event3: Event = .window_resize(32, 21);
    const event4: Event = .app_quit();
    const event5: Event = .key_pressed(Keycode.space);
    const event6: Event = .key_released(Keycode.f11);
    const event7: Event = .mouse_moved(21.1, 23.1);
    const event8: Event = .mousebutton_released(MouseButton.button_1);
    const event9: Event = .mousebutton_pressed(MouseButton.button_2);
    const event10: Event = .mouse_scrolled(2.1, 2.1);
    const event11: Event = .key_hold(.f10);
    const event12: Event = .window_focused();
    const event13: Event = .window_lostfocus();
    EventBus.publishEvent(event1);
    EventBus.publishEvent(event2);
    EventBus.publishEvent(event3);
    EventBus.publishEvent(event4);
    EventBus.publishEvent(event5);
    EventBus.publishEvent(event6);
    EventBus.publishEvent(event7);
    EventBus.publishEvent(event8);
    EventBus.publishEvent(event9);
    EventBus.publishEvent(event10);
    EventBus.publishEvent(event11);
    EventBus.publishEvent(event12);
    EventBus.publishEvent(event13);
}

test "event handle with context" {

    EventBus.init(std.testing.allocator);
    defer EventBus.deinit();

    const Counter = struct {
        counter: i32,
        const Self = @This();
        pub fn onEvent(event: Event, ctx: ?*anyopaque) bool {
            if (event.payload == .none) {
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
    try EventBus.addListener(listener);

    const event1: Event = .none();
    const event2: Event = .window_close();
    const event3: Event = .window_resize(32, 21);
    const event4: Event = .app_quit();
    const event5: Event = .key_pressed(Keycode.space);
    const event6: Event = .key_released(Keycode.f11);
    const event7: Event = .mouse_moved(21.1, 23.1);
    const event8: Event = .mousebutton_released(MouseButton.button_1);
    const event9: Event = .mousebutton_pressed(MouseButton.button_2);
    const event10: Event = .mouse_scrolled(2.1, 2.1);
    const event11: Event = .key_hold(.f10);
    const event12: Event = .window_focused();
    const event13: Event = .window_lostfocus();
    EventBus.publishEvent(event1);
    EventBus.publishEvent(event2);
    EventBus.publishEvent(event3);
    EventBus.publishEvent(event4);
    EventBus.publishEvent(event5);
    EventBus.publishEvent(event6);
    EventBus.publishEvent(event7);
    EventBus.publishEvent(event8);
    EventBus.publishEvent(event9);
    EventBus.publishEvent(event10);
    EventBus.publishEvent(event11);
    EventBus.publishEvent(event12);
    EventBus.publishEvent(event13);

    try std.testing.expectEqual(13, counter.counter);

}
