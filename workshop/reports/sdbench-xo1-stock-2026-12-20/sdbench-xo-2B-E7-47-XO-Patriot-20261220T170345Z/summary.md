# sdbench: XO-Patriot on xo-2B-E7-47.localdomain

CPU Geode(TM) Integrated Processor by AMD PCS (431.234 MHz, 1 cores), Python 2.5.1, kernel 2.6.25-20080925.1.olpc.f10b654367d7065. Card ? 01/2003. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 7.96 | - | - | - | 13.4 | - | - |
| seq_read_1M | 16.12 | 16 | - | - | 2.9 | 2871 | 4580 |
| seq_read_64k | 16.10 | 258 | - | - | 2.7 | 166 | 253 |
| seq_read_4k | 14.89 | 3811 | - | - | 2.7 | 11 | 16 |
| rand_read_4k | 3.83 | 980 | 0.97 | 1.13 | 14.5 | 57 | 105 |
| rand_read_64k | 4.67 | 75 | 14.72 | 15.28 | 6.2 | 388 | 695 |
| rand_write_4k_sync | 0.34 | 86 | 5.91 | 50.07 | 14.8 | 58 | 191 |
| files_write | 0.40 | 34 | - | - | 58.9 | 690 | 765 |
| files_stat_cold | - | 3771 | - | - | - | 40 | 45 |
| files_read_cold | 4.93 | 420 | 1.95 | 6.57 | 7.7 | 90 | 115 |

Cached 4 KiB read (syscall + interpreter floor): 67.2 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
