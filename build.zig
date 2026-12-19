const std = @import("std");

const c_flags = &.{"-std=c99"};
const generator_c_flags = &.{ "-std=c99", "-ffreestanding" };
const cpp_flags = &.{"-std=c++11"};

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{ .preferred_optimize_mode = .fast });

    const smokerand_core = b.addLibrary(.{
        .name = "smokerand_core",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });

    smokerand_core.root_module.addIncludePath(b.path("include"));
    smokerand_core.root_module.addCSourceFiles(.{
        .root = b.path("src"),
        .files = &.{
            "base64.c",
            "blake2s.c",
            "core.c",
            "coretests.c",
            "cpuinfo.c",
            "entropy.c",
            "extratests.c",
            "fileio.c",
            "hwtests.c",
            "lfsr_period.c",
            "lfsr_period_factors.c",
            "lineardep.c",
            "specfuncs.c",
            "threads_intf.c",
        },
        .flags = c_flags,
    });

    b.installArtifact(smokerand_core);

    const smokerand_bat = b.addLibrary(.{
        .name = "smokerand_bat",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });

    smokerand_bat.root_module.addIncludePath(b.path("include"));
    smokerand_bat.root_module.addCSourceFiles(.{
        .root = b.path("src"),
        .files = &.{
            "bat_brief.c",
            "bat_default.c",
            "bat_express.c",
            "bat_file.c",
            "bat_full.c",
            "bat_special.c",
        },
        .flags = c_flags,
    });

    b.installArtifact(smokerand_bat);

    const main_executables: [3][]const u8 = .{
        "smokerand",
        "sr_speed",
        "test_syscrypto",
    };

    for (main_executables) |name| {
        const exe = b.addExecutable(.{
            .name = name,
            .root_module = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libc = true,
            }),
        });

        exe.root_module.linkLibrary(smokerand_core);
        exe.root_module.linkLibrary(smokerand_bat);
        exe.root_module.addIncludePath(b.path("include"));
        exe.root_module.addCSourceFile(.{
            .file = b.path(b.fmt("apps/{s}.c", .{name})),
            .flags = c_flags,
        });

        b.installArtifact(exe);
    }

    const sr_tiny = b.addExecutable(.{
        .name = "sr_tiny",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });

    sr_tiny.root_module.addIncludePath(b.path("include"));
    sr_tiny.root_module.addCSourceFiles(.{
        .files = &.{
            "apps/sr_tiny.c",
            "src/specfuncs.c",
        },
        .flags = c_flags,
    });

    b.installArtifact(sr_tiny);

    const peparse = b.addExecutable(.{
        .name = "peparse",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });

    peparse.root_module.linkLibrary(smokerand_core);
    peparse.root_module.addIncludePath(b.path("include"));
    peparse.root_module.addCSourceFiles(.{
        .files = &.{
            "apps/peparse.c",
            "src/pe32loader.c",
        },
        .flags = c_flags,
    });

    b.installArtifact(peparse);

    const tests: [7][]const u8 = .{
        "calibrate_dc6",
        "calibrate_linearcomp",
        "find_xorshift_params",
        "test_base64",
        "test_funcs",
        "test_lfsr_period",
        "test_rdseed",
    };

    for (tests) |name| {
        const exe = b.addExecutable(.{
            .name = name,
            .root_module = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libc = true,
            }),
        });

        exe.root_module.linkLibrary(smokerand_core);
        exe.root_module.addIncludePath(b.path("include"));
        exe.root_module.addCSourceFile(.{
            .file = b.path(b.fmt("apps/{s}.c", .{name})),
            .flags = c_flags,
        });

        b.installArtifact(exe);
    }

    const test_cpp11 = b.addExecutable(.{
        .name = "test_cpp11",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libcpp = true,
        }),
    });

    test_cpp11.root_module.linkLibrary(smokerand_core);
    test_cpp11.root_module.linkLibrary(smokerand_bat);
    test_cpp11.root_module.addIncludePath(b.path("include"));
    test_cpp11.root_module.addCSourceFile(.{
        .file = b.path("apps/test_cpp11.cpp"),
        .flags = cpp_flags,
    });

    b.installArtifact(test_cpp11);

    const test_crand = b.addExecutable(.{
        .name = "test_crand",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });

    test_crand.root_module.linkLibrary(smokerand_core);
    test_crand.root_module.linkLibrary(smokerand_bat);
    test_crand.root_module.addIncludePath(b.path("include"));
    test_crand.root_module.addCSourceFile(.{
        .file = b.path("apps/test_crand.c"),
        .flags = c_flags,
    });

    b.installArtifact(test_crand);

    const generators = try collectGenerators(b);

    for (generators) |name| {
        const lib = b.addLibrary(.{
            .name = name,
            .linkage = .dynamic,
            .root_module = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libc = false,
                .pic = true,
            }),
        });

        lib.entry = .disabled;
        lib.root_module.addIncludePath(b.path("include"));
        lib.root_module.addCSourceFile(.{
            .file = b.path(b.fmt("generators/{s}.c", .{name})),
            .flags = generator_c_flags,
        });

        b.installArtifact(lib);
    }
}

fn collectGenerators(b: *std.Build) ![]const []const u8 {
    b.dependOnDirectoryContents(b.path("generators"));

    const io = b.graph.io;
    var dir = try b.root.openDir(io, "generators", .{ .iterate = true });
    defer dir.close(io);

    var names: std.ArrayList([]const u8) = .empty;
    var it = dir.iterate();

    while (try it.next(io)) |entry| {
        if (entry.kind != .file) continue;
        const stem = std.mem.cutSuffix(u8, entry.name, ".c") orelse continue;
        try names.append(b.allocator, b.graph.dupeString(stem));
    }

    std.mem.sort([]const u8, names.items, {}, struct {
        fn lessThan(_: void, lhs: []const u8, rhs: []const u8) bool {
            return std.mem.lessThan(u8, lhs, rhs);
        }
    }.lessThan);

    return names.items;
}
