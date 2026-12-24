# sdbench: 74-sandisk16 on xo

CPU Geode(TM) Integrated Processor by AMD PCS (431.208 MHz, 1 cores), Python 3.14.5, kernel 7.4.0-olpcmodern-k74. Card SL16G 13/2005. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | max ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|---|
| seq_write | 7.55 | - | - | - | - | 9.6 | - | - |
| seq_read_1M | 17.64 | 18 | - | - | - | 14.6 | 14580 | 18389 |
| seq_read_64k | 17.76 | 284 | - | - | - | 18.4 | 1150 | 1315 |
| seq_read_4k | 14.67 | 3754 | - | - | - | 36.5 | 142 | 33 |
| rand_read_4k | 5.04 | 1291 | 0.67 | 0.99 | 4.0 | 65.4 | 256 | 177 |
| rand_read_64k (16 x 4K pages, no readahead) | 6.41 | 103 | 9.76 | 13.02 | 13.6 | 38.5 | 2406 | 1948 |
| rand_write_4k_sync | 1.77 | 452 | 1.51 | 6.80 | 60.7 | 84.5 | 330 | 75 |
| files_write | 3.65 | 326 | - | - | - | 93.3 | 1045 | 635 |
| files_stat_cold | - | 2335 | - | - | - | - | 215 | 105 |
| files_read_cold | 4.70 | 419 | 1.81 | 10.90 | 14.8 | 97.8 | 1095 | 665 |

Cached 4 KiB read (syscall + interpreter floor): 54.4 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
Sequential reads go through the page cache with readahead, so seq_read_4k measures syscall cost, not 4 KiB card commands.
Busy CPU counts the whole machine: on a busy multi-core host it is noise; use proc CPU there.
