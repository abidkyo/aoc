// -----------------------------------------------------------------------------

const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const exe_dir: std.Build.InstallDir =
        if (optimize == .fast) .{ .custom = "fast" } else .bin;

    // -------------------------------------------------------------------------

    const modules = [_][]const u8{
        "aoc",
        "counter",
        "number",
        "position",
    };

    // -------------------------------------------------------------------------

    const test_step = b.step("test", "Run module tests");

    for (modules) |module| {
        const mod = b.addModule(module, .{
            .root_source_file = b.path(b.fmt("lib/{s}.zig", .{module})),
            .target = target,
        });

        const mod_test = b.addTest(.{
            .name = module,
            .root_module = mod,
        });

        const run_mod_test = b.addRunArtifact(mod_test);
        test_step.dependOn(&run_mod_test.step);
    }

    var modules_it = b.modules.iterator();

    // -------------------------------------------------------------------------

    const run_step_all = b.step("all", "Run all AOC");
    for (2015..2026) |year| {
        const run_step_year = b.step(
            b.fmt("{d}", .{year}),
            b.fmt("Run AOC {d}", .{year}),
        );

        for (1..26) |day| {
            const name = b.fmt("{d}_{d:0>2}", .{ year, day });
            const src = b.fmt("{d}/src/day{d:0>2}.zig", .{ year, day });
            const desc = b.fmt("Run AOC {d} Day {d:0>2}", .{ year, day });

            std.Io.Dir.cwd().access(b.graph.io, src, .{ .read = true }) catch continue;

            const exe = b.addExecutable(.{
                .name = name,
                .root_module = b.createModule(.{
                    .root_source_file = b.path(src),
                    .target = target,
                    .optimize = optimize,
                }),
            });

            while (modules_it.next()) |module| {
                exe.root_module.addImport(module.key_ptr.*, module.value_ptr.*);
            }
            modules_it.reset();

            const install_cmd = b.addInstallArtifact(exe, .{
                .dest_dir = .{ .override = exe_dir },
            });
            b.getInstallStep().dependOn(&install_cmd.step);

            const run_step = b.step(name, desc);
            const run_cmd = b.addRunArtifact(exe);
            run_step.dependOn(&run_cmd.step);
            run_cmd.step.dependOn(b.getInstallStep());

            run_step_year.dependOn(&run_cmd.step);
            run_step_all.dependOn(&run_cmd.step);
        }
    }

    // -------------------------------------------------------------------------

    const script = b.addExecutable(.{
        .name = "script",
        .root_module = b.createModule(.{
            .root_source_file = b.path("util/script.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });

    const install_cmd = b.addInstallArtifact(script, .{
        .dest_dir = .{ .override = exe_dir },
    });
    b.getInstallStep().dependOn(&install_cmd.step);

    const run_script_step = b.step("script", "AOC Utility Script");
    const run_script_cmd = b.addRunArtifact(script);
    run_script_step.dependOn(&run_script_cmd.step);
    run_script_cmd.step.dependOn(b.getInstallStep());
    run_script_cmd.addPassthruArgs();

    // -------------------------------------------------------------------------
}

// EOF -------------------------------------------------------------------------
