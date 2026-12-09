//Test bench
module test;
    reg reset, clk;
    wire [31:0] W_PC_out, instruction, W_RD1, W_RD2, W_m1, W_m2, W_ALUout, W_MemtoReg;
    wire Jump;
    R_Type_Proc DUT(reset, clk, W_PC_out, instruction,W_RD1, W_RD2, W_m1, W_m2, W_ALUout, W_MemtoReg,Jump);
    always #5 clk=~clk;
    initial begin
	$dumpfile("dump.vcd"); $dumpvars;
        $monitor($time," reset=%b|clk=%b|W_PC_out=%h|Opcode=%6b|rs=%d|rt=%d|rd=%d|Imm=%h|W_ALUout=%h|W_MemtoReg=%h|W_RD1=%h|W_RD2=%h",reset, clk, W_PC_out, instruction[31:26], instruction[25:21],instruction[20:16],instruction[15:11], instruction[15:0],W_ALUout,W_MemtoReg,W_RD1,W_RD2);
        clk=0; reset=1;
        #10 reset=0;
        #200 $finish;
    end
endmodule
