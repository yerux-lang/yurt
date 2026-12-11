# Benchmarks

Measured on 2026-12-11 with Yerux 2.1.2 (C backend) on a 12-thread AMD Ryzen 5 4600H laptop running Linux, one
thread. They say how Yurt compares with itself between versions, not with another framework measured
elsewhere.

| Operation | Per second | Each |
|---|---|---|
| plain request through the application, in process | 183,000 | 5.5 us |
| request that reads a row and answers JSON | 160,000 | 6.2 us |
| `get` by id, 1000 rows | 4,500,000 | 0.2 us |
| filtered and ordered query, 1000 rows | 71,000 | 14 us |
| insert, in memory | 240,000 | 4.1 us |
| insert, with the log | 62,000 | 16 us |

The last figure was taken on a memory file system, where `fsync` costs nothing: on a disk each commit waits for
the device, usually milliseconds. Group writes in `database.atomic`.

## Running them

```sh
cd bench && yerux lock && yerux build src/main.yx -o bench && ./bench
```
