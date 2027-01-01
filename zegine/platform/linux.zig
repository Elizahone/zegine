//! linux platform implementation
const std = @import("std");
const c = @import("c");
const EventSystem = @import("../core/event.zig");
const WindowError = @import("../core/window.zig").Error;
const Keycode = @import("../core/input.zig").Keycode;
const MouseButton = @import("../core/input.zig").MouseButton;
const log = std.log.scoped(.window);
const renderer_options = @import("renderer_options");




/// Linux window abstraction, it uses glfw as backend now.
pub const Window = struct {
    options: Options,
    inner_window: *c.GLFWwindow,

    pub const NativeHandle = blk: switch (renderer_options.backend) {
        .opengl => break :blk struct { handle: *c.GLFWwindow },
        .vulkan => unreachable,
        .directX => unreachable,
    };
    pub const Options = struct {
        width: u32,
        height: u32,
        title: [:0]const u8,
        VSync: bool,
        pub const default = Options{ .width = 800, .height = 600, .title = "Zegine Engine", .VSync = false };
    };
    pub fn init() WindowError!void {
        if ( c.glfwInit() != c.GLFW_TRUE) {
            @branchHint(.unlikely);
            return WindowError.WindowInitFailed;
        }
    }

    /// harmless if WindowSystem isn't initialized
    pub fn deinit() void {
        c.glfwTerminate();
    }

    pub fn create(allocator: std.mem.Allocator, options: Options) WindowError!*Window {
        c.glfwWindowHint(c.GLFW_OPENGL_PROFILE, c.GLFW_OPENGL_CORE_PROFILE);
        c.glfwWindowHint(c.GLFW_CONTEXT_VERSION_MAJOR, 3);
        c.glfwWindowHint(c.GLFW_CONTEXT_VERSION_MINOR, 3);
        const glfw_window = c.glfwCreateWindow(@intCast(options.width), @intCast(options.height),
            options.title, null, null) orelse return WindowError.WindowCreateFailed;
        errdefer c.glfwDestroyWindow(glfw_window);

        if (options.VSync) {
            c.glfwSwapInterval(1);
        } else {
            c.glfwSwapInterval(0);
        }

        const self: *Window = allocator.create(Window) catch return WindowError.WindowCreateFailed;
        self.options = options;
        self.inner_window = glfw_window;

        _ = c.glfwSetKeyCallback(glfw_window, keyCallback);
        _ = c.glfwSetWindowSizeCallback(glfw_window, windowSizeCallback);
        _ = c.glfwSetWindowCloseCallback(glfw_window, windowCloseCallback);
        _ = c.glfwSetWindowFocusCallback(glfw_window, windowFocusCallback);
        _ = c.glfwSetMouseButtonCallback(glfw_window, mousebuttonCallback);
        _ = c.glfwSetCursorPosCallback(glfw_window, cursorposCallback);
        _ = c.glfwSetScrollCallback(glfw_window, scrollCallback);

        return self;
    }
    pub fn destroy(self: *Window, allocator: std.mem.Allocator) void {
        c.glfwDestroyWindow(self.inner_window);
        allocator.destroy(self);
    }

    pub fn shouldClose(self: Window) bool {
        return c.glfwWindowShouldClose(self.inner_window) == 1;
    }

    pub fn pollEvent(self: Window) void {
        _ = self;
        c.glfwPollEvents();
    }

    pub fn getNativeHandle(self: Window) NativeHandle {
        return .{ .handle = self.inner_window };
    }

};


fn keyCallback(window: ?*c.GLFWwindow, key: c_int, scancode: c_int, action: c_int, mods: c_int) callconv(.c) void {
    _ = window;
    _ = scancode;
    _ = mods;
    const _key: Keycode = @enumFromInt(key);

    if (action == c.GLFW_PRESS) {
        EventSystem.EventBus.publishEvent(.key_pressed(_key)) catch |err| {
            log.err("error name: {t} occured!", .{ err });
        };
    } else if (action == c.GLFW_RELEASE) {
        EventSystem.EventBus.publishEvent(.key_released(_key)) catch |err| {
            log.err("error name: {t} occured!", .{ err });
        };
    } else {
        EventSystem.EventBus.publishEvent(.key_hold(_key)) catch |err| {
            log.err("error name: {t} occured!", .{ err });
        };
    }
}

fn windowSizeCallback(window: ?*c.GLFWwindow, width: c_int, height: c_int) callconv(.c) void {
    _ = window;
    EventSystem.EventBus.publishEvent(.window_resize(@intCast(width), @intCast(height))) catch |err| {
        log.err("error name: {t} occured!", .{ err });
    };
}

fn windowCloseCallback(window: ?*c.GLFWwindow) callconv(.c) void {
    _ = window;
    EventSystem.EventBus.publishEvent(.window_close()) catch |err| {
        log.err("error name: {t} occured!", .{ err });
    };
}

fn windowFocusCallback(window: ?*c.GLFWwindow, focused: c_int) callconv(.c) void {
    _ = window;
    // TODO: add a `windowID` to deal with the case with more than one window.
    if (focused == c.GLFW_TRUE) {
        EventSystem.EventBus.publishEvent(.window_focused()) catch |err| {
            log.err("error name: {t} occured!", .{ err });
        };
    } else {
        EventSystem.EventBus.publishEvent(.window_lostfocus()) catch |err| {
            log.err("error name: {t} occured!", .{ err });
        };
    }
}

fn mousebuttonCallback(window: ?*c.GLFWwindow, button: c_int, action: c_int, mods: c_int) callconv(.c) void {
    _ = window;
    _ = mods;
    const _button: MouseButton = @enumFromInt(button);
    if (action == c.GLFW_PRESS) {
        EventSystem.EventBus.publishEvent(.mousebutton_pressed(_button)) catch |err| {
            log.err("error name: {t} occured!", .{ err });
        };
    } else {
        EventSystem.EventBus.publishEvent(.mousebutton_released(_button)) catch |err| {
            log.err("error name: {t} occured!", .{ err });
        };
    }
}

fn cursorposCallback(window: ?*c.GLFWwindow, xpos: f64, ypos: f64) callconv(.c) void {
    _ = window;
    EventSystem.EventBus.publishEvent(.mouse_moved(@floatCast(xpos), @floatCast(ypos))) catch |err| {
        log.err("error name: {t} occured!", .{ err });
    };
}

fn scrollCallback(window: ?*c.GLFWwindow, xoffset: f64, yoffset: f64) callconv(.c) void {
    _ = window;
    EventSystem.EventBus.publishEvent(.mouse_scrolled(@floatCast(xoffset), @floatCast(yoffset))) catch |err| {
        log.err("error name: {t} occured!", .{ err });
    };
}
