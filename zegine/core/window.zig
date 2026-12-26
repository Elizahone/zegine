//! Window implementation which is platform agnostic.
//! A valid abstraction implementes these member method
//!     - getSize: fn () struct {i32, i32}
//!     - getSize: fn () struct {i32, i32}
//!     - shouldClose() fn () bool

const std = @import("std");
const builtin = @import("builtin");

pub const Window = switch (builtin.os.tag) {
    // TODO: add a compile option to decide to use wayland or x11
    .linux => @import("../platform/linux_wayland.zig").Window,
    else => @compileError("unsupported platform"),
};

