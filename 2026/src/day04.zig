// -----------------------------------------------------------------------------

const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");
const pos = @import("position");
const Counter = @import("counter").Counter(u8);

pub const Result = struct {
    p1: usize,
    p2: usize,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {d}", .{ self.p1, self.p2 });
    }
};

fn isValid(s: []const u8, code: []const u8) bool {
    for (s, 0..) |a, r| {
        var bound: ?u8 = null;

        var i = r;
        while (i < code.len) : (i += s.len) {
            const b = code[i];
            if (b == '?') continue;

            if (a == '?') {
                if (bound == null) {
                    bound = b;
                } else if (bound.? != b) {
                    return false;
                }
            } else if (a != b) {
                return false;
            }
        }
    }
    return true;
}

fn countUnique(code: []const u8) usize {
    var seen: [128]bool = @splat(false);
    var k: usize = 0;
    for (code) |c| {
        if (c == '?' or seen[c]) continue;
        seen[c] = true;
        k += 1;
    }
    return k;
}

fn minSequence(code: []const u8) []const u8 {
    if (code.len == 0) return code;

    var k = countUnique(code);
    if (k == 0) k = 1; // all '?'

    var L = k;
    while (L <= code.len) : (L += 1) {
        const s = code[0..L];
        if (isValid(s, code)) return s;
    }
    return code;
}

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    _ = test_run;

    var result: Result = .{ .p1 = 0, .p2 = 0 };

    const lines = try aoc.splitlines(allocator, data);
    defer allocator.free(lines);

    for (lines) |code| {
        const res = minSequence(code);
        result.p1 += res.len;
    }

    const code = try std.mem.concat(allocator, u8, lines);
    defer allocator.free(code);

    const res = minSequence(code);
    result.p2 = res.len;

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        4,
        solve,
        Result{ .p1 = 16, .p2 = 29 },
        Result{ .p1 = 8139, .p2 = 1687 },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
