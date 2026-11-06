//! Ported from tests/test_basic_regression.py (PROPKA 3.5.1, LGPL-2.1).
//!
//! Runs the zpropka pipeline on every PROPKA regression PDB that has a
//! reference result and checks each pKa value (and the pI where available)
//! within 0.01 of PROPKA 3.5.1, in the same order.

const std = @import("std");
const zpropka = @import("zpropka");

const MAX_ERR_ABS: f64 = 0.01;

const Case = struct {
    pdb: []const u8,
    pdb_text: []const u8,
    ref_text: []const u8,
    ref_is_json: bool = false,
    titrate_only: ?[]const u8 = null,
};

const cases = [_]Case{
    .{ .pdb = "sample-issue-140", .pdb_text = @embedFile("data/sample-issue-140.pdb"), .ref_text = @embedFile("data/sample-issue-140.dat") },
    .{ .pdb = "1FTJ-Chain-A", .pdb_text = @embedFile("data/1FTJ-Chain-A.pdb"), .ref_text = @embedFile("data/1FTJ-Chain-A.dat") },
    .{ .pdb = "1HPX", .pdb_text = @embedFile("data/1HPX.pdb"), .ref_text = @embedFile("data/1HPX.json"), .ref_is_json = true },
    .{ .pdb = "4DFR", .pdb_text = @embedFile("data/4DFR.pdb"), .ref_text = @embedFile("data/4DFR.dat") },
    .{ .pdb = "3SGB", .pdb_text = @embedFile("data/3SGB.pdb"), .ref_text = @embedFile("data/3SGB.dat") },
    .{
        .pdb = "3SGB-subset",
        .pdb_text = @embedFile("data/3SGB-subset.pdb"),
        .ref_text = @embedFile("data/3SGB-subset.dat"),
        .titrate_only = "E:17,E:18,E:19,E:29,E:44,E:45,E:46,E:118,E:119,E:120,E:139",
    },
    // '--quiet' only changes logging
    .{ .pdb = "1HPX-warn", .pdb_text = @embedFile("data/1HPX-warn.pdb"), .ref_text = @embedFile("data/1HPX-warn.dat") },
};

const PkaData = struct {
    pka: std.ArrayList(f64) = .empty,
    pi_folded: ?f64 = null,
    pi_unfolded: ?f64 = null,
};

fn firstFloat(s: []const u8) ?f64 {
    // re.search(r'\d+\.\d+', s)
    var i: usize = 0;
    while (i < s.len) : (i += 1) {
        if (!std.ascii.isDigit(s[i])) continue;
        var j = i;
        while (j < s.len and std.ascii.isDigit(s[j])) j += 1;
        if (j < s.len and s[j] == '.' and j + 1 < s.len and std.ascii.isDigit(s[j + 1])) {
            var k = j + 1;
            while (k < s.len and std.ascii.isDigit(s[k])) k += 1;
            return std.fmt.parseFloat(f64, s[i..k]) catch null;
        }
        i = j;
    }
    return null;
}

/// parse_pka from test_basic_regression.py
fn parsePka(gpa: std.mem.Allocator, text: []const u8) !PkaData {
    var data: PkaData = .{};
    var at_pka = false;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (at_pka) {
            if (std.mem.startsWith(u8, line, "---")) {
                at_pka = false;
            } else {
                const rest = if (line.len > 13) line[13..] else "";
                try data.pka.append(gpa, firstFloat(rest) orelse return error.NoPkaInLine);
            }
        } else if (std.mem.indexOf(u8, line, "model-pKa") != null) {
            at_pka = true;
        } else if (std.mem.startsWith(u8, line, "The pI is")) {
            const a = std.mem.indexOf(u8, line, "is").? + 2;
            const f1 = firstFloat(line[a..]).?;
            const b = std.mem.indexOf(u8, line, "(folded) and").? + 12;
            const f2 = firstFloat(line[b..]).?;
            data.pi_folded = f1;
            data.pi_unfolded = f2;
        }
    }
    return data;
}

