# sdbench: 74-samsung on xo

CPU Geode(TM) Integrated Processor by AMD PCS (431.208 MHz, 1 cores), Python 3.14.5, kernel 7.4.0-olpcmodern-k74. Card BC1S5 04/2005. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | max ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|---|
| seq_write | 8.33 | - | - | - | - | 8.6 | - | - |
| seq_read_1M | 17.98 | 18 | - | - | - | 14.7 | 14668 | 16475 |
| seq_read_64k | 17.95 | 287 | - | - | - | 18.5 | 1156 | 1194 |
| seq_read_4k | 14.74 | 3774 | - | - | - | 36.8 | 144 | 37 |
| rand_read_4k | 4.88 | 1249 | 0.76 | 0.89 | 5.0 | 66.0 | 258 | 131 |
| rand_read_64k (16 x 4K pages, no readahead) | 6.79 | 109 | 9.63 | 10.28 | 14.3 | 38.5 | 2409 | 1871 |
| rand_write_4k_sync | 1.23 | 315 | 3.05 | 6.80 | 20.9 | 85.8 | 335 | 85 |
| files_write | 2.95 | 264 | - | - | - | 95.1 | 1065 | 685 |
| files_stat_cold | - | 2650 | - | - | - | - | 215 | 125 |
| files_read_cold | 4.75 | 424 | 1.70 | 10.56 | 16.1 | 98.2 | 1100 | 695 |

Cached 4 KiB read (syscall + interpreter floor): 56.0 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
Sequential reads go through the page cache with readahead, so seq_read_4k measures syscall cost, not 4 KiB card commands.
Busy CPU counts the whole machine: on a busy multi-core host it is noise; use proc CPU there.
