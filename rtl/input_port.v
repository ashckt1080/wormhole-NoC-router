`timescale 1ns/1ps

module input_port #(
    parameter DATA_WIDTH = 32,
    parameter FIFO_DEPTH = 4,
    parameter X_WIDTH = 2,
    parameter Y_WIDTH = 2,
    parameter [X_WIDTH-1:0] ROUTER_X = 0,
    parameter [Y_WIDTH-1:0] ROUTER_Y = 0
) (
    input clk,
    input rst,
    input in_valid,
    output in_ready,
    input [DATA_WIDTH-1:0] in_data,
    input in_head,
    input in_tail,
    output out_valid,
    input out_ready,
    output [DATA_WIDTH-1:0] out_data,
    output out_head,
    output out_tail,
    output [2:0] route_port
);

    localparam FIFO_WIDTH = DATA_WIDTH + 2 + 3;

    wire [FIFO_WIDTH-1:0] fifo_wr_data;
    wire [FIFO_WIDTH-1:0] fifo_rd_data;
    wire fifo_full;
    wire fifo_empty;
    wire fifo_wr_en;
    wire fifo_rd_en;
    wire [X_WIDTH-1:0] dest_x;
    wire [Y_WIDTH-1:0] dest_y;
    wire [2:0] incoming_route;
    wire [2:0] front_route;

    reg packet_active;
    reg [2:0] saved_route;

    assign dest_x = in_data[X_WIDTH-1:0];
    assign dest_y = in_data[X_WIDTH+Y_WIDTH-1:X_WIDTH];

    route_compute #(
        .X_WIDTH(X_WIDTH),
        .Y_WIDTH(Y_WIDTH),
        .ROUTER_X(ROUTER_X),
        .ROUTER_Y(ROUTER_Y)
    ) u_route_compute (
        .dest_x(dest_x),
        .dest_y(dest_y),
        .route_port(incoming_route)
    );

    assign fifo_wr_data = {in_head, in_data, in_tail, incoming_route};
    assign {out_head, out_data, out_tail, front_route} = fifo_rd_data;

    assign in_ready = !fifo_full;
    assign out_valid = !fifo_empty;
    assign fifo_wr_en = in_valid && in_ready;
    assign fifo_rd_en = out_valid && out_ready;

    sync_fifo #(
        .WIDTH(FIFO_WIDTH),
        .DEPTH(FIFO_DEPTH)
    ) u_fifo (
        .clk(clk),
        .rst(rst),
        .wr_en(fifo_wr_en),
        .wr_data(fifo_wr_data),
        .rd_en(fifo_rd_en),
        .rd_data(fifo_rd_data),
        .full(fifo_full),
        .empty(fifo_empty)
    );

    assign route_port = packet_active ? saved_route : front_route;

    always @(posedge clk) begin
        if(rst) begin
            packet_active <= 1'b0;
            saved_route <= 3'd0;
        end
        else if(fifo_rd_en) begin
            if(!packet_active && out_head) begin
                saved_route <= front_route;
                packet_active <= !out_tail;
            end
            else if(packet_active && out_tail) begin
                packet_active <= 1'b0;
            end
        end
    end

endmodule
