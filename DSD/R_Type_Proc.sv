module R_Type_Proc(reset, clk, W_PC_out, instruction, W_RD1, W_RD2, W_m1, W_m2, W_ALUout, W_MemtoReg,Jump);
    input reset, clk;
    output [31:0] W_PC_out, instruction, W_RD1, W_RD2, W_m1, W_m2, W_ALUout, W_MemtoReg;
    output Jump;
    wire [31:0] W_PC_in, W_PC_out, W_PC_plus_1, W_Branch_add, W_RDm,W4,W_Jump_PC;
    wire [4:0] W_m3;
    wire [3:0] ALUop;
    wire PC_Src, RegDst, RegWrite, ALU_Src, zero, MemRead, MemWrite, MemtoReg;
    Program_Counter C1(clk, reset, W_PC_in, W_PC_out);
    Adder32Bit C2(W_PC_out, 32'b1, W_PC_plus_1);
    Mux_32_bit C3(W_PC_plus_1, W_m2, W4, PC_Src);
    Adder32Bit C4(W_PC_plus_1, W_Branch_add, W_m2);
    Instruction_Memory C5(W_PC_out, instruction, reset);
    Mux_5_bit C13(instruction[20:16], instruction[15:11], W_m3, RegDst);
    Register_File C6(clk,instruction[25:21], instruction[20:16], W_m3, W_RD1, W_RD2, W_MemtoReg, RegWrite);
    Sign_Extension C7(instruction[15:0], W_Branch_add);
    Mux_32_bit C8(W_RD2, W_Branch_add, W_m1, ALU_Src);
    alu C9(ALUop, W_RD1, W_m1, W_ALUout, zero);
    Data_Memory C10(W_ALUout, W_RD2, W_RDm, MemRead, MemWrite);
    Mux_32_bit C11(W_ALUout, W_RDm, W_MemtoReg, MemtoReg);
    Control C12(clk, instruction[31:26],instruction[5:0], RegDst, PC_Src, MemRead, MemtoReg, ALUop, MemWrite, ALU_Src, RegWrite, zero,Jump);
    Sign_Extension_26   comp14(instruction[25:0], W_Jump_PC);
    Mux_32_bit          comp15(W4, W_Jump_PC, W_PC_in, Jump);
    
endmodule
