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

module Control(clk,Op_intstruct,ints_function,RegDst,PcScrc,MemRead,MemtoReg,ALUOp,MemWrite,ALUSrc,RegWrite,Zero,Jump);
    input clk,Zero;
    input [5:0] ints_function;
    input [5:0] Op_intstruct;
    output reg RegDst,PcScrc,MemRead,MemtoReg,Jump;
    output reg [3:0] ALUOp;
    output reg MemWrite,ALUSrc,RegWrite;
    always @(posedge clk or Op_intstruct or Zero or ints_function)
    begin
        case(Op_intstruct)
            6'b000000:   // R -Type Instruction
                begin
                    RegDst=1;
                    Jump=0;
                    PcScrc=0;
                    MemRead=0;
                    MemtoReg=0;
                    MemWrite=0;
                    ALUSrc=0;
                    RegWrite=1;
                    ALUOp =4'b0000;
                    if(ints_function==6'b100000) // add
                            ALUOp =4'b0000;
                                  
                    if(ints_function==6'b100010) // sub 
                            ALUOp =4'b0001;
                                   
                    if(ints_function==6'b100100) // and
                            ALUOp =4'b0010;
                                   
                    if(ints_function==6'b100101) // or
                            ALUOp =4'b0011;

		                if(ints_function==6'b101010) 
			                      ALUOp = 4'b1000; // slt (Mã funct của slt là 101010)
		                if(ints_function==6'b000000) 
			                      ALUOp = 4'b1001; // sll (Tùy thuộc mã alufn của sll trong module alu)
		                if(ints_function==6'b000010) 
			                      ALUOp = 4'b1010; // srl 
		                if(ints_function==6'b000011) 
			                      ALUOp = 4'b1011; // sra
                end
            6'b000100: // beq instruction
                begin
                    RegDst=0;
                    Jump=0;
                    if (Zero==1) begin
                                    PcScrc=1;
                                end 
                    else        begin
                                    PcScrc=0;
                                end
                    MemRead=0;
                    MemtoReg=0;
                    ALUOp =4'b0111;
                    MemWrite=0;
                    ALUSrc=0;
                    RegWrite=0;
                  //  $display("beq");
                end
            
            6'b100011:  //load word instruction
                begin
                    RegDst=0;
                    Jump=0;
                    PcScrc=0;
                    MemRead=1;
                    MemtoReg=1;
                    ALUOp =4'b0000;
                    MemWrite=0;
                    ALUSrc=1;
                    RegWrite=1;
                  //    $display("LW");
                end
            
            6'b101011: // Store Instruction
                begin
                    RegDst=0;
                    PcScrc=0;
                    Jump=0;
                    MemRead=0;
                    MemtoReg=0;
                    ALUOp =4'b0000;
                    MemWrite=1;
                    ALUSrc=1;
                    RegWrite=0;
                  //  $display("SW");
                end
             6'b001000: // addi Instruction
                begin
                    RegDst=0;
                    Jump=0;
                    PcScrc=0;
                    MemRead=0;
                    MemtoReg=0;
                    ALUOp =4'b0000;
                    MemWrite=0;
                    ALUSrc=1;
                    RegWrite=1;
                  //    $display("addi");
                end
                
            6'b100010: // jump Instruction
                begin
                    RegDst=0;
                    Jump=1;
                    PcScrc=0;
                    MemRead=0;
                    MemtoReg=0;
                    ALUOp =4'b0000;
                    MemWrite=0;
                    ALUSrc=1;
                    RegWrite=1;
                 //   $display("Jump");
                end
            6'b000101:  //bne
                begin
                    RegDst=0;
                    Jump=0;
                    if (Zero==0) begin
                                    PcScrc=1;
                                end 
                    else        begin
                                    PcScrc=0;
                                end
                    MemRead=0;
                    MemtoReg=0;
                    ALUOp =4'b0111;
                    MemWrite=0;
                    ALUSrc=0;
                    RegWrite=0;
                  //  $display("brne");
                end
                
            default :
                begin
                    RegDst=1;
                    PcScrc=0;
                    Jump=0;
                    MemRead=0;
                    MemRead=0;
                    MemtoReg=0;
                    ALUOp =4'b0000;
                    MemWrite=0;
                    ALUSrc=0;
                    RegWrite=1;
                end
        endcase
    end



endmodule

module Program_Counter (clk, reset, PC_in, PC_out);
	input clk, reset;
	input [31:0] PC_in;
	output reg [31:0] PC_out;
	always @ (posedge clk or posedge reset)
	begin
		if(reset==1'b1)
			PC_out<=0;
		else
			PC_out<=PC_in;
	end
endmodule

module Adder32Bit(input1, input2, out);
    input [31:0] input1, input2;
    output [31:0] out;
    reg [31:0]out;
    always@( input1 or input2)
        begin
            out <= input1 + input2;
        end
endmodule

module alu(
	input [3:0] alufn,
	input [31:0] ra,
	input [31:0] rb_or_imm,
	output reg [31:0] aluout,
	output reg zero);
	parameter	ALU_OP_ADD	    = 4'b0000,
			    ALU_OP_SUB	    = 4'b0001,
			    ALU_OP_AND	    = 4'b0010,
			    ALU_OP_OR	    = 4'b0011,
			    ALU_OP_XOR	    = 4'b0100,
			    ALU_OP_LW	    = 4'b0101,
			    ALU_OP_SW	    = 4'b0110,
			    ALU_OP_BEQ	    = 4'b0111,
			    ALU_OP_SLT      = 4'b1000,
			    ALU_OP_SLL      = 4'b1001,
			    ALU_OP_SRL      = 4'b1010,
			    ALU_OP_SRA      = 4'b1011;
reg [31:0] i_shifter_data;
reg [2:0] i_shift_mode;
reg [4:0] i_shift_cnt;
wire [31:0] o_shifted_data;
	barrel_shifter bs_inst(.i_data(i_shifter_data),
			.i_mode(i_shift_mode),
			.i_shift_count(i_shift_cnt),
			.o_data(o_shifted_data));

always @(*) 
begin
		case(alufn)
			ALU_OP_ADD 	    : aluout = ra + rb_or_imm;
			ALU_OP_SUB 	    : aluout = ra - rb_or_imm;
			ALU_OP_AND 	    : aluout = ra & rb_or_imm;
			ALU_OP_OR	    : aluout = ra | rb_or_imm;
			ALU_OP_XOR	    : aluout = ra ^ rb_or_imm;
			ALU_OP_LW	    : aluout = ra + rb_or_imm;
			ALU_OP_SW	    : aluout = ra + rb_or_imm;
			ALU_OP_BEQ	    : begin
					            zero = (ra==rb_or_imm)?1'b1:1'b0;
					            aluout = ra - rb_or_imm;
					          end
			ALU_OP_SLT      : aluout = ra < rb_or_imm;
			ALU_OP_SLL      : begin
				i_shifter_data = rb_or_imm;
				i_shift_mode = 3'b000;
				i_shift_cnt = ra[4:0];	// first 5 digits (LSB) of input data A - are the Shift amount field of Instruction (10:6)
		
				aluout = o_shifted_data;		
			end
		    ALU_OP_SRL      : begin
				i_shifter_data = rb_or_imm;
				i_shift_mode = 3'b001;
				i_shift_cnt = ra[4:0];	
		
				aluout = o_shifted_data;	
			end      
			ALU_OP_SRA      : begin
				i_shifter_data = rb_or_imm;
				i_shift_mode = 3'b100;
				i_shift_cnt = ra[4:0];	
		
				aluout = o_shifted_data;	
			end
		endcase
end
endmodule

module barrel_shifter(i_data, i_mode, i_shift_count, o_data);

input [31:0] i_data;
input [2:0] i_mode;
input [4:0] i_shift_count;
output reg [31:0] o_data;

wire [63:0] l_shifted = {i_data, i_data} << i_shift_count;
wire [63:0] r_shifted = {i_data, i_data} >> i_shift_count;

always @(*) begin
	case (i_mode)
		3'b000:
			begin
				o_data = l_shifted[31:0];				// logical left	
			end
		3'b001:
			begin
				o_data = r_shifted[63:32];				// logical right
			end
		3'b010:	
			begin							// cyclic left
				o_data = l_shifted[63:32];
			end
		3'b011:	
			begin							// cyclic right
				o_data = r_shifted[31:0];
			end
		3'b100:
			begin
				o_data = $signed(i_data) >>> i_shift_count;	// arithmetic right
			end
		default:
			begin
				o_data = {32{1'bx}};	// x-state, (nor 1, nor 0)
			end
	endcase
end
endmodule

module Register_File (clk,read_addr_1, read_addr_2, write_addr, read_data_1, read_data_2, write_data, RegWrite);
	input [4:0] read_addr_1, read_addr_2, write_addr;
	input [31:0] write_data;
	input  clk,RegWrite;
	reg checkRegWrite;
	output reg [31:0] read_data_1, read_data_2;
	reg [31:0] Regfile [31:0];
	integer k;
	initial begin
	for (k=0; k<32; k=k+1) 
			begin
				Regfile[k] = 32'd10;
			end
	Regfile[0]=10;
    Regfile[8]=22;
    Regfile[9]=21;
    Regfile[5]=77;
    Regfile[7]=99;
    Regfile[21]=55;
    Regfile[20]=55;
    
	end
	
	//assign read_data_1 = Regfile[read_addr_1];
        always @(read_data_1 or Regfile[read_addr_1])
	        begin
	          if (read_addr_1 == 0) read_data_1 = 0;
	          else 
	          begin
	          read_data_1 = Regfile[read_addr_1];
	          //$display("read_addr_1=%d,read_data_1=%h",read_addr_1,read_data_1);
	          end
	        end
	//assign read_data_2 = Regfile[read_addr_2];
        always @(read_data_2 or Regfile[read_addr_2])
	        begin
	          if (read_addr_2 == 0) read_data_2 = 0;
	          else 
	          begin
	          read_data_2 = Regfile[read_addr_2];
	          //$display("read_addr_2=%d,read_data_2=%h",read_addr_2,read_data_2);
	          end
	        end
	always @(posedge clk)
	        begin
		      if (RegWrite == 1'b1)
		         begin 
		             Regfile[write_addr] = write_data;
		             $display("write_addr=%d write_data=%h",write_addr,write_data);
		         end
	        end
endmodule

module Data_Memory (addr, write_data, read_data, MemRead, MemWrite);
	input [31:0] addr;
	input [31:0] write_data;
	output [31:0] read_data;
	input MemRead, MemWrite;
	reg [31:0] DMemory [255:0];
	integer k;
	assign read_data = (MemRead) ? DMemory[addr] : 32'bx;
	initial begin
		for (k=0; k<64; k=k+1) 
            begin
		           DMemory[k] = 32'b0;
			end
		DMemory[11] = 99;
	end
	always @(*)
	begin
		if (MemWrite) DMemory[addr] = write_data;
	end
endmodule

module Sign_Extension (sign_in, sign_out);
	input [15:0] sign_in;
	output [31:0] sign_out;
	assign sign_out[15:0]=sign_in[15:0];
	assign sign_out[31:16]=sign_in[15]?16'b1111_1111_1111_1111:16'b0;
endmodule

module Mux_32_bit (in0, in1, mux_out, select);
	parameter N = 32;
	input [N-1:0] in0, in1;
	output [N-1:0] mux_out;
	input select;
	assign mux_out = select? in1: in0 ;
endmodule

module Mux_5_bit (in0, in1, mux_out, select);
	parameter N = 5;
	input [N-1:0] in0, in1;
	output [N-1:0] mux_out;
	input select;
	assign mux_out = select? in1: in0 ;
endmodule

module Instruction_Memory (read_address, instruction, reset);
	input reset;
	input [31:0] read_address;
	output [31:0] instruction;
	reg [31:0] Imemory [63:0];
	integer k;
	// I-MEM in this case is addressed by word, not by byte
	assign instruction = Imemory[read_address];
	always @(posedge reset)
	begin
	for (k=19; k<32; k=k+1) 
		begin  
		  // here Out changes k=0 to k=16
		  Imemory[k] = 32'b0;
		end
    //addi $s2, $zero, 0x54 //  load immediate value 0x54 to register $s2
    Imemory[0] = 32'b00100000000100100000000001010100;
    //addi $s3, $zero, 0x22 //  load immediate value 0x22 to register $s3
    Imemory[1] = 32'b00100000000100110000000000100010;
    //addi $s5, $zero, 0x77 //  load immediate value 0x77 to register $s5
    Imemory[2] = 32'b001000_00000_10101_00000_00001110111;
    //add $s4,  $s2, $s3	    //	$s4 = $s2 + $s3  => R20=0x77 
    Imemory[3] = 32'b00000010010100111010000000100000;
    //sub $s1, $s2, $s3	    //	$s1 = $s2 – $s3  => R17=0x33 
    Imemory[4] = 32'b00000010010100111000100000100010;
    
    //Adding instruction
    //slt $s1, $s2, $s3
    Imemory[5] = 32'b00000010010100111000100000101010;
    //sll $s1, $s2, 0x54
    Imemory[6] = 32'b00000000000100101000110100000000;
    //srl $s1, $s2, 0x77
    Imemory[7] = 32'b00000000000100101000110111000010;
    //sra $s1, $s2, 0x22
    Imemory[8] = 32'b00000000000100101000100010000011;
    
    //sw  $s1, 0x02($s2)	    //	Memory[$s2+0x02] = $s1
    Imemory[9] = 32'b10101110010100010000000000000010;
    //lw $s6, 0x02($s2)	        //	$s6 = Memory[$s2+0x02] 
    Imemory[10] = 32'b10001110010101100000000000000010;
    //beq $s4,$s5, End      //beq $s4,$s5, 0x03
    Imemory[11] = 32'b00010010100101010000000000000011;
    //addi $s7, $zero, 0x10
    Imemory[12] = 32'b00100000000101110000000000010000;
    //bne $s5, $s4, End	    //bne $s4, $s5, 0x03
    Imemory[13] = 32'b00010110100101010000000000000011;
    //addi $s7, $zero, 0x20 
    Imemory[14] = 32'b00100000000101110000000000100000;
    //addi $s7, $zero, 0x20 
    Imemory[15] = 32'b00100000000101110000000000100000;
    //j 0x0b
    Imemory[16] = 32'b10001000000000000000000000000000;
    //j 0x0b
    Imemory[17] = 32'b10001000000000000000000000000100;
    Imemory[18] = 32'b10001000000000000000000000000000;
	


	end
endmodule

module Sign_Extension_26 (sign_in, sign_out);
	input [25:0] sign_in;
	output [31:0] sign_out;
	assign sign_out[25:0]=sign_in[25:0];
	assign sign_out[31:26]=sign_in[25]?6'b111111:6'b0;
endmodule
