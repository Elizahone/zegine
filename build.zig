const std = @import("std");
const Scanner = @import("wayland").Scanner;
const Translator = @import("translate_c").Translator;

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const scanner = Scanner.create(b, .{});
    const translate_c = b.dependency("translate_c", .{});
    const t: Translator = .init(translate_c, .{
        .c_source_file = b.path("zegine/c.h"),
        .target = target,
        .optimize = optimize,
    });

    const wayland = b.createModule(.{
        .root_source_file = scanner.result,
    });
    scanner.addSystemProtocol("stable/xdg-shell/xdg-shell.xml");

    const zegine = b.createModule(.{
        .root_source_file = b.path("zegine/zegine.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    zegine.addImport("wayland", wayland);
    zegine.addImport("c", t.mod);
    zegine.linkSystemLibrary("wayland-client", .{});
    zegine.linkSystemLibrary("glfw", .{});

    scanner.generate("wl_compositor", 5);
    scanner.generate("wl_shm", 1);
    scanner.generate("wl_seat", 4);
    scanner.generate("xdg_wm_base", 1);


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
