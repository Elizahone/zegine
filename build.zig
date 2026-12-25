const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const zegine = b.createModule(.{
        .root_source_file = b.path("zegine/lib.zig"),
        .target = target,
        .optimize = optimize,
    });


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
