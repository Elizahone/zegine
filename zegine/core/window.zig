//! Window implementation which is platform agnostic.
//! A valid abstraction implementes these member method
//!     - getSize: fn () struct {u32, u32}
//!     - shouldClose() fn () bool

const std = @import("std");
const builtin = @import("builtin");

pub const Error = error {
    WindowInitFailed,
    WindowCreateFailed,
};

/// you are not allowed to use any member variable inside the struct,
/// because they are all about platform.
pub const Window = switch (builtin.os.tag) {
    // TODO: add a compile option to decide to use wayland or x11
    .linux => @import("../platform/linux.zig").Window,
    else => @compileError("unsupported platform"),
};

