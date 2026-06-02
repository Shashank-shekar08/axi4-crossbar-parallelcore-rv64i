module axi_arbiter #(
    parameter int unsigned N_MASTERS = 2
)(
    input  logic                    clk,
    input  logic                    rst_n,

    // request signals
    input  logic [N_MASTERS-1:0]    req_i,

    // grant signals
    output logic [N_MASTERS-1:0]    grant_o,

    // transaction done - from mux
    input  logic                    transaction_done_i,

    // atomic lock signals - from mux
    input  logic                    atomic_lock_i,
    input  logic [$clog2(N_MASTERS)-1:0] atomic_master_i
);

    // remembers who won last time for round robin
    logic [$clog2(N_MASTERS)-1:0] last_grant;

    // atomic lock state
    // when high - only atomic_master_i can be granted
    logic atomic_active;

    // -------------------------------------------------------
    // Atomic lock state register
    // -------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            atomic_active <= 1'b0;
        end else begin
            if (atomic_lock_i && !atomic_active) begin
                // new atomic transaction starting
                atomic_active <= 1'b1;
            end else if (transaction_done_i && atomic_active) begin
                // atomic transaction complete - release lock
                atomic_active <= 1'b0;
            end
        end
    end

    // -------------------------------------------------------
    // Round robin state register
    // -------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            last_grant <= '0;
        end else if (transaction_done_i && |grant_o && !atomic_active) begin
            // only rotate when not in atomic mode
            last_grant <= last_grant + 1;
        end
    end

    // -------------------------------------------------------
    // Combinational grant logic
    // -------------------------------------------------------
    always_comb begin
        grant_o = '0;

        if (atomic_active) begin
            // atomic mode - only the locked master can proceed
            // no rotation, no other master gets through
            if (req_i[atomic_master_i]) begin
                grant_o[atomic_master_i] = 1'b1;
            end
        end else begin
            // normal round robin
            for (int i = 0; i < N_MASTERS; i++) begin
                automatic int idx;
                idx = (last_grant + i) % N_MASTERS;
                if (req_i[idx]) begin
                    grant_o[idx] = 1'b1;
                    break;
                end
            end
        end
    end

endmodule