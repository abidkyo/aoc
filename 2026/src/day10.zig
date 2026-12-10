// -----------------------------------------------------------------------------

const std = @import("std");
const Allocator = std.mem.Allocator;
const ArrayList = std.ArrayList;
const ArrayHashMap = std.array_hash_map.Auto;
const HashMap = std.AutoHashMap;

const aoc = @import("aoc");
const pos = @import("position");

const Point = pos.Point;
const PointList = ArrayList(Point);
const PointSet = ArrayHashMap(Point, void);
const BotsList = ArrayList([]Point);
const BotsListSet = std.HashMap([]Point, void, PointsContext, 80);
const MovesMap = HashMap(Point, []Point);
const DistanceMap = HashMap(Point, usize);

const PointsContext = struct {
    pub fn hash(_: @This(), ps: []const Point) u64 {
        var h = std.hash.Wyhash.init(0);
        for (ps) |p| {
            const arr: [2]i32 = .{ p[0], p[1] };
            h.update(std.mem.asBytes(&arr));
        }
        return h.final();
    }
    pub fn eql(_: @This(), a: []const Point, b: []const Point) bool {
        if (a.len != b.len) return false;
        for (a, b) |x, y| if (@reduce(.Or, x != y)) return false;
        return true;
    }
};

pub const Result = struct {
    p1: usize,
    p2: usize,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {d}", .{ self.p1, self.p2 });
    }
};

fn dijkstra(
    allocator: Allocator,
    starts: []Point,
    moves: MovesMap,
) !DistanceMap {
    var dist: DistanceMap = .init(allocator);
    try dist.ensureTotalCapacity(@intCast(moves.count()));

    var queue: PointList = .empty;
    try queue.ensureTotalCapacity(allocator, moves.count());
    defer queue.deinit(allocator);

    queue.appendSliceAssumeCapacity(starts);
    for (starts) |s| dist.putAssumeCapacity(s, 0);

    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const p = queue.items[head];
        const dp = dist.get(p).?;

        for (moves.get(p).?) |m| {
            if (dist.contains(m)) continue;
            dist.putAssumeCapacity(m, dp + 1);
            queue.appendAssumeCapacity(m);
        }
    }

    return dist;
}

fn heuristic(dist: DistanceMap, bots: []Point) usize {
    var max: usize = 0;
    for (bots) |bot| {
        const d = dist.get(bot).?;
        if (d > max) max = d;
    }
    return max;
}

fn astar(
    allocator: Allocator,
    starts: []Point,
    moves: MovesMap,
    dist: DistanceMap,
) !usize {
    var queue: HashMap(usize, BotsList) = .init(allocator);
    defer {
        var it = queue.valueIterator();
        while (it.next()) |v| v.deinit(allocator);
        queue.deinit();
    }

    var seen: BotsListSet = .init(allocator);
    defer {
        var it = seen.keyIterator();
        while (it.next()) |k| allocator.free(k.*);
        seen.deinit();
    }

    var f = heuristic(dist, starts);
    {
        const res = try queue.getOrPut(f);
        if (!res.found_existing) res.value_ptr.* = .empty;
        try res.value_ptr.append(allocator, starts);
    }

    // bucket queue, since heuristic is consistent, f non-decreasing
    while (true) {
        while (true) {
            if (queue.get(f)) |v| if (v.items.len > 0) break;
            f += 1;
        }

        const v = queue.getPtr(f).?;
        const bots = v.pop().?;

        if (heuristic(dist, bots) <= 0) break;

        if (seen.contains(bots)) continue;
        try seen.put(bots, {});

        // f = g + h
        // f: lower bound total cost
        // g: actual steps taken
        // h: lower bound remaining step
        const g = f - heuristic(dist, bots);
        const ng = g + 1;

        for (0..4) |di| {
            const nb = try allocator.alloc(Point, bots.len);
            for (bots, 0..) |b, bi| nb[bi] = moves.get(b).?[di];

            if (seen.contains(nb)) {
                allocator.free(nb);
                continue;
            }
            const nf = ng + heuristic(dist, nb);

            const res = try queue.getOrPut(nf);
            if (!res.found_existing) res.value_ptr.* = .empty;
            try res.value_ptr.append(allocator, nb);
        }
    }

    return f;
}

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    _ = test_run;

    var result: Result = .{ .p1 = 1, .p2 = 1 };

    var regions = std.mem.splitSequence(u8, data, "\n\n");
    while (regions.next()) |region| {
        var paths: PointSet = .empty;
        var bots: PointList = .empty;
        var shelter: PointList = .empty;

        defer paths.deinit(allocator);
        defer bots.deinit(allocator);
        defer shelter.deinit(allocator);

        // parse
        var lines = std.mem.splitScalar(u8, region, '\n');
        var r: i32 = 0;
        while (lines.next()) |line| : (r += 1) {
            for (line, 0..) |ch, c| {
                if (ch == '#') continue;
                const p: Point = .{ r, @intCast(c) };

                if (ch == '@') {
                    try bots.append(allocator, p);
                } else if (ch == 'S') {
                    try shelter.append(allocator, p);
                }
                try paths.put(allocator, p, {});
            }
        }

        // compute possible moves
        var moves: MovesMap = .init(allocator);
        try moves.ensureTotalCapacity(@intCast(paths.count()));
        defer {
            var it = moves.valueIterator();
            while (it.next()) |v| allocator.free(v.*);
            moves.deinit();
        }

        for (paths.keys()) |p| {
            var ps = try allocator.alloc(Point, 4);
            for (pos.Direction.cardinal, 0..) |d, i| {
                const np = p + d;
                ps[i] = if (paths.contains(np)) np else p;
            }
            try moves.put(p, ps);
        }

        // part 1
        // compute distance simultaneously; no collision (1 bot, 1 shelter)
        var dist = try dijkstra(allocator, shelter.items, moves);
        defer dist.deinit();

        var p1: usize = 0;
        for (bots.items) |bot| p1 += dist.get(bot).?;
        result.p1 *= p1;

        // part 2
        result.p2 *= try astar(allocator, bots.items, moves, dist);
    }

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        10,
        solve,
        Result{ .p1 = 48384, .p2 = 11424 },
        Result{ .p1 = 49312972800, .p2 = 1345225728 },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
