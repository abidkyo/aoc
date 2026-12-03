// -----------------------------------------------------------------------------
// Counting Adjacents

const std = @import("std");
const array_hash_map = std.array_hash_map;
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");
const pos = @import("position");
const Point = pos.Point;
const Direction = pos.Direction;

pub const Result = struct {
    p1: usize,
    p2: usize,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {d}", .{ self.p1, self.p2 });
    }
};

const PointSet = array_hash_map.Auto(Point, void);

pub fn removePaper(allocator: Allocator, paper: *PointSet) !usize {
    var removable = try std.ArrayList(Point).initCapacity(allocator, 512);
    defer removable.deinit(allocator);

    var it = paper.iterator();
    while (it.next()) |e| {
        const p = e.key_ptr.*;

        var cnt: u8 = 0;
        for (Direction.all) |d|
            cnt += @intFromBool(paper.contains(p + d));

        if (cnt < 4) try removable.append(allocator, p);
    }

    for (removable.items) |p| _ = paper.swapRemove(p);

    return removable.items.len;
}

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    _ = test_run;

    var result: Result = .{ .p1 = 0, .p2 = 0 };

    var paper: PointSet = .empty;
    defer paper.deinit(allocator);
    try paper.ensureTotalCapacity(allocator, @intCast(data.len));

    const lines = try aoc.splitlines(allocator, data);
    defer allocator.free(lines);

    for (0.., lines) |y, r| {
        for (0.., r) |x, c| {
            if (c != '@') continue;

            const p: Point = .{ @intCast(x), @intCast(y) };
            try paper.put(allocator, p, {});
        }
    }

    while (true) {
        const res = try removePaper(allocator, &paper);
        if (res == 0) break;

        result.p2 += res;
        if (result.p1 == 0) result.p1 = res;
    }

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2025,
        4,
        solve,
        Result{ .p1 = 13, .p2 = 43 },
        Result{ .p1 = 1551, .p2 = 9784 },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
