// -----------------------------------------------------------------------------

const std = @import("std");
const array_hash_map = std.array_hash_map;
const Allocator = std.mem.Allocator;
const test_allocator = std.testing.allocator;

pub fn Counter(comptime K: type) type {
    return struct {
        map: resolveType(K),

        const Self = @This();

        pub const empty: Self = .{ .map = .empty };

        pub fn deinit(self: *Self, allocator: Allocator) void {
            self.map.deinit(allocator);
        }

        pub fn clone(self: Self, allocator: Allocator) !Self {
            const new_map = try self.map.clone(allocator);
            return .{ .map = new_map };
        }

        pub fn get(self: Self, item: K) usize {
            return self.map.get(item) orelse 0;
        }

        pub fn keys(self: Self) []K {
            return self.map.keys();
        }

        pub fn values(self: Self) []usize {
            return self.map.values();
        }

        pub fn total(self: Self) usize {
            var sum: usize = 0;
            for (self.map.values()) |val| sum += val;
            return sum;
        }

        pub fn increment(self: *Self, allocator: Allocator, item: K, n: usize) !void {
            const val = self.map.get(item) orelse 0;
            try self.map.put(allocator, item, val + n);
        }

        pub fn addFromSlice(self: *Self, allocator: Allocator, slice: []const K) !void {
            try self.map.ensureUnusedCapacity(allocator, slice.len);

            for (slice) |item| try self.increment(allocator, item, 1);
        }

        pub fn addFromIterator(self: *Self, allocator: Allocator, it: anytype) !void {
            try self.map.ensureUnusedCapacity(allocator, it.buffer.len);
            while (it.next()) |item| try self.increment(allocator, item, 1);
        }

        pub fn sortAsc(self: *Self) void {
            self.sort(false);
        }

        pub fn sortDesc(self: *Self) void {
            self.sort(true);
        }

        const SortContext = struct {
            keys: []K,
            values: []usize,
            // reversed = false : ascending values
            // reversed = true  : descending values
            reversed: bool = false,

            pub fn lessThan(ctx: @This(), a_index: usize, b_index: usize) bool {
                if (ctx.values[a_index] == ctx.values[b_index]) {
                    // ascending keys
                    if (K == []const u8) {
                        return std.mem.order(
                            u8,
                            ctx.keys[a_index],
                            ctx.keys[b_index],
                        ) == .lt;
                    }
                    return ctx.keys[a_index] < ctx.keys[b_index];
                }
                const less_than: bool = ctx.values[a_index] < ctx.values[b_index];

                if (ctx.reversed) return !less_than;
                return less_than;
            }
        };

        pub fn sort(self: *Self, reversed: bool) void {
            const sort_ctx = SortContext{
                .keys = self.map.keys(),
                .values = self.map.values(),
                .reversed = reversed,
            };
            self.map.sort(sort_ctx);
        }
    };
}

test "increment/get item" {
    var counter = Counter([]const u8).empty;
    defer counter.deinit(test_allocator);

    try std.testing.expectEqual(counter.get("abc"), 0);

    try counter.increment(test_allocator, "abc", 1);
    try std.testing.expectEqual(counter.get("abc"), 1);

    try counter.increment(test_allocator, "abc", 1);
    try std.testing.expectEqual(counter.get("abc"), 2);
}

test "addFromSlice" {
    var counter = Counter(u8).empty;
    defer counter.deinit(test_allocator);

    const slice: []const u8 = "aaabbc";
    try counter.addFromSlice(test_allocator, slice);

    try std.testing.expectEqual(counter.get('a'), 3);
    try std.testing.expectEqual(counter.get('b'), 2);
    try std.testing.expectEqual(counter.get('c'), 1);
}

test "addFromIterator" {
    var counter = Counter([]const u8).empty;
    defer counter.deinit(test_allocator);

    const words: []const u8 = "my cat is a cat";

    var it = std.mem.tokenizeScalar(u8, words, ' ');
    try counter.addFromIterator(test_allocator, &it);

    try std.testing.expectEqual(counter.get("my"), 1);
    try std.testing.expectEqual(counter.get("cat"), 2);
    try std.testing.expectEqual(counter.get("is"), 1);
    try std.testing.expectEqual(counter.get("a"), 1);
}

test "sort asc/desc u8 keys" {
    var counter = Counter(u8).empty;
    defer counter.deinit(test_allocator);

    const slice: []const u8 = "bbbdaaacczzzz";
    try counter.addFromSlice(test_allocator, slice);

    counter.sortAsc();

    var expected_keys: []const u8 = &.{ 'd', 'c', 'a', 'b', 'z' };
    var expected_values: []const usize = &.{ 1, 2, 3, 3, 4 };

    try std.testing.expectEqualSlices(u8, expected_keys, counter.keys());
    try std.testing.expectEqualSlices(usize, expected_values, counter.values());

    counter.sortDesc();

    expected_keys = &.{ 'z', 'a', 'b', 'c', 'd' };
    expected_values = &.{ 4, 3, 3, 2, 1 };

    try std.testing.expectEqualSlices(u8, expected_keys, counter.keys());
    try std.testing.expectEqualSlices(usize, expected_values, counter.values());
}

test "sort asc string keys" {
    var counter = Counter([]const u8).empty;
    defer counter.deinit(test_allocator);

    const strings: [3][]const u8 = .{ "abc", "def", "aab" };
    var expected: [3][]const u8 = .{ "aab", "abc", "def" };

    try counter.addFromSlice(test_allocator, strings[0..]);
    counter.sortAsc();

    try std.testing.expectEqualSlices(
        []const u8,
        expected[0..],
        counter.keys(),
    );
}

test "total" {
    var counter = Counter(u8).empty;
    defer counter.deinit(test_allocator);

    const slice: []const u8 = "bbbdaaacczzzz";
    try counter.addFromSlice(test_allocator, slice);

    try std.testing.expectEqual(counter.total(), slice.len);
}

fn resolveType(comptime T: type) type {
    // rely on compile error for other types
    if (T == []const u8) return array_hash_map.String(usize);
    return array_hash_map.Auto(T, usize);
}

test "resolveType" {
    try std.testing.expectEqual(
        resolveType(u8),
        array_hash_map.Auto(u8, usize),
    );

    try std.testing.expectEqual(
        resolveType([]const u8),
        array_hash_map.String(usize),
    );
}

// EOF -------------------------------------------------------------------------
