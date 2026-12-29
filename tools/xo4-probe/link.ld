OUTPUT_ARCH(arm) ENTRY(_start)
SECTIONS { . = 0x100000; _start = .; .all : { *(.head) *(.text*) *(.rodata*) *(.data*) *(.bss*) *(COMMON) . = ALIGN(16); } _end = .; /DISCARD/ : { *(.ARM*) *(.comment) *(.note*) } }
