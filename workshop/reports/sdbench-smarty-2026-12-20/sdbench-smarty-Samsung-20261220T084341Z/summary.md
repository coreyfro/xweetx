# sdbench: Samsung on smarty

CPU AMD RYZEN AI MAX+ 395 w/ Radeon 8060S (2008.397 MHz, 32 cores), Python 3.14.8, kernel 7.2.11-pikaos. Card BC1S5 03/2021. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 28.16 | - | - | - | 0.8 | - | - |
| seq_read_1M | 83.63 | 84 | - | - | 0.7 | 654 | 2246 |
| seq_read_64k | 77.16 | 1235 | - | - | 0.8 | 48 | 136 |
| seq_read_4k | 77.03 | 19721 | - | - | 0.8 | 3 | 9 |
| rand_read_4k | 15.64 | 4003 | 0.27 | 0.32 | 5.6 | 22 | 48 |
| rand_read_64k | 23.68 | 379 | 3.22 | 4.01 | 2.8 | 176 | 484 |
| rand_write_4k_sync | 2.69 | 688 | 1.37 | 4.24 | 20.5 | 80 | 220 |
| files_write | 11.00 | 982 | - | - | 0.9 | 10 | 145 |
| files_stat_cold | - | 11274 | - | - | - | 10 | 20 |
| files_read_cold | 25.17 | 2247 | 0.33 | 2.58 | 4.9 | 55 | 110 |

Cached 4 KiB read (syscall + interpreter floor): 0.5 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
