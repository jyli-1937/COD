module CPU (
    input                   [ 0 : 0]            clk,
    input                   [ 0 : 0]            rst,

    input                   [ 0 : 0]            global_en,

/* ------------------------------ Memory (inst) ----------------------------- */
    output                  [31 : 0]            imem_raddr,
    input                   [31 : 0]            imem_rdata,

/* ------------------------------ Memory (data) ----------------------------- */
    input                   [31 : 0]            dmem_rdata,
    output                  [ 0 : 0]            dmem_we,
    output                  [31 : 0]            dmem_addr,
    output                  [31 : 0]            dmem_wdata,

/* ---------------------------------- Debug --------------------------------- */
    output                  [ 0 : 0]            commit,
    output                  [31 : 0]            commit_pc,
    output                  [31 : 0]            commit_instr,
    output                  [ 0 : 0]            commit_halt,
    output                  [ 0 : 0]            commit_reg_we,
    output                  [ 4 : 0]            commit_reg_wa,
    output                  [31 : 0]            commit_reg_wd,
    output                  [ 0 : 0]            commit_dmem_we,
    output                  [31 : 0]            commit_dmem_wa,
    output                  [31 : 0]            commit_dmem_wd,

    input                   [ 4 : 0]            debug_reg_ra,   // TODO
    output                  [31 : 0]            debug_reg_rd    // TODO
);

wire    [31: 0]     cur_pc;
wire    [31: 0]     cur_npc;
wire    [31: 0]     pc_add4;
wire    [31: 0]     pc_offset;
wire    [31: 0]     pc_jump;
wire    [31: 0]     inst;

wire    [ 4: 0]     alu_op;
wire    [31: 0]     imm;

wire    [ 4: 0]     rf_ra0;
wire    [ 4: 0]     rf_ra1;
wire    [ 4: 0]     rf_wa;
wire    [ 0: 0]     rf_we;
wire    [31: 0]     rf_wd;
wire    [31: 0]     rf_rd0;
wire    [31: 0]     rf_rd1;
wire    [ 1: 0]     rf_wd_sel;

wire    [ 0: 0]     alu_src0_sel;
wire    [ 0: 0]     alu_src1_sel;
wire    [31: 0]     alu_src0;
wire    [31: 0]     alu_src1;
wire    [31: 0]     alu_res;

wire    [ 1: 0]     npc_sel;
wire    [ 3: 0]     dmem_access;
wire    [ 3: 0]     br_type;
wire    [31: 0]     slu_rd_out;
/* verilator lint_off UNOPTFLAT */
wire    [31: 0]     slu_wd_out;
/* verilator lint_on UNOPTFLAT */

