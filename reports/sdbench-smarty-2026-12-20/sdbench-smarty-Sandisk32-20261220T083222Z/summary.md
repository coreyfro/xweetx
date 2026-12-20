# sdbench: test1 on smarty

CPU AMD RYZEN AI MAX+ 395 w/ Radeon 8060S (1869.634 MHz, 32 cores), Python 3.14.8, kernel 7.2.11-pikaos. Card SD32G 09/2022. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 33.50 | - | - | - | 1.2 | - | - |
| seq_read_1M | 83.38 | 83 | - | - | 0.7 | 654 | 2041 |
| seq_read_64k | 76.55 | 1225 | - | - | 0.8 | 48 | 142 |
| seq_read_4k | 76.78 | 19656 | - | - | 0.8 | 3 | 8 |
| rand_read_4k | 14.06 | 3600 | 0.29 | 0.43 | 5.4 | 21 | 50 |
| rand_read_64k | 15.15 | 242 | 4.66 | 7.66 | 3.1 | 196 | 633 |
| rand_write_4k_sync | 3.00 | 767 | 0.86 | 5.32 | 20.5 | 80 | 220 |
| files_write | 20.88 | 1864 | - | - | 1.3 | 15 | 90 |
| files_stat_cold | - | 14609 | - | - | - | 5 | 25 |
| files_read_cold | 20.02 | 1787 | 0.46 | 3.62 | 5.8 | 65 | 115 |

Cached 4 KiB read (syscall + interpreter floor): 0.4 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
