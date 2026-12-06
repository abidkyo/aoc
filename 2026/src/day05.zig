// -----------------------------------------------------------------------------

const std = @import("std");
const Allocator = std.mem.Allocator;
const HashMap = std.AutoHashMap(usize, void);

const aoc = @import("aoc");

pub const Result = struct {
    p1: usize,
    p2: usize,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {d}", .{ self.p1, self.p2 });
    }
};

fn calc(num: usize, op: []const u8) usize {
    var result: usize = num;

    result = switch (op[0]) {
        '*' => num * (op[1] - '0'),
        '/' => num / (op[1] - '0'),
        'b' => num / 10,
        'o' => ret: {
            var buf: [8]u8 = undefined;
            const n = std.fmt.printInt(&buf, num, 8, .lower, .{});
            break :ret std.fmt.parseInt(usize, buf[0..n], 10) catch unreachable;
        },
        '0'...'9' => ret: {
            if (op.len == 1) {
                break :ret num * 10 + (op[0] - '0');
            }

            var buf: [8]u8 = undefined;
            const n = std.fmt.printInt(&buf, num, 10, .lower, .{});
            std.mem.replaceScalar(u8, buf[0..n], op[0], op[3]);
            break :ret std.fmt.parseInt(usize, buf[0..n], 10) catch unreachable;
        },
        else => unreachable,
    };

    return result;
}

fn dfs(start: usize, ops: [][]const u8, n: usize, seen: *HashMap) !void {
    if (n == 0) return;

    for (ops) |op| {
        const next = calc(start, op);

        try seen.put(next, {});
        try dfs(next, ops, n - 1, seen);
    }
}

fn bfs(start: usize, ops: [][]const u8, seen: *HashMap) !void {
    var queue: [9999]usize = undefined;

    var head: usize = 0;
    var tail: usize = 0;

    try seen.put(start, {});
    queue[tail] = start;
    tail += 1;

    while (head < tail) : (head += 1) {
        const num = queue[head];
        for (ops) |op| {
            const next = calc(num, op);
            if (next > 9999) continue;

            if (seen.contains(next)) continue;
            try seen.put(next, {});

            queue[tail] = next;
            tail += 1;
        }
    }
}

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    _ = test_run;

    var result: Result = .{ .p1 = 0, .p2 = 0 };

    var it = std.mem.tokenizeAny(u8, data, "[] ");
    const buttons = try aoc.iterator2slice([]const u8, allocator, &it, data.len);
    defer allocator.free(buttons);

    var seen: HashMap = .init(allocator);
    defer seen.deinit();

    try dfs(0, buttons, 3, &seen);

    var it2 = seen.keyIterator();
    while (it2.next()) |val| result.p1 += val.*;

    seen.clearAndFree();
    try bfs(0, buttons, &seen);

    it2 = seen.keyIterator();
    while (it2.next()) |val| result.p2 += val.*;

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        5,
        solve,
        Result{ .p1 = 4268, .p2 = 35332647 },
        Result{ .p1 = 17925, .p2 = 41404222 },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
