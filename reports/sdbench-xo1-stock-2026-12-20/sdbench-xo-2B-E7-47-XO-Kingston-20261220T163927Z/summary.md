# sdbench: XO-Kingston on xo-2B-E7-47.localdomain

CPU Geode(TM) Integrated Processor by AMD PCS (431.234 MHz, 1 cores), Python 2.5.1, kernel 2.6.25-20080925.1.olpc.f10b654367d7065. Card SD32G 14/2004. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 11.54 | - | - | - | 13.6 | - | - |
| seq_read_1M | 17.10 | 17 | - | - | 3.0 | 2969 | 4453 |
| seq_read_64k | 17.29 | 277 | - | - | 3.4 | 214 | 304 |
| seq_read_4k | 16.57 | 4242 | - | - | 4.2 | 17 | 20 |
| rand_read_4k | 3.87 | 990 | 0.97 | 1.17 | 13.2 | 51 | 81 |
| rand_read_64k | 5.45 | 87 | 12.86 | 13.40 | 8.1 | 505 | 860 |
| rand_write_4k_sync | 2.45 | 626 | 1.19 | 5.00 | 14.1 | 55 | 70 |
| files_write | 6.20 | 529 | - | - | 62.7 | 735 | 870 |
| files_stat_cold | - | 4242 | - | - | - | 35 | 35 |
| files_read_cold | 6.48 | 553 | 1.43 | 5.60 | 8.5 | 100 | 125 |

Cached 4 KiB read (syscall + interpreter floor): 65.6 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
