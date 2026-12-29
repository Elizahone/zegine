//! linux platform implementation
const std = @import("std");
const c = @import("c");
const EventSystem = @import("../core/event.zig");

/// Linux window abstraction, it uses glfw as backend now.
pub const Window = struct {
    width: i32 = 0,
    height: i32 = 0,
    inner_window: ?*c.GLFWwindow = null,

    pub const Options = struct {
        width: i32 = 800,
        height: i32 = 600,
    };
    pub fn init() !void {
        if ( c.glfwInit() != c.GLFW_TRUE) {
            @branchHint(.unlikely);
            return error.WindowInitFailed;
        }
    }
    pub fn deinit() void {
        c.glfwTerminate();
    }

    /// the caller own the window
    pub fn create(allocator: std.mem.Allocator, options: Options) !*Window {
        var self = try allocator.create(Window);
        errdefer allocator.destroy(self);
        self.width = options.width;
        self.height = options.height;
        self.inner_window = c.glfwCreateWindow(options.width, options.height, "Hello", null, null)
            orelse return error.WindowCreateFailed;
        c.glfwMakeContextCurrent(self.inner_window);
        c.glfwSetWindowUserPointer(self.inner_window, self);
        _ = c.glfwSetKeyCallback(self.inner_window, key_callback);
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

fn key_callback(window: ?*c.GLFWwindow, key: c_int, scancode: c_int, action: c_int, mods: c_int) callconv(.c) void {
    _ = window;
    _ = scancode;
    _ = action;
    _ = mods;
    if (key == c.GLFW_KEY_ESCAPE) {
        std.debug.print("ESC pressed\n", .{});
        const event = EventSystem.Event{ .app_quit = {} };
        EventSystem.EventBus.getInstance().publishEvent(event);
    }
}
