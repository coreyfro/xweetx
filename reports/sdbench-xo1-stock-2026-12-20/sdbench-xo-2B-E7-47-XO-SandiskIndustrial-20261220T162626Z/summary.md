# sdbench: XO-SandiskIndustrial on xo-2B-E7-47.localdomain

CPU Geode(TM) Integrated Processor by AMD PCS (431.234 MHz, 1 cores), Python 2.5.1, kernel 2.6.25-20080925.1.olpc.f10b654367d7065. Card SA16G 12/2005. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 7.87 | - | - | - | 13.4 | - | - |
| seq_read_1M | 16.61 | 17 | - | - | 2.5 | 2549 | 4609 |
| seq_read_64k | 16.51 | 264 | - | - | 2.5 | 154 | 358 |
| seq_read_4k | 16.49 | 4222 | - | - | 6.1 | 24 | 51 |
| rand_read_4k | 3.68 | 941 | 0.91 | 1.71 | 9.9 | 39 | 53 |
| rand_read_64k | 4.55 | 73 | 14.53 | 16.56 | 4.0 | 247 | 480 |
| rand_write_4k_sync | 1.50 | 384 | 1.64 | 7.80 | 7.7 | 30 | 135 |
| files_write | 5.29 | 452 | - | - | 61.0 | 715 | 845 |
| files_stat_cold | - | 4094 | - | - | - | 15 | 20 |
| files_read_cold | 5.84 | 498 | 1.65 | 5.93 | 8.5 | 100 | 115 |

Cached 4 KiB read (syscall + interpreter floor): 67.2 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
