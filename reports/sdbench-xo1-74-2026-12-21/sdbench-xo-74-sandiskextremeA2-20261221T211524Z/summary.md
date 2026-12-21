# sdbench: 74-sandiskextremeA2 on xo

CPU Geode(TM) Integrated Processor by AMD PCS (431.208 MHz, 1 cores), Python 3.14.5, kernel 7.4.0-olpcmodern-k74. Card SN64G 10/2006. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | max ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|---|
| seq_write | 12.79 | - | - | - | - | 9.4 | - | - |
| seq_read_1M | 17.86 | 18 | - | - | - | 14.7 | 14668 | 17158 |
| seq_read_64k | 17.97 | 288 | - | - | - | 18.6 | 1160 | 1231 |
| seq_read_4k | 14.67 | 3756 | - | - | - | 37.2 | 145 | 34 |
| rand_read_4k | 5.50 | 1408 | 0.66 | 0.79 | 5.4 | 66.8 | 261 | 162 |
| rand_read_64k (16 x 4K pages, no readahead) | 6.62 | 106 | 9.87 | 10.22 | 14.2 | 38.9 | 2433 | 2093 |
| rand_write_4k_sync | 2.07 | 530 | 1.49 | 5.89 | 19.0 | 99.8 | 390 | 160 |
| files_write | 4.86 | 434 | - | - | - | 96.9 | 1085 | 690 |
| files_stat_cold | - | 2560 | - | - | - | - | 225 | 105 |
| files_read_cold | 4.89 | 437 | 1.69 | 11.31 | 14.1 | 98.6 | 1105 | 635 |

Cached 4 KiB read (syscall + interpreter floor): 57.6 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
Sequential reads go through the page cache with readahead, so seq_read_4k measures syscall cost, not 4 KiB card commands.
Busy CPU counts the whole machine: on a busy multi-core host it is noise; use proc CPU there.
