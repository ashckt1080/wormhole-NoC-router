`timescale 1ns/1ps

module output_control #(
    parameter N = 5
) (
    input clk,
    input rst,

    input [N-1:0] req,
    input [N-1:0] in_tail,
    input downstream_ready,

    output [N-1:0] select,
    output [N-1:0] input_ready,
    output out_valid
);

    reg owned;
    reg [N-1:0] owner;

    wire [N-1:0] candidate;
    wire allocate;
    wire tail_transfer;

    rr_arbiter #(
        .N(N)
    ) u_arbiter (
        .clk(clk),
        .rst(rst),
        .advance(allocate),
        .req(req),
        .grant(candidate)
    );

    assign allocate = !owned && (|candidate);

    assign select = owned ? owner : {N{1'b0}};

    assign out_valid = |(select & req);

    assign input_ready = select & req & {N{downstream_ready}};

    assign tail_transfer = |(input_ready & in_tail);

    always @(posedge clk) begin
        if(rst) begin
            owned <= 1'b0;
            owner <= {N{1'b0}};
        end
        else if(tail_transfer) begin
            owned <= 1'b0;
            owner <= {N{1'b0}};
        end
        else if(allocate) begin
            owned <= 1'b1;
            owner <= candidate;
        end
    end

endmodule
