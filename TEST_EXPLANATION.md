# Detailed Explanation of test.v - 32-bit MIPS CPU Testbench

## Overview
`test.v` is the main testbench file for a 32-bit single-cycle MIPS CPU with custom word-addressed memory, integrated barrel shifter, and advanced R-type instruction support. This document provides line-by-line explanations of all modules, functions, and values.

---

## Table of Contents
1. [Test Module](#test-module)
2. [R_Type_Proc Module (Main Datapath)](#r_type_proc-module)
3. [Control Module](#control-module)
4. [Program Counter Module](#program-counter-module)
5. [Adder32Bit Module](#adder32bit-module)
6. [ALU Module](#alu-module)
7. [Barrel Shifter Module](#barrel-shifter-module)
8. [Register File Module](#register-file-module)
9. [Data Memory Module](#data-memory-module)
10. [Sign Extension Modules](#sign-extension-modules)
11. [Multiplexer Modules](#multiplexer-modules)
12. [Instruction Memory Module](#instruction-memory-module)

---

## Test Module

### Lines 1-15: Testbench Declaration and Stimulus

```verilog
module test;
    reg reset, clk;
    wire [31:0] W_PC_out, instruction, W_RD1, W_RD2, W_m1, W_m2, W_ALUout, W_MemtoReg;
    wire Jump;
    R_Type_Proc DUT(reset, clk, W_PC_out, instruction,W_RD1, W_RD2, W_m1, W_m2, W_ALUout, W_MemtoReg,Jump);
    always #5 clk=~clk;
    initial begin
        $dumpfile("dump.vcd"); $dumpvars;
        $monitor($time," reset=%b|clk=%b|W_PC_out=%h|Opcode=%6b|rs=%d|rt=%d|rd=%d|Imm=%h|W_ALUout=%h|W_MemtoReg=%h|W_RD1=%h|W_RD2=%h",reset, clk, W_PC_out, instruction[31:26], instruction[25:21],i[...]);
        clk=0; reset=1;
        #10 reset=0;
        #200 $finish;
    end
endmodule
```

### Line-by-Line Breakdown:

| Line | Code | Explanation |
|------|------|-------------|
| 1 | `module test;` | Declares the testbench module (no input/output ports) |
| 3 | `reg reset, clk;` | Declares two register variables: reset signal and clock signal (controlled by testbench) |
| 4 | `wire [31:0] W_PC_out, instruction, W_RD1, W_RD2, W_m1, W_m2, W_ALUout, W_MemtoReg;` | Declares 32-bit wire signals to observe datapath outputs: Program Counter, Instruction, Register Data 1 & 2, Multiplexer outputs, ALU output, Memory-to-Register value |
| 4 | `wire Jump;` | Wire for jump signal |
| 6 | `R_Type_Proc DUT(...)` | Instantiates the Device Under Test (DUT) - the main MIPS datapath |
| 7 | `always #5 clk=~clk;` | Clock generator: toggles clock every 5 time units (10-unit period) |
| 8-9 | `$dumpfile(...); $dumpvars;` | Enables waveform dumping to VCD file for visualization in waveform viewers |
| 10 | `$monitor(...)` | Continuous monitoring: displays timing, reset, clock, PC, opcode, register addresses, immediate value, ALU output, and register values at each time step |
| 11 | `clk=0; reset=1;` | Initialize: clock starts at 0, reset signal is asserted (1) |
| 12 | `#10 reset=0;` | After 10 time units, de-assert reset signal |
| 13 | `#200 $finish;` | Simulation runs for 200 time units, then terminates |

### Key Signals Explained:
- **W_PC_out**: 32-bit Program Counter output (current instruction address)
- **instruction**: 32-bit instruction fetched from instruction memory
- **W_RD1, W_RD2**: 32-bit register data outputs from register file
- **W_m1, W_m2**: Intermediate multiplexer outputs
- **W_ALUout**: 32-bit ALU result
- **W_MemtoReg**: Final data to be written back to register (from memory or ALU)
- **Jump**: Boolean signal indicating jump instruction execution

---

## R_Type_Proc Module

### Lines 17-41: Main MIPS Datapath (5-stage pipeline simplified to single-cycle)

```verilog
module R_Type_Proc(reset, clk, W_PC_out, instruction, W_RD1, W_RD2, W_m1, W_m2, W_ALUout, W_MemtoReg,Jump);
    input reset, clk;
    output [31:0] W_PC_out, instruction, W_RD1, W_RD2, W_m1, W_m2, W_ALUout, W_MemtoReg;
    output Jump;
```

### Datapath Components (Lines 21-39):

| Lines | Component | Purpose |
|-------|-----------|---------|
| 21 | `wire [31:0] W_PC_in, W_PC_out, W_PC_plus_1, W_Branch_add, W_RDm, W4, W_Jump_PC;` | Internal buses: PC input, PC output, PC+1, branch target address, memory read data, intermediate PC values for jumps |
| 22 | `wire [4:0] W_m3;` | 5-bit mux output for register write address selection |
| 23 | `wire [3:0] ALUop;` | 4-bit ALU operation code |
| 24 | `wire PC_Src, RegDst, RegWrite, ALU_Src, zero, MemRead, MemWrite, MemtoReg;` | Control signals: PC source select, register destination, register write enable, ALU source select, ALU zero flag, memory read/write enables, memory-to-register select |

### Component Instantiations (Lines 25-39):

| Line | Component | Port Connections | Function |
|------|-----------|------------------|----------|
| 25 | `Program_Counter C1` | (clk, reset, W_PC_in, W_PC_out) | Stores and updates program counter based on clock and reset |
| 26 | `Adder32Bit C2` | (W_PC_out, 32'b1, W_PC_plus_1) | Increments PC by 1 (word-addressed): PC+1 |
| 27 | `Mux_32_bit C3` | (W_PC_plus_1, W_m2, W4, PC_Src) | Selects between PC+1 (normal flow) and branch target; output W4 |
| 28 | `Adder32Bit C4` | (W_PC_plus_1, W_Branch_add, W_m2) | Calculates branch target: PC+1 + sign-extended offset; result is W_m2 |
| 29 | `Instruction_Memory C5` | (W_PC_out, instruction, reset) | Fetches instruction at current PC address |
| 30 | `Mux_5_bit C13` | (instruction[20:16], instruction[15:11], W_m3, RegDst) | Selects register write address: rt (I-type) or rd (R-type) |
| 31 | `Register_File C6` | (clk, rs, rt, W_m3, W_RD1, W_RD2, W_MemtoReg, RegWrite) | Reads two registers, writes result to selected register |
| 32 | `Sign_Extension C7` | (instruction[15:0], W_Branch_add) | Sign-extends 16-bit immediate to 32-bit and uses for branch calculation |
| 33 | `Mux_32_bit C8` | (W_RD2, W_Branch_add, W_m1, ALU_Src) | ALU input multiplexer: selects between register data and immediate value |
| 34 | `alu C9` | (ALUop, W_RD1, W_m1, W_ALUout, zero) | Executes arithmetic/logic operations |
| 35 | `Data_Memory C10` | (W_ALUout, W_RD2, W_RDm, MemRead, MemWrite) | Memory operations: read or write data at ALU-calculated address |
| 36 | `Mux_32_bit C11` | (W_ALUout, W_RDm, W_MemtoReg, MemtoReg) | Final result multiplexer: ALU result or memory data |
| 37 | `Control C12` | (clk, opcode, funct, RegDst, PC_Src, ...) | Decodes instruction and generates control signals |
| 38 | `Sign_Extension_26 comp14` | (instruction[25:0], W_Jump_PC) | Sign-extends 26-bit jump address to 32-bit |
| 39 | `Mux_32_bit comp15` | (W4, W_Jump_PC, W_PC_in, Jump) | Selects between branch target and jump target for next PC |

### Datapath Flow Explanation:
1. **Fetch**: PC → Instruction Memory → instruction
2. **Decode**: Control module decodes opcode and funct
3. **Read**: Register file outputs rs, rt using register addresses
4. **Execute**: ALU performs operation on rs and (rt or immediate)
5. **Memory**: Load/store operations via Data Memory
6. **Write-back**: Result written back to register file
7. **Next PC**: Select between PC+1 (sequential), branch target, or jump target

---

## Control Module

### Lines 43-195: Instruction Decoder and Control Signal Generator

```verilog
module Control(clk,Op_intstruct,ints_function,RegDst,PcScrc,MemRead,MemtoReg,ALUOp,MemWrite,ALUSrc,RegWrite,Zero,Jump);
```

### Input/Output Declarations (Lines 44-49):

| Signal | Width | Type | Purpose |
|--------|-------|------|---------|
| clk | 1 | input | Clock signal (synchronous triggering) |
| Zero | 1 | input | ALU zero flag (for conditional branches) |
| Op_intstruct | 6 | input | Opcode field (bits [31:26] of instruction) |
| ints_function | 6 | input | Function field (bits [5:0] of instruction for R-type) |
| RegDst | 1 | output reg | Register destination: 0=rt (I-type), 1=rd (R-type) |
| PcScrc | 1 | output reg | PC source: 0=PC+1, 1=branch target |
| MemRead | 1 | output reg | Enable memory read |
| MemtoReg | 1 | output reg | Write-back source: 0=ALU, 1=memory |
| ALUOp | 4 | output reg | ALU operation code |
| MemWrite | 1 | output reg | Enable memory write |
| ALUSrc | 1 | output reg | ALU source: 0=register, 1=immediate |
| RegWrite | 1 | output reg | Enable register write |
| Jump | 1 | output reg | Jump instruction flag |

### MIPS Instruction Set Mapping:

#### R-Type Instructions (Opcode = 000000) - Lines 53-84

**Purpose**: Register-to-register operations (add, sub, and, or, slt, shift operations)

```verilog
case(Op_intstruct)
    6'b000000:   // R-Type Instruction
        begin
            RegDst=1;           // Write to rd
            Jump=0;             // Not a jump
            PcScrc=0;           // Use PC+1
            MemRead=0;          // No memory read
            MemtoReg=0;         // Result from ALU
            MemWrite=0;         // No memory write
            ALUSrc=0;           // ALU uses register
            RegWrite=1;         // Write result to register
            ALUOp =4'b0000;     // Default add
```

**Function-based ALU Operation Selection** (Lines 64-83):

| Function Code | Mnemonic | Operation | ALUOp | Line | Explanation |
|---|---|---|---|---|---|
| 6'b100000 | add | rd ← rs + rt | 4'b0000 | 64-65 | Addition of two registers |
| 6'b100010 | sub | rd ← rs - rt | 4'b0001 | 67-68 | Subtraction: rs - rt |
| 6'b100100 | and | rd ← rs & rt | 4'b0010 | 70-71 | Bitwise AND operation |
| 6'b100101 | or | rd ← rs \| rt | 4'b0011 | 73-74 | Bitwise OR operation |
| 6'b101010 | slt | rd ← (rs < rt) ? 1 : 0 | 4'b1000 | 76-77 | Set on less than (comparison) |
| 6'b000000 | sll | rd ← rt << shamt | 4'b1001 | 78-79 | Shift left logical by shift amount |
| 6'b000010 | srl | rd ← rt >> shamt | 4'b1010 | 80-81 | Shift right logical (0 extension) |
| 6'b000011 | sra | rd ← rt >>> shamt | 4'b1011 | 82-83 | Shift right arithmetic (sign extension) |

#### BEQ Instruction (Branch if Equal) - Lines 85-102

```verilog
6'b000100: // beq instruction
    begin
        RegDst=0;           // Don't write to register (write disabled)
        Jump=0;             // Not a jump
        if (Zero==1) PcScrc=1;  // Branch taken if values equal
        else PcScrc=0;          // Fall through to PC+1
        MemRead=0;          // No memory read
        MemtoReg=0;         
        ALUOp =4'b0111;     // Subtraction to test equality
        MemWrite=0;         // No memory write
        ALUSrc=0;           // Compare two registers
        RegWrite=0;         // Don't update registers
    end
```

**Logic**: rs and rt are compared by ALU subtraction. If zero flag is set (rs == rt), PC_Src becomes 1, selecting branch target.

#### LW Instruction (Load Word) - Lines 104-116

```verilog
6'b100011:  //load word instruction
    begin
        RegDst=0;           // Write to rt (not rd)
        Jump=0;
        PcScrc=0;           // Continue sequential execution
        MemRead=1;          // Read from memory
        MemtoReg=1;         // Write memory data to register
        ALUOp =4'b0000;     // Addition: base + offset
        MemWrite=0;         // No memory write
        ALUSrc=1;           // Use immediate (offset)
        RegWrite=1;         // Write result to register
    end
```

**Execution**: rt ← Memory[rs + sign_extended_immediate]

#### SW Instruction (Store Word) - Lines 118-130

```verilog
6'b101011: // Store Instruction
    begin
        RegDst=0;
        PcScrc=0;
        Jump=0;
        MemRead=0;          // No memory read
        MemtoReg=0;
        ALUOp =4'b0000;     // Addition: base + offset
        MemWrite=1;         // Write to memory
        ALUSrc=1;           // Use immediate (offset)
        RegWrite=0;         // Don't update registers
    end
```

**Execution**: Memory[rs + sign_extended_immediate] ← rt

#### ADDI Instruction (Add Immediate) - Lines 131-143

```verilog
6'b001000: // addi Instruction
    begin
        RegDst=0;           // Write to rt
        Jump=0;
        PcScrc=0;
        MemRead=0;
        MemtoReg=0;         // Result from ALU
        ALUOp =4'b0000;     // Addition
        MemWrite=0;
        ALUSrc=1;           // Use immediate value
        RegWrite=1;         // Write to register
    end
```

**Execution**: rt ← rs + sign_extended_immediate

#### J Instruction (Jump) - Lines 145-157

```verilog
6'b100010: // jump Instruction
    begin
        RegDst=0;
        Jump=1;             // Assert jump signal
        PcScrc=0;
        MemRead=0;
        MemtoReg=0;
        ALUOp =4'b0000;
        MemWrite=0;
        ALUSrc=1;
        RegWrite=1;         // Note: This seems incorrect in original code
    end
```

**Logic**: Jump=1 selects W_Jump_PC (26-bit address extended to 32-bit) as next PC

#### BNE Instruction (Branch if Not Equal) - Lines 158-175

```verilog
6'b000101:  //bne
    begin
        RegDst=0;
        Jump=0;
        if (Zero==0) PcScrc=1;  // Branch if NOT equal (Zero==0)
        else PcScrc=0;
        MemRead=0;
        MemtoReg=0;
        ALUOp =4'b0111;     // Subtraction
        MemWrite=0;
        ALUSrc=0;           // Register comparison
        RegWrite=0;
    end
```

**Inverse Logic of BEQ**: Branches when rs ≠ rt

#### Default Case - Lines 177-189

Undefined opcodes default to R-type settings for safety.

---

## Program Counter Module

### Lines 197-208: PC Register with Reset

```verilog
module Program_Counter (clk, reset, PC_in, PC_out);
    input clk, reset;
    input [31:0] PC_in;
    output reg [31:0] PC_out;
    always @ (posedge clk or posedge reset)
    begin
        if(reset==1'b1)
            PC_out<=0;      // Reset PC to 0
        else
            PC_out<=PC_in;  // Load next PC value
    end
endmodule
```

### Functionality:
- **Synchronous Logic**: Updates on rising clock edge
- **Asynchronous Reset**: Resets PC to 0 when reset signal asserted
- **PC Update**: At each clock cycle, PC_out ← PC_in (new PC value)

### Signal Flow:
1. On reset assertion: PC_out = 0
2. On clock edge (normal): PC_out = PC_in (can be PC+1, branch, or jump target)
3. Output feeds Instruction_Memory address

---

## Adder32Bit Module

### Lines 210-218: 32-bit Addition

```verilog
module Adder32Bit(input1, input2, out);
    input [31:0] input1, input2;
    output [31:0] out;
    reg [31:0]out;
    always@( input1 or input2)
        begin
            out <= input1 + input2;
        end
endmodule
```

### Usage in Datapath:

| Component | Usage | Formula |
|-----------|-------|---------|
| C2 | PC Increment | W_PC_plus_1 = W_PC_out + 1 |
| C4 | Branch Offset | W_m2 = W_PC_plus_1 + sign_extended_offset |

### Operations:
- **C2**: Calculates next sequential PC (PC + 1 in word-addressing)
- **C4**: Calculates branch target address (PC + 1 + offset)

---

## ALU Module

### Lines 220-285: Arithmetic Logic Unit with Barrel Shifter Integration

```verilog
module alu(
    input [3:0] alufn,
    input [31:0] ra,
    input [31:0] rb_or_imm,
    output reg [31:0] aluout,
    output reg zero);
```

### ALU Operation Codes (Parameters - Lines 226-237):

| Code | Mnemonic | Operation |
|------|----------|-----------|
| 4'b0000 | ADD | aluout = ra + rb_or_imm |
| 4'b0001 | SUB | aluout = ra - rb_or_imm |
| 4'b0010 | AND | aluout = ra & rb_or_imm |
| 4'b0011 | OR | aluout = ra \| rb_or_imm |
| 4'b0100 | XOR | aluout = ra ^ rb_or_imm |
| 4'b0101 | LW | aluout = ra + rb_or_imm (address calc) |
| 4'b0110 | SW | aluout = ra + rb_or_imm (address calc) |
| 4'b0111 | BEQ | aluout = ra - rb_or_imm (comparison), sets zero |
| 4'b1000 | SLT | aluout = (ra < rb_or_imm) ? 1 : 0 |
| 4'b1001 | SLL | Shift left logical via barrel_shifter |
| 4'b1010 | SRL | Shift right logical via barrel_shifter |
| 4'b1011 | SRA | Shift right arithmetic via barrel_shifter |

### Shifter Integration (Lines 238-245):

```verilog
reg [31:0] i_shifter_data;      // Data to be shifted
reg [2:0] i_shift_mode;         // Shift mode: 000=SLL, 001=SRL, 100=SRA
reg [4:0] i_shift_cnt;          // Shift count (0-31)
wire [31:0] o_shifted_data;     // Shifted result

barrel_shifter bs_inst(
    .i_data(i_shifter_data),
    .i_mode(i_shift_mode),
    .i_shift_count(i_shift_cnt),
    .o_data(o_shifted_data));
```

### ALU Operation Implementations (Lines 247-284):

**Basic Arithmetic Operations** (Lines 250-260):
```verilog
ALU_OP_ADD: aluout = ra + rb_or_imm;
ALU_OP_SUB: aluout = ra - rb_or_imm;
ALU_OP_AND: aluout = ra & rb_or_imm;
ALU_OP_OR:  aluout = ra | rb_or_imm;
ALU_OP_XOR: aluout = ra ^ rb_or_imm;
ALU_OP_LW:  aluout = ra + rb_or_imm;  // Address = base + offset
ALU_OP_SW:  aluout = ra + rb_or_imm;  // Address = base + offset
ALU_OP_BEQ: begin
    zero = (ra==rb_or_imm)?1'b1:1'b0;  // Set zero if equal
    aluout = ra - rb_or_imm;           // Unused result
end
```

**Set on Less Than** (Line 261):
```verilog
ALU_OP_SLT: aluout = ra < rb_or_imm;  // Returns 1 if ra < rb_or_imm, else 0
```

**Shift Operations** (Lines 262-282):

**SLL (Shift Left Logical)**:
```verilog
ALU_OP_SLL: begin
    i_shifter_data = rb_or_imm;     // Data: rt register
    i_shift_mode = 3'b000;          // Mode 000 = logical left shift
    i_shift_cnt = ra[4:0];          // Shift amount from rs bits [4:0]
    aluout = o_shifted_data;        // Get barrel shifter output
end
```

**SRL (Shift Right Logical)**:
```verilog
ALU_OP_SRL: begin
    i_shifter_data = rb_or_imm;
    i_shift_mode = 3'b001;          // Mode 001 = logical right shift
    i_shift_cnt = ra[4:0];
    aluout = o_shifted_data;
end
```

**SRA (Shift Right Arithmetic)**:
```verilog
ALU_OP_SRA: begin
    i_shifter_data = rb_or_imm;
    i_shift_mode = 3'b100;          // Mode 100 = arithmetic right shift
    i_shift_cnt = ra[4:0];          // Preserves sign bit
    aluout = o_shifted_data;
end
```

---

## Barrel Shifter Module

### Lines 287-325: Flexible Shift Implementation

```verilog
module barrel_shifter(i_data, i_mode, i_shift_count, o_data);
    input [31:0] i_data;
    input [2:0] i_mode;
    input [4:0] i_shift_count;
    output reg [31:0] o_data;
```

### Shift Modes Explained:

**Line 294-295: Prepare Shifted Data**:
```verilog
wire [63:0] l_shifted = {i_data, i_data} << i_shift_count;  // 64-bit left shift preparation
wire [63:64] r_shifted = {i_data, i_data} >> i_shift_count; // 64-bit right shift preparation
```

This duplicates the 32-bit data to a 64-bit value to enable:
- Logical shifts: Extract appropriate 32-bit portion
- Circular shifts: Rotate data by selecting different 32-bit window

**Mode Selection** (Lines 297-324):

| Mode | Mnemonic | Operation | Bit Range | Explanation |
|------|----------|-----------|-----------|-------------|
| 3'b000 | SLL | Logical Left | l_shifted[31:0] | Take lower 32 bits of left-shifted 64-bit value |
| 3'b001 | SRL | Logical Right | r_shifted[63:32] | Take upper 32 bits of right-shifted 64-bit value (fills with 0s) |
| 3'b010 | ROTL | Rotate Left | l_shifted[63:32] | Take upper 32 bits for circular rotation effect |
| 3'b011 | ROTR | Rotate Right | r_shifted[31:0] | Take lower 32 bits for circular rotation effect |
| 3'b100 | SRA | Arithmetic Right | $signed(i_data) >>> i_shift_cnt | Signed right shift (preserves sign bit) |
| default | - | Undefined | {32{1'bx}} | X-state (invalid) |

### Example SLL with count=3:
```
i_data = 32'h10000000
l_shifted = {32'h10000000, 32'h10000000} << 3
          = 64'h0800000008000000
o_data = l_shifted[31:0] = 32'h08000000  // Shifted left by 3, zero-filled
```

---

## Register File Module

### Lines 327-378: 32x32-bit Register Storage

```verilog
module Register_File (clk, read_addr_1, read_addr_2, write_addr, read_data_1, read_data_2, write_data, RegWrite);
    input [4:0] read_addr_1, read_addr_2, write_addr;
    input [31:0] write_data;
    input clk, RegWrite;
    reg [31:0] Regfile [31:0];  // 32 registers, 32-bit each
```

### Initialization (Lines 335-348):

```verilog
initial begin
    for (k=0; k<32; k=k+1) 
        Regfile[k] = 32'd10;   // Initialize all registers to 10
    
    // Override specific registers with test values:
    Regfile[0]=10;             // $zero (special case: always 0)
    Regfile[8]=22;             // $t0 = 22 (0x16)
    Regfile[9]=21;             // $t1 = 21 (0x15)
    Regfile[5]=77;             // $t5 = 77 (0x4D)
    Regfile[7]=99;             // $t7 = 99 (0x63)
    Regfile[21]=55;            // $s5 = 55 (0x37)
    Regfile[20]=55;            // $s4 = 55 (0x37)
end
```

### MIPS Register Mapping:

| Register # | ABI Name | Purpose | Initial Value |
|---|---|---|---|
| 0 | $zero | Always zero | 10 (special handling) |
| 5 | $t5 | Temporary | 77 |
| 7 | $t7 | Temporary | 99 |
| 8 | $t0 | Temporary | 22 |
| 9 | $t1 | Temporary | 21 |
| 20 | $s4 | Saved | 55 |
| 21 | $s5 | Saved | 55 |

### Read Operations (Lines 350-369):

**Read Port 1** (Lines 351-359):
```verilog
always @(read_data_1 or Regfile[read_addr_1])
    begin
        if (read_addr_1 == 0) read_data_1 = 0;  // $zero always returns 0
        else 
            read_data_1 = Regfile[read_addr_1];  // Return requested register
    end
```

**Read Port 2** (Lines 361-369):
```verilog
always @(read_data_2 or Regfile[read_addr_2])
    begin
        if (read_addr_2 == 0) read_data_2 = 0;  // $zero always returns 0
        else 
            read_data_2 = Regfile[read_addr_2];
    end
```

**Special Handling**: Register 0 ($zero) is hardwired to return 0, even if written to.

### Write Operation (Lines 370-377):

```verilog
always @(posedge clk)
    begin
        if (RegWrite == 1'b1)
            begin 
                Regfile[write_addr] = write_data;
                $display("write_addr=%d write_data=%h", write_addr, write_data);
            end
    end
```

**Synchronous Write**: 
- Triggered on rising clock edge
- Only executes if RegWrite = 1
- Prints debug message showing write address and data

### Dual-Port Read, Single-Port Write Design:
- **Two independent read ports**: Simultaneous access to any two registers
- **One write port**: Atomic write on clock edge
- **Register 0 special case**: Always outputs 0, preventing modification

---

## Data Memory Module

### Lines 380-399: 256-word Data Memory (32-bit words)

```verilog
module Data_Memory (addr, write_data, read_data, MemRead, MemWrite);
    input [31:0] addr;
    input [31:0] write_data;
    output [31:0] read_data;
    input MemRead, MemWrite;
    reg [31:0] DMemory [255:0];  // 256 x 32-bit storage
```

### Memory Initialization (Lines 388-394):

```verilog
initial begin
    for (k=0; k<64; k=k+1) 
        DMemory[k] = 32'b0;  // Clear first 64 words (addresses 0-63)
    
    DMemory[11] = 99;       // Pre-load value at address 11
end
```

**Memory Layout**:
- Address range: 0-255 (8-bit address)
- Word size: 32-bit
- Initialized: Addresses 0-63 set to 0, address 11 set to 99

### Read Operation (Line 387):

```verilog
assign read_data = (MemRead) ? DMemory[addr] : 32'bx;
```

**Combinational Read**:
- If MemRead = 1: Output memory contents at given address
- If MemRead = 0: Output undefined (high-impedance state)

### Write Operation (Lines 395-398):

```verilog
always @(*)
begin
    if (MemWrite) DMemory[addr] = write_data;
end
```

**Asynchronous Write**:
- Triggered by combinational logic (not clock-dependent in this model)
- If MemWrite = 1: Write data to memory at given address

### Usage in Test Program:
- LW instruction (line 463): Loads from memory into register
- SW instruction (line 461): Stores register value to memory at calculated address

---

## Sign Extension Modules

### Lines 401-406: 16-bit to 32-bit Sign Extension

```verilog
module Sign_Extension (sign_in, sign_out);
    input [15:0] sign_in;
    output [31:0] sign_out;
    assign sign_out[15:0] = sign_in[15:0];      // Lower 16 bits unchanged
    assign sign_out[31:16] = sign_in[15] ? 16'b1111_1111_1111_1111 : 16'b0;
```

**Logic**:
- Copies 16-bit input to lower half of output
- Replicates bit 15 (sign bit) to all upper 16 bits
- **Negative number example**: 
  - Input: 16'hFFFF (−1 in signed interpretation)
  - Output: 32'hFFFFFFFF (−1 preserved)
- **Positive number example**:
  - Input: 16'h00FF (255)
  - Output: 32'h000000FF (255 preserved)

**Used for**:
- I-type immediate values (addi, lw, sw, beq, bne)
- Branch offset calculations

### Lines 485-490: 26-bit to 32-bit Sign Extension for Jump

```verilog
module Sign_Extension_26 (sign_in, sign_out);
    input [25:0] sign_in;
    output [31:0] sign_out;
    assign sign_out[25:0] = sign_in[25:0];      // Lower 26 bits unchanged
    assign sign_out[31:26] = sign_in[25] ? 6'b111111 : 6'b0;
```

**Logic**: Same as 16-bit version but for 26-bit jump addresses

**Used for**: J (jump) instruction addressing

---

## Multiplexer Modules

### Lines 408-414: 32-bit Multiplexer

```verilog
module Mux_32_bit (in0, in1, mux_out, select);
    parameter N = 32;
    input [N-1:0] in0, in1;
    output [N-1:0] mux_out;
    input select;
    assign mux_out = select ? in1 : in0;  // If select=1 choose in1, else in0
```

**Behavior**:
- select = 0: Output = in0
- select = 1: Output = in1

**Datapath Usage**:

| Instance | in0 | in1 | select (control) | Output | Purpose |
|---|---|---|---|---|---|
| C3 | W_PC_plus_1 | W_m2 | PC_Src | W4 | PC source: sequential or branch |
| C8 | W_RD2 | W_Branch_add | ALU_Src | W_m1 | ALU input: register or immediate |
| C11 | W_ALUout | W_RDm | MemtoReg | W_MemtoReg | Write-back: ALU or memory |
| C15 | W4 | W_Jump_PC | Jump | W_PC_in | PC input: branch/sequential or jump |

### Lines 416-422: 5-bit Multiplexer

```verilog
module Mux_5_bit (in0, in1, mux_out, select);
    parameter N = 5;
    input [N-1:0] in0, in1;
    output [N-1:0] mux_out;
    input select;
    assign mux_out = select ? in1 : in0;
```

**Datapath Usage (C13)**:

| Signal | Instruction Type | Register |
|---|---|---|
| in0 (instruction[20:16]) | I-type or J-type | rt (destination for LW, ADDI) |
| in1 (instruction[15:11]) | R-type | rd (destination for ADD, SUB, SLT, etc.) |
| select (RegDst) | - | 0 for I-type, 1 for R-type |

---

## Instruction Memory Module

### Lines 424-483: 64-word Instruction Memory (Word-Addressed)

```verilog
module Instruction_Memory (read_address, instruction, reset);
    input reset;
    input [31:0] read_address;
    output [31:0] instruction;
    reg [31:0] Imemory [63:0];  // 64 x 32-bit instruction storage
```

**Memory**: 64 words (addresses 0-63), word-addressed (not byte-addressed)

### Instruction Initialization (Lines 432-482):

All instructions initialized on reset:

```verilog
always @(posedge reset)
begin
    for (k=19; k<32; k=k+1) 
        Imemory[k] = 32'b0;  // Clear addresses 19-31
```

### Test Program Instructions (Word-by-word):

**Address 0-2: Initialize Registers**

| Addr | Instruction | Mnemonic | Operation | Purpose |
|---|---|---|---|---|
| 0 | 32'b00100000000100100000000001010100 | addi $s2, $zero, 0x54 | $s2 ← 84 (0x54) | Initialize $s2 with immediate 84 |
| 1 | 32'b00100000000100110000000000100010 | addi $s3, $zero, 0x22 | $s3 ← 34 (0x22) | Initialize $s3 with immediate 34 |
| 2 | 32'b001000_00000_10101_00000_00001110111 | addi $s5, $zero, 0x77 | $s5 ← 119 (0x77) | Initialize $s5 with immediate 119 |

**Address 3-4: Arithmetic Operations**

| Addr | Instruction | Mnemonic | Operation | Expected Result |
|---|---|---|---|---|
| 3 | 32'b00000010010100111010000000100000 | add $s4, $s2, $s3 | $s4 ← 84 + 34 = 118 (0x76) | $s4 = $s2 + $s3 |
| 4 | 32'b00000010010100111000100000100010 | sub $s1, $s2, $s3 | $s1 ← 84 - 34 = 50 (0x32) | $s1 = $s2 - $s3 |

**Address 5-8: Shift and Comparison Operations**

| Addr | Instruction | Mnemonic | Operation | Purpose |
|---|---|---|---|---|
| 5 | 32'b00000010010100111000100000101010 | slt $s1, $s2, $s3 | $s1 ← (84 < 34) ? 1 : 0 = 0 | Set if less than (test comparison) |
| 6 | 32'b00000000000100101000110100000000 | sll $s1, $s2, 0x54 | $s1 ← $s2 << 0x54[4:0] = $s2 << 20 | Shift left logical by 20 bits |
| 7 | 32'b00000000000100101000110111000010 | srl $s1, $s2, 0x77 | $s1 ← $s2 >> 0x77[4:0] = $s2 >> 23 | Shift right logical by 23 bits |
| 8 | 32'b00000000000100101000100010000011 | sra $s1, $s2, 0x22 | $s1 ← $s2 >>> 0x22[4:0] = $s2 >>> 2 | Shift right arithmetic by 2 bits |

**Address 9-10: Memory Operations**

| Addr | Instruction | Mnemonic | Operation | Purpose |
|---|---|---|---|---|
| 9 | 32'b10101110010100010000000000000010 | sw $s1, 0x02($s2) | Memory[$s2 + 2] ← $s1 | Store word: write $s1 to memory at address $s2 + 2 |
| 10 | 32'b10001110010101100000000000000010 | lw $s6, 0x02($s2) | $s6 ← Memory[$s2 + 2] | Load word: read from memory address $s2 + 2 into $s6 |

**Address 11-13: Conditional Branches**

| Addr | Instruction | Mnemonic | Operation | Condition & Effect |
|---|---|---|---|---|
| 11 | 32'b00010010100101010000000000000011 | beq $s4, $s5, 0x03 | If $s4 == $s5: PC ← PC + 1 + (0x03 << 2) | Branch to address 12 + 3 = 15 if equal |
| 12 | 32'b00100000000101110000000000010000 | addi $s7, $zero, 0x10 | $s7 ← 16 (0x10) | Executed if beq is not taken |
| 13 | 32'b00010110100101010000000000000011 | bne $s5, $s4, 0x03 | If $s5 ≠ $s4: PC ← PC + 1 + (0x03 << 2) | Branch if not equal |

**Address 14-17: Jump Instructions**

| Addr | Instruction | Mnemonic | Operation | Effect |
|---|---|---|---|---|
| 14 | 32'b00100000000101110000000000100000 | addi $s7, $zero, 0x20 | $s7 ← 32 (0x20) | Conditional execution |
| 15 | 32'b00100000000101110000000000100000 | addi $s7, $zero, 0x20 | $s7 ← 32 (0x20) | Conditional execution |
| 16 | 32'b10001000000000000000000000000000 | j 0x00 | PC ← (26-bit) 0x00 (jump to address 0) | Unconditional jump to start |
| 17 | 32'b10001000000000000000000000000100 | j 0x04 | PC ← (26-bit) 0x04 (jump to address 4) | Alternative jump target |

### Instruction Fetch (Line 431):

```verilog
assign instruction = Imemory[read_address];
```

**Combinational Read**: Output instruction at PC address immediately (no delay)

---

## Test Execution Flow

### Simulation Timeline:

```
Time 0:     reset=1, clk=0
Time 5:     clk=1 (first clock edge)
Time 10:    reset=0, clk=0 (reset de-asserted, execution begins)
Time 15:    clk=1 (first real clock)
            PC=0 → Imemory[0] → addi $s2, $zero, 0x54
Time 25:    clk=1 (second clock)
            PC=1 → addi $s3, $zero, 0x22
...
Time 210:   $finish (simulation ends)
```

### Expected Program Flow:

1. **Reset state**: Clear all state, PC=0
2. **Fetch cycle 0**: Load register $s2 with 0x54 (84)
3. **Fetch cycle 1**: Load register $s3 with 0x22 (34)
4. **Fetch cycle 2**: Load register $s5 with 0x77 (119)
5. **Fetch cycles 3-8**: Perform arithmetic and shift operations
6. **Fetch cycles 9-10**: Store and load from memory
7. **Fetch cycles 11+**: Test branch and jump instructions

---

## Complete Datapath Signal Definitions

### 32-bit Data Buses:

| Signal | Source | Destination | Purpose |
|---|---|---|---|
| W_PC_out | Program_Counter | Instruction_Memory, Adder | Current instruction address |
| W_PC_in | Mux15 output | Program_Counter | Next PC (PC+1, branch, or jump) |
| W_PC_plus_1 | Adder C2 | Adder C4, Mux C3 | Sequential next address |
| instruction | Instruction_Memory | Control, Register_File, Sign_Extension | Fetched instruction word |
| W_RD1 | Register_File port 1 | ALU input ra | First register operand |
| W_RD2 | Register_File port 2 | Mux C8, Data_Memory | Second register operand |
| W_m1 | Mux C8 output | ALU input rb_or_imm | ALU right operand |
| W_m2 | Adder C4 | Mux C3 | Branch target address |
| W_ALUout | ALU | Data_Memory, Mux C11 | ALU result |
| W_RDm | Data_Memory | Mux C11 | Memory read data |
| W_MemtoReg | Mux C11 | Register_File write_data | Final write-back value |
| W_m3 | Mux C13 | Register_File write_addr | Target register address |
| W_Branch_add | Sign_Extension C7 | Adder C4 | Sign-extended immediate |
| W_Jump_PC | Sign_Extension_26 | Mux C15 | Jump target address |
| W4 | Mux C3 | Mux C15 | Branch or sequential PC |

### 1-bit Control Signals:

| Signal | Source | Destination | Values | Meaning |
|---|---|---|---|---|
| RegDst | Control | Mux C13 | 0=rt, 1=rd | Select write register (I-type vs R-type) |
| ALU_Src | Control | Mux C8 | 0=reg, 1=imm | ALU input source |
| MemtoReg | Control | Mux C11 | 0=ALU, 1=mem | Write-back source |
| RegWrite | Control | Register_File | 0=no write, 1=write | Enable register update |
| MemRead | Control | Data_Memory | 0=no read, 1=read | Enable memory read |
| MemWrite | Control | Data_Memory | 0=no write, 1=write | Enable memory write |
| PC_Src | Control | Mux C3 | 0=PC+1, 1=branch | Next PC source |
| Jump | Control | Mux C15 | 0=branch, 1=jump | Jump vs branch selection |
| zero | ALU | Control | 0=false, 1=true | Equality test result (for branches) |

### 4-bit ALU Operation:

| ALUop | Operation | Used By |
|---|---|---|
| 4'b0000 | ADD | ADDI, LW, SW, ADD |
| 4'b0001 | SUB | SUB |
| 4'b0010 | AND | AND |
| 4'b0011 | OR | OR |
| 4'b0111 | CMP (for BEQ/BNE) | BEQ, BNE |
| 4'b1000 | SLT | SLT |
| 4'b1001 | SLL | SLL |
| 4'b1010 | SRL | SRL |
| 4'b1011 | SRA | SRA |

---

## Summary

This 32-bit MIPS CPU testbench implements a complete single-cycle datapath supporting:

**R-type Instructions**: add, sub, and, or, slt, sll, srl, sra
**I-type Instructions**: addi, lw, sw, beq, bne
**J-type Instructions**: j (jump)

The design features:
- **Word-addressed memory** (not byte-addressed)
- **Integrated barrel shifter** for flexible shift operations
- **32x32-bit register file** with dual-read, single-write ports
- **256-word data memory** for load/store operations
- **Sign extension** for immediate values
- **Complete control unit** decoding all instruction types
- **Flexible PC update logic** supporting sequential, branch, and jump execution

The test program exercises all major instruction classes and demonstrates the CPU's capabilities through a sequence of 20+ instructions.
