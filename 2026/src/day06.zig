// -----------------------------------------------------------------------------

const std = @import("std");
const Allocator = std.mem.Allocator;

const DataMap = std.array_hash_map.Auto(usize, []usize);
const DistanceMap = std.array_hash_map.Auto(usize, usize);
const WireList = std.ArrayList(usize);

const aoc = @import("aoc");
const Point = @import("position").Point;

pub const Result = struct {
    p1: usize,
    p2: Point,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {any}", .{ self.p1, self.p2 });
    }
};

fn addConnections(
    allocator: Allocator,
    data: *DataMap,
    key: usize,
    value: []usize,
) !void {
    var list: WireList = try .initCapacity(allocator, 4);
    defer list.deinit(allocator);

    const conns = data.get(key);
    if (conns) |c| list.appendSliceAssumeCapacity(c);
    list.appendSliceAssumeCapacity(value);

    data.putAssumeCapacity(key, try list.toOwnedSlice(allocator));
}

fn buildGrid(allocator: Allocator, data: DataMap) ![][]usize {
    var corners: WireList = try .initCapacity(allocator, 4);
    defer corners.deinit(allocator);

    // find corners
    var it1 = data.iterator();
    while (it1.next()) |e| {
        if (e.value_ptr.len == 2) corners.appendAssumeCapacity(e.key_ptr.*);
        if (corners.items.len == 4) break;
    }

    // compute distance from first corner
    const c1 = corners.items[0];
    var dist_c1 = try bfs(allocator, data, c1);
    defer dist_c1.deinit(allocator);

    // find the other corner diagonally (max distance)
    var c4 = c1;
    var dmax: usize = 0;
    for (corners.items) |c| {
        const d = dist_c1.get(c).?;
        if (d > dmax) {
            c4 = c;
            dmax = d;
        }
    }

    // find the other 2 corners
    var c2: ?usize = null;
    var c3: ?usize = null;
    for (corners.items) |c| {
        if (c == c1 or c == c4) continue;
        if (c2 == null) c2 = c else c3 = c;
    }

    // compute distance from the other corner
    var dist_c2 = try bfs(allocator, data, c2.?);
    defer dist_c2.deinit(allocator);

    // fill grid
    const R = dist_c1.get(c2.?).? + 1;
    const C = dist_c1.get(c3.?).? + 1;

    const grid = try allocator.alloc([]usize, R);
    for (grid) |*row| {
        row.* = try allocator.alloc(usize, C);
    }

    var it2 = dist_c1.iterator();
    while (it2.next()) |e| {
        const p = e.key_ptr.*;
        const dc1 = e.value_ptr.*;
        const dc2 = dist_c2.get(p).?;

        // coordinate from manhattan distance
        const y = (dc1 + dc2 + 1 - C) / 2;
        const x = dc1 - y;

        grid[y][x] = p;
    }

    return grid;
}

// BFS to compute manhattan distance
fn bfs(allocator: Allocator, data: DataMap, start: usize) !DistanceMap {
    var dist = DistanceMap.empty;
    try dist.ensureTotalCapacity(allocator, data.count());
    try dist.put(allocator, start, 0);

    var queue: WireList = .empty;
    try queue.ensureTotalCapacity(allocator, data.count());
    defer queue.deinit(allocator);

    queue.appendAssumeCapacity(start);

    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const p = queue.items[head];
        const dp = dist.get(p).?;

        const ns = data.get(p).?;
        for (ns) |n| {
            if (!dist.contains(n)) {
                dist.putAssumeCapacity(n, dp + 1);
                queue.appendAssumeCapacity(n);
            }
        }
    }
    return dist;
}

fn findCoord(value: usize, grid: [][]usize) Point {
    for (grid, 0..) |row, y| {
        const x = std.mem.findScalar(usize, row, value);
        if (x != null) return .{ @intCast(y), @intCast(x.?) };
    }

    return .{ 0, 0 };
}

fn transform(p: Point, p1: Point, p2: Point, p1t: Point, p2t: Point) Point {
    const d = p2 - p1;
    const dt = p2t - p1t;

    // Orientation-reversing isometry: reflection + rotation
    //   R = [ cos,  sin ]
    //       [ sin, -cos ]
    //   C' = A' + R/D * (C - A)
    const offset = p - p1;
    const den = @reduce(.Add, d * d);

    const Rcos = @reduce(.Add, dt * Point{ d[0], -d[1] });
    const Rsin = @reduce(.Add, dt * Point{ d[1], d[0] });

    const Rx = @reduce(.Add, offset * Point{ Rcos, Rsin });
    const Ry = @reduce(.Add, offset * Point{ Rsin, -Rcos });

    return p1t + Point{ @divExact(Rx, den), @divExact(Ry, den) };
}

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    var result: Result = .{ .p1 = 0, .p2 = .{ 0, 0 } };

    const lines = try aoc.splitlines(allocator, data);
    defer allocator.free(lines);

    var map: DataMap = .empty;
    defer map.deinit(allocator);
    try map.ensureTotalCapacity(allocator, lines.len);

    for (lines) |line| {
        const nums = try aoc.extractInts(usize, allocator, line);
        defer allocator.free(nums);

        try addConnections(allocator, &map, nums[0], nums[1..]);
        for (nums[1..]) |n| try addConnections(allocator, &map, n, nums[0..1]);
    }

    const grid = try buildGrid(allocator, map);
    defer allocator.free(grid);

    const mid = grid.len / 2;
    result.p1 = grid[mid][mid];

    if (test_run) {
        result.p2 = transform(
            findCoord(7, grid),
            findCoord(1, grid),
            findCoord(2, grid),
            Point{ 11, 20 },
            Point{ 10, 22 },
        );
    } else {
        result.p2 = transform(
            findCoord(2026, grid),
            findCoord(1, grid),
            findCoord(2, grid),
            Point{ 47, 30 },
            Point{ 29, 59 },
        );
    }

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        6,
        solve,
        Result{ .p1 = 6, .p2 = .{ 12, 22 } },
        Result{ .p1 = 1461, .p2 = .{ 34, 39 } },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
