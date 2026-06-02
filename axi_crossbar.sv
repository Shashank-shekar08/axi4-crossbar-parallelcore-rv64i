module axi_crossbar #(
    parameter int unsigned N_MASTERS  = 2,
    parameter int unsigned N_SLAVES   = 4,
    parameter int unsigned ADDR_WIDTH = 32,
    parameter int unsigned DATA_WIDTH = 64,
    parameter int unsigned ID_WIDTH   = 4,
    parameter int unsigned USER_WIDTH = 1,
    parameter int unsigned FIFO_DEPTH = 4,

    parameter logic [N_SLAVES-1:0][ADDR_WIDTH-1:0] SLAVE_ADDR_START = '{
        32'h0000_C000,
        32'h0000_8000,
        32'h0000_4000,
        32'h0000_0000
    },
    parameter logic [N_SLAVES-1:0][ADDR_WIDTH-1:0] SLAVE_ADDR_END = '{
        32'h0000_FFFF,
        32'h0000_BFFF,
        32'h0000_7FFF,
        32'h0000_3FFF
    }
)(
    input logic clk,
    input logic rst_n,

    axi_if.slave  master_ports [N_MASTERS],
    axi_if.master slave_ports  [N_SLAVES]
);

    // -------------------------------------------------------
    // Internal flat signals after FIFO
    // -------------------------------------------------------

    // AW
    logic [N_MASTERS-1:0][ID_WIDTH-1:0]       m_aw_id;
    logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]     m_aw_addr;
    axi_pkg::len_t   m_aw_len   [N_MASTERS];
    axi_pkg::size_t  m_aw_size  [N_MASTERS];
    axi_pkg::burst_t m_aw_burst [N_MASTERS];
    logic [N_MASTERS-1:0]                      m_aw_lock;
    logic [N_MASTERS-1:0]                      m_aw_valid;
    logic [N_MASTERS-1:0]                      m_aw_ready;

    // W
    logic [N_MASTERS-1:0][DATA_WIDTH-1:0]     m_w_data;
    logic [N_MASTERS-1:0][(DATA_WIDTH/8)-1:0] m_w_strb;
    logic [N_MASTERS-1:0]                      m_w_last;
    logic [N_MASTERS-1:0]                      m_w_valid;
    logic [N_MASTERS-1:0]                      m_w_ready;

    // B
    logic [N_MASTERS-1:0][ID_WIDTH-1:0]       m_b_id;
    axi_pkg::resp_t  m_b_resp   [N_MASTERS];
    logic [N_MASTERS-1:0]                      m_b_valid;
    logic [N_MASTERS-1:0]                      m_b_ready;

    // AR
    logic [N_MASTERS-1:0][ID_WIDTH-1:0]       m_ar_id;
    logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]     m_ar_addr;
    axi_pkg::len_t   m_ar_len   [N_MASTERS];
    axi_pkg::size_t  m_ar_size  [N_MASTERS];
    axi_pkg::burst_t m_ar_burst [N_MASTERS];
    logic [N_MASTERS-1:0]                      m_ar_lock;
    logic [N_MASTERS-1:0]                      m_ar_valid;
    logic [N_MASTERS-1:0]                      m_ar_ready;

    // R
    logic [N_MASTERS-1:0][ID_WIDTH-1:0]       m_r_id;
    logic [N_MASTERS-1:0][DATA_WIDTH-1:0]     m_r_data;
    axi_pkg::resp_t  m_r_resp   [N_MASTERS];
    logic [N_MASTERS-1:0]                      m_r_last;
    logic [N_MASTERS-1:0]                      m_r_valid;
    logic [N_MASTERS-1:0]                      m_r_ready;

    // -------------------------------------------------------
    // Slave side flat signals
    // -------------------------------------------------------

    // AW
    logic [N_SLAVES-1:0][ID_WIDTH-1:0]        s_aw_id;
    logic [N_SLAVES-1:0][ADDR_WIDTH-1:0]      s_aw_addr;
    axi_pkg::len_t   s_aw_len   [N_SLAVES];
    axi_pkg::size_t  s_aw_size  [N_SLAVES];
    axi_pkg::burst_t s_aw_burst [N_SLAVES];
    logic [N_SLAVES-1:0]                       s_aw_lock;
    logic [N_SLAVES-1:0]                       s_aw_valid;
    logic [N_SLAVES-1:0]                       s_aw_ready;

    // W
    logic [N_SLAVES-1:0][DATA_WIDTH-1:0]      s_w_data;
    logic [N_SLAVES-1:0][(DATA_WIDTH/8)-1:0]  s_w_strb;
    logic [N_SLAVES-1:0]                       s_w_last;
    logic [N_SLAVES-1:0]                       s_w_valid;
    logic [N_SLAVES-1:0]                       s_w_ready;

    // B
    logic [N_SLAVES-1:0][ID_WIDTH-1:0]        s_b_id;
    axi_pkg::resp_t  s_b_resp   [N_SLAVES];
    logic [N_SLAVES-1:0]                       s_b_valid;
    logic [N_SLAVES-1:0]                       s_b_ready;

    // AR
    logic [N_SLAVES-1:0][ID_WIDTH-1:0]        s_ar_id;
    logic [N_SLAVES-1:0][ADDR_WIDTH-1:0]      s_ar_addr;
    axi_pkg::len_t   s_ar_len   [N_SLAVES];
    axi_pkg::size_t  s_ar_size  [N_SLAVES];
    axi_pkg::burst_t s_ar_burst [N_SLAVES];
    logic [N_SLAVES-1:0]                       s_ar_lock;
    logic [N_SLAVES-1:0]                       s_ar_valid;
    logic [N_SLAVES-1:0]                       s_ar_ready;

    // R
    logic [N_SLAVES-1:0][ID_WIDTH-1:0]        s_r_id;
    logic [N_SLAVES-1:0][DATA_WIDTH-1:0]      s_r_data;
    axi_pkg::resp_t  s_r_resp   [N_SLAVES];
    logic [N_SLAVES-1:0]                       s_r_last;
    logic [N_SLAVES-1:0]                       s_r_valid;
    logic [N_SLAVES-1:0]                       s_r_ready;

    // -------------------------------------------------------
    // Atomic signals - between mux and arbiter
    // -------------------------------------------------------
    logic [N_SLAVES-1:0]                         arb_atomic_lock;
    logic [N_SLAVES-1:0][$clog2(N_MASTERS)-1:0]  arb_atomic_master;

    // -------------------------------------------------------
    // Generate FIFOs - one per master port
    // -------------------------------------------------------
    generate
        for (genvar m = 0; m < N_MASTERS; m++) begin : gen_fifo
            axi_fifo #(
                .ADDR_WIDTH (ADDR_WIDTH),
                .DATA_WIDTH (DATA_WIDTH),
                .ID_WIDTH   (ID_WIDTH),
                .USER_WIDTH (USER_WIDTH),
                .DEPTH      (FIFO_DEPTH)
            ) i_fifo (
                .clk        (clk),
                .rst_n      (rst_n),

                .s_aw_id    (master_ports[m].aw_id),
                .s_aw_addr  (master_ports[m].aw_addr),
                .s_aw_len   (master_ports[m].aw_len),
                .s_aw_size  (master_ports[m].aw_size),
                .s_aw_burst (master_ports[m].aw_burst),
                .s_aw_valid (master_ports[m].aw_valid),
                .s_aw_ready (master_ports[m].aw_ready),

                .s_w_data   (master_ports[m].w_data),
                .s_w_strb   (master_ports[m].w_strb),
                .s_w_last   (master_ports[m].w_last),
                .s_w_valid  (master_ports[m].w_valid),
                .s_w_ready  (master_ports[m].w_ready),

                .s_b_id     (master_ports[m].b_id),
                .s_b_resp   (master_ports[m].b_resp),
                .s_b_valid  (master_ports[m].b_valid),
                .s_b_ready  (master_ports[m].b_ready),

                .s_ar_id    (master_ports[m].ar_id),
                .s_ar_addr  (master_ports[m].ar_addr),
                .s_ar_len   (master_ports[m].ar_len),
                .s_ar_size  (master_ports[m].ar_size),
                .s_ar_burst (master_ports[m].ar_burst),
                .s_ar_valid (master_ports[m].ar_valid),
                .s_ar_ready (master_ports[m].ar_ready),

                .s_r_id     (master_ports[m].r_id),
                .s_r_data   (master_ports[m].r_data),
                .s_r_resp   (master_ports[m].r_resp),
                .s_r_last   (master_ports[m].r_last),
                .s_r_valid  (master_ports[m].r_valid),
                .s_r_ready  (master_ports[m].r_ready),

                .m_aw_id    (m_aw_id   [m]),
                .m_aw_addr  (m_aw_addr  [m]),
                .m_aw_len   (m_aw_len   [m]),
                .m_aw_size  (m_aw_size  [m]),
                .m_aw_burst (m_aw_burst [m]),
                .m_aw_valid (m_aw_valid [m]),
                .m_aw_ready (m_aw_ready [m]),

                .m_w_data   (m_w_data  [m]),
                .m_w_strb   (m_w_strb  [m]),
                .m_w_last   (m_w_last  [m]),
                .m_w_valid  (m_w_valid [m]),
                .m_w_ready  (m_w_ready [m]),

                .m_b_id     (m_b_id   [m]),
                .m_b_resp   (m_b_resp  [m]),
                .m_b_valid  (m_b_valid [m]),
                .m_b_ready  (m_b_ready [m]),

                .m_ar_id    (m_ar_id   [m]),
                .m_ar_addr  (m_ar_addr  [m]),
                .m_ar_len   (m_ar_len   [m]),
                .m_ar_size  (m_ar_size  [m]),
                .m_ar_burst (m_ar_burst [m]),
                .m_ar_valid (m_ar_valid [m]),
                .m_ar_ready (m_ar_ready [m]),

                .m_r_id     (m_r_id   [m]),
                .m_r_data   (m_r_data  [m]),
                .m_r_resp   (m_r_resp  [m]),
                .m_r_last   (m_r_last  [m]),
                .m_r_valid  (m_r_valid [m]),
                .m_r_ready  (m_r_ready [m])
            );

            // connect lock signal from interface to flat signal
            // lock bypasses FIFO - it is a control signal not data
            assign m_aw_lock[m] = master_ports[m].aw_lock;
            assign m_ar_lock[m] = master_ports[m].ar_lock;
        end
    endgenerate

    // -------------------------------------------------------
    // Connect slave interface ports to flat signals
    // -------------------------------------------------------
    generate
        for (genvar s = 0; s < N_SLAVES; s++) begin : gen_slave_connect
            assign slave_ports[s].aw_id    = s_aw_id   [s];
            assign slave_ports[s].aw_addr  = s_aw_addr  [s];
            assign slave_ports[s].aw_len   = s_aw_len   [s];
            assign slave_ports[s].aw_size  = s_aw_size  [s];
            assign slave_ports[s].aw_burst = s_aw_burst [s];
            assign slave_ports[s].aw_lock  = s_aw_lock  [s];
            assign slave_ports[s].aw_valid = s_aw_valid [s];
            assign s_aw_ready[s]           = slave_ports[s].aw_ready;

            assign slave_ports[s].aw_cache  = '0;
            assign slave_ports[s].aw_prot   = '0;
            assign slave_ports[s].aw_qos    = '0;
            assign slave_ports[s].aw_region = '0;
            assign slave_ports[s].aw_atop   = '0;
            assign slave_ports[s].aw_user   = '0;

            assign slave_ports[s].w_data    = s_w_data  [s];
            assign slave_ports[s].w_strb    = s_w_strb  [s];
            assign slave_ports[s].w_last    = s_w_last  [s];
            assign slave_ports[s].w_valid   = s_w_valid [s];
            assign s_w_ready[s]             = slave_ports[s].w_ready;
            assign slave_ports[s].w_user    = '0;

            assign s_b_id   [s]             = slave_ports[s].b_id;
            assign s_b_resp [s]             = slave_ports[s].b_resp;
            assign s_b_valid[s]             = slave_ports[s].b_valid;
            assign slave_ports[s].b_ready   = s_b_ready [s];

            assign slave_ports[s].ar_id     = s_ar_id   [s];
            assign slave_ports[s].ar_addr   = s_ar_addr  [s];
            assign slave_ports[s].ar_len    = s_ar_len   [s];
            assign slave_ports[s].ar_size   = s_ar_size  [s];
            assign slave_ports[s].ar_burst  = s_ar_burst [s];
            assign slave_ports[s].ar_lock   = s_ar_lock  [s];
            assign slave_ports[s].ar_valid  = s_ar_valid [s];
            assign s_ar_ready[s]            = slave_ports[s].ar_ready;

            assign slave_ports[s].ar_cache  = '0;
            assign slave_ports[s].ar_prot   = '0;
            assign slave_ports[s].ar_qos    = '0;
            assign slave_ports[s].ar_region = '0;
            assign slave_ports[s].ar_user   = '0;

            assign s_r_id   [s]             = slave_ports[s].r_id;
            assign s_r_data [s]             = slave_ports[s].r_data;
            assign s_r_resp [s]             = slave_ports[s].r_resp;
            assign s_r_last [s]             = slave_ports[s].r_last;
            assign s_r_valid[s]             = slave_ports[s].r_valid;
            assign slave_ports[s].r_ready   = s_r_ready [s];
        end
    endgenerate

    // -------------------------------------------------------
    // Internal crossbar matrix wires
    // -------------------------------------------------------
    logic [N_MASTERS-1:0][N_SLAVES-1:0][ID_WIDTH-1:0]       xbar_aw_id;
    logic [N_MASTERS-1:0][N_SLAVES-1:0][ADDR_WIDTH-1:0]     xbar_aw_addr;
    axi_pkg::len_t    xbar_aw_len   [N_MASTERS][N_SLAVES];
    axi_pkg::size_t   xbar_aw_size  [N_MASTERS][N_SLAVES];
    axi_pkg::burst_t  xbar_aw_burst [N_MASTERS][N_SLAVES];
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_aw_lock;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_aw_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_aw_ready;

    logic [N_MASTERS-1:0][N_SLAVES-1:0][DATA_WIDTH-1:0]     xbar_w_data;
    logic [N_MASTERS-1:0][N_SLAVES-1:0][(DATA_WIDTH/8)-1:0] xbar_w_strb;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_w_last;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_w_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_w_ready;

    logic [N_MASTERS-1:0][N_SLAVES-1:0][ID_WIDTH-1:0]       xbar_b_id;
    axi_pkg::resp_t   xbar_b_resp   [N_MASTERS][N_SLAVES];
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_b_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_b_ready;

    logic [N_MASTERS-1:0][N_SLAVES-1:0][ID_WIDTH-1:0]       xbar_ar_id;
    logic [N_MASTERS-1:0][N_SLAVES-1:0][ADDR_WIDTH-1:0]     xbar_ar_addr;
    axi_pkg::len_t    xbar_ar_len   [N_MASTERS][N_SLAVES];
    axi_pkg::size_t   xbar_ar_size  [N_MASTERS][N_SLAVES];
    axi_pkg::burst_t  xbar_ar_burst [N_MASTERS][N_SLAVES];
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_ar_lock;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_ar_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_ar_ready;

    logic [N_MASTERS-1:0][N_SLAVES-1:0][ID_WIDTH-1:0]       xbar_r_id;
    logic [N_MASTERS-1:0][N_SLAVES-1:0][DATA_WIDTH-1:0]     xbar_r_data;
    axi_pkg::resp_t   xbar_r_resp   [N_MASTERS][N_SLAVES];
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_r_last;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_r_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_r_ready;

    // -------------------------------------------------------
    // Arbiter signals
    // -------------------------------------------------------
    logic [N_SLAVES-1:0][N_MASTERS-1:0]  arb_req;
    logic [N_SLAVES-1:0][N_MASTERS-1:0]  arb_grant;
    logic [N_SLAVES-1:0]                 arb_done;

    // -------------------------------------------------------
    // Address decoder outputs
    // -------------------------------------------------------
    logic [N_MASTERS-1:0][$clog2(N_SLAVES)-1:0]  master_slave_sel;
    logic [N_MASTERS-1:0]                         master_decode_err;

    // -------------------------------------------------------
    // Generate address decoders
    // -------------------------------------------------------
    generate
        for (genvar m = 0; m < N_MASTERS; m++) begin : gen_addr_dec
            axi_addr_decoder #(
                .N_SLAVES   (N_SLAVES),
                .ADDR_WIDTH (ADDR_WIDTH)
            ) i_addr_dec (
                .addr_i         (m_aw_addr[m]),
                .start_addr_i   (SLAVE_ADDR_START),
                .end_addr_i     (SLAVE_ADDR_END),
                .slave_sel_o    (),
                .decode_error_o (master_decode_err[m])
            );

            always_comb begin
                master_slave_sel[m] = '0;
                for (int s = 0; s < N_SLAVES; s++) begin
                    if (m_aw_addr[m] >= SLAVE_ADDR_START[s] &&
                        m_aw_addr[m] <= SLAVE_ADDR_END[s]) begin
                        master_slave_sel[m] = s[$clog2(N_SLAVES)-1:0];
                    end
                end
            end
        end
    endgenerate

    // -------------------------------------------------------
    // Generate demuxes
    // -------------------------------------------------------
    generate
        for (genvar m = 0; m < N_MASTERS; m++) begin : gen_demux
            axi_demux #(
                .N_SLAVES   (N_SLAVES),
                .ADDR_WIDTH (ADDR_WIDTH),
                .DATA_WIDTH (DATA_WIDTH),
                .ID_WIDTH   (ID_WIDTH),
                .USER_WIDTH (USER_WIDTH)
            ) i_demux (
                .clk             (clk),
                .rst_n           (rst_n),

                .m_aw_id         (m_aw_id   [m]),
                .m_aw_addr       (m_aw_addr  [m]),
                .m_aw_len        (m_aw_len   [m]),
                .m_aw_size       (m_aw_size  [m]),
                .m_aw_burst      (m_aw_burst [m]),
                .m_aw_valid      (m_aw_valid [m]),
                .m_aw_ready      (m_aw_ready [m]),

                .m_w_data        (m_w_data  [m]),
                .m_w_strb        (m_w_strb  [m]),
                .m_w_last        (m_w_last  [m]),
                .m_w_valid       (m_w_valid [m]),
                .m_w_ready       (m_w_ready [m]),

                .m_b_id          (m_b_id   [m]),
                .m_b_resp        (m_b_resp  [m]),
                .m_b_valid       (m_b_valid [m]),
                .m_b_ready       (m_b_ready [m]),

                .m_ar_id         (m_ar_id   [m]),
                .m_ar_addr       (m_ar_addr  [m]),
                .m_ar_len        (m_ar_len   [m]),
                .m_ar_size       (m_ar_size  [m]),
                .m_ar_burst      (m_ar_burst [m]),
                .m_ar_valid      (m_ar_valid [m]),
                .m_ar_ready      (m_ar_ready [m]),

                .m_r_id          (m_r_id   [m]),
                .m_r_data        (m_r_data  [m]),
                .m_r_resp        (m_r_resp  [m]),
                .m_r_last        (m_r_last  [m]),
                .m_r_valid       (m_r_valid [m]),
                .m_r_ready       (m_r_ready [m]),

                .s_aw_id         (xbar_aw_id   [m]),
                .s_aw_addr       (xbar_aw_addr  [m]),
                .s_aw_len        (xbar_aw_len   [m]),
                .s_aw_size       (xbar_aw_size  [m]),
                .s_aw_burst      (xbar_aw_burst [m]),
                .s_aw_valid      (xbar_aw_valid [m]),
                .s_aw_ready      (xbar_aw_ready [m]),

                .s_w_data        (xbar_w_data  [m]),
                .s_w_strb        (xbar_w_strb  [m]),
                .s_w_last        (xbar_w_last  [m]),
                .s_w_valid       (xbar_w_valid [m]),
                .s_w_ready       (xbar_w_ready [m]),

                .s_b_id          (xbar_b_id   [m]),
                .s_b_resp        (xbar_b_resp  [m]),
                .s_b_valid       (xbar_b_valid [m]),
                .s_b_ready       (xbar_b_ready [m]),

                .s_ar_id         (xbar_ar_id   [m]),
                .s_ar_addr       (xbar_ar_addr  [m]),
                .s_ar_len        (xbar_ar_len   [m]),
                .s_ar_size       (xbar_ar_size  [m]),
                .s_ar_burst      (xbar_ar_burst [m]),
                .s_ar_valid      (xbar_ar_valid [m]),
                .s_ar_ready      (xbar_ar_ready [m]),

                .s_r_id          (xbar_r_id   [m]),
                .s_r_data        (xbar_r_data  [m]),
                .s_r_resp        (xbar_r_resp  [m]),
                .s_r_last        (xbar_r_last  [m]),
                .s_r_valid       (xbar_r_valid [m]),
                .s_r_ready       (xbar_r_ready [m]),

                .slave_select_i  (master_slave_sel [m]),
                .decode_error_i  (master_decode_err[m])
            );
        end
    endgenerate

    // -------------------------------------------------------
    // Arbiter request wiring
    // -------------------------------------------------------
    always_comb begin
        arb_req = '0;
        for (int m = 0; m < N_MASTERS; m++) begin
            for (int s = 0; s < N_SLAVES; s++) begin
                arb_req[s][m] = xbar_aw_valid[m][s] | xbar_ar_valid[m][s];
            end
        end
    end

    // -------------------------------------------------------
    // Generate arbiters - now with atomic ports
    // -------------------------------------------------------
    generate
        for (genvar s = 0; s < N_SLAVES; s++) begin : gen_arb
            axi_arbiter #(
                .N_MASTERS (N_MASTERS)
            ) i_arb (
                .clk                (clk),
                .rst_n              (rst_n),
                .req_i              (arb_req          [s]),
                .grant_o            (arb_grant        [s]),
                .transaction_done_i (arb_done         [s]),
                .atomic_lock_i      (arb_atomic_lock  [s]),
                .atomic_master_i    (arb_atomic_master[s])
            );
        end
    endgenerate

    // -------------------------------------------------------
    // Generate muxes - now with atomic and lock ports
    // -------------------------------------------------------
    generate
        for (genvar s = 0; s < N_SLAVES; s++) begin : gen_mux

            logic [N_MASTERS-1:0][ID_WIDTH-1:0]       mux_aw_id;
            logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]     mux_aw_addr;
            axi_pkg::len_t    mux_aw_len   [N_MASTERS];
            axi_pkg::size_t   mux_aw_size  [N_MASTERS];
            axi_pkg::burst_t  mux_aw_burst [N_MASTERS];
            logic [N_MASTERS-1:0]                      mux_aw_lock;
            logic [N_MASTERS-1:0]                      mux_aw_valid;
            logic [N_MASTERS-1:0]                      mux_aw_ready;

            logic [N_MASTERS-1:0][DATA_WIDTH-1:0]     mux_w_data;
            logic [N_MASTERS-1:0][(DATA_WIDTH/8)-1:0] mux_w_strb;
            logic [N_MASTERS-1:0]                      mux_w_last;
            logic [N_MASTERS-1:0]                      mux_w_valid;
            logic [N_MASTERS-1:0]                      mux_w_ready;

            logic [N_MASTERS-1:0][ID_WIDTH-1:0]       mux_b_id;
            axi_pkg::resp_t   mux_b_resp   [N_MASTERS];
            logic [N_MASTERS-1:0]                      mux_b_valid;
            logic [N_MASTERS-1:0]                      mux_b_ready;

            logic [N_MASTERS-1:0][ID_WIDTH-1:0]       mux_ar_id;
            logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]     mux_ar_addr;
            axi_pkg::len_t    mux_ar_len   [N_MASTERS];
            axi_pkg::size_t   mux_ar_size  [N_MASTERS];
            axi_pkg::burst_t  mux_ar_burst [N_MASTERS];
            logic [N_MASTERS-1:0]                      mux_ar_lock;
            logic [N_MASTERS-1:0]                      mux_ar_valid;
            logic [N_MASTERS-1:0]                      mux_ar_ready;

            logic [N_MASTERS-1:0][ID_WIDTH-1:0]       mux_r_id;
            logic [N_MASTERS-1:0][DATA_WIDTH-1:0]     mux_r_data;
            axi_pkg::resp_t   mux_r_resp   [N_MASTERS];
            logic [N_MASTERS-1:0]                      mux_r_last;
            logic [N_MASTERS-1:0]                      mux_r_valid;
            logic [N_MASTERS-1:0]                      mux_r_ready;

            always_comb begin
                for (int m = 0; m < N_MASTERS; m++) begin
                    mux_aw_id   [m] = xbar_aw_id   [m][s];
                    mux_aw_addr [m] = xbar_aw_addr  [m][s];
                    mux_aw_len  [m] = xbar_aw_len   [m][s];
                    mux_aw_size [m] = xbar_aw_size  [m][s];
                    mux_aw_burst[m] = xbar_aw_burst [m][s];
                    mux_aw_lock [m] = m_aw_lock     [m];
                    mux_aw_valid[m] = xbar_aw_valid [m][s];
                    xbar_aw_ready[m][s] = mux_aw_ready[m];

                    mux_w_data  [m] = xbar_w_data  [m][s];
                    mux_w_strb  [m] = xbar_w_strb  [m][s];
                    mux_w_last  [m] = xbar_w_last  [m][s];
                    mux_w_valid [m] = xbar_w_valid [m][s];
                    xbar_w_ready[m][s] = mux_w_ready[m];

                    xbar_b_id   [m][s] = mux_b_id   [m];
                    xbar_b_resp [m][s] = mux_b_resp  [m];
                    xbar_b_valid[m][s] = mux_b_valid [m];
                    mux_b_ready [m]    = xbar_b_ready[m][s];

                    mux_ar_id   [m] = xbar_ar_id   [m][s];
                    mux_ar_addr [m] = xbar_ar_addr  [m][s];
                    mux_ar_len  [m] = xbar_ar_len   [m][s];
                    mux_ar_size [m] = xbar_ar_size  [m][s];
                    mux_ar_burst[m] = xbar_ar_burst [m][s];
                    mux_ar_lock [m] = m_ar_lock     [m];
                    mux_ar_valid[m] = xbar_ar_valid [m][s];
                    xbar_ar_ready[m][s] = mux_ar_ready[m];

                    xbar_r_id   [m][s] = mux_r_id   [m];
                    xbar_r_data [m][s] = mux_r_data  [m];
                    xbar_r_resp [m][s] = mux_r_resp  [m];
                    xbar_r_last [m][s] = mux_r_last  [m];
                    xbar_r_valid[m][s] = mux_r_valid [m];
                    mux_r_ready [m]    = xbar_r_ready[m][s];
                end
            end

            axi_mux #(
                .N_MASTERS  (N_MASTERS),
                .ADDR_WIDTH (ADDR_WIDTH),
                .DATA_WIDTH (DATA_WIDTH),
                .ID_WIDTH   (ID_WIDTH),
                .USER_WIDTH (USER_WIDTH)
            ) i_mux (
                .clk                (clk),
                .rst_n              (rst_n),

                .m_aw_id            (mux_aw_id),
                .m_aw_addr          (mux_aw_addr),
                .m_aw_len           (mux_aw_len),
                .m_aw_size          (mux_aw_size),
                .m_aw_burst         (mux_aw_burst),
                .m_aw_lock          (mux_aw_lock),
                .m_aw_valid         (mux_aw_valid),
                .m_aw_ready         (mux_aw_ready),

                .m_w_data           (mux_w_data),
                .m_w_strb           (mux_w_strb),
                .m_w_last           (mux_w_last),
                .m_w_valid          (mux_w_valid),
                .m_w_ready          (mux_w_ready),

                .m_b_id             (mux_b_id),
                .m_b_resp           (mux_b_resp),
                .m_b_valid          (mux_b_valid),
                .m_b_ready          (mux_b_ready),

                .m_ar_id            (mux_ar_id),
                .m_ar_addr          (mux_ar_addr),
                .m_ar_len           (mux_ar_len),
                .m_ar_size          (mux_ar_size),
                .m_ar_burst         (mux_ar_burst),
                .m_ar_lock          (mux_ar_lock),
                .m_ar_valid         (mux_ar_valid),
                .m_ar_ready         (mux_ar_ready),

                .m_r_id             (mux_r_id),
                .m_r_data           (mux_r_data),
                .m_r_resp           (mux_r_resp),
                .m_r_last           (mux_r_last),
                .m_r_valid          (mux_r_valid),
                .m_r_ready          (mux_r_ready),

                .s_aw_id            (s_aw_id   [s]),
                .s_aw_addr          (s_aw_addr  [s]),
                .s_aw_len           (s_aw_len   [s]),
                .s_aw_size          (s_aw_size  [s]),
                .s_aw_burst         (s_aw_burst [s]),
                .s_aw_lock          (s_aw_lock  [s]),
                .s_aw_valid         (s_aw_valid [s]),
                .s_aw_ready         (s_aw_ready [s]),

                .s_w_data           (s_w_data  [s]),
                .s_w_strb           (s_w_strb  [s]),
                .s_w_last           (s_w_last  [s]),
                .s_w_valid          (s_w_valid [s]),
                .s_w_ready          (s_w_ready [s]),

                .s_b_id             (s_b_id   [s]),
                .s_b_resp           (s_b_resp  [s]),
                .s_b_valid          (s_b_valid [s]),
                .s_b_ready          (s_b_ready [s]),

                .s_ar_id            (s_ar_id   [s]),
                .s_ar_addr          (s_ar_addr  [s]),
                .s_ar_len           (s_ar_len   [s]),
                .s_ar_size          (s_ar_size  [s]),
                .s_ar_burst         (s_ar_burst [s]),
                .s_ar_lock          (s_ar_lock  [s]),
                .s_ar_valid         (s_ar_valid [s]),
                .s_ar_ready         (s_ar_ready [s]),

                .s_r_id             (s_r_id   [s]),
                .s_r_data           (s_r_data  [s]),
                .s_r_resp           (s_r_resp  [s]),
                .s_r_last           (s_r_last  [s]),
                .s_r_valid          (s_r_valid [s]),
                .s_r_ready          (s_r_ready [s]),

                .grant_i            (arb_grant        [s]),
                .transaction_done_o (arb_done         [s]),
                .atomic_lock_o      (arb_atomic_lock  [s]),
                .atomic_master_o    (arb_atomic_master[s])
            );
        end
    endgenerate

endmodule