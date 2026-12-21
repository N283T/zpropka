# zpropka — Zig port of PROPKA 3.5.1 for protein pKa prediction

## Checks

```bash
zig fmt --check build.zig build.zig.zon src/*.zig tests/*.zig
zig build test --summary all   # unit tests + PROPKA regression suite (tests/data)
zig build -Doptimize=ReleaseFast
```

## Reference & data

- Oracle: PROPKA 3.5.1. Intentional differences and out-of-scope features are listed in `DEVIATIONS.md`.
- Structure data: `$HOME/pdb` (read-only).

## Invariants

- Links platform `libm` (`link_libc = true`) so transcendental math matches CPython's `math` module bit-for-bit; `.pka` output is byte-identical to PROPKA 3.5.1 except for the UTC header date.
- Coupled-group iteration uses deterministic group-list order rather than Python `set` pointer order.
- Licensed under **LGPL-2.1** (derivative of PROPKA; see `NOTICE.md`).

## Do not

- Replace `libm` calls with approximations that break byte-identical `.pka` parity with PROPKA 3.5.1.
- Copy LGPL-2.1 code from `zpropka` into MIT-licensed ZBioKit repositories.
- Modify `$HOME/pdb`.
