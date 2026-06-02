package axi_pkg;

  // Transaction response types
  typedef logic [1:0] resp_t;
  localparam resp_t RESP_OKAY   = 2'b00;
  localparam resp_t RESP_EXOKAY = 2'b01;
  localparam resp_t RESP_SLVERR = 2'b10;
  localparam resp_t RESP_DECERR = 2'b11;

  // Burst types
  typedef logic [1:0] burst_t;
  localparam burst_t BURST_FIXED = 2'b00;
  localparam burst_t BURST_INCR  = 2'b01;
  localparam burst_t BURST_WRAP  = 2'b10;

  // Channel signal types
  typedef logic [7:0]  len_t;     // burst length, up to 256 beats
  typedef logic [2:0]  size_t;    // beat size, up to 128 bytes
  typedef logic [3:0]  cache_t;   // cache hints
  typedef logic [2:0]  prot_t;    // protection level
  typedef logic [3:0]  qos_t;     // quality of service
  typedef logic [3:0]  region_t;  // address region
  typedef logic [5:0]  atop_t;    // atomic operation type

endpackage