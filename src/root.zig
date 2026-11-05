//! zpropka: a Zig port of PROPKA 3.5.1 (protein pKa prediction).
//!
//! This is a derivative work of PROPKA (https://github.com/jensengroup/propka),
//! licensed under the GNU Lesser General Public License v2.1. See LICENSE and
//! NOTICE.md.

const std = @import("std");

pub const propka_version = "3.5.1";

test {
    std.testing.refAllDecls(@This());
}
