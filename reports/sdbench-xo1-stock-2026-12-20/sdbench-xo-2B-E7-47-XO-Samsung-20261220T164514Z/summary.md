# sdbench: XO-Samsung on xo-2B-E7-47.localdomain

CPU Geode(TM) Integrated Processor by AMD PCS (431.234 MHz, 1 cores), Python 2.5.1, kernel 2.6.25-20080925.1.olpc.f10b654367d7065. Card BC1S5 04/2005. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 8.70 | - | - | - | 13.1 | - | - |
| seq_read_1M | 17.23 | 17 | - | - | 3.1 | 3135 | 5234 |
| seq_read_64k | 17.20 | 275 | - | - | 1.9 | 118 | 213 |
| seq_read_4k | 16.99 | 4350 | - | - | 3.9 | 15 | 23 |
| rand_read_4k | 3.91 | 1000 | 1.00 | 1.07 | 10.0 | 39 | 64 |
| rand_read_64k | 5.57 | 89 | 12.58 | 13.10 | 5.8 | 364 | 594 |
| rand_write_4k_sync | 1.20 | 307 | 3.10 | 6.80 | 12.8 | 50 | 75 |
| files_write | 3.66 | 312 | - | - | 61.4 | 720 | 780 |
| files_stat_cold | - | 4216 | - | - | - | 25 | 25 |
| files_read_cold | 6.41 | 547 | 1.44 | 5.59 | 4.3 | 50 | 85 |

Cached 4 KiB read (syscall + interpreter floor): 67.3 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
