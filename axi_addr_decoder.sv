module axi_addr_decoder #(
    parameter int unsigned N_SLAVES   = 4,
    parameter int unsigned ADDR_WIDTH = 32
)(
    input  logic [ADDR_WIDTH-1:0]         addr_i,
    input  logic [N_SLAVES-1:0][ADDR_WIDTH-1:0] start_addr_i,
    input  logic [N_SLAVES-1:0][ADDR_WIDTH-1:0] end_addr_i,
    output logic [N_SLAVES-1:0]           slave_sel_o,
    output logic                          decode_error_o
);

    // for each slave, check if address falls within its range
    always_comb begin
        slave_sel_o    = '0;  // default: no slave selected
        decode_error_o = 1'b1; // default: error until we find a match

        for (int i = 0; i < N_SLAVES; i++) begin
            if (addr_i >= start_addr_i[i] && addr_i <= end_addr_i[i]) begin
                slave_sel_o[i]  = 1'b1;
                decode_error_o  = 1'b0;
            end
        end
    end

endmodule