assign pc_add4 = cur_pc + 32'd4;
assign pc_offset = cur_pc + imm;
assign pc_jump = (rf_rd0 + imm) & (~32'h1);

assign imem_raddr = cur_pc;
assign inst = imem_rdata;

assign dmem_we = (dmem_access >= 5);
assign dmem_addr = alu_res;
assign dmem_wdata = slu_wd_out;

// Commit
reg  [ 0 : 0]   commit_reg          ;
reg  [31 : 0]   commit_pc_reg       ;
reg  [31 : 0]   commit_instr_reg    ;
reg  [ 0 : 0]   commit_halt_reg     ;
reg  [ 0 : 0]   commit_reg_we_reg   ;
reg  [ 4 : 0]   commit_reg_wa_reg   ;
reg  [31 : 0]   commit_reg_wd_reg   ;
reg  [ 0 : 0]   commit_dmem_we_reg  ;
reg  [31 : 0]   commit_dmem_wa_reg  ;
reg  [31 : 0]   commit_dmem_wd_reg  ;

always @(posedge clk) begin
    if (rst) begin
        commit_reg          <= 1'B0;
        commit_pc_reg       <= 32'H0;
        commit_instr_reg    <= 32'H0;
        commit_halt_reg     <= 1'B0;
        commit_reg_we_reg   <= 1'B0;
        commit_reg_wa_reg   <= 5'H0;
        commit_reg_wd_reg   <= 32'H0;
        commit_dmem_we_reg  <= 1'B0;
        commit_dmem_wa_reg  <= 32'H0;
        commit_dmem_wd_reg  <= 32'H0;
    end
    else if (global_en) begin
        commit_reg          <= 1'B1;
        commit_pc_reg       <= cur_pc;   // TODO
        commit_instr_reg    <= inst;   // TODO
        commit_halt_reg     <= (inst == 32'h00100073);   // TODO
        commit_reg_we_reg   <= rf_we;   // TODO
        commit_reg_wa_reg   <= rf_wa;   // TODO
        commit_reg_wd_reg   <= rf_wd;   // TODO
        commit_dmem_we_reg  <= dmem_we;   // TODO
        commit_dmem_wa_reg  <= dmem_addr;   // TODO
        commit_dmem_wd_reg  <= dmem_wdata;   // TODO
    end
end

assign commit           = commit_reg;
assign commit_pc        = commit_pc_reg;
assign commit_instr     = commit_instr_reg;
assign commit_halt      = commit_halt_reg;
assign commit_reg_we    = commit_reg_we_reg;
assign commit_reg_wa    = commit_reg_wa_reg;
assign commit_reg_wd    = commit_reg_wd_reg;
assign commit_dmem_we   = commit_dmem_we_reg;
assign commit_dmem_wa   = commit_dmem_wa_reg;
assign commit_dmem_wd   = commit_dmem_wd_reg;

BRANCH branch(
    .br_type(br_type),
    .br_src0(rf_rd0),
    .br_src1(rf_rd1),
    .npc_sel(npc_sel)
);

SLU slu(
    .addr(alu_res),
    .dmem_access(dmem_access),
    .rd_in(dmem_rdata),
    .wd_in(rf_rd1),
    .rd_out(slu_rd_out),
    .wd_out(slu_wd_out)
);

MUX2 #(
    .WIDTH(32)
)npcsel(
    .src0(pc_add4),
    .src1(pc_offset),
    .src2(pc_jump),
    .src3(0),
    .sel(npc_sel),
    .res(cur_npc)
);

MUX2 #(
    .WIDTH(32)
)wd_reg_file(
    .src0(pc_add4),
    .src1(alu_res),
    .src2(slu_rd_out),
    .src3(0),
    .sel(rf_wd_sel),
    .res(rf_wd)
);

PC my_pc (
    .clk    (clk        ),
    .rst    (rst        ),
    .en     (global_en  ),    // 当 global_en 为高电平时，PC 才会更新，CPU 才会执行指令。
    .npc    (cur_npc    ),
    .pc     (cur_pc     )
);

DECODER decoder(
    .inst(inst),
    .alu_op(alu_op),
    .dmem_access(dmem_access),
    .imm(imm),
    .rf_ra0(rf_ra0),
    .rf_ra1(rf_ra1),
    .rf_wa(rf_wa),
    .rf_we(rf_we),
    .rf_wd_sel(rf_wd_sel),
    .alu_src0_sel(alu_src0_sel),
    .alu_src1_sel(alu_src1_sel),
    .br_type(br_type)
);

MUX1 #(
    .WIDTH(32)
)mux0(
    .src0(rf_rd0),
    .src1(cur_pc),
    .sel(alu_src0_sel),
    .res(alu_src0)
);

MUX1 #(
    .WIDTH(32)
)mux1(
    .src0(imm),
    .src1(rf_rd1),
    .sel(alu_src1_sel),
    .res(alu_src1)
);

REGFILE regfile(
    .clk(clk),
    .rf_ra0(rf_ra0),
    .rf_ra1(rf_ra1),
    .dbg_reg_ra(debug_reg_ra),
    .rf_wa(rf_wa),
    .rf_we(rf_we),
    .rf_wd(rf_wd),
    .rf_rd0(rf_rd0),
    .rf_rd1(rf_rd1),
    .dbg_reg_rd(debug_reg_rd)
);

ALU alu(
    .alu_src0(alu_src0),
    .alu_src1(alu_src1),
    .alu_op(alu_op),
    .alu_res(alu_res)
);
endmodule