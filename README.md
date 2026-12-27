# Five-Port Wormhole NoC router on SKY130 HD

A 32-bit router for a 2D mesh with deterministic XY routing, round-robin arbitration and four-entry input FIFOs. The [included GDSII layout](gds/router.gds) is the **100 MHz pipelined router** implemented with LibreLane and OpenROAD using SKY130A and the `sky130_fd_sc_hd` standard-cell library.

## Architecture

![Five-port router with four-slot input FIFOs, control logic, a central crossbar and registered outputs](images/architecture.png)

Each port has an independent input and output. The order is local (0), north (1), south (2), east (3) and west (4). On each rising edge of `clk`, a transfer occurs when both valid and ready are high. Reset is synchronous and active high.

### Following a packet

1. **Choose a direction.** The [XY decoder](rtl/route_compute.v) compares the header’s destination X in bits `[1:0]` and Y in bits `[3:2]` with the configured position (1, 1). X takes priority. For example, a packet bound for (2, 3) first travels east. At (2, 1) it turns north, then exits through the local port at (2, 3).
2. **Queue the flit.** Each [input port](rtl/input_port.v) writes a 37-bit word into a four-entry [synchronous FIFO](rtl/sync_fifo.v). Each word contains the head flag, 32 data bits, tail flag and a three-bit route. After a multi-flit header leaves the FIFO, the input retains its route through the tail. Body data cannot redirect the packet.
3. **Reserve the output.** Each [output controller](rtl/output_control.v) arbitrates independently. When idle, its [round-robin arbiter](rtl/rr_arbiter.v) chooses one requesting input. The controller registers that owner and advances priority at allocation. Competing inputs wait until the owner’s tail enters the output register. This preserves packet order on that output and leaves one allocation cycle between packets.
4. **Switch and register.** Five one-hot selects drive the [5 × 5 crossbar](rtl/crossbar.v). Each selected path carries 34 bits of data and framing. The [output register](rtl/output_buffer.v) can load when empty or when its current flit is accepted. A stalled output holds its flit stable and prevents the selected FIFO from popping. Other outputs can continue independently.

### Latency and throughput

With an empty FIFO, a free output and a ready receiver, a header enters at edge **N**, wins ownership at **N+1**, reaches the output register at **N+2** and transfers externally at **N+3**. A continuously supplied packet can then deliver one flit per cycle. At 100 MHz that is **3.2 Gbit/s per 32-bit lane** before stalls and packet overhead.

## Implementation files

- [LibreLane configuration](config/router_pipelined_100mhz.json)
- [Final timing constraints](constraints/router_pipelined_100mhz.sdc)
- [Post-route gate-level netlist](netlist/router.nl.v)
- [GDSII layout](gds/router.gds)

Open the layout in KLayout and select the top cell `router`. The design uses coordinates `(1, 1)`, a 10 ns clock on `clk` and 2 ns input and output delays.

## Extracted results

| Metric | Original 80 MHz | Pipelined 100 MHz | % change |
| --- | ---: | ---: | ---: |
| Clock frequency | 80 MHz | 100 MHz | +25.00% |
| Clock period | 12.5 ns | 10 ns | −20.00% |
| Input and output delays | 2.5 ns | 2.0 ns | −20.00% |
| Worst setup slack | +0.8073 ns | +1.1857 ns | +46.87% |
| Worst register-to-register setup slack | +1.7250 ns | +1.1857 ns | −31.26% |
| Minimum hold slack | +0.1041 ns | +0.1054 ns | +1.25% |
| Setup / hold total negative slack | 0 / 0 ns | 0 / 0 ns | N/A |
| Nonfiller cell area, µm² | 56,371.6 | 70,000.9 | +24.18% |
| Buffers including clock and timing repair | 2,609 | 3,312 | +26.95% |
| Routed wirelength, µm | 193,404 | 240,041 | +24.11% |

### Final 100 MHz reports

| Report | Result |
| --- | --- |
| [Extracted timing](reports/timing_summary.rpt) | All nine corners passed setup, hold, slew, capacitance and fanout checks |
| [Area and routing](reports/area_summary.rpt) | 71.33% utilization before fill, 1,035 sequential cells |
| [Power](reports/power_summary.rpt) | 16.926 mW vectorless estimate at nominal RC, 25 °C and 1.80 V. Actual traffic changes switching activity. |
| [Design rules](reports/drc_summary.rpt) | Zero Magic and KLayout violations with the configured checks |
| [Layout versus schematic](reports/lvs_summary.rpt) | Unique match from GDS extraction |

## Pipelining

The original router computes the route after reading the FIFO and drives each output directly from the crossbar. The pipelined router computes the route before the FIFO write and stores it with each flit, removing route decoding from the FIFO read path. A one-entry register at each output can accept a new flit as the receiver consumes the previous one. During physical design, we split high-fanout nets into branches, placed buffers near groups of loads, resized drivers and rebalanced the clock tree. In the final layout, the critical path runs from the west output ownership register to the north FIFO count register.

## Layout verification

The 100 MHz layout passed Magic and KLayout DRC with the configured decks. Stream-out XOR found zero differences. Netgen LVS matched 6,875 devices and 7,026 nets on each side. The KLayout deck disabled the floating-metal check, and Magic reported three extraction warnings on decap and diode cells. These results cover open-source verification and do not establish foundry qualification.

![Five-port router with four-slot input FIFOs, control logic, a central crossbar and registered outputs](images/routed_layout.png)

## License

Original project code and documentation are available under the [MIT License](LICENSE). Third-party standard-cell and PDK materials retain their respective licenses.
