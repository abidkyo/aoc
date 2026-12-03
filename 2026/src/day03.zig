// -----------------------------------------------------------------------------

const std = @import("std");
const array_hash_map = std.array_hash_map;
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");
const pos = @import("position");
const Point = pos.Point;

pub const Result = struct {
    p1: usize,
    p2: usize,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {d}", .{ self.p1, self.p2 });
    }
};

const PointSet = array_hash_map.Auto(Point, void);

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    _ = test_run;

    var result: Result = .{ .p1 = 0, .p2 = 0 };

    var points = PointSet.empty;
    defer points.deinit(allocator);
    try points.ensureTotalCapacity(allocator, data.len);

    var r: usize = 0;
    var it = std.mem.splitScalar(u8, data, '\n');

    while (it.next()) |row| : (r += 1) {
        for (row, 0..) |char, c| {
            if (char != '#') continue;

            const p: Point = .{ @intCast(r), @intCast(c) };
            points.putAssumeCapacity(p, {});
        }
    }

    const ps = points.keys();
    for (ps) |p1| {
        for (ps) |p2| {
            // discard same/previous row or previous column;
            // keep only points to the right
            const d = p2 - p1;
            if (d[0] <= 0 or d[1] < 0) continue;

            const d90: Point = .{ d[1], -d[0] };
            if (points.contains(p1 + d90) and points.contains(p2 + d90)) {
                result.p1 += @intFromBool(d[1] == 0); // aligned square
                result.p2 += 1;
            }
        }
    }

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        3,
        solve,
        Result{ .p1 = 1, .p2 = 5 },
        Result{ .p1 = 345, .p2 = 1525 },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
