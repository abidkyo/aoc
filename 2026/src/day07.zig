// -----------------------------------------------------------------------------

const std = @import("std");
const Allocator = std.mem.Allocator;

const CoeffsMap = std.array_hash_map.String(f32);
const EQList = std.ArrayList(EQ);

const aoc = @import("aoc");
const Point = @Vector(2, f32);

const EQ = struct {
    coeffs: CoeffsMap,
    rhs: Point,

    fn init(allocator: Allocator, capacity: usize) !EQ {
        var coeffs: CoeffsMap = .empty;
        try coeffs.ensureTotalCapacity(allocator, capacity);

        return .{ .coeffs = coeffs, .rhs = .{ 0, 0 } };
    }
};

pub const Result = struct {
    p1: Point,
    p2: Point,

    pub fn format(self: @This(), writer: *std.Io.Writer) std.Io.Writer.Error!void {
        return writer.print("p1 = {d}, p2 = {d}", .{ self.p1, self.p2 });
    }
};

fn parse(eq: *EQ, line: []const u8) void {
    var i: u8 = 0;
    var tokens: [4][]const u8 = undefined;

    var it = std.mem.tokenizeAny(u8, line, "isatfrombetweenand, ");
    while (it.next()) |tok| : (i += 1) tokens[i] = tok;

    const key = tokens[0];

    const px = std.fmt.parseInt(i16, tokens[1], 10) catch 0;
    const py = std.fmt.parseInt(i16, tokens[2], 10) catch 0;
    const p: Point = .{ px, py };

    const find = std.mem.find;

    if (find(u8, line, "from")) |_| {
        // P = A - B
        eq.rhs = p;
        eq.coeffs.putAssumeCapacity(key, 1);
        eq.coeffs.putAssumeCapacity(tokens[3], -1);
    } else if (find(u8, line, "between")) |_| {
        // A = (B + C) / 2 --> 0 = 2A - B - C
        eq.rhs = .{ 0, 0 };
        eq.coeffs.putAssumeCapacity(key, 2);
        eq.coeffs.putAssumeCapacity(tokens[1], -1);
        eq.coeffs.putAssumeCapacity(tokens[2], -1);
    } else if (find(u8, line, "at")) |_| {
        // P = A
        eq.rhs = p;
        eq.coeffs.putAssumeCapacity(key, 1);
    } else {
        unreachable;
    }
}

fn solveEqs(eqs: []EQ) void {
    for (eqs, 0..) |*e, ei| {
        // find pivot
        var pk: []const u8 = undefined;
        var pv: f32 = undefined;
        for (e.coeffs.keys(), e.coeffs.values()) |k, v| {
            if (v != 0) {
                pk = k;
                pv = v;
                break;
            }
        }

        // normalize
        for (e.coeffs.values()) |*v| v.* /= pv;
        e.rhs /= @splat(pv);

        // eliminate
        for (eqs, 0..) |*f, fi| {
            if (fi == ei) continue;
            const c = f.coeffs.get(pk) orelse continue;
            if (c == 0) continue;

            for (e.coeffs.keys(), e.coeffs.values()) |k, v| {
                if (v == 0) continue;
                const cur = f.coeffs.get(k) orelse 0;
                f.coeffs.putAssumeCapacity(k, cur - v * c);
            }
            f.rhs = f.rhs - e.rhs * Point{ c, c };
        }
    }
}

pub fn solve(allocator: Allocator, data: []const u8, test_run: bool) !Result {
    var result: Result = .{ .p1 = .{ 0, 0 }, .p2 = .{ 0, 0 } };

    const lines = try aoc.splitlines(allocator, data);
    defer allocator.free(lines);

    var eqs: EQList = .empty;
    try eqs.ensureTotalCapacity(allocator, lines.len);
    defer eqs.deinit(allocator);

    for (lines) |line| {
        var eq: EQ = try .init(allocator, lines.len / 8);
        parse(&eq, line);
        eqs.appendAssumeCapacity(eq);
    }
    solveEqs(eqs.items);

    var p1: bool = false;
    var p2: bool = false;
    for (eqs.items) |eq| {
        if (eq.coeffs.get("SHOVEL")) |_| {
            result.p1 = eq.rhs;
            p1 = true;
        } else if (eq.coeffs.get("X")) |_| {
            result.p2 = eq.rhs;
            p2 = true;
        }
        if (p1 and (p2 or test_run)) break;
    }

    return result;
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    const solver: aoc.AOCSolver(Result) = .init(
        2026,
        7,
        solve,
        Result{ .p1 = .{ 10185, 13797 }, .p2 = .{ 0, 0 } },
        Result{ .p1 = .{ 18890, 14567 }, .p2 = .{ 10034, 12343 } },
    );

    solver.info();

    try solver.run(allocator, io, true);
    try solver.run(allocator, io, false);
}

// EOF -------------------------------------------------------------------------
