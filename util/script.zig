// -----------------------------------------------------------------------------

const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

pub fn getSession(map: *std.process.Environ.Map) ![]const u8 {
    const aoc_session = map.get("AOC_SESSION");

    if (aoc_session) |session| {
        return session;
    } else {
        return error.EnvVariableNotFound;
    }
}

pub fn checkInputAvailable(allocator: Allocator, io: Io, year: u16, day: u8) !void {
    const date_str = try allocator.print(
        "{d}-12-{d} 06:00",
        .{ year, day },
    );

    const res = try std.process.run(allocator, io, .{
        .argv = &[_][]const u8{ "date", "-d", date_str, "+%s" },
    });

    const epoch_aoc = try std.fmt.parseInt(
        i64,
        std.mem.trimEnd(u8, res.stdout, "\n"),
        10,
    );
    const epoch_now = std.Io.Timestamp.now(io, .real).toSeconds();

    if (epoch_aoc > epoch_now) {
        return error.InputNotYetAvailable;
    }
}

pub fn downloadInputToFile(
    allocator: Allocator,
    io: Io,
    year: u16,
    day: u8,
    session: []const u8,
) !void {
    const filename = try allocator.print(
        "{d}/input/day{d:0>2}.txt",
        .{ year, day },
    );
    if (Io.Dir.cwd().access(io, filename, .{})) |_| {
        std.log.err("input already downloaded: {s}", .{filename});
        return;
    } else |_| {}

    try checkInputAvailable(allocator, io, year, day);

    const cookie = try allocator.print("session={s}", .{session});

    const url = try allocator.print(
        "https://adventofcode.com/{d}/day/{d}/input",
        .{ year, day },
    );
    const header = [_]std.http.Header{
        .{ .name = "Cookie", .value = cookie },
        .{ .name = "User-Agent", .value = "abidkyo @ github.com/abidkyo" },
    };

    var writer: Io.Writer.Allocating = .init(allocator);
    defer writer.deinit();

    var client: std.http.Client = .{
        .allocator = allocator,
        .io = io,
    };
    defer client.deinit();

    const response = try client.fetch(.{
        .location = .{ .url = url },
        .method = .GET,
        .extra_headers = &header,
        .response_writer = &writer.writer,
    });

    if (response.status != .ok) {
        return error.DownloadInputFailed;
    }

    try Io.Dir.cwd().writeFile(io, .{
        .sub_path = filename,
        .data = writer.written(),
    });

    std.log.info("input downloaded: {s}", .{filename});
}

pub fn createFiles(allocator: Allocator, io: Io, year: u16, day: u8) !void {
    const src_dirname = try allocator.print(
        "{d}/src",
        .{year},
    );
    _ = try Io.Dir.cwd().createDirPath(io, src_dirname);

    const input_dirname = try allocator.print(
        "{d}/input",
        .{year},
    );
    _ = try Io.Dir.cwd().createDirPath(io, input_dirname);

    const testinput_name = try allocator.print(
        "{d}/input/day{d:0>2}_test.txt",
        .{ year, day },
    );
    if (Io.Dir.cwd().access(io, testinput_name, .{})) |_| {
        std.log.err("file already created: {s}", .{testinput_name});
    } else |_| {
        const testinput_file = try Io.Dir.cwd().createFile(io, testinput_name, .{});
        defer testinput_file.close(io);

        std.log.info("file created: {s}", .{testinput_name});
    }

    const src_name = try allocator.print(
        "{d}/src/day{d:0>2}.zig",
        .{ year, day },
    );

    if (Io.Dir.cwd().access(io, src_name, .{})) |_| {
        std.log.err("file already created: {s}", .{src_name});
    } else |_| {
        var template = try Io.Dir.cwd().readFileAlloc(
            io,
            "lib/template.zig",
            allocator,
            .unlimited,
        );
        template = try std.mem.replaceOwned(
            u8,
            allocator,
            template,
            "\"{{year}}\"",
            try allocator.print("{d}", .{year}),
        );
        template = try std.mem.replaceOwned(
            u8,
            allocator,
            template,
            "\"{{day}}\"",
            try allocator.print("{d}", .{day}),
        );

        _ = try Io.Dir.cwd().writeFile(io, .{
            .sub_path = src_name,
            .data = template,
        });

        std.log.info("file created: {s}", .{src_name});
    }
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const session = try getSession(init.environ_map);

    var args = try init.minimal.args.iterateAllocator(allocator);
    defer args.deinit();

    _ = args.skip();

    var year: u16 = 2025;
    var day: u8 = 1;

    if (args.next()) |arg| {
        year = try std.fmt.parseInt(u16, arg, 10);
    }
    if (args.next()) |arg| {
        day = try std.fmt.parseInt(u8, arg, 10);
    }

    std.log.info("AOC Script {d} Day {d:0>2}", .{ year, day });

    while (args.next()) |arg| {
        switch (arg[0]) {
            'c' => try createFiles(allocator, io, year, day),
            'i' => try downloadInputToFile(allocator, io, year, day, session),
            else => return,
        }
    }
}

// EOF -------------------------------------------------------------------------
