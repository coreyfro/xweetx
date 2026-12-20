# sdbench: SandiskIndust on smarty

CPU AMD RYZEN AI MAX+ 395 w/ Radeon 8060S (2000.000 MHz, 32 cores), Python 3.14.8, kernel 7.2.11-pikaos. Card SA16G 02/2023. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 34.48 | - | - | - | 0.8 | - | - |
| seq_read_1M | 81.67 | 82 | - | - | 0.7 | 664 | 2236 |
| seq_read_64k | 74.35 | 1190 | - | - | 0.7 | 46 | 137 |
| seq_read_4k | 74.33 | 19029 | - | - | 0.9 | 3 | 9 |
| rand_read_4k | 9.57 | 2449 | 0.31 | 1.03 | 7.8 | 31 | 74 |
| rand_read_64k | 10.63 | 170 | 6.40 | 7.12 | 3.7 | 232 | 837 |
| rand_write_4k_sync | 1.77 | 452 | 1.16 | 7.96 | 32.0 | 125 | 410 |
| files_write | 17.41 | 1554 | - | - | 0.9 | 10 | 120 |
| files_stat_cold | - | 14818 | - | - | - | 10 | 35 |
| files_read_cold | 14.89 | 1329 | 0.57 | 3.72 | 5.4 | 60 | 135 |

Cached 4 KiB read (syscall + interpreter floor): 0.4 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
