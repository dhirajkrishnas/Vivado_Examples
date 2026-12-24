// Built by build.py from https://github.com/riscv-software-src/riscv-tests (see LICENSE.riscv-tests)
localparam int TEST_WORDS = 2048;
localparam int TESTS = 41;
function automatic string test_name(input int n);
    case (n)
        0: return "add";
        1: return "addi";
        2: return "and";
        3: return "andi";
        4: return "auipc";
        5: return "beq";
        6: return "bge";
        7: return "bgeu";
        8: return "blt";
        9: return "bltu";
        10: return "bne";
        11: return "fence";
        12: return "jal";
        13: return "jalr";
        14: return "lb";
        15: return "lbu";
        16: return "ld_st";
        17: return "lh";
        18: return "lhu";
        19: return "lui";
        20: return "lw";
        21: return "or";
        22: return "ori";
        23: return "sb";
        24: return "sh";
        25: return "simple";
        26: return "sll";
        27: return "slli";
        28: return "slt";
        29: return "slti";
        30: return "sltiu";
        31: return "sltu";
        32: return "sra";
        33: return "srai";
        34: return "srl";
        35: return "srli";
        36: return "st_ld";
        37: return "sub";
        38: return "sw";
        39: return "xor";
        40: return "xori";
        default: return "?";
    endcase
endfunction
