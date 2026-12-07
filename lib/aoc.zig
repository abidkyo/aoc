// -----------------------------------------------------------------------------

const builtin = @import("builtin");
const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;

fn test_solve(_: Allocator, _: []const u8, _: bool) !TestResult {
    const result: TestResult = .{ .p1 = 1234, .p2 = "solving" };
    return result;
}

pub const TestResult = struct {
    p1: u32,
    p2: []const u8,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = \"{s}\"", .{ self.p1, self.p2 });
    }
};

pub fn AOCSolver(comptime T: type) type {
    return struct {
        year: u16,
        day: u8,
        solve: fn (Allocator, []const u8, bool) anyerror!T,
        expected_test: T,
        expected_real: T,

        const Self = @This();

        pub fn init(
            year: u16,
            day: u8,
            solve: fn (Allocator, []const u8, bool) anyerror!T,
            expected_test: T,
            expected_real: T,
        ) Self {
            return .{
                .year = year,
                .day = day,
                .solve = solve,
                .expected_test = expected_test,
                .expected_real = expected_real,
            };
        }

        pub fn info(self: Self) void {
            std.log.info("AOC {d} Day {d:0>2}", .{ self.year, self.day });
        }

        pub fn run(self: Self, allocator: Allocator, io: Io, test_run: bool) !void {
            const filename = try self.input_filename(allocator, test_run);
            defer allocator.free(filename);

            const data = try self.read_input(allocator, io, filename);
            defer allocator.free(data);

            const start = std.Io.Timestamp.now(io, .awake);

            const result = try self.solve(allocator, data, test_run);
            const duration = start.untilNow(io, .awake);

            const prefix = if (test_run) "test" else "real";
            std.log.info("{s}: {f}, t = {f}", .{ prefix, result, duration });

            const expected_result = if (test_run) self.expected_test else self.expected_real;

            // std.meta.eql not follow pointer
            // need std.mem.eql to compare strings
            // rely on compile error for other types

            const p1_ok: bool = switch (@typeInfo(@FieldType(T, "p1"))) {
                .pointer => std.mem.eql(u8, result.p1, expected_result.p1),
                else => std.meta.eql(result.p1, expected_result.p1),
            };

            const p2_ok: bool = switch (@typeInfo(@FieldType(T, "p2"))) {
                .pointer => std.mem.eql(u8, result.p2, expected_result.p2),
                else => std.meta.eql(result.p2, expected_result.p2),
            };

            if (!p1_ok or !p2_ok) {
                if (!builtin.is_test) std.log.err("expected: {f}", .{expected_result});
                return error.WrongResult;
            }

            return;
        }

        pub fn input_filename(
            self: Self,
            allocator: Allocator,
            test_run: bool,
        ) ![]const u8 {
            const test_str = if (test_run) "_test" else "";

            const filename = try allocator.print(
                "{d}/input/day{d:0>2}{s}.txt",
                .{ self.year, self.day, test_str },
            );
            return filename;
        }

        pub fn read_input(
            _: Self,
            allocator: Allocator,
            io: Io,
            filename: []const u8,
        ) ![]const u8 {
            const data = try std.Io.Dir.cwd().readFileAlloc(
                io,
                filename,
                allocator,
                .unlimited,
            );
            defer allocator.free(data);

            return allocator.dupe(u8, std.mem.trimEnd(u8, data, "\n"));
        }
    };
}

test "input filename" {
    const allocator = std.testing.allocator;

    const solver: AOCSolver(TestResult) = .init(
        2014,
        1,
        test_solve,
        TestResult{ .p1 = 1234, .p2 = "solving" },
        TestResult{ .p1 = 1234, .p2 = "solving" },
    );

    const filename_test = try solver.input_filename(allocator, true);
    defer allocator.free(filename_test);

    try std.testing.expectEqualStrings("2014/input/day01_test.txt", filename_test);

    const filename = try solver.input_filename(allocator, false);
    defer allocator.free(filename);

    try std.testing.expectEqualStrings("2014/input/day01.txt", filename);
}

test "read input" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const solver: AOCSolver(TestResult) = .init(
        2014,
        1,
        test_solve,
        TestResult{ .p1 = 1234, .p2 = "solving" },
        TestResult{ .p1 = 1234, .p2 = "solving" },
    );

    const filename_test = try solver.input_filename(allocator, true);
    defer allocator.free(filename_test);

    const data = try solver.read_input(allocator, io, filename_test);
    defer allocator.free(data);

    try std.testing.expect(data.len != 0);
    try std.testing.expect(data[data.len - 1] != '\n');
}

test "call solve" {
    const allocator = std.testing.allocator;

    const solver: AOCSolver(TestResult) = .init(
        2014,
        1,
        test_solve,
        TestResult{ .p1 = 1234, .p2 = "solving" },
        TestResult{ .p1 = 1234, .p2 = "solving" },
    );

    const res = try solver.solve(allocator, "", true);
    try std.testing.expectEqual(res.p1, 1234);
    try std.testing.expectEqualStrings(res.p2, "solving");
}

test "call run" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const solver: AOCSolver(TestResult) = .init(
        2014,
        1,
        test_solve,
        TestResult{ .p1 = 1234, .p2 = "solving" },
        TestResult{ .p1 = 1234, .p2 = "solving" },
    );

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

