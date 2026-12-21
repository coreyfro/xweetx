# sdbench: 74-sandiskextreme on xo

CPU Geode(TM) Integrated Processor by AMD PCS (431.208 MHz, 1 cores), Python 3.14.5, kernel 7.4.0-olpcmodern-k74. Card SP32G 08/2006. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | max ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|---|
| seq_write | 12.76 | - | - | - | - | 9.3 | - | - |
| seq_read_1M | 18.03 | 18 | - | - | - | 14.4 | 14414 | 15615 |
| seq_read_64k | 18.00 | 288 | - | - | - | 18.6 | 1161 | 1178 |
| seq_read_4k | 14.62 | 3743 | - | - | - | 36.9 | 144 | 32 |
| rand_read_4k | 5.75 | 1473 | 0.61 | 0.82 | 8.0 | 65.5 | 256 | 190 |
| rand_read_64k (16 x 4K pages, no readahead) | 7.23 | 116 | 9.05 | 9.45 | 13.6 | 38.4 | 2402 | 1961 |
| rand_write_4k_sync | 2.48 | 634 | 0.99 | 3.10 | 3.5 | 85.8 | 335 | 325 |
| files_write | 5.40 | 482 | - | - | - | 95.5 | 1070 | 650 |
| files_stat_cold | - | 2441 | - | - | - | - | 220 | 100 |
| files_read_cold | 5.02 | 448 | 1.68 | 10.41 | 14.5 | 95.5 | 1070 | 685 |

Cached 4 KiB read (syscall + interpreter floor): 55.5 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
Sequential reads go through the page cache with readahead, so seq_read_4k measures syscall cost, not 4 KiB card commands.
Busy CPU counts the whole machine: on a busy multi-core host it is noise; use proc CPU there.
