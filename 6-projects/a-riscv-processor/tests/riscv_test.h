// The official tests expect the machine around them to define how a test starts and
// ends. The original version needs special registers that our processor does not
// have. This one only needs a memory: the result is in a0 when EBREAK is reached,
// 0 for a pass, otherwise the number of the test case that failed.
#ifndef RISCV_TEST_H
#define RISCV_TEST_H

#define RVTEST_RV32U
#define TESTNUM gp

#define RVTEST_CODE_BEGIN .section .text.init; .globl _start; _start:
#define RVTEST_CODE_END
#define RVTEST_PASS       li a0, 0; ebreak;
#define RVTEST_FAIL       mv a0, TESTNUM; ebreak;

#define EXTRA_DATA
#define RVTEST_DATA_BEGIN .align 4;
#define RVTEST_DATA_END   .align 4;

#endif
