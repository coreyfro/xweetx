# sdbench: 74-patriot on xo

CPU Geode(TM) Integrated Processor by AMD PCS (431.208 MHz, 1 cores), Python 3.14.5, kernel 7.4.0-olpcmodern-k74. Card ? 01/2003. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | max ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|---|
| seq_write | 5.43 | - | - | - | - | 9.6 | - | - |
| seq_read_1M | 16.80 | 17 | - | - | - | 14.9 | 14902 | 7734 |
| seq_read_64k | 16.71 | 267 | - | - | - | 18.2 | 1135 | 471 |
| seq_read_4k | 14.27 | 3652 | - | - | - | 36.5 | 143 | 32 |
| rand_read_4k | 4.50 | 1152 | 0.82 | 1.13 | 1.8 | 67.2 | 262 | 191 |
| rand_read_64k (16 x 4K pages, no readahead) | 5.36 | 86 | 12.16 | 12.72 | 13.6 | 39.0 | 2434 | 2120 |
| rand_write_4k_sync | 0.25 | 64 | 5.98 | 50.05 | 65.0 | 88.3 | 345 | 39 |
| files_write | 2.80 | 250 | - | - | - | 94.2 | 1055 | 625 |
| files_stat_cold | - | 2442 | - | - | - | - | 215 | 110 |
| files_read_cold | 4.13 | 368 | 2.16 | 12.47 | 16.1 | 97.8 | 1095 | 645 |

Cached 4 KiB read (syscall + interpreter floor): 55.6 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
Sequential reads go through the page cache with readahead, so seq_read_4k measures syscall cost, not 4 KiB card commands.
Busy CPU counts the whole machine: on a busy multi-core host it is noise; use proc CPU there.
