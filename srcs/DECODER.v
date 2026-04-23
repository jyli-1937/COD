`define ADD                 5'B00000    
`define SUB                 5'B00010   
`define SLT                 5'B00100
`define SLTU                5'B00101
`define AND                 5'B01001
`define OR                  5'B01010
`define XOR                 5'B01011
`define SLL                 5'B01110   
`define SRL                 5'B01111    
`define SRA                 5'B10000  
`define SRC0                5'B10001
`define SRC1                5'B10010

module DECODER (
    input                   [31 : 0]            inst,

    output      reg         [ 4 : 0]            alu_op,

    output      reg         [ 3 : 0]            dmem_access,

    output      reg         [31 : 0]            imm,

    output                  [ 4 : 0]            rf_ra0,
    output                  [ 4 : 0]            rf_ra1,
    output                  [ 4 : 0]            rf_wa,
    output                  [ 0 : 0]            rf_we,
    output      reg         [ 1 : 0]            rf_wd_sel,

    output      reg         [ 0 : 0]            alu_src0_sel,
    output      reg         [ 0 : 0]            alu_src1_sel,

    output      reg         [ 3 : 0]            br_type
);

localparam NO_BR    = 4'd0;
localparam BEQ      = 4'd1;
localparam BNE      = 4'd2;
localparam BLT      = 4'd3;
localparam BGE      = 4'd4;
localparam BLTU     = 4'd5;
localparam BGEU     = 4'd6;
localparam JAL      = 4'd7;
localparam JALR     = 4'd8;

localparam LB   = 4'd0;
localparam LH   = 4'd1;
localparam LW   = 4'd2;
localparam LBU  = 4'd3;
localparam LHU  = 4'd4;

localparam SB   = 4'd5;
localparam SH   = 4'd6;
localparam SW   = 4'd7;

assign rf_ra0 = inst[19:15];
assign rf_ra1 = inst[24:20];
assign rf_wa  = inst[11: 7];

wire [ 6: 0]    opcode = inst[ 6: 0];

wire [ 2: 0]    funct3 = inst[14:12];
wire [ 6: 0]    funct7 = inst[31:25];

wire is_u_lui   = (opcode == 7'b0110111);
wire is_u_auipc = (opcode == 7'b0010111);
wire is_j_jal   = (opcode == 7'b1101111);
wire is_j_jalr  = (opcode == 7'b1100111);
wire is_b_type  = (opcode == 7'b1100011);
wire is_i_load  = (opcode == 7'b0000011);
wire is_s_type  = (opcode == 7'b0100011);
wire is_i_alu   = (opcode == 7'b0010011);
wire is_r_type  = (opcode == 7'b0110011);
wire is_system  = (opcode == 7'b1110011);

assign rf_we = (is_u_lui | is_u_auipc | is_j_jal | is_j_jalr | is_i_load | is_i_alu | is_r_type) & (!is_system);

// dmem_access
always @(*) begin
    if(is_i_load) begin
        case(funct3)
            3'b000: dmem_access = LB;
            3'b001: dmem_access = LH;
            3'b010: dmem_access = LW;
            3'b100: dmem_access = LBU;
            3'b101: dmem_access = LHU;
            default:
                    dmem_access = LB;
        endcase
    end
    else if(is_s_type) begin
        case(funct3)
            3'b000: dmem_access = SB;
            3'b001: dmem_access = SH;
            3'b010: dmem_access = SW;
            default:
                    dmem_access = SW;
        endcase
    end
    else
        dmem_access = 0;
end

// br_type
always @(*) begin
    if(is_b_type)
        case(funct3)
            3'b000: br_type = BEQ;
            3'b001: br_type = BNE;
            3'b100: br_type = BLT;
            3'b101: br_type = BGE;
            3'b110: br_type = BLTU;
            3'b111: br_type = BGEU;
            default:
                    br_type = NO_BR;
        endcase
    else if(is_j_jal)
        br_type = JAL;
    else if(is_j_jalr)
        br_type = JALR;
    else
        br_type = NO_BR;
end

// rf_wd_sel
/*
2'b00: PC + 4;
2'b01: alu_res;
2'b10: dmem_rdata;
2'b11: 0;
*/
always @(*) begin
    if(is_j_jal || is_j_jalr)
        rf_wd_sel = 2'b00;
    else if(is_i_load)
        rf_wd_sel = 2'b10;
    else
        rf_wd_sel = 2'b01;
end

// imm
always @(*) begin
    case(opcode)
        7'b1100111, 7'b0000011, 7'b0010011:
            imm = {{20{inst[31]}}, inst[31:20]};
        7'b0100011:
            imm = {{20{inst[31]}}, inst[31:25], inst[11: 7]};
        7'b1100011:
            imm = {{20{inst[31]}}, inst[7], inst[30:25], inst[11: 8], 1'b0};
        7'b0110111, 7'b0010111:
            imm = {inst[31:12], 12'b0};
        7'b1101111:
            imm = {{12{inst[31]}}, inst[19:12], inst[20], inst[30:21], 1'b0};
        default:
            imm = 32'b0;
    endcase
end

// alu_op
always @(*) begin
    if(is_i_alu || is_r_type) begin
        case(funct3)
            3'b000: begin
                if(is_r_type && funct7[5])  alu_op = `SUB;
                else                        alu_op = `ADD;
            end
            3'b001: alu_op = `SLL;
            3'b010: alu_op = `SLT;
            3'b011: alu_op = `SLTU;
            3'b100: alu_op = `XOR;
            3'b101: alu_op = funct7[5] ? `SRA : `SRL;
            3'b110: alu_op = `OR;
            3'b111: alu_op = `AND;
            default: alu_op = `ADD;
        endcase
    end
    else if(is_u_lui)
        alu_op = `SRC1;
    else if(is_b_type)
        alu_op = `SUB;
    else
        alu_op = `ADD;
end

// alu_src_sel
always @(*) begin
    alu_src0_sel = 1'b0;
    alu_src1_sel = 1'b0;
    // 需要用 PC 进行计算的
    if(is_u_auipc || is_j_jal) begin
        alu_src0_sel = 1'b1;
    end
    else begin
        alu_src0_sel = 1'b0;
    end
    // 除了 R 型和 Branch 指令外，几乎所有的指令都涉及立即数
    if(is_r_type || is_b_type) begin
        alu_src1_sel = 1'b1;
    end
    else begin
        alu_src1_sel = 1'b0;
    end
end

endmodule