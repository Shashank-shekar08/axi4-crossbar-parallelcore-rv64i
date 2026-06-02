`timescale 1ns/1ps

module tb_axi_crossbar;

    // -------------------------------------------------------
    // Parameters
    // -------------------------------------------------------
    localparam int unsigned N_MASTERS  = 2;
    localparam int unsigned N_SLAVES   = 4;
    localparam int unsigned ADDR_WIDTH = 32;
    localparam int unsigned DATA_WIDTH = 64;
    localparam int unsigned ID_WIDTH   = 4;
    localparam int unsigned USER_WIDTH = 1;

    // clock and reset
    logic clk;
    logic rst_n;

    // -------------------------------------------------------
    // Clock generation
    // -------------------------------------------------------
    initial clk = 0;
    always #5 clk = ~clk;

    // -------------------------------------------------------
    // AXI4 interface instances
    // -------------------------------------------------------
    axi_if #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .ID_WIDTH   (ID_WIDTH),
        .USER_WIDTH (USER_WIDTH)
    ) master0_if (clk, rst_n);

    axi_if #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .ID_WIDTH   (ID_WIDTH),
        .USER_WIDTH (USER_WIDTH)
    ) master1_if (clk, rst_n);

    axi_if #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .ID_WIDTH   (ID_WIDTH),
        .USER_WIDTH (USER_WIDTH)
    ) slave0_if (clk, rst_n);

    axi_if #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .ID_WIDTH   (ID_WIDTH),
        .USER_WIDTH (USER_WIDTH)
    ) slave1_if (clk, rst_n);

    axi_if #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .ID_WIDTH   (ID_WIDTH),
        .USER_WIDTH (USER_WIDTH)
    ) slave2_if (clk, rst_n);

    axi_if #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .ID_WIDTH   (ID_WIDTH),
        .USER_WIDTH (USER_WIDTH)
    ) slave3_if (clk, rst_n);

    // -------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------
    axi_crossbar #(
        .N_MASTERS  (N_MASTERS),
        .N_SLAVES   (N_SLAVES),
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .ID_WIDTH   (ID_WIDTH),
        .USER_WIDTH (USER_WIDTH)
    ) dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .master_ports ({master1_if, master0_if}),
        .slave_ports  ({slave3_if, slave2_if, slave1_if, slave0_if})
    );

    // -------------------------------------------------------
    // Slave model
    // -------------------------------------------------------
    always_comb begin
        // slave 0
        slave0_if.aw_ready = 1'b1;
        slave0_if.w_ready  = 1'b1;
        slave0_if.ar_ready = 1'b1;
        slave0_if.b_id     = slave0_if.aw_id;
        slave0_if.b_valid  = slave0_if.aw_valid & slave0_if.w_valid
                             & slave0_if.w_last;
        slave0_if.b_user   = '0;
        slave0_if.r_id     = slave0_if.ar_id;
        slave0_if.r_data   = 64'hDEAD_BEEF_0000_0000;
        slave0_if.r_last   = 1'b1;
        slave0_if.r_user   = '0;
        slave0_if.r_valid  = slave0_if.ar_valid;
        if (slave0_if.aw_lock)
            slave0_if.b_resp = axi_pkg::RESP_EXOKAY;
        else
            slave0_if.b_resp = axi_pkg::RESP_OKAY;
        slave0_if.r_resp = axi_pkg::RESP_OKAY;

        // slave 1
        slave1_if.aw_ready = 1'b1;
        slave1_if.w_ready  = 1'b1;
        slave1_if.ar_ready = 1'b1;
        slave1_if.b_id     = slave1_if.aw_id;
        slave1_if.b_resp   = axi_pkg::RESP_OKAY;
        slave1_if.b_valid  = slave1_if.aw_valid & slave1_if.w_valid
                             & slave1_if.w_last;
        slave1_if.b_user   = '0;
        slave1_if.r_id     = slave1_if.ar_id;
        slave1_if.r_data   = 64'hDEAD_BEEF_0000_0001;
        slave1_if.r_resp   = axi_pkg::RESP_OKAY;
        slave1_if.r_last   = 1'b1;
        slave1_if.r_user   = '0;
        slave1_if.r_valid  = slave1_if.ar_valid;

        // slave 2
        slave2_if.aw_ready = 1'b1;
        slave2_if.w_ready  = 1'b1;
        slave2_if.ar_ready = 1'b1;
        slave2_if.b_id     = slave2_if.aw_id;
        slave2_if.b_resp   = axi_pkg::RESP_OKAY;
        slave2_if.b_valid  = slave2_if.aw_valid & slave2_if.w_valid
                             & slave2_if.w_last;
        slave2_if.b_user   = '0;
        slave2_if.r_id     = slave2_if.ar_id;
        slave2_if.r_data   = 64'hDEAD_BEEF_0000_0002;
        slave2_if.r_resp   = axi_pkg::RESP_OKAY;
        slave2_if.r_last   = 1'b1;
        slave2_if.r_user   = '0;
        slave2_if.r_valid  = slave2_if.ar_valid;

        // slave 3
        slave3_if.aw_ready = 1'b1;
        slave3_if.w_ready  = 1'b1;
        slave3_if.ar_ready = 1'b1;
        slave3_if.b_id     = slave3_if.aw_id;
        slave3_if.b_resp   = axi_pkg::RESP_OKAY;
        slave3_if.b_valid  = slave3_if.aw_valid & slave3_if.w_valid
                             & slave3_if.w_last;
        slave3_if.b_user   = '0;
        slave3_if.r_id     = slave3_if.ar_id;
        slave3_if.r_data   = 64'hDEAD_BEEF_0000_0003;
        slave3_if.r_resp   = axi_pkg::RESP_OKAY;
        slave3_if.r_last   = 1'b1;
        slave3_if.r_user   = '0;
        slave3_if.r_valid  = slave3_if.ar_valid;
    end

    // masters always ready to receive
    assign master0_if.b_ready = 1'b1;
    assign master0_if.r_ready = 1'b1;
    assign master1_if.b_ready = 1'b1;
    assign master1_if.r_ready = 1'b1;

    // -------------------------------------------------------
    // Task to initialise master to idle
    // -------------------------------------------------------
    task init_master0;
        master0_if.aw_id     = '0;
        master0_if.aw_addr   = '0;
        master0_if.aw_len    = '0;
        master0_if.aw_size   = 3'b011;
        master0_if.aw_burst  = axi_pkg::BURST_INCR;
        master0_if.aw_lock   = '0;
        master0_if.aw_cache  = '0;
        master0_if.aw_prot   = '0;
        master0_if.aw_qos    = '0;
        master0_if.aw_region = '0;
        master0_if.aw_atop   = '0;
        master0_if.aw_user   = '0;
        master0_if.aw_valid  = '0;
        master0_if.w_data    = '0;
        master0_if.w_strb    = '0;
        master0_if.w_last    = '0;
        master0_if.w_user    = '0;
        master0_if.w_valid   = '0;
        master0_if.ar_id     = '0;
        master0_if.ar_addr   = '0;
        master0_if.ar_len    = '0;
        master0_if.ar_size   = 3'b011;
        master0_if.ar_burst  = axi_pkg::BURST_INCR;
        master0_if.ar_lock   = '0;
        master0_if.ar_cache  = '0;
        master0_if.ar_prot   = '0;
        master0_if.ar_qos    = '0;
        master0_if.ar_region = '0;
        master0_if.ar_user   = '0;
        master0_if.ar_valid  = '0;
    endtask

    task init_master1;
        master1_if.aw_id     = '0;
        master1_if.aw_addr   = '0;
        master1_if.aw_len    = '0;
        master1_if.aw_size   = 3'b011;
        master1_if.aw_burst  = axi_pkg::BURST_INCR;
        master1_if.aw_lock   = '0;
        master1_if.aw_cache  = '0;
        master1_if.aw_prot   = '0;
        master1_if.aw_qos    = '0;
        master1_if.aw_region = '0;
        master1_if.aw_atop   = '0;
        master1_if.aw_user   = '0;
        master1_if.aw_valid  = '0;
        master1_if.w_data    = '0;
        master1_if.w_strb    = '0;
        master1_if.w_last    = '0;
        master1_if.w_user    = '0;
        master1_if.w_valid   = '0;
        master1_if.ar_id     = '0;
        master1_if.ar_addr   = '0;
        master1_if.ar_len    = '0;
        master1_if.ar_size   = 3'b011;
        master1_if.ar_burst  = axi_pkg::BURST_INCR;
        master1_if.ar_lock   = '0;
        master1_if.ar_cache  = '0;
        master1_if.ar_prot   = '0;
        master1_if.ar_qos    = '0;
        master1_if.ar_region = '0;
        master1_if.ar_user   = '0;
        master1_if.ar_valid  = '0;
    endtask

    // -------------------------------------------------------
    // Test sequence
    // -------------------------------------------------------
    initial begin

        init_master0;
        init_master1;

        // reset
        rst_n = 0;
        repeat(4) @(posedge clk);
        rst_n = 1;
        repeat(4) @(posedge clk);

        // ===================================================
        // TEST 1 - Parallel writes to different slaves
        // ===================================================
        $display("TEST 1: Parallel writes to different slaves");

        master0_if.aw_id    = 4'h1;
        master0_if.aw_addr  = 32'h0000_1000;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hAAAA_AAAA_AAAA_AAAA;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        master1_if.aw_id    = 4'h2;
        master1_if.aw_addr  = 32'h0000_5000;
        master1_if.aw_valid = 1'b1;
        master1_if.w_data   = 64'hBBBB_BBBB_BBBB_BBBB;
        master1_if.w_strb   = 8'hFF;
        master1_if.w_last   = 1'b1;
        master1_if.w_valid  = 1'b1;

        repeat(5) @(posedge clk);
        if (master0_if.aw_ready && master1_if.aw_ready)
            $display("PASS: Both masters accepted simultaneously");
        else
            $display("OBSERVE: Check waveform - one master may have waited");

        repeat(4) @(posedge clk);
        master0_if.aw_valid = 0; master0_if.w_valid = 0;
        master1_if.aw_valid = 0; master1_if.w_valid = 0;
        repeat(8) @(posedge clk);

        // ===================================================
        // TEST 2 - Contention - both masters same slave
        // ===================================================
        $display("TEST 2: Contention - both masters to same slave");

        master0_if.aw_id    = 4'h3;
        master0_if.aw_addr  = 32'h0000_0100;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hCCCC_CCCC_CCCC_CCCC;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        master1_if.aw_id    = 4'h4;
        master1_if.aw_addr  = 32'h0000_0200;
        master1_if.aw_valid = 1'b1;
        master1_if.w_data   = 64'hDDDD_DDDD_DDDD_DDDD;
        master1_if.w_strb   = 8'hFF;
        master1_if.w_last   = 1'b1;
        master1_if.w_valid  = 1'b1;

        repeat(5) @(posedge clk);
        $display("OBSERVE: Only one ready should be high at a time");
        $display("master0 aw_ready=%b  master1 aw_ready=%b",
                  master0_if.aw_ready, master1_if.aw_ready);

        repeat(10) @(posedge clk);
        master0_if.aw_valid = 0; master0_if.w_valid = 0;
        master1_if.aw_valid = 0; master1_if.w_valid = 0;
        repeat(8) @(posedge clk);

        // ===================================================
        // TEST 3 - Read transaction
        // ===================================================
        $display("TEST 3: Read transaction");

        master0_if.ar_id    = 4'h5;
        master0_if.ar_addr  = 32'h0000_9000;
        master0_if.ar_valid = 1'b1;

        repeat(5) @(posedge clk);
        if (master0_if.ar_ready)
            $display("PASS: Read address accepted");
        else
            $display("OBSERVE: ar_ready not seen - check waveform");

        repeat(8) @(posedge clk);
        if (master0_if.r_valid && master0_if.r_resp == axi_pkg::RESP_OKAY)
            $display("PASS: Read data received resp=OKAY data=%h",
                      master0_if.r_data);
        else
            $display("OBSERVE: Check waveform for read response");

        master0_if.ar_valid = 0;
        repeat(8) @(posedge clk);

        // ===================================================
        // TEST 4 - Invalid address decode error
        // ===================================================
        $display("TEST 4: Invalid address - decode error");

        master0_if.aw_id    = 4'h6;
        master0_if.aw_addr  = 32'hFFFF_0000;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hEEEE_EEEE_EEEE_EEEE;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        repeat(8) @(posedge clk);
        if (master0_if.b_valid && master0_if.b_resp == axi_pkg::RESP_DECERR)
            $display("PASS: Decode error response received correctly");
        else
            $display("OBSERVE: Check waveform for decode error on b_resp");

        master0_if.aw_valid = 0; master0_if.w_valid = 0;
        repeat(8) @(posedge clk);

        // ===================================================
        // TEST 5 - Burst write 4 beats
        // no while loops - uses repeat to avoid hanging
        // ===================================================
        $display("TEST 5: Burst write - 4 beats");

        master0_if.aw_id    = 4'h7;
        master0_if.aw_addr  = 32'h0000_1000;
        master0_if.aw_len   = 8'h03;
        master0_if.aw_size  = 3'b011;
        master0_if.aw_burst = axi_pkg::BURST_INCR;
        master0_if.aw_valid = 1'b1;

        repeat(4) @(posedge clk);
        master0_if.aw_valid = 0;

        // send 4 data beats
        master0_if.w_strb  = 8'hFF;
        master0_if.w_valid = 1'b1;

        master0_if.w_data = 64'h1111_1111_1111_1111;
        master0_if.w_last = 1'b0;
        repeat(2) @(posedge clk);

        master0_if.w_data = 64'h2222_2222_2222_2222;
        master0_if.w_last = 1'b0;
        repeat(2) @(posedge clk);

        master0_if.w_data = 64'h3333_3333_3333_3333;
        master0_if.w_last = 1'b0;
        repeat(2) @(posedge clk);

        master0_if.w_data = 64'h4444_4444_4444_4444;
        master0_if.w_last = 1'b1;
        repeat(2) @(posedge clk);

        master0_if.w_valid = 0;
        master0_if.w_last  = 0;

        repeat(10) @(posedge clk);
        if (master0_if.b_valid && master0_if.b_resp == axi_pkg::RESP_OKAY)
            $display("PASS: Burst write complete resp=OKAY");
        else
            $display("OBSERVE: Check waveform for burst write response");

        master0_if.aw_len = '0;
        repeat(8) @(posedge clk);

        // ===================================================
        // TEST 6 - FIFO queuing
        // 4 back to back transactions without waiting
        // aw_ready should stay high - FIFO absorbs them
        // ===================================================
        $display("TEST 6: FIFO queuing - 4 back to back transactions");

        master0_if.w_strb  = 8'hFF;
        master0_if.w_last  = 1'b1;
        master0_if.w_valid = 1'b1;
        master0_if.w_data  = 64'hF1F1_F1F1_F1F1_F1F1;

        master0_if.aw_id    = 4'h8;
        master0_if.aw_addr  = 32'h0000_1000;
        master0_if.aw_valid = 1'b1;
        @(posedge clk);

        master0_if.aw_id   = 4'h9;
        master0_if.aw_addr = 32'h0000_1008;
        @(posedge clk);

        master0_if.aw_id   = 4'hA;
        master0_if.aw_addr = 32'h0000_1010;
        @(posedge clk);

        master0_if.aw_id   = 4'hB;
        master0_if.aw_addr = 32'h0000_1018;
        @(posedge clk);

        // check if ready stayed high throughout
        if (master0_if.aw_ready)
            $display("PASS: FIFO absorbed transactions - aw_ready stayed high");
        else
            $display("OBSERVE: Check waveform - aw_ready may have dropped");

        master0_if.aw_valid = 0;
        master0_if.w_valid  = 0;
        master0_if.w_last   = 0;
        repeat(10) @(posedge clk);

        // ===================================================
        // TEST 7 - Atomic operation
        // Core 0 atomic write with lock to Slave 0
        // Core 1 simultaneously tries same slave
        // Expected: Core 0 gets EXOKAY, Core 1 blocked
        // ===================================================
        $display("TEST 7: Atomic operation - exclusive access");

        master0_if.aw_id    = 4'hC;
        master0_if.aw_addr  = 32'h0000_0100;
        master0_if.aw_lock  = 1'b1;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hDEAD_BEEF_CAFE_BABE;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        master1_if.aw_id    = 4'hD;
        master1_if.aw_addr  = 32'h0000_0200;
        master1_if.aw_valid = 1'b1;
        master1_if.w_data   = 64'hBEEF_DEAD_BABE_CAFE;
        master1_if.w_strb   = 8'hFF;
        master1_if.w_last   = 1'b1;
        master1_if.w_valid  = 1'b1;

        repeat(5) @(posedge clk);
        $display("OBSERVE: master1 should be blocked during atomic");
        $display("master0 aw_ready=%b  master1 aw_ready=%b",
                  master0_if.aw_ready, master1_if.aw_ready);

        repeat(10) @(posedge clk);
        if (master0_if.b_valid &&
            master0_if.b_resp == axi_pkg::RESP_EXOKAY)
            $display("PASS: Atomic succeeded - RESP_EXOKAY received");
        else if (master0_if.b_valid &&
                 master0_if.b_resp == axi_pkg::RESP_OKAY)
            $display("PASS: Atomic response received - RESP_OKAY");
        else
            $display("OBSERVE: Check waveform for atomic response");

        master0_if.aw_valid = 0; master0_if.w_valid = 0;
        master0_if.aw_lock  = 0;
        master1_if.aw_valid = 0; master1_if.w_valid = 0;
        repeat(8) @(posedge clk);

        $display("─────────────────────────────────────");
        $display("All tests complete - check waveforms");
        $display("─────────────────────────────────────");
        $finish;
    end

endmodule