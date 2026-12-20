# sdbench: XO-Sandisk16 on xo-2B-E7-47.localdomain

CPU Geode(TM) Integrated Processor by AMD PCS (431.234 MHz, 1 cores), Python 2.5.1, kernel 2.6.25-20080925.1.olpc.f10b654367d7065. Card SL16G 13/2005. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 7.65 | - | - | - | 13.1 | - | - |
| seq_read_1M | 16.59 | 17 | - | - | 3.4 | 3438 | 5186 |
| seq_read_64k | 16.52 | 264 | - | - | 2.2 | 139 | 216 |
| seq_read_4k | 16.81 | 4303 | - | - | 3.9 | 15 | 23 |
| rand_read_4k | 3.89 | 997 | 0.92 | 1.27 | 16.1 | 63 | 86 |
| rand_read_64k | 5.08 | 81 | 13.28 | 16.53 | 5.3 | 332 | 658 |
| rand_write_4k_sync | 1.48 | 379 | 1.64 | 12.38 | 23.0 | 90 | 100 |
| files_write | 4.32 | 369 | - | - | 61.0 | 715 | 800 |
| files_stat_cold | - | 4111 | - | - | - | 30 | 30 |
| files_read_cold | 6.16 | 526 | 1.55 | 5.51 | 6.8 | 80 | 110 |

Cached 4 KiB read (syscall + interpreter floor): 67.5 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
