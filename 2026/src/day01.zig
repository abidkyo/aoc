// -----------------------------------------------------------------------------

const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");
const pos = @import("position");
const Counter = @import("counter").Counter(usize);

pub const Result = struct {
    p1: usize,
    p2: usize,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {d}", .{ self.p1, self.p2 });
    }
};

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    _ = test_run;

    var result: Result = .{ .p1 = 0, .p2 = 0 };

    const lines = try aoc.splitlines(allocator, data);
    defer allocator.free(lines);

    var counter = Counter.empty;
    defer counter.deinit(allocator);

    for (lines) |line| {
        const num = try std.fmt.parseInt(usize, line, 10);
        try counter.increment(allocator, num, 1);
    }

    counter.sortDesc();

    const ids = counter.keys();
    const most_common = ids[0..3];
    const least_common = ids[ids.len - 3 ..];

    result.p1 = 1;
    result.p2 = 1;

    for (most_common) |num| result.p1 *= num;
    for (least_common) |num| result.p2 *= num;

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        1,
        solve,
        Result{ .p1 = 186276, .p2 = 193050 },
        Result{ .p1 = 134626765, .p2 = 220355787 },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
