# The first instructions after reset. C needs a stack and cleared variables.
# Variables with a starting value (.data) get it from the bitstream, so a reset with the
# button does not bring it back. Set such variables in main if that matters.
    .section .text.init
    .globl _start
_start:
    la   sp, _stack_top
    la   t0, _bss_start
    la   t1, _bss_end
1:  bgeu t0, t1, 2f
    sw   zero, 0(t0)
    addi t0, t0, 4
    j    1b
2:  call main
    ebreak                      # stops the processor
