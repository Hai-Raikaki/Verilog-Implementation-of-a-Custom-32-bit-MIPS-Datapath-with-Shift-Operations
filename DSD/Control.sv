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
