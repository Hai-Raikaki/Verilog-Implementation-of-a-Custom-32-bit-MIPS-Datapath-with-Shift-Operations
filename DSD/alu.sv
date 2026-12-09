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
