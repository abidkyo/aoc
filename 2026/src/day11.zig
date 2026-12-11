// -----------------------------------------------------------------------------

const std = @import("std");
const Allocator = std.mem.Allocator;
const ArrayList = std.ArrayList;

const aoc = @import("aoc");

pub const Result = struct {
    p1: i64,
    p2: i64,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {d}", .{ self.p1, self.p2 });
    }
};

// Range: half-open bound [start, end)
const Range = struct {
    start: i64,
    end: i64,

    const Self = @This();

    const default: Self = .{
        .start = std.math.minInt(i64),
        .end = std.math.maxInt(i64),
    };

    fn contains(self: Self, x: i64) bool {
        return self.start <= x and x < self.end;
    }

    fn lessThan(_: void, a: Self, b: Self) bool {
        if (a.start == b.start) return a.end < b.end;
        return a.start < b.start;
    }
};

const Op = enum { add, sub };

const Rule = struct {
    x: i64,
    op: Op,
    range: Range,

    fn apply(self: @This(), val: i64) i64 {
        if (!self.range.contains(val)) return val;
        return switch (self.op) {
            .add => self.x + val,
            .sub => self.x - val,
        };
    }
};

fn pushRange(list: *ArrayList(Range), allocator: Allocator, r: Range) !void {
    if (r.start < r.end) try list.append(allocator, r);
}

fn propagate(allocator: Allocator, rules: []Rule, target: i64) ![]Range {
    var current: ArrayList(Range) = .empty;
    defer current.deinit(allocator);

    var next: ArrayList(Range) = .empty;
    defer next.deinit(allocator);

    try pushRange(&current, allocator, .{
        .start = target,
        .end = target + 1,
    });

    // reverse iterator
    var i: usize = rules.len;
    while (i > 0) : (i -= 1) {
        const rule = rules[i - 1];

        for (current.items) |range| {
            try pushRange(&next, allocator, .{
                .start = range.start,
                .end = @min(range.end, rule.range.start),
            });
            try pushRange(&next, allocator, .{
                .start = @max(range.start, rule.range.end),
                .end = range.end,
            });

            // add:  acc -> acc + x  => pre(v) = v - x
            // sub:  acc -> x - acc  => pre(v) = x - v
            // half-open range need +1 when subtract
            const from: i64 =
                if (rule.op == .add)
                    range.start - rule.x
                else
                    rule.x - range.end + 1;

            const to: i64 =
                if (rule.op == .add)
                    range.end - rule.x
                else
                    rule.x - range.start + 1;

            try pushRange(&next, allocator, .{
                .start = @max(from, rule.range.start),
                .end = @min(to, rule.range.end),
            });
        }

        // sort + in-place merge touching ranges
        std.mem.sortUnstable(Range, next.items, {}, Range.lessThan);
        var n: usize = 0;
        for (next.items) |range| {
            if (n > 0 and range.start <= next.items[n - 1].end) {
                next.items[n - 1].end = @max(next.items[n - 1].end, range.end);
            } else {
                next.items[n] = range;
                n += 1;
            }
        }

        next.shrinkRetainingCapacity(n);
        std.mem.swap(ArrayList(Range), &current, &next);
        next.clearRetainingCapacity();
    }

    return try current.toOwnedSlice(allocator);
}

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    _ = test_run;

    var result: Result = .{ .p1 = 0, .p2 = 0 };

    const lines = try aoc.splitlines(allocator, data);
    defer allocator.free(lines);

    var rules: ArrayList(Rule) = .empty;
    try rules.ensureTotalCapacity(allocator, lines.len);
    defer rules.deinit(allocator);

    for (lines) |line| {
        const nums = try aoc.extractInts(i64, allocator, line);
        defer allocator.free(nums);

        const x = nums[0];
        const op: Op = if (std.mem.find(u8, line, "acc +")) |_| .add else .sub;

        var range: Range = .default;
        if (std.mem.findScalar(u8, line, '<')) |_| {
            range.end = nums[1];
        } else if (std.mem.findScalar(u8, line, '>')) |_| {
            range.start = nums[1] + 1;
        }

        rules.appendAssumeCapacity(.{ .x = x, .op = op, .range = range });
    }

    var p1: i64 = 2026;
    for (rules.items) |rule| p1 = rule.apply(p1);
    result.p1 = p1;

    const ranges = try propagate(allocator, rules.items, 2026);
    defer allocator.free(ranges);

    var p2: i64 = 0;
    for (ranges) |r| p2 += r.end - r.start;
    result.p2 = p2;

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        11,
        solve,
        Result{ .p1 = 3545, .p2 = 40 },
        Result{ .p1 = 14666648, .p2 = 242697312013440 },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
