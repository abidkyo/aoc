// -----------------------------------------------------------------------------

// NOTE: The implementation use (row,col) or (y,x) notation,
// row increasing downward and column increasing rightward,
// same as array/grid indexing.

const std = @import("std");

pub const Point = @Vector(2, i32);
pub const origin: Point = .{ 0, 0 };

test "point variable" {
    const a: Point = .{ 1, 2 };

    try std.testing.expectEqual(1, a[0]);
    try std.testing.expectEqual(2, a[1]);

    const b: Point = .{ 3, 4 };

    try std.testing.expectEqual(3, b[0]);
    try std.testing.expectEqual(4, b[1]);

    var c: Point = .{ 5, 6 };
    c[0] = 7;
    c[1] = 8;

    try std.testing.expectEqual(7, c[0]);
    try std.testing.expectEqual(8, c[1]);
}

test "point operation" {
    const a: Point = .{ 1, 2 };
    const b: Point = .{ 3, 4 };
    const n: Point = @splat(5);

    try std.testing.expectEqual(3, b[0]);
    try std.testing.expectEqual(4, b[1]);
    try std.testing.expectEqual(Point{ 4, 6 }, a + b);
    try std.testing.expectEqual(Point{ 2, 2 }, b - a);
    try std.testing.expectEqual(Point{ 3, 8 }, a * b);
    try std.testing.expectEqual(Point{ 3, 2 }, b / a);
    try std.testing.expectEqual(Point{ 3, 2 }, @divFloor(b, a));
    try std.testing.expectEqual(Point{ 5, 10 }, a * n);
}

pub const Direction = struct {
    pub const up: Point = Point{ -1, 0 };
    pub const right = Point{ 0, 1 };
    pub const down = Point{ 1, 0 };
    pub const left = Point{ 0, -1 };
    pub const upper_left = Point{ -1, -1 };
    pub const upper_right = Point{ -1, 1 };
    pub const down_right = Point{ 1, 1 };
    pub const down_left = Point{ 1, -1 };

    // clockwise
    pub const cardinal = [_]Point{ up, right, down, left };
    pub const all = [_]Point{
        up,
        upper_right,
        right,
        down_right,
        down,
        down_left,
        left,
        upper_left,
    };

    pub fn fromChar(c: u8) Point {
        return switch (c) {
            'u', 'U' => up,
            'r', 'R' => right,
            'd', 'D' => down,
            'l', 'L' => left,
            else => unreachable,
        };
    }
};

pub fn manhattan_distance(a: Point, b: Point) u32 {
    return @abs(a[0] - b[0]) + @abs(a[1] - b[1]);
}

test "manhattan distance" {
    const a = origin;
    const b: Point = .{ 10, 4 };

    const c = manhattan_distance(a, b);

    try std.testing.expectEqual(14, c);
}

// EOF -------------------------------------------------------------------------
