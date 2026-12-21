# sdbench: 74-sandisk32 on xo

CPU Geode(TM) Integrated Processor by AMD PCS (431.208 MHz, 1 cores), Python 3.14.5, kernel 7.4.0-olpcmodern-k74. Card SD32G 10/2005. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | max ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|---|
| seq_write | 12.14 | - | - | - | - | 8.9 | - | - |
| seq_read_1M | 17.90 | 18 | - | - | - | 15.0 | 14951 | 17451 |
| seq_read_64k | 18.00 | 288 | - | - | - | 18.5 | 1158 | 1198 |
| seq_read_4k | 14.73 | 3771 | - | - | - | 36.8 | 144 | 35 |
| rand_read_4k | 5.50 | 1407 | 0.65 | 0.82 | 5.0 | 65.7 | 257 | 163 |
| rand_read_64k (16 x 4K pages, no readahead) | 6.71 | 107 | 9.71 | 10.08 | 38.7 | 38.6 | 2415 | 1908 |
| rand_write_4k_sync | 2.21 | 565 | 1.15 | 5.51 | 46.3 | 87.0 | 340 | 290 |
| files_write | 4.77 | 425 | - | - | - | 95.5 | 1070 | 670 |
| files_stat_cold | - | 2535 | - | - | - | - | 220 | 100 |
| files_read_cold | 4.77 | 426 | 1.77 | 10.91 | 14.6 | 98.2 | 1100 | 645 |

Cached 4 KiB read (syscall + interpreter floor): 55.9 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
Sequential reads go through the page cache with readahead, so seq_read_4k measures syscall cost, not 4 KiB card commands.
Busy CPU counts the whole machine: on a busy multi-core host it is noise; use proc CPU there.
