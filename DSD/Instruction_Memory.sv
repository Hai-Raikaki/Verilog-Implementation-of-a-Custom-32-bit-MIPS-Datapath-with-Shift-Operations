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
