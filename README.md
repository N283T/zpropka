# zpropka

A Zig port of [PROPKA 3.5.1](https://github.com/jensengroup/propka) for
protein pKa prediction from PDB files.

zpropka follows the Python code closely and calls the platform libm, so its
results match PROPKA bit-for-bit. Its `.pka` files are byte-identical to
PROPKA 3.5.1's (apart from the date in the header) on PROPKA's regression set
and on 185 real-world structures. See `DEVIATIONS.md` for the intentional
differences and the parts that are not ported (Marvin ligand pKa values,
mol2 input).

License: LGPL-2.1 (derivative of PROPKA). See `NOTICE.md`.

## Build

```sh
zig build -Doptimize=ReleaseFast
zig build test        # unit tests + PROPKA regression suite (tests/data)
```

Requires Zig 0.16 and a C library (libm).

## Usage

```sh
zpropka protein.pdb                       # writes protein.pka in the cwd, like propka3
zpropka protein.pdb -o out.pka --json out.json
zpropka protein.pdb --titrate_only "A:10,A:11"
```

`--json` writes, for each group in the summary, the predicted and model pKa
and the determinant breakdown: desolvation (`regular`, `re`), side-chain
hydrogen bonds, backbone hydrogen bonds and Coulomb interactions, each with
per-partner contributions.

## Library use

```zig
const zpropka = @import("zpropka");

var result = try zpropka.api.predictPdb(allocator, pdb_text, "name", .{});
defer result.deinit();
for (result.groups) |g| {
    // g.residue_type, g.chain_id, g.res_num, g.icode, g.pka, g.model_pka,
    // g.desolvation, g.sidechain_hbond, g.backbone_hbond, g.coulomb, ...
}
```

The terms add up to `pka` (PROPKA's additive model); groups PROPKA does not
titrate (e.g. disulfide-bonded CYS) have `pka` 99.99. zreduce uses this API
for `zreduce pka --engine propka` (`zig build -Dpropka=true`).
