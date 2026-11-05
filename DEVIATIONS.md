# Deviations from PROPKA 3.5.1

zpropka translates PROPKA 3.5.1 closely and reproduces its `.pka` output
byte-for-byte on PROPKA's regression set and on the real-world structures we
tested (apart from the date in the header line). This file records every
intentional difference.

## Behavior that can differ

- **Iteration order of coupled-group systems.** `get_coupled_systems`
  iterates a Python `set` of groups. Because `Group.__hash__` is `id()`, that
  order depends on memory addresses and is not reproducible even between two
  PROPKA runs. zpropka iterates in list (group) order instead. The order
  only matters when two covalently coupled groups have exactly equal pKa
  values (`max`/`min` tie-breaking in `coupling_effects`).
- **Header date** is computed in UTC; PROPKA uses the local date.
- **Non-`variable` pH in a custom `propka.cfg`.** PROPKA passes the string
  through and fails in arithmetic; zpropka parses it as a float.

## Not ported (out of scope)

- Marvin-based ligand pKa values (`ligand_pka_values.py`, `ligand_typing
  marvin`): zpropka reports an error if a parameter file selects it.
- mol2 input, zip-archive input, PROPKA input files, `--mutation` and related
  options, multiple input files per invocation.
- The alternative `Version` classes (`Propka30`, `SimpleHB`,
  `ElementBasedLigandInteractions`) and `protonate_30_style`. The default
  `propka.cfg` selects `VersionA`, which is ported.
- Residue-template bonding from `protein_bonds.json` (`BondMaker.find_bonds_
  for_protein` and friends). PROPKA loads the file but its pipeline only uses
  distance-based bonding, which is ported.
- Hybrid-36 atom serial numbers: serials are only bookkeeping (atoms are
  renumbered after sorting), so non-decimal serials are read as 0.
- Logging: warnings (`protein_precheck`, missing interaction atoms, unknown
  elements), the coupling maps, and the `--display-coupled-residues` swap
  report are not printed. With `-d`, PROPKA also writes `<name>_alt_state.pka`;
  zpropka does not implement `-d`.
- Folding-profile `--pH`, `--window`, `--grid` and `--reference` options are
  not exposed on the command line (the defaults are used).

## Additions

- `-o/--output` to choose the `.pka` path (PROPKA always writes
  `<stem>.pka` in the working directory, which remains the default).
- `--json FILE`: per-group pKa, model pKa and determinant breakdown.
