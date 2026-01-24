const std = @import("std");
const rlz = @import("raylib_zig");

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    
    const raylib_dep = b.dependency("raylib_zig", .{
        .target = target,
        .optimize = optimize,
    });

    const raylib = raylib_dep.module("raylib");
    const raylib_artifact = raylib_dep.artifact("raylib");

    //web exports are completely separate
    // if (target.query.os_tag == .emscripten) {
    //     const exe_lib = try rlz.emcc.compileForEmscripten(b, "foxsz", "src/main.zig", target, optimize);

    //     exe_lib.linkLibrary(raylib_artifact);
    //     exe_lib.root_module.addImport("raylib", raylib);

    //     // Note that raylib itself is not actually added to the exe_lib output file, so it also needs to be linked with emscripten.
    //     const link_step = try rlz.emcc.linkWithEmscripten(b, &[_]*std.Build.Step.Compile{ exe_lib, raylib_artifact });
    //     //this lets your program access files like "resources/my-image.png":
    //     link_step.addArg("--embed-file");
    //     link_step.addArg("resources/");

    //     b.getInstallStep().dependOn(&link_step.step);
    //     const run_step = try rlz.emcc.emscriptenRunStep(b);
    //     run_step.step.dependOn(&link_step.step);
    //     const run_option = b.step("run", "Run foxsz");
    //     run_option.dependOn(&run_step.step);
    //     return;
    // }

    const module = b.addModule("foxsz_module", .{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    const exe = b.addExecutable(.{
        .name = "foxsz",
        .root_module = module,
    });

    exe.linkLibrary(raylib_artifact);
    exe.root_module.addImport("raylib", raylib);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    if (b.args) |args| {
        run_cmd.addArgs(args);
    }
    const run_step = b.step("run", "Run foxsz");
    run_step.dependOn(&run_cmd.step);

    // Add a test step that links raylib
    const test_module = b.addModule("world_test_module", .{
        .root_source_file = b.path("src/world.zig"),
        .target = target,
        .optimize = optimize,
    });

    const test_exe = b.addTest(.{
        .name = "world_tests",
        .root_module = test_module,
    });

    test_exe.linkLibrary(raylib_artifact);
    test_module.addImport("raylib", raylib);
    // test_exe.root_module.addImport("raylib", raylib); // Not needed if test_module already imports raylib directly

    // b.installArtifact(test_exe); // Optional: install test executable

    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&test_exe.step);

    // Make the test step print its stdout/stderr
    const run_test_cmd = b.addRunArtifact(test_exe);
    test_step.dependOn(&run_test_cmd.step);

    b.installArtifact(exe);
}
