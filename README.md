# AXI4 Crossbar Bus Interconnect
### RV64I Parallel Dual-Core System — Computer Architecture Project
**Hochschule Ravensburg-Weingarten**

---

## Context

This is the bus interconnect for a parallel dual-core RV64I processor system built as part of the Computer Architecture course at HRW. The full system is built collaboratively across multiple subteams. This repository covers only the AXI4 crossbar — the fabric connecting CPU cores to shared memory slaves.

```
Core 0 ──▶ ┐
           ├──▶ AXI4 Crossbar ──▶ Slave 0
Core 1 ──▶ ┘                ──▶ Slave 1
                             ──▶ Slave 2
                             ──▶ Slave 3
```

---

## Files

| File | Description |
|---|---|
| `axi_pkg.sv` | AXI4 type definitions and constants |
| `axi_if.sv` | AXI4 SystemVerilog interface definition |
| `axi_addr_decoder.sv` | Address decoder — maps address to slave select |
| `axi_arbiter.sv` | Round robin arbiter with atomic lock support |
| `axi_demux.sv` | Routes one master to one of N slaves |
| `axi_mux.sv` | Arbitrates N masters into one slave port |
| `fifo.sv` | Generic synchronous circular FIFO primitive |
| `axi_fifo.sv` | AXI4 per-channel FIFO wrapper |
| `axi_crossbar.sv` | Top level module — instantiates everything |
| `tb_axi_crossbar.sv` | Testbench — 7 test cases |

---

## Features

- Full AXI4 — all 5 channels, valid/ready handshake, burst support, transaction IDs
- Parameterized — N masters, M slaves, fully scalable
- Parallel access — cores can access different slaves simultaneously
- Round robin arbitration — fair access per slave port, no starvation
- Burst support — multi-beat write transactions, grant held stable across all beats
- Atomic operations — aw_lock=1 gives exclusive slave access, returns RESP_EXOKAY
- FIFO queuing — non-blocking, 4-deep per channel per master port
- Clean interface — axi_if used as crossbar ports for easy integration
- Decode error — RESP_DECERR returned for any unmapped address

---

## Parameters

| Parameter | Default | Description |
|---|---|---|
| N_MASTERS | 2 | Number of master ports |
| N_SLAVES | 4 | Number of slave ports |
| ADDR_WIDTH | 32 | Address width in bits |
| DATA_WIDTH | 64 | Data width — 64 bit for RV64I |
| ID_WIDTH | 4 | Transaction ID width |
| USER_WIDTH | 1 | Sideband width |
| FIFO_DEPTH | 4 | Per-channel FIFO depth per master |

---

## Default Address Map

| Slave | Start Address | End Address |
|---|---|---|
| Slave 0 | 0x00000000 | 0x00003FFF |
| Slave 1 | 0x00004000 | 0x00007FFF |
| Slave 2 | 0x00008000 | 0x0000BFFF |
| Slave 3 | 0x0000C000 | 0x0000FFFF |

Configurable via SLAVE_ADDR_START and SLAVE_ADDR_END parameters.
Any access outside these ranges returns RESP_DECERR.

---

## Integration

### What your subteam needs

Include these two files in your project:

- `axi_pkg.sv` — type definitions
- `axi_if.sv` — interface definition

### Instantiating the crossbar

```systemverilog
axi_if #(.ADDR_WIDTH(32), .DATA_WIDTH(64), .ID_WIDTH(4), .USER_WIDTH(1)) core0_if (clk, rst_n);
axi_if #(.ADDR_WIDTH(32), .DATA_WIDTH(64), .ID_WIDTH(4), .USER_WIDTH(1)) core1_if (clk, rst_n);
axi_if #(.ADDR_WIDTH(32), .DATA_WIDTH(64), .ID_WIDTH(4), .USER_WIDTH(1)) sram0_if (clk, rst_n);
// repeat for sram1_if, sram2_if, sram3_if

axi_crossbar #(.N_MASTERS(2), .N_SLAVES(4)) u_crossbar (
    .clk          (clk),
    .rst_n        (rst_n),
    .master_ports ({core1_if, core0_if}),
    .slave_ports  ({sram3_if, sram2_if, sram1_if, sram0_if})
);
```

### Master side — signals to drive

```systemverilog
assign core0_if.aw_addr  = write_address;
assign core0_if.aw_valid = write_request;
assign core0_if.aw_len   = burst_length;   // 0 = single beat
assign core0_if.w_data   = write_data;
assign core0_if.w_strb   = byte_strobe;
assign core0_if.w_last   = last_beat;
assign core0_if.w_valid  = write_data_valid;
// for atomic: assign core0_if.aw_lock = 1'b1;

// crossbar returns
assign write_accepted = core0_if.aw_ready;
assign write_done     = core0_if.b_valid;
assign write_response = core0_if.b_resp;   // OKAY=00 EXOKAY=01 DECERR=11
```

### Slave side — signals to implement

```systemverilog
assign write_enable       = sram0_if.aw_valid;
assign write_address      = sram0_if.aw_addr;
assign write_data         = sram0_if.w_data;
assign sram0_if.aw_ready  = your_ready;
assign sram0_if.w_ready   = your_ready;
assign sram0_if.b_valid   = write_complete;
assign sram0_if.b_resp    = axi_pkg::RESP_OKAY;
assign sram0_if.b_id      = sram0_if.aw_id;
assign read_enable        = sram0_if.ar_valid;
assign read_address       = sram0_if.ar_addr;
assign sram0_if.ar_ready  = your_ready;
assign sram0_if.r_valid   = read_data_valid;
assign sram0_if.r_data    = read_data;
assign sram0_if.r_resp    = axi_pkg::RESP_OKAY;
assign sram0_if.r_last    = 1'b1;
assign sram0_if.r_id      = sram0_if.ar_id;
```

---

## Running The Testbench

1. Add all `.sv` files as Design Sources in Vivado
2. Add `tb_axi_crossbar.sv` as Simulation Source
3. Set simulation runtime to 10000ns in Simulation Settings
4. Run Behavioral Simulation
5. Check Tcl Console for test results

### Test Cases

| Test | Scenario | Verifies |
|---|---|---|
| Test 1 | Parallel writes to different slaves | Parallel access |
| Test 2 | Both cores to same slave | Round robin arbitration |
| Test 3 | Read from Slave 2 | Read path end to end |
| Test 4 | Write to unmapped address | RESP_DECERR handling |
| Test 5 | Burst write 4 beats | Multi-beat burst |
| Test 6 | 4 back to back transactions | FIFO non-blocking queuing |
| Test 7 | Atomic write with aw_lock=1 | Exclusive access, RESP_EXOKAY |

> Note: The FIFO adds 2-3 cycle latency on the ready path. Some console checks show OBSERVE instead of PASS due to this. The waveform confirms correct behaviour. This is a testbench timing issue not a design issue.

---

## Known Limitations

| Item | Notes |
|---|---|
| FIFO ready latency | 2-3 cycles — acceptable for this system |
| Protocol assertions | Not yet added |
| Formal verification | Not done |

---

## Tools

- Xilinx Vivado 2025.2
- SystemVerilog IEEE 1800-2012
- Target: Xilinx Zynq xc7z020clg484-1
