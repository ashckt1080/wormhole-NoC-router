`timescale 1ns/1ps

module output_buffer #(
    parameter FLIT_WIDTH = 34
) (
    input clk,
    input rst,

    input in_valid,
    output in_ready,
    input [FLIT_WIDTH-1:0] in_flit,

    output reg out_valid,
    input out_ready,
    output reg [FLIT_WIDTH-1:0] out_flit
);

    assign in_ready = !out_valid || out_ready;

    always @(posedge clk) begin
        if(rst) begin
            out_valid <= 1'b0;
        end
        else if(in_ready) begin
            out_valid <= in_valid;
            if(in_valid)
                out_flit <= in_flit;
        end
    end

endmodule
