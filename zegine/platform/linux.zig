//! linux platform implementation
const std = @import("std");
const c = @import("c");
const EventSystem = @import("../core/event.zig");
const WindowError = @import("../core/window.zig").Error;
const Keycode = @import("../core/input.zig").Keycode;
const log = std.log.scoped(.window);

/// Linux window abstraction, it uses glfw as backend now.
pub const Window = struct {
    options: Options,
    inner_window: ?*c.GLFWwindow = null,

    pub const Options = struct {
        width: u32,
        height: u32,
        title: [:0]const u8,
        pub const default = Options{ .width = 800, .height = 600, .title = "Zegine Engine" };
    };
    pub fn init() WindowError!void {
        if ( c.glfwInit() != c.GLFW_TRUE) {
            @branchHint(.unlikely);
            return WindowError.WindowInitFailed;
        }
    }
    pub fn deinit() void {
        c.glfwTerminate();
    }

    pub fn create(allocator: std.mem.Allocator, options: Options) WindowError!*Window {
        const glfw_window = c.glfwCreateWindow(@intCast(options.width), @intCast(options.height),
            options.title, null, null) orelse return WindowError.WindowCreateFailed;
        errdefer c.glfwDestroyWindow(glfw_window);
        c.glfwMakeContextCurrent(glfw_window);
        const self: *Window = allocator.create(Window) catch return WindowError.WindowCreateFailed;
        self.options = options;
        self.inner_window = glfw_window;
        _ = c.glfwSetKeyCallback(glfw_window, keyCallback);
        return self;
    }
    pub fn destroy(self: *Window, allocator: std.mem.Allocator) void {
        c.glfwDestroyWindow(self.inner_window);
        allocator.destroy(self);
    }

    pub fn shouldClose(self: Window) bool {
        return c.glfwWindowShouldClose(self.inner_window) == 1;
    }
    pub fn update(self: Window, delta_time: f32) void {
        _ = delta_time;
        c.glfwPollEvents();
        c.glfwSwapBuffers(self.inner_window);
    }
};


fn keyCallback(window: ?*c.GLFWwindow, key: c_int, scancode: c_int, action: c_int, mods: c_int) callconv(.c) void {
    _ = window;
    _ = scancode;
    _ = mods;
    const _key: Keycode = @enumFromInt(key);
    switch (_key) {
        .escape => {
            const event: EventSystem.Event = .app_quit();
            EventSystem.EventBus.publishEvent(event);
        },
        else => {
            if (action == c.GLFW_PRESS) {
                const event: EventSystem.Event = .key_pressed(_key, false);
                EventSystem.EventBus.publishEvent(event);
            } else {
                const event: EventSystem.Event = .key_released(_key);
                EventSystem.EventBus.publishEvent(event);
            }
        },
    }
}
