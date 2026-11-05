//! zpropka command-line entry point.

const std = @import("std");
const zpropka = @import("zpropka");

pub fn main() !void {
    std.debug.print("zpropka (port of PROPKA {s}) - not yet functional\n", .{zpropka.propka_version});
}
