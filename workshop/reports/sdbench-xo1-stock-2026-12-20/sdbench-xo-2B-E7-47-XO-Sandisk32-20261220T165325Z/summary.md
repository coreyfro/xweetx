# sdbench: XO-Sandisk32 on xo-2B-E7-47.localdomain

CPU Geode(TM) Integrated Processor by AMD PCS (431.234 MHz, 1 cores), Python 2.5.1, kernel 2.6.25-20080925.1.olpc.f10b654367d7065. Card SD32G 10/2005. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 10.23 | - | - | - | 12.6 | - | - |
| seq_read_1M | 17.11 | 17 | - | - | 3.1 | 3145 | 5137 |
| seq_read_64k | 17.08 | 273 | - | - | 2.5 | 158 | 202 |
| seq_read_4k | 16.99 | 4350 | - | - | 3.7 | 14 | 22 |
| rand_read_4k | 4.24 | 1085 | 0.89 | 1.16 | 14.6 | 57 | 78 |
| rand_read_64k | 5.40 | 86 | 12.88 | 14.90 | 5.6 | 353 | 689 |
| rand_write_4k_sync | 2.15 | 551 | 1.21 | 5.67 | 19.2 | 75 | 100 |
| files_write | 5.31 | 453 | - | - | 63.1 | 740 | 855 |
| files_stat_cold | - | 3885 | - | - | - | 40 | 40 |
| files_read_cold | 6.02 | 514 | 1.56 | 6.00 | 7.7 | 90 | 115 |

Cached 4 KiB read (syscall + interpreter floor): 67.2 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
