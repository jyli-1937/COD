module SLU (
    input                   [31 : 0]                addr,
    input                   [ 3 : 0]                dmem_access,

    input                   [31 : 0]                rd_in,
    input                   [31 : 0]                wd_in,

    output      reg         [31 : 0]                rd_out,
    output      reg         [31 : 0]                wd_out
);

localparam LB   = 4'd0;
localparam LH   = 4'd1;
localparam LW   = 4'd2;
localparam LBU  = 4'd3;
localparam LHU  = 4'd4;

localparam SB   = 4'd5;
localparam SH   = 4'd6;
localparam SW   = 4'd7;

wire [1: 0] offset = addr[1: 0];

// load, rd_out
always @(*) begin
    case(dmem_access)
        LB: begin
            case(offset)
                2'b00: rd_out = {{24{rd_in[7]}}, rd_in[7: 0]};
                2'b01: rd_out = {{24{rd_in[15]}}, rd_in[15: 8]};
                2'b10: rd_out = {{24{rd_in[23]}}, rd_in[23:16]};
                2'b11: rd_out = {{24{rd_in[31]}}, rd_in[31:24]};
                default:
                        rd_out = rd_in;
            endcase
        end
        LH: begin
            case(offset[1])
                1'b0: rd_out = {{16{rd_in[15]}}, rd_in[15: 0]};
                1'b1: rd_out = {{16{rd_in[31]}}, rd_in[31:16]};
                default:
                        rd_out = rd_in;
            endcase
        end
        LW: rd_out = rd_in;
        LBU: begin
            case(offset)
                2'b00: rd_out = {24'b0, rd_in[ 7: 0]};
                2'b01: rd_out = {24'b0, rd_in[15: 8]};
                2'b10: rd_out = {24'b0, rd_in[23:16]};
                2'b11: rd_out = {24'b0, rd_in[31:24]};
                default:
                        rd_out = rd_in;
            endcase
        end
        LHU: begin
            case(offset[1])
                1'b0: rd_out = {16'b0, rd_in[15: 0]};
                1'b1: rd_out = {16'b0, rd_in[31:16]};
                default:
                        rd_out = rd_in;
            endcase
        end
        default:
            rd_out = rd_in;
    endcase
end

// store, wd_out
// rd_in 可以看作是当前内存中该地址的内容
always @(*) begin
    case(dmem_access)
        SB: begin
            case(offset)
                2'b00: wd_out = {24'b0, wd_in[7: 0]};
                2'b01: wd_out = {16'b0, wd_in[7: 0], 8'b0};
                2'b10: wd_out = {8'b0, wd_in[7: 0], 16'b0};
                2'b11: wd_out = {wd_in[7: 0], 24'b0};
                default:
                        wd_out = wd_in;
            endcase
        end
        SH: begin
            case(offset[1])
                1'b0: wd_out = {16'b0, wd_in[15: 0]};
                1'b1: wd_out = {wd_in[15: 0], 16'b0};
                default:
                        wd_out = wd_in;
            endcase
        end
        SW: wd_out = wd_in;
        default:
            wd_out = wd_in;
    endcase
end

endmodule