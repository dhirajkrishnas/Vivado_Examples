/* Where everything goes: 16 KB of memory from address 0, the stack at its end. */
ENTRY(_start)
SECTIONS {
    . = 0;
    .text   : { *(.text.init) *(.text*) }
    .rodata : { *(.rodata*) *(.srodata*) }
    .data   : { *(.data*) *(.sdata*) }
    . = ALIGN(4);
    _bss_start = .;
    .bss    : { *(.bss*) *(.sbss*) *(COMMON) }
    . = ALIGN(4);
    _bss_end = .;
    _stack_top = 16K;
}
ASSERT(_bss_end + 1K <= _stack_top, "The program is too large: fewer than 1 KB of the 16 KB are left for the stack.")