test "wrong result" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const solver: AOCSolver(TestResult) = .init(
        2014,
        1,
        test_solve,
        TestResult{ .p1 = 5678, .p2 = "solving" },
        TestResult{ .p1 = 1234, .p2 = "wolving" },
    );

    try std.testing.expectError(error.WrongResult, solver.run(allocator, io, true));
    try std.testing.expectError(error.WrongResult, solver.run(allocator, io, false));
}

pub fn splitlines(allocator: Allocator, buffer: []const u8) ![][]const u8 {
    var it = std.mem.splitScalar(u8, buffer, '\n');
    return try iterator2slice([]const u8, allocator, &it, buffer.len);
}

test "splitline" {
    const allocator = std.testing.allocator;

    const buffer =
        \\hello
        \\world
        \\zig
    ;

    const result = try splitlines(allocator, buffer);
    defer allocator.free(result);

    try std.testing.expectEqual(3, result.len);
    try std.testing.expectEqualStrings("hello", result[0]);
    try std.testing.expectEqualStrings("world", result[1]);
    try std.testing.expectEqualStrings("zig", result[2]);
}

pub fn split(allocator: Allocator, buffer: []const u8, delimiter: []const u8) ![][]const u8 {
    var it = std.mem.splitSequence(u8, buffer, delimiter);
    return try iterator2slice([]const u8, allocator, &it, buffer.len);
}

test "split" {
    const allocator = std.testing.allocator;

    const buffer =
        \\hello
        \\world
        \\
        \\zig
    ;

    const result = try split(allocator, buffer, "\n\n");
    defer allocator.free(result);

    try std.testing.expectEqual(2, result.len);
    try std.testing.expectEqualStrings("hello\nworld", result[0]);
    try std.testing.expectEqualStrings("zig", result[1]);
}

// i think anytype is fine for the iterator
pub fn iterator2slice(T: type, allocator: Allocator, it: anytype, size: usize) ![]T {
    var lines = try std.ArrayList(T).initCapacity(allocator, size);
    defer lines.deinit(allocator);

    while (it.next()) |line| {
        try lines.appendBounded(line);
    }
    return lines.toOwnedSlice(allocator);
}

test "iterator2slice" {
    const allocator = std.testing.allocator;

    const buffer =
        \\hello
        \\world
        \\zig
    ;

    var it = std.mem.splitScalar(u8, buffer, '\n');
    const result = try iterator2slice([]const u8, allocator, &it, 3);
    defer allocator.free(result);

    try std.testing.expectEqual(3, result.len);
    try std.testing.expectEqualStrings("hello", result[0]);
    try std.testing.expectEqualStrings("world", result[1]);
    try std.testing.expectEqualStrings("zig", result[2]);
}

pub fn parseIntSlice(
    comptime T: type,
    allocator: Allocator,
    items: []const []const u8,
) ![]T {
    var list = try std.ArrayList(T).initCapacity(allocator, items.len);
    defer list.deinit(allocator);

    for (items) |item| {
        const number = try std.fmt.parseInt(T, item, 10);
        try list.appendBounded(number);
    }
    return list.toOwnedSlice(allocator);
}

test "parseIntSlice usize" {
    const allocator = std.testing.allocator;

    const items: []const []const u8 = &.{ "123", "456", "789" };
    const expected: []const usize = &.{ 123, 456, 789 };

    const actual = try parseIntSlice(usize, allocator, items);
    defer allocator.free(actual);

    try std.testing.expectEqualSlices(usize, expected, actual);
}

test "parseIntSlice isize" {
    const allocator = std.testing.allocator;

    const items: []const []const u8 = &.{ "-123", "-456", "-789" };
    const expected: []const isize = &.{ -123, -456, -789 };

    const actual = try parseIntSlice(isize, allocator, items);
    defer allocator.free(actual);

    try std.testing.expectEqualSlices(isize, expected, actual);
}

pub fn extractInts(
    comptime T: type,
    allocator: std.mem.Allocator,
    line: []const u8,
) ![]T {
    const is_signed = @typeInfo(T).int.signedness == .signed;

    var list = try std.ArrayList(T).initCapacity(allocator, line.len);
    defer list.deinit(allocator);

    var i: usize = 0;
    while (i < line.len) {
        const is_neg_start = is_signed and line[i] == '-' and
            i + 1 < line.len and std.ascii.isDigit(line[i + 1]);

        if (is_neg_start or std.ascii.isDigit(line[i])) {
            const start = i;
            if (is_neg_start) i += 1;

            while (i < line.len and std.ascii.isDigit(line[i])) : (i += 1) {}

            const number = try std.fmt.parseInt(T, line[start..i], 10);
            try list.appendBounded(number);
        } else {
            i += 1;
        }
    }

    return list.toOwnedSlice(allocator);
}
test "extractInts" {
    const allocator = std.testing.allocator;

    const line = "Sensor A: temp=-14C, humidity=82%, range=[100..250], err=-5";
    const expected: []const isize = &.{ -14, 82, 100, 250, -5 };

    const actual = try extractInts(isize, allocator, line);
    defer allocator.free(actual);

    try std.testing.expectEqualSlices(isize, expected, actual);
}

// EOF -------------------------------------------------------------------------
