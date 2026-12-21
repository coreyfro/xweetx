# sdbench: 74-kingston on xo

CPU Geode(TM) Integrated Processor by AMD PCS (431.208 MHz, 1 cores), Python 3.14.5, kernel 7.4.0-olpcmodern-k74. Card SD32G 14/2004. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | max ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|---|
| seq_write | 12.38 | - | - | - | - | 9.7 | - | - |
| seq_read_1M | 17.49 | 17 | - | - | - | 15.2 | 15176 | 20420 |
| seq_read_64k | 17.60 | 282 | - | - | - | 18.5 | 1154 | 1369 |
| seq_read_4k | 14.68 | 3759 | - | - | - | 36.5 | 143 | 34 |
| rand_read_4k | 4.78 | 1224 | 0.74 | 1.00 | 12.8 | 66.1 | 258 | 164 |
| rand_read_64k (16 x 4K pages, no readahead) | 6.60 | 106 | 9.94 | 10.25 | 14.6 | 38.3 | 2394 | 1831 |
| rand_write_4k_sync | 2.46 | 629 | 1.13 | 4.92 | 173.2 | 85.8 | 335 | 160 |
| files_write | 5.03 | 449 | - | - | - | 94.6 | 1060 | 655 |
| files_stat_cold | - | 2578 | - | - | - | - | 215 | 110 |
| files_read_cold | 3.59 | 320 | 1.72 | 19.55 | 155.3 | 97.3 | 1090 | 635 |

Cached 4 KiB read (syscall + interpreter floor): 55.7 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
Sequential reads go through the page cache with readahead, so seq_read_4k measures syscall cost, not 4 KiB card commands.
Busy CPU counts the whole machine: on a busy multi-core host it is noise; use proc CPU there.
