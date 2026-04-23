module BRANCH(
    input                   [ 3 : 0]            br_type,

    input                   [31 : 0]            br_src0,
    input                   [31 : 0]            br_src1,

    output      reg         [ 1 : 0]            npc_sel
);

/*
2'b00: PC = PC + 4;
2'b01: PC = PC + offset;
2'b10: PC = rs1 + offset;
*/

localparam NO_BR    = 4'd0;
localparam BEQ      = 4'd1;
localparam BNE      = 4'd2;
localparam BLT      = 4'd3;
localparam BGE      = 4'd4;
localparam BLTU     = 4'd5;
localparam BGEU     = 4'd6;
localparam JAL      = 4'd7;
localparam JALR     = 4'd8;

always @(*) begin
    case(br_type)
        JAL:    npc_sel = 2'b01;
        JALR:   npc_sel = 2'b10;

        BEQ:    npc_sel = (br_src0 == br_src1) ? 2'b01 : 2'b00;
        BNE:    npc_sel = (br_src0 != br_src1) ? 2'b01 : 2'b00;
        BLT:    npc_sel = ($signed(br_src0) < $signed(br_src1)) ? 2'b01 : 2'b00;
        BGE:    npc_sel = ($signed(br_src0) >= $signed(br_src1)) ? 2'b01 : 2'b00;
        BLTU:   npc_sel = (br_src0 < br_src1) ? 2'b01 : 2'b00;
        BGEU:   npc_sel = (br_src0 >= br_src1) ? 2'b01 : 2'b00;
        
        default:
                npc_sel = 2'b00;
    endcase
end

endmodule