//! linux platform implementation
const std = @import("std");
const c = @import("c");

/// Linux window abstraction, it uses glfw as backend now.
pub const Window = struct {
    width: i32,
    height: i32,
    inner_window: ?*c.GLFWwindow,

    pub const Options = struct {
        width: i32 = 800,
        height: i32 = 600,
    };
    pub fn init() !void {
        if ( c.glfwInit() != c.GLFW_TRUE) {
            return error.WindowInitFailed;
        }
    }
    pub fn deinit() void {
        c.glfwTerminate();
    }

    pub fn create(allocator: std.mem.Allocator, options: Options) !*Window {
        var self = try allocator.create(Window);
        self.inner_window = c.glfwCreateWindow(options.width, options.height, "Hello", null, null)
            orelse return error.WindowCreateFailed;
        c.glfwMakeContextCurrent(self.inner_window);
        return self;
    }
    pub fn destroy(self: Window) void {
        c.glfwDestroyWindow(self.inner_window);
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
