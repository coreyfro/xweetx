# sdbench: Sandisk16 on smarty

CPU AMD RYZEN AI MAX+ 395 w/ Radeon 8060S (2000.000 MHz, 32 cores), Python 3.14.8, kernel 7.2.11-pikaos. Card SL16G 06/2023. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 10.47 | - | - | - | 0.5 | - | - |
| seq_read_1M | 79.99 | 80 | - | - | 0.6 | 635 | 2119 |
| seq_read_64k | 72.44 | 1159 | - | - | 0.8 | 50 | 137 |
| seq_read_4k | 72.68 | 18607 | - | - | 0.9 | 3 | 10 |
| rand_read_4k | 10.50 | 2687 | 0.36 | 0.65 | 6.0 | 23 | 60 |
| rand_read_64k | 13.32 | 213 | 4.76 | 8.31 | 3.3 | 204 | 713 |
| rand_write_4k_sync | 2.01 | 515 | 1.24 | 7.30 | 26.9 | 105 | 335 |
| files_write | 8.42 | 752 | - | - | 0.9 | 10 | 175 |
| files_stat_cold | - | 15552 | - | - | - | 10 | 15 |
| files_read_cold | 17.38 | 1551 | 0.54 | 3.47 | 5.8 | 65 | 135 |

Cached 4 KiB read (syscall + interpreter floor): 0.4 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
