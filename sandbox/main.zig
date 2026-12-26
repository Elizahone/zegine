const std = @import("std");
const zg = @import("zegine");

pub fn main() !void {
    zg.print_hello();
    var app = try zg.Application.init();
    defer app.deinit();
    try app.run();
}
