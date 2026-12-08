// -----------------------------------------------------------------------------

const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

pub const Result = struct {
    p1: []const u8,
    p2: []const u8,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {s}, p2 = {s}", .{ self.p1, self.p2 });
    }
};

fn backtrack(seed: []const u8, index: usize) u8 {
    if (index < seed.len) return seed[index];

    // S = N(N+1) / 2
    const S: u128 = index - seed.len + 1; // 1-index

    var N = std.math.sqrt(S * 2); // approximate
    if (N * (N + 1) < S * 2) N += 1; // correction

    const S0 = N * (N - 1) / 2;

    const j = S - S0 - 1; // 0-index
    const j0: usize = @intCast(2 * (N - 1) - j); // reversed index

    return backtrack(seed, j0);
}

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    _ = test_run;

    var result: Result = .{ .p1 = "", .p2 = "" };

    var it = std.mem.splitAny(u8, data, " \n");
    _ = it.next();
    const seed = it.next().?;
    _ = it.next();
    _ = it.next();
    const start = try std.fmt.parseInt(usize, it.next().?, 10);
    _ = it.next();
    _ = it.next();
    const length = try std.fmt.parseInt(usize, it.next().?, 10);

    var p1 = try allocator.alloc(u8, length);
    var p2 = try allocator.alloc(u8, length);

    for (0..length) |i| {
        const c1 = backtrack(seed, start + i - 1);
        const c2 = backtrack(seed, 100000000000000 + start + i - 1);
        p1[i] = c1;
        p2[i] = c2;
    }

    result.p1 = p1;
    result.p2 = p2;

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        8,
        solve,
        Result{ .p1 = "dceacbed", .p2 = "edebcaac" },
        Result{ .p1 = "gvcnrpvcfwrngvcn", .p2 = "gnfwrrncvgnfrpvg" },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
