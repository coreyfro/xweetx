# sdbench: XO-SandiskExtremePro on xo-2B-E7-47.localdomain

CPU Geode(TM) Integrated Processor by AMD PCS (431.235 MHz, 1 cores), Python 2.5.1, kernel 2.6.25-20080925.1.olpc.f10b654367d7065. Card SP32G 08/2006. Complete: yes.

| test | MB/s | IOPS | p50 ms | p99 ms | proc CPU per MB (ms) | proc CPU per I/O (us) | busy CPU per I/O (us) |
|---|---|---|---|---|---|---|---|
| seq_write | 12.11 | - | - | - | 14.2 | - | - |
| seq_read_1M | 17.34 | 17 | - | - | 3.4 | 3418 | 5244 |
| seq_read_64k | 17.31 | 277 | - | - | 2.3 | 145 | 246 |
| seq_read_4k | 17.31 | 4433 | - | - | 4.0 | 15 | 23 |
| rand_read_4k | 4.53 | 1159 | 0.86 | 0.95 | 18.5 | 72 | 96 |
| rand_read_64k | 5.74 | 92 | 12.22 | 12.91 | 6.5 | 408 | 800 |
| rand_write_4k_sync | 2.10 | 537 | 1.45 | 3.56 | 15.4 | 60 | 90 |
| files_write | 6.51 | 555 | - | - | 61.4 | 720 | 895 |
| files_stat_cold | - | 4153 | - | - | - | 30 | 35 |
| files_read_cold | 6.22 | 531 | 1.52 | 5.47 | 9.4 | 110 | 150 |

Cached 4 KiB read (syscall + interpreter floor): 66.9 us.
Bus mode: see mmc_ios / dmesg_mmc in env.txt.
