const std = @import("std");
const Translator = @import("translate_c").Translator;
const Backend = @import("zegine/renderer/types.zig").Backend;

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const translate_c = b.dependency("translate_c", .{});

    const c_h = b.addWriteFile("c.h", "#include<GLFW/glfw3.h>");
    const t: Translator = .init(translate_c, .{
        .c_source_file = c_h.getDirectory().path(b, "c.h"),
        .target = target,
        .optimize = optimize,
    });

    const backend = b.option(Backend, "backend", "Renderer Backend") orelse .opengl;
    const renderer_options = b.addOptions();
    renderer_options.addOption(Backend, "backend", backend);

    const zegine = b.createModule(.{
        .root_source_file = b.path("zegine/zegine.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    zegine.addOptions("renderer_options", renderer_options);
    zegine.addImport("c", t.mod);

    switch (backend) {
        .opengl => {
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

