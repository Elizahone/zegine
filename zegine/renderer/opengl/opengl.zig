///! OpenGL Renderer Implementation, coupled with glfw, may be replaced in the future

const std = @import("std");
const c = @import("c");
const log = std.log.scoped(.Renderer);

const Window = @import("../../core/window.zig").Window;

const Self = @This();

window: Window.NativeHandle,

pub fn init(window: *const Window) Self {
    const native_handle = window.getNativeHandle();
        c.glfwMakeContextCurrent(native_handle.handle);
    if ( c.gladLoadGLLoader(@ptrCast(&c.glfwGetProcAddress)) == 0 ) {
        // TODO
    }
    log.info("loaded GL version: {}.{}", .{ c.GLVersion.major, c.GLVersion.minor });
    return .{
        .window = native_handle,
    };
}

pub fn deinit(self: Self) void {
    _ = self;
}

pub fn beginFrame(self: Self) void {
    _ = self;
    c.glClearColor(1.0, 0, 0, 1.0);
    c.glClear(c.GL_COLOR_BUFFER_BIT);
}

pub fn endFrame(self: Self) void {
    c.glfwSwapBuffers(self.window.handle);
}

