# sdbench: Kingston on smarty

CPU AMD RYZEN AI MAX+ 395 w/ Radeon 8060S (2000.000 MHz, 32 cores), Python 3.14.8, kernel 7.2.11-pikaos. Card SD32G 10/2019. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 15.87 | - | - | - | 0.6 | - | - |
| seq_read_1M | 62.79 | 63 | - | - | 0.7 | 703 | 2520 |
| seq_read_64k | 70.02 | 1120 | - | - | 0.9 | 56 | 158 |
| seq_read_4k | 70.05 | 17933 | - | - | 1.0 | 4 | 10 |
| rand_read_4k | 10.28 | 2631 | 0.39 | 0.58 | 6.4 | 25 | 63 |
| rand_read_64k | 14.65 | 234 | 4.80 | 6.82 | 3.2 | 200 | 646 |
| rand_write_4k_sync | 3.07 | 786 | 0.80 | 4.74 | 21.8 | 85 | 215 |
| files_write | 12.64 | 1128 | - | - | 0.9 | 10 | 150 |
| files_stat_cold | - | 1060 | - | - | - | 15 | 125 |
| files_read_cold | 17.90 | 1598 | 0.49 | 3.23 | 5.8 | 65 | 130 |

Cached 4 KiB read (syscall + interpreter floor): 0.4 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
