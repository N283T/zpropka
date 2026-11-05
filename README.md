# zpropka

A Zig port of [PROPKA 3.5.1](https://github.com/jensengroup/propka) for
protein pKa prediction.

Status: work in progress. Goal is residue-by-residue agreement with PROPKA
3.5.1 on its regression set.

License: LGPL-2.1 (derivative of PROPKA). See `NOTICE.md`.

## Build

```sh
zig build
zig build test
```
