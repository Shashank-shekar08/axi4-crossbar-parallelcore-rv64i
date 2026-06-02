module axi_fifo #(
    parameter int unsigned ADDR_WIDTH = 32,
    parameter int unsigned DATA_WIDTH = 64,
    parameter int unsigned ID_WIDTH   = 4,
    parameter int unsigned USER_WIDTH = 1,
    parameter int unsigned DEPTH      = 4
)(
    input  logic clk,
    input  logic rst_n,

    // -------------------------------------------------------
    // Slave side - master connects here
    // -------------------------------------------------------

    // AW in
    input  logic [ID_WIDTH-1:0]       s_aw_id,
    input  logic [ADDR_WIDTH-1:0]     s_aw_addr,
    input  axi_pkg::len_t             s_aw_len,
    input  axi_pkg::size_t            s_aw_size,
    input  axi_pkg::burst_t           s_aw_burst,
    input  logic                      s_aw_valid,
    output logic                      s_aw_ready,

    // W in
    input  logic [DATA_WIDTH-1:0]     s_w_data,
    input  logic [(DATA_WIDTH/8)-1:0] s_w_strb,
    input  logic                      s_w_last,
    input  logic                      s_w_valid,
    output logic                      s_w_ready,

    // B out
    output logic [ID_WIDTH-1:0]       s_b_id,
    output axi_pkg::resp_t            s_b_resp,
    output logic                      s_b_valid,
    input  logic                      s_b_ready,

    // AR in
    input  logic [ID_WIDTH-1:0]       s_ar_id,
    input  logic [ADDR_WIDTH-1:0]     s_ar_addr,
    input  axi_pkg::len_t             s_ar_len,
    input  axi_pkg::size_t            s_ar_size,
    input  axi_pkg::burst_t           s_ar_burst,
    input  logic                      s_ar_valid,
    output logic                      s_ar_ready,

    // R out
    output logic [ID_WIDTH-1:0]       s_r_id,
    output logic [DATA_WIDTH-1:0]     s_r_data,
    output axi_pkg::resp_t            s_r_resp,
    output logic                      s_r_last,
    output logic                      s_r_valid,
    input  logic                      s_r_ready,

    // -------------------------------------------------------
    // Master side - crossbar connects here
    // -------------------------------------------------------

    // AW out
    output logic [ID_WIDTH-1:0]       m_aw_id,
    output logic [ADDR_WIDTH-1:0]     m_aw_addr,
    output axi_pkg::len_t             m_aw_len,
    output axi_pkg::size_t            m_aw_size,
    output axi_pkg::burst_t           m_aw_burst,
    output logic                      m_aw_valid,
    input  logic                      m_aw_ready,

    // W out
    output logic [DATA_WIDTH-1:0]     m_w_data,
    output logic [(DATA_WIDTH/8)-1:0] m_w_strb,
    output logic                      m_w_last,
    output logic                      m_w_valid,
    input  logic                      m_w_ready,

    // B in
    input  logic [ID_WIDTH-1:0]       m_b_id,
    input  axi_pkg::resp_t            m_b_resp,
    input  logic                      m_b_valid,
    output logic                      m_b_ready,

    // AR out
    output logic [ID_WIDTH-1:0]       m_ar_id,
    output logic [ADDR_WIDTH-1:0]     m_ar_addr,
    output axi_pkg::len_t             m_ar_len,
    output axi_pkg::size_t            m_ar_size,
    output axi_pkg::burst_t           m_ar_burst,
    output logic                      m_ar_valid,
    input  logic                      m_ar_ready,

    // R in
    input  logic [ID_WIDTH-1:0]       m_r_id,
    input  logic [DATA_WIDTH-1:0]     m_r_data,
    input  axi_pkg::resp_t            m_r_resp,
    input  logic                      m_r_last,
    input  logic                      m_r_valid,
    output logic                      m_r_ready
);

    // -------------------------------------------------------
    // AW channel FIFO
    // packs all AW signals into one wide word
    // -------------------------------------------------------
    localparam int unsigned AW_WIDTH = ID_WIDTH + ADDR_WIDTH + 8 + 3 + 2;
    // ID + ADDR + LEN(8) + SIZE(3) + BURST(2)

    logic [AW_WIDTH-1:0] aw_fifo_in, aw_fifo_out;
    logic                aw_fifo_full, aw_fifo_empty;
    logic                aw_fifo_wr, aw_fifo_rd;

    // pack
    assign aw_fifo_in = {m_aw_id, m_aw_addr,
                         s_aw_len, s_aw_size, s_aw_burst};

    // actually use slave side inputs for packing
    assign aw_fifo_in = {s_aw_id, s_aw_addr,
                         s_aw_len, s_aw_size, s_aw_burst};

    // unpack
    assign {m_aw_id, m_aw_addr,
            m_aw_len, m_aw_size, m_aw_burst} = aw_fifo_out;

    // handshake
    assign aw_fifo_wr  = s_aw_valid && !aw_fifo_full;
    assign aw_fifo_rd  = m_aw_ready && !aw_fifo_empty;
    assign s_aw_ready  = !aw_fifo_full;
    assign m_aw_valid  = !aw_fifo_empty;

    fifo #(
        .DATA_WIDTH (AW_WIDTH),
        .DEPTH      (DEPTH)
    ) i_aw_fifo (
        .clk     (clk),
        .rst_n   (rst_n),
        .wr_en   (aw_fifo_wr),
        .wr_data (aw_fifo_in),
        .full    (aw_fifo_full),
        .rd_en   (aw_fifo_rd),
        .rd_data (aw_fifo_out),
        .empty   (aw_fifo_empty)
    );

    // -------------------------------------------------------
    // W channel FIFO
    // -------------------------------------------------------
    localparam int unsigned W_WIDTH = DATA_WIDTH + (DATA_WIDTH/8) + 1;
    // DATA + STRB + LAST

    logic [W_WIDTH-1:0] w_fifo_in, w_fifo_out;
    logic               w_fifo_full, w_fifo_empty;
    logic               w_fifo_wr, w_fifo_rd;

    assign w_fifo_in  = {s_w_data, s_w_strb, s_w_last};
    assign {m_w_data, m_w_strb, m_w_last} = w_fifo_out;

    assign w_fifo_wr  = s_w_valid && !w_fifo_full;
    assign w_fifo_rd  = m_w_ready && !w_fifo_empty;
    assign s_w_ready  = !w_fifo_full;
    assign m_w_valid  = !w_fifo_empty;

    fifo #(
        .DATA_WIDTH (W_WIDTH),
        .DEPTH      (DEPTH)
    ) i_w_fifo (
        .clk     (clk),
        .rst_n   (rst_n),
        .wr_en   (w_fifo_wr),
        .wr_data (w_fifo_in),
        .full    (w_fifo_full),
        .rd_en   (w_fifo_rd),
        .rd_data (w_fifo_out),
        .empty   (w_fifo_empty)
    );

    // -------------------------------------------------------
    // B channel FIFO
    // response goes from crossbar back to master
    // so direction is reversed
    // -------------------------------------------------------
    localparam int unsigned B_WIDTH = ID_WIDTH + 2;
    // ID + RESP

    logic [B_WIDTH-1:0] b_fifo_in, b_fifo_out;
    logic               b_fifo_full, b_fifo_empty;
    logic               b_fifo_wr, b_fifo_rd;

    assign b_fifo_in  = {m_b_id, m_b_resp};
    assign {s_b_id, s_b_resp} = b_fifo_out;

    assign b_fifo_wr  = m_b_valid && !b_fifo_full;
    assign b_fifo_rd  = s_b_ready && !b_fifo_empty;
    assign m_b_ready  = !b_fifo_full;
    assign s_b_valid  = !b_fifo_empty;

    fifo #(
        .DATA_WIDTH (B_WIDTH),
        .DEPTH      (DEPTH)
    ) i_b_fifo (
        .clk     (clk),
        .rst_n   (rst_n),
        .wr_en   (b_fifo_wr),
        .wr_data (b_fifo_in),
        .full    (b_fifo_full),
        .rd_en   (b_fifo_rd),
        .rd_data (b_fifo_out),
        .empty   (b_fifo_empty)
    );

    // -------------------------------------------------------
    // AR channel FIFO
    // -------------------------------------------------------
    localparam int unsigned AR_WIDTH = ID_WIDTH + ADDR_WIDTH + 8 + 3 + 2;

    logic [AR_WIDTH-1:0] ar_fifo_in, ar_fifo_out;
    logic                ar_fifo_full, ar_fifo_empty;
    logic                ar_fifo_wr, ar_fifo_rd;

    assign ar_fifo_in = {s_ar_id, s_ar_addr,
                         s_ar_len, s_ar_size, s_ar_burst};
    assign {m_ar_id, m_ar_addr,
            m_ar_len, m_ar_size, m_ar_burst} = ar_fifo_out;

    assign ar_fifo_wr  = s_ar_valid && !ar_fifo_full;
    assign ar_fifo_rd  = m_ar_ready && !ar_fifo_empty;
    assign s_ar_ready  = !ar_fifo_full;
    assign m_ar_valid  = !ar_fifo_empty;

    fifo #(
        .DATA_WIDTH (AR_WIDTH),
        .DEPTH      (DEPTH)
    ) i_ar_fifo (
        .clk     (clk),
        .rst_n   (rst_n),
        .wr_en   (ar_fifo_wr),
        .wr_data (ar_fifo_in),
        .full    (ar_fifo_full),
        .rd_en   (ar_fifo_rd),
        .rd_data (ar_fifo_out),
        .empty   (ar_fifo_empty)
    );

    // -------------------------------------------------------
    // R channel FIFO
    // read data goes from crossbar back to master
    // -------------------------------------------------------
    localparam int unsigned R_WIDTH = ID_WIDTH + DATA_WIDTH + 2 + 1;
    // ID + DATA + RESP + LAST

    logic [R_WIDTH-1:0] r_fifo_in, r_fifo_out;
    logic               r_fifo_full, r_fifo_empty;
    logic               r_fifo_wr, r_fifo_rd;

    assign r_fifo_in  = {m_r_id, m_r_data, m_r_resp, m_r_last};
    assign {s_r_id, s_r_data, s_r_resp, s_r_last} = r_fifo_out;

    assign r_fifo_wr  = m_r_valid && !r_fifo_full;
    assign r_fifo_rd  = s_r_ready && !r_fifo_empty;
    assign m_r_ready  = !r_fifo_full;
    assign s_r_valid  = !r_fifo_empty;

    fifo #(
        .DATA_WIDTH (R_WIDTH),
        .DEPTH      (DEPTH)
    ) i_r_fifo (
        .clk     (clk),
        .rst_n   (rst_n),
        .wr_en   (r_fifo_wr),
        .wr_data (r_fifo_in),
        .full    (r_fifo_full),
        .rd_en   (r_fifo_rd),
        .rd_data (r_fifo_out),
        .empty   (r_fifo_empty)
    );

endmodule