const std = @import("std");
const Translator = @import("translate_c").Translator;
const Backend = @import("zegine/renderer/types.zig").Backend;

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const translate_c = b.dependency("translate_c", .{});

    const backend = b.option(Backend, "backend", "Renderer Backend") orelse .opengl;
    const renderer_options = b.addOptions();
    renderer_options.addOption(Backend, "backend", backend);

    var c_header_content: std.ArrayList(u8) = .empty;



    const zegine = b.createModule(.{
        .root_source_file = b.path("zegine/zegine.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    zegine.addOptions("renderer_options", renderer_options);
    const c_header = b.addWriteFile("c.h", c_header_content.items);
    const t: Translator = .init(translate_c, .{
        .c_source_file = c_header.getDirectory().path(b, "c.h"),
        .target = target,
        .optimize = optimize,
    });
    zegine.addImport("c", t.mod);

    switch (backend) {
        .opengl => {
            try c_header_content.appendSlice(b.allocator, "#include<glad/glad.h>\n#include<GLFW/glfw3.h>\n");
            zegine.addCSourceFile(.{ .file = b.path("thirdparty/glad/src/glad.c") });
            t.addIncludePath(b.path("thirdparty/glad/include"));
            zegine.addIncludePath(b.path("thirdparty/glad/include"));
            zegine.linkSystemLibrary("glfw", .{});
            zegine.linkSystemLibrary("GL", .{});
        },
        .vulkan => {
            zegine.linkSystemLibrary("vulkan", .{});
        },
        .directX => {
            return error.UnsupportedBackend;
        },
    }

    _ = c_header.add("c.h", c_header_content.items);


    const sandbox = b.addExecutable(.{
        .name = "sandbox",
        .root_module = b.createModule(.{
            .root_source_file = b.path("sandbox/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "zegine", .module = zegine },
            },
        }),
    });

    b.installArtifact(sandbox);
    const run_step = b.step("run", "run the sandbox");
    const run_sandbox = b.addRunArtifact(sandbox);
    run_sandbox.step.dependOn(b.getInstallStep());
    run_sandbox.addPassthruArgs();
    run_step.dependOn(&run_sandbox.step);
}

