`include "axi_pkg.sv"

interface axi_if #(
    parameter int unsigned ADDR_WIDTH = 32,
    parameter int unsigned DATA_WIDTH = 64,
    parameter int unsigned ID_WIDTH   = 4,
    parameter int unsigned USER_WIDTH = 1
)(
    input logic clk,
    input logic rst_n
);

    // derived parameter - 1 strobe bit per byte of data
    localparam int unsigned STRB_WIDTH = DATA_WIDTH / 8;

    // -------------------------------------------------------
    // AW - Write Address Channel
    // -------------------------------------------------------
    logic [ID_WIDTH-1:0]            aw_id;
    logic [ADDR_WIDTH-1:0]          aw_addr;
    axi_pkg::len_t                  aw_len;
    axi_pkg::size_t                 aw_size;
    axi_pkg::burst_t                aw_burst;
    logic                           aw_lock;
    axi_pkg::cache_t                aw_cache;
    axi_pkg::prot_t                 aw_prot;
    axi_pkg::qos_t                  aw_qos;
    axi_pkg::region_t               aw_region;
    axi_pkg::atop_t                 aw_atop;
    logic [USER_WIDTH-1:0]          aw_user;
    logic                           aw_valid;
    logic                           aw_ready;

    // -------------------------------------------------------
    // W - Write Data Channel
    // -------------------------------------------------------
    logic [DATA_WIDTH-1:0]          w_data;
    logic [STRB_WIDTH-1:0]          w_strb;
    logic                           w_last;
    logic [USER_WIDTH-1:0]          w_user;
    logic                           w_valid;
    logic                           w_ready;

    // -------------------------------------------------------
    // B - Write Response Channel
    // -------------------------------------------------------
    logic [ID_WIDTH-1:0]            b_id;
    axi_pkg::resp_t                 b_resp;
    logic [USER_WIDTH-1:0]          b_user;
    logic                           b_valid;
    logic                           b_ready;

    // -------------------------------------------------------
    // AR - Read Address Channel
    // -------------------------------------------------------
    logic [ID_WIDTH-1:0]            ar_id;
    logic [ADDR_WIDTH-1:0]          ar_addr;
    axi_pkg::len_t                  ar_len;
    axi_pkg::size_t                 ar_size;
    axi_pkg::burst_t                ar_burst;
    logic                           ar_lock;
    axi_pkg::cache_t                ar_cache;
    axi_pkg::prot_t                 ar_prot;
    axi_pkg::qos_t                  ar_qos;
    axi_pkg::region_t               ar_region;
    logic [USER_WIDTH-1:0]          ar_user;
    logic                           ar_valid;
    logic                           ar_ready;

    // -------------------------------------------------------
    // R - Read Data Channel
    // -------------------------------------------------------
    logic [ID_WIDTH-1:0]            r_id;
    logic [DATA_WIDTH-1:0]          r_data;
    axi_pkg::resp_t                 r_resp;
    logic                           r_last;
    logic [USER_WIDTH-1:0]          r_user;
    logic                           r_valid;
    logic                           r_ready;

    // -------------------------------------------------------
    // Master Modport - driven by a core
    // -------------------------------------------------------
    modport master (
        // AW - master sends
        output aw_id, aw_addr, aw_len, aw_size, aw_burst,
               aw_lock, aw_cache, aw_prot, aw_qos, aw_region,
               aw_atop, aw_user, aw_valid,
        input  aw_ready,
        // W - master sends
        output w_data, w_strb, w_last, w_user, w_valid,
        input  w_ready,
        // B - master receives
        input  b_id, b_resp, b_user, b_valid,
        output b_ready,
        // AR - master sends
        output ar_id, ar_addr, ar_len, ar_size, ar_burst,
               ar_lock, ar_cache, ar_prot, ar_qos, ar_region,
               ar_user, ar_valid,
        input  ar_ready,
        // R - master receives
        input  r_id, r_data, r_resp, r_last, r_user, r_valid,
        output r_ready
    );

    // -------------------------------------------------------
    // Slave Modport - driven by a memory or peripheral
    // -------------------------------------------------------
    modport slave (
        // AW - slave receives
        input  aw_id, aw_addr, aw_len, aw_size, aw_burst,
               aw_lock, aw_cache, aw_prot, aw_qos, aw_region,
               aw_atop, aw_user, aw_valid,
        output aw_ready,
        // W - slave receives
        input  w_data, w_strb, w_last, w_user, w_valid,
        output w_ready,
        // B - slave sends
        output b_id, b_resp, b_user, b_valid,
        input  b_ready,
        // AR - slave receives
        input  ar_id, ar_addr, ar_len, ar_size, ar_burst,
               ar_lock, ar_cache, ar_prot, ar_qos, ar_region,
               ar_user, ar_valid,
        output ar_ready,
        // R - slave sends
        output r_id, r_data, r_resp, r_last, r_user, r_valid,
        input  r_ready
    );

    // -------------------------------------------------------
    // Monitor Modport - only observes, drives nothing
    // -------------------------------------------------------
    modport monitor (
        input aw_id, aw_addr, aw_len, aw_size, aw_burst,
              aw_lock, aw_cache, aw_prot, aw_qos, aw_region,
              aw_atop, aw_user, aw_valid, aw_ready,
              w_data, w_strb, w_last, w_user, w_valid, w_ready,
              b_id, b_resp, b_user, b_valid, b_ready,
              ar_id, ar_addr, ar_len, ar_size, ar_burst,
              ar_lock, ar_cache, ar_prot, ar_qos, ar_region,
              ar_user, ar_valid, ar_ready,
              r_id, r_data, r_resp, r_last, r_user, r_valid, r_ready
    );

endinterface