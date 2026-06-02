module axi_demux #(
    parameter int unsigned N_SLAVES   = 4,
    parameter int unsigned ADDR_WIDTH = 32,
    parameter int unsigned DATA_WIDTH = 64,
    parameter int unsigned ID_WIDTH   = 4,
    parameter int unsigned USER_WIDTH = 1
)(
    input  logic                     clk,
    input  logic                     rst_n,

    // -------------------------------------------------------
    // Input - from one master
    // -------------------------------------------------------

    // AW channel in
    input  logic [ID_WIDTH-1:0]      m_aw_id,
    input  logic [ADDR_WIDTH-1:0]    m_aw_addr,
    input  axi_pkg::len_t            m_aw_len,
    input  axi_pkg::size_t           m_aw_size,
    input  axi_pkg::burst_t          m_aw_burst,
    input  logic                     m_aw_valid,
    output logic                     m_aw_ready,

    // W channel in
    input  logic [DATA_WIDTH-1:0]    m_w_data,
    input  logic [(DATA_WIDTH/8)-1:0] m_w_strb,
    input  logic                     m_w_last,
    input  logic                     m_w_valid,
    output logic                     m_w_ready,

    // B channel in (response coming back to master)
    output logic [ID_WIDTH-1:0]      m_b_id,
    output axi_pkg::resp_t           m_b_resp,
    output logic                     m_b_valid,
    input  logic                     m_b_ready,

    // AR channel in
    input  logic [ID_WIDTH-1:0]      m_ar_id,
    input  logic [ADDR_WIDTH-1:0]    m_ar_addr,
    input  axi_pkg::len_t            m_ar_len,
    input  axi_pkg::size_t           m_ar_size,
    input  axi_pkg::burst_t          m_ar_burst,
    input  logic                     m_ar_valid,
    output logic                     m_ar_ready,

    // R channel in (read data coming back to master)
    output logic [ID_WIDTH-1:0]      m_r_id,
    output logic [DATA_WIDTH-1:0]    m_r_data,
    output axi_pkg::resp_t           m_r_resp,
    output logic                     m_r_last,
    output logic                     m_r_valid,
    input  logic                     m_r_ready,

    // -------------------------------------------------------
    // Output - to N slaves
    // -------------------------------------------------------

    // AW channel out
    output logic [N_SLAVES-1:0][ID_WIDTH-1:0]      s_aw_id,
    output logic [N_SLAVES-1:0][ADDR_WIDTH-1:0]    s_aw_addr,
    output axi_pkg::len_t        s_aw_len    [N_SLAVES],
    output axi_pkg::size_t       s_aw_size   [N_SLAVES],
    output axi_pkg::burst_t      s_aw_burst  [N_SLAVES],
    output logic [N_SLAVES-1:0]                    s_aw_valid,
    input  logic [N_SLAVES-1:0]                    s_aw_ready,

    // W channel out
    output logic [N_SLAVES-1:0][DATA_WIDTH-1:0]    s_w_data,
    output logic [N_SLAVES-1:0][(DATA_WIDTH/8)-1:0] s_w_strb,
    output logic [N_SLAVES-1:0]                    s_w_last,
    output logic [N_SLAVES-1:0]                    s_w_valid,
    input  logic [N_SLAVES-1:0]                    s_w_ready,

    // B channel out (response from slaves)
    input  logic [N_SLAVES-1:0][ID_WIDTH-1:0]      s_b_id,
    input  axi_pkg::resp_t       s_b_resp    [N_SLAVES],
    input  logic [N_SLAVES-1:0]                    s_b_valid,
    output logic [N_SLAVES-1:0]                    s_b_ready,

    // AR channel out
    output logic [N_SLAVES-1:0][ID_WIDTH-1:0]      s_ar_id,
    output logic [N_SLAVES-1:0][ADDR_WIDTH-1:0]    s_ar_addr,
    output axi_pkg::len_t        s_ar_len    [N_SLAVES],
    output axi_pkg::size_t       s_ar_size   [N_SLAVES],
    output axi_pkg::burst_t      s_ar_burst  [N_SLAVES],
    output logic [N_SLAVES-1:0]                    s_ar_valid,
    input  logic [N_SLAVES-1:0]                    s_ar_ready,

    // R channel out (read data from slaves)
    input  logic [N_SLAVES-1:0][ID_WIDTH-1:0]      s_r_id,
    input  logic [N_SLAVES-1:0][DATA_WIDTH-1:0]    s_r_data,
    input  axi_pkg::resp_t       s_r_resp    [N_SLAVES],
    input  logic [N_SLAVES-1:0]                    s_r_last,
    input  logic [N_SLAVES-1:0]                    s_r_valid,
    output logic [N_SLAVES-1:0]                    s_r_ready,

    // -------------------------------------------------------
    // Select signal - comes from address decoder
    // -------------------------------------------------------
    input  logic [$clog2(N_SLAVES)-1:0]            slave_select_i,
    input  logic                                   decode_error_i
);

    // -------------------------------------------------------
    // AW channel routing - forward to selected slave
    // -------------------------------------------------------
    always_comb begin
        // default: nothing goes anywhere
        s_aw_valid = '0;
        m_aw_ready = '0;

        if (!decode_error_i) begin
            // forward master AW signals to selected slave
            s_aw_id   [slave_select_i] = m_aw_id;
            s_aw_addr [slave_select_i] = m_aw_addr;
            s_aw_len  [slave_select_i] = m_aw_len;
            s_aw_size [slave_select_i] = m_aw_size;
            s_aw_burst[slave_select_i] = m_aw_burst;
            s_aw_valid[slave_select_i] = m_aw_valid;

            // ready comes back from that slave to the master
            m_aw_ready = s_aw_ready[slave_select_i];
        end
    end

    // -------------------------------------------------------
    // W channel routing - follows AW to same slave
    // -------------------------------------------------------
    always_comb begin
        s_w_valid = '0;
        m_w_ready = '0;

        if (!decode_error_i) begin
            s_w_data [slave_select_i] = m_w_data;
            s_w_strb [slave_select_i] = m_w_strb;
            s_w_last [slave_select_i] = m_w_last;
            s_w_valid[slave_select_i] = m_w_valid;
            m_w_ready                 = s_w_ready[slave_select_i];
        end
    end

    // -------------------------------------------------------
    // B channel routing - response comes back from slave
    // -------------------------------------------------------
    always_comb begin
        m_b_valid  = '0;
        m_b_id     = '0;
        m_b_resp   = axi_pkg::RESP_DECERR;
        s_b_ready  = '0;

        if (decode_error_i) begin
            // address didn't map anywhere - send error back to master
            m_b_valid = 1'b1;
            m_b_resp  = axi_pkg::RESP_DECERR;
            m_b_id    = '0;
        end else begin
            // forward response from selected slave back to master
            m_b_id               = s_b_id  [slave_select_i];
            m_b_resp             = s_b_resp [slave_select_i];
            m_b_valid            = s_b_valid[slave_select_i];
            s_b_ready[slave_select_i] = m_b_ready;
        end
    end

    // -------------------------------------------------------
    // AR channel routing - forward to selected slave
    // -------------------------------------------------------
    always_comb begin
        s_ar_valid = '0;
        m_ar_ready = '0;

        if (!decode_error_i) begin
            s_ar_id   [slave_select_i] = m_ar_id;
            s_ar_addr [slave_select_i] = m_ar_addr;
            s_ar_len  [slave_select_i] = m_ar_len;
            s_ar_size [slave_select_i] = m_ar_size;
            s_ar_burst[slave_select_i] = m_ar_burst;
            s_ar_valid[slave_select_i] = m_ar_valid;
            m_ar_ready                 = s_ar_ready[slave_select_i];
        end
    end

    // -------------------------------------------------------
    // R channel routing - read data comes back from slave
    // -------------------------------------------------------
    always_comb begin
        m_r_valid  = '0;
        m_r_id     = '0;
        m_r_data   = '0;
        m_r_resp   = axi_pkg::RESP_DECERR;
        m_r_last   = '0;
        s_r_ready  = '0;

        if (decode_error_i) begin
            m_r_valid = 1'b1;
            m_r_resp  = axi_pkg::RESP_DECERR;
            m_r_last  = 1'b1;
        end else begin
            m_r_id               = s_r_id  [slave_select_i];
            m_r_data             = s_r_data [slave_select_i];
            m_r_resp             = s_r_resp [slave_select_i];
            m_r_last             = s_r_last [slave_select_i];
            m_r_valid            = s_r_valid[slave_select_i];
            s_r_ready[slave_select_i] = m_r_ready;
        end
    end

endmodule