fn parseRef(gpa: std.mem.Allocator, case: Case) !PkaData {
    var data: PkaData = .{};
    if (case.ref_is_json) {
        const parsed = try std.json.parseFromSliceLeaky(struct {
            pI_folded: f64,
            pI_unfolded: f64,
            pKa: []const f64,
        }, gpa, case.ref_text, .{});
        try data.pka.appendSlice(gpa, parsed.pKa);
        data.pi_folded = parsed.pI_folded;
        data.pi_unfolded = parsed.pI_unfolded;
    } else {
        var lines = std.mem.splitScalar(u8, case.ref_text, '\n');
        while (lines.next()) |line| {
            const t = std.mem.trim(u8, line, " \t\r");
            if (t.len == 0) continue;
            try data.pka.append(gpa, try std.fmt.parseFloat(f64, t));
        }
    }
    return data;
}

fn runCase(case: Case) !void {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    var params = try zpropka.Parameters.loadDefault(std.testing.allocator);
    defer params.deinit();
    var options: zpropka.Options = .{};
    if (case.titrate_only) |t| options.titrate_only = try zpropka.lib.parseResList(arena, t);

    const mc = try zpropka.runPdb(std.testing.allocator, &params, case.pdb_text, case.pdb, options);
    defer mc.deinit();
    var out: std.Io.Writer.Allocating = .init(arena);
    try zpropka.output.writePka(&out.writer, mc, .{ .year = 2020, .month = 1, .day = 1 });

    const got = try parsePka(arena, out.written());
    const ref = try parseRef(arena, case);
    if (got.pka.items.len != ref.pka.items.len) {
        std.debug.print("{s}: expected {d} pKa values, got {d}\n", .{ case.pdb, ref.pka.items.len, got.pka.items.len });
        return error.CountMismatch;
    }
    var fails: usize = 0;
    for (got.pka.items, ref.pka.items, 0..) |g, r, i| {
        if (!(@abs(g - r) <= MAX_ERR_ABS + 1e-12)) {
            std.debug.print("{s}: pKa #{d}: got {d:.2}, expected {d:.2}\n", .{ case.pdb, i, g, r });
            fails += 1;
        }
    }
    if (ref.pi_folded) |p| {
        if (!(@abs(got.pi_folded.? - p) <= MAX_ERR_ABS + 1e-12)) fails += 1;
        if (!(@abs(got.pi_unfolded.? - ref.pi_unfolded.?) <= MAX_ERR_ABS + 1e-12)) fails += 1;
    }
    if (fails > 0) return error.PkaMismatch;
}

test "regression: sample-issue-140" {
    try runCase(cases[0]);
}
test "regression: 1FTJ-Chain-A" {
    try runCase(cases[1]);
}
test "regression: 1HPX" {
    try runCase(cases[2]);
}
test "regression: 4DFR" {
    try runCase(cases[3]);
}
test "regression: 3SGB" {
    try runCase(cases[4]);
}
test "regression: 3SGB --titrate_only" {
    try runCase(cases[5]);
}
test "regression: 1HPX-warn --quiet" {
    try runCase(cases[6]);
}

test "api: predictPdb returns additive per-group results" {
    var result = try zpropka.api.predictPdb(std.testing.allocator, @embedFile("data/1FTJ-Chain-A.pdb"), "1FTJ-Chain-A", .{});
    defer result.deinit();
    try std.testing.expect(result.groups.len > 10);
    for (result.groups) |g| {
        if (g.pka >= 99.0) continue; // PROPKA marks non-titrating (e.g. disulfide) groups 99.99
        const sum = g.model_pka + g.desolvation + g.sidechain_hbond + g.backbone_hbond + g.coulomb;
        try std.testing.expectApproxEqAbs(g.pka, sum, 0.011);
    }
}
