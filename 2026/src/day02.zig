// -----------------------------------------------------------------------------

const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");
const Counter = @import("counter").Counter(u8);

pub const Result = struct {
    p1: usize,
    p2: usize,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {d}", .{ self.p1, self.p2 });
    }
};

const points = std.StaticStringMap(u8).initComptime(.{
    .{ "r", 0 },
    .{ "v", 5 },
    .{ "b", 4 },
    .{ "g", 3 },
    .{ "y", 2 },
    .{ "o", 1 },
});
const npoints: u8 = points.values().len;

fn distance(start: u8, end: u8) u8 {
    const diff = npoints + end - start;
    return if (diff > npoints) diff - npoints else diff;
}

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    _ = test_run;

    var result: Result = .{ .p1 = 0, .p2 = 0 };

    // part 1 ------------------------------------------------------------------

    var start: u8 = 0;
    for (data) |char| {
        const end = points.get(&.{char}) orelse continue;

        result.p1 += distance(start, end);
        start = end;
    }

    // part 2 ------------------------------------------------------------------

    var counter = Counter.empty;
    defer counter.deinit(allocator);
    try counter.addFromSlice(allocator, data);

    start = 0;
    for (points.keys(), points.values()) |char, end| {
        const count = counter.get(char[0]);
        if (count == 0) continue;

        result.p2 += distance(start, end) + (count - 1) * npoints;
        start = end;
    }

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        2,
        solve,
        Result{ .p1 = 16, .p2 = 25 },
        Result{ .p1 = 3400, .p2 = 5599 },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
