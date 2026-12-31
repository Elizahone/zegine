/// renderer interface

const std = @import("std");
const options = @import("renderer_options");
const Backend = @import("types.zig");

pub const Renderer = blk: switch(options.backend) {
    .opengl => break :blk @import("opengl/opengl.zig"),
    .vulkan => unreachable,
    .directX => unreachable,
};
