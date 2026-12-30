const std = @import("std");
const Timestamp = std.Io.Timestamp;
const Clock = @This();

start_time: Timestamp,
elapsed_time: Timestamp,

pub fn init(io: std.Io) Clock {
    return .{
        .start_time = std.Io.Clock.awake.now(io),
        .elapsed_time = .zero,
    };
}
pub fn deinit(self: *Clock, io: std.Io) void {
    _ = io;
    self.start_time = .zero;
    self.elapsed_time = .zero;
}

pub fn tick(self: *Clock, io: std.Io) void {
    const now = std.Io.Clock.awake.now(io);
    self.elapsed_time = .{ .nanoseconds = now.nanoseconds - self.start_time.nanoseconds };
}

pub fn toSecond(self: Clock) f32 {
    return @as(f32, @floatFromInt(self.elapsed_time.toMilliseconds())) / @as(f32, std.time.ms_per_s);
}

test {
    var clock = Clock.init(std.testing.io);
    std.debug.print("{any}\n", .{ clock });
    clock.tick(std.testing.io);
    std.debug.print("{any}\n", .{ clock });
}
