# sdbench: SandiskExtreme on smarty

CPU AMD RYZEN AI MAX+ 395 w/ Radeon 8060S (2017.757 MHz, 32 cores), Python 3.14.8, kernel 7.2.11-pikaos. Card SP32G 02/2026. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 62.18 | - | - | - | 0.8 | - | - |
| seq_read_1M | 84.40 | 84 | - | - | 0.6 | 596 | 2432 |
| seq_read_64k | 77.54 | 1241 | - | - | 0.7 | 45 | 145 |
| seq_read_4k | 77.86 | 19932 | - | - | 0.8 | 3 | 10 |
| rand_read_4k | 15.40 | 3942 | 0.26 | 0.42 | 5.8 | 23 | 52 |
| rand_read_64k | 18.25 | 292 | 4.00 | 4.67 | 3.0 | 190 | 596 |
| rand_write_4k_sync | 3.38 | 865 | 0.67 | 2.53 | 20.5 | 80 | 220 |
| files_write | 36.32 | 3242 | - | - | 0.4 | 5 | 70 |
| files_stat_cold | - | 16293 | - | - | - | 10 | 15 |
| files_read_cold | 22.90 | 2045 | 0.38 | 2.98 | 4.9 | 55 | 105 |

Cached 4 KiB read (syscall + interpreter floor): 0.4 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
