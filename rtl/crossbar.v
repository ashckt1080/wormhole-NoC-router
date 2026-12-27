`timescale 1ns/1ps

module crossbar #(
    parameter N = 5,
    parameter FLIT_WIDTH = 34
) (
    input [N*FLIT_WIDTH-1:0] in_flit,
    input [N*N-1:0] select,
    output reg [N*FLIT_WIDTH-1:0] out_flit
);

    integer o;
    integer i;

    always @(*) begin
        out_flit = {N*FLIT_WIDTH{1'b0}};
        for(o = 0; o < N; o = o + 1) begin
            for(i = 0; i < N; i = i + 1) begin
                if(select[o*N + i]) begin
                    out_flit[o*FLIT_WIDTH +: FLIT_WIDTH] =
                        in_flit[i*FLIT_WIDTH +: FLIT_WIDTH];
                end
            end
        end
    end

endmodule
