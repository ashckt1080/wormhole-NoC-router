`timescale 1ns/1ps

module router #(
    parameter DATA_WIDTH = 32,
    parameter FIFO_DEPTH = 4,
    parameter X_WIDTH = 2,
    parameter Y_WIDTH = 2,
    parameter [X_WIDTH-1:0] ROUTER_X = 0,
    parameter [Y_WIDTH-1:0] ROUTER_Y = 0
) (
    input clk,
    input rst,

    input [4:0] in_valid,
    output [4:0] in_ready,
    input [5*DATA_WIDTH-1:0] in_data,
    input [4:0] in_head,
    input [4:0] in_tail,

    output [4:0] out_valid,
    input [4:0] out_ready,
    output [5*DATA_WIDTH-1:0] out_data,
    output [4:0] out_head,
    output [4:0] out_tail
);

    localparam FLIT_WIDTH = DATA_WIDTH + 2;

    wire [4:0] buffered_valid;
    wire [4:0] buffered_ready;
    wire [5*DATA_WIDTH-1:0] buffered_data;
    wire [4:0] buffered_head;
    wire [4:0] buffered_tail;
    wire [14:0] buffered_route;

    wire [5*FLIT_WIDTH-1:0] crossbar_in;
    wire [5*FLIT_WIDTH-1:0] crossbar_out;
    wire [24:0] selection;
    wire [4:0] crossbar_valid;
    wire [4:0] output_buffer_ready;
    wire [5*FLIT_WIDTH-1:0] registered_out;
    wire [4:0] request_local;
    wire [4:0] ready_local;
    wire [4:0] request_north;
    wire [4:0] ready_north;
    wire [4:0] request_south;
    wire [4:0] ready_south;
    wire [4:0] request_east;
    wire [4:0] ready_east;
    wire [4:0] request_west;
    wire [4:0] ready_west;

    input_port #(
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .X_WIDTH(X_WIDTH),
        .Y_WIDTH(Y_WIDTH),
        .ROUTER_X(ROUTER_X),
        .ROUTER_Y(ROUTER_Y)
    ) u_input_local (
        .clk(clk),
        .rst(rst),
        .in_valid(in_valid[0]),
        .in_ready(in_ready[0]),
        .in_data(in_data[0*DATA_WIDTH +: DATA_WIDTH]),
        .in_head(in_head[0]),
        .in_tail(in_tail[0]),
        .out_valid(buffered_valid[0]),
        .out_ready(buffered_ready[0]),
        .out_data(buffered_data[0*DATA_WIDTH +: DATA_WIDTH]),
        .out_head(buffered_head[0]),
        .out_tail(buffered_tail[0]),
        .route_port(buffered_route[0*3 +: 3])
    );

    input_port #(
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .X_WIDTH(X_WIDTH),
        .Y_WIDTH(Y_WIDTH),
        .ROUTER_X(ROUTER_X),
        .ROUTER_Y(ROUTER_Y)
    ) u_input_north (
        .clk(clk),
        .rst(rst),
        .in_valid(in_valid[1]),
        .in_ready(in_ready[1]),
        .in_data(in_data[1*DATA_WIDTH +: DATA_WIDTH]),
        .in_head(in_head[1]),
        .in_tail(in_tail[1]),
        .out_valid(buffered_valid[1]),
        .out_ready(buffered_ready[1]),
        .out_data(buffered_data[1*DATA_WIDTH +: DATA_WIDTH]),
        .out_head(buffered_head[1]),
        .out_tail(buffered_tail[1]),
        .route_port(buffered_route[1*3 +: 3])
    );

    input_port #(
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .X_WIDTH(X_WIDTH),
        .Y_WIDTH(Y_WIDTH),
        .ROUTER_X(ROUTER_X),
        .ROUTER_Y(ROUTER_Y)
    ) u_input_south (
        .clk(clk),
        .rst(rst),
        .in_valid(in_valid[2]),
        .in_ready(in_ready[2]),
        .in_data(in_data[2*DATA_WIDTH +: DATA_WIDTH]),
        .in_head(in_head[2]),
        .in_tail(in_tail[2]),
        .out_valid(buffered_valid[2]),
        .out_ready(buffered_ready[2]),
        .out_data(buffered_data[2*DATA_WIDTH +: DATA_WIDTH]),
        .out_head(buffered_head[2]),
        .out_tail(buffered_tail[2]),
        .route_port(buffered_route[2*3 +: 3])
    );

    input_port #(
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .X_WIDTH(X_WIDTH),
        .Y_WIDTH(Y_WIDTH),
        .ROUTER_X(ROUTER_X),
        .ROUTER_Y(ROUTER_Y)
    ) u_input_east (
        .clk(clk),
        .rst(rst),
        .in_valid(in_valid[3]),
        .in_ready(in_ready[3]),
        .in_data(in_data[3*DATA_WIDTH +: DATA_WIDTH]),
        .in_head(in_head[3]),
        .in_tail(in_tail[3]),
        .out_valid(buffered_valid[3]),
        .out_ready(buffered_ready[3]),
        .out_data(buffered_data[3*DATA_WIDTH +: DATA_WIDTH]),
        .out_head(buffered_head[3]),
        .out_tail(buffered_tail[3]),
        .route_port(buffered_route[3*3 +: 3])
    );

    input_port #(
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .X_WIDTH(X_WIDTH),
        .Y_WIDTH(Y_WIDTH),
        .ROUTER_X(ROUTER_X),
        .ROUTER_Y(ROUTER_Y)
    ) u_input_west (
        .clk(clk),
        .rst(rst),
        .in_valid(in_valid[4]),
        .in_ready(in_ready[4]),
        .in_data(in_data[4*DATA_WIDTH +: DATA_WIDTH]),
        .in_head(in_head[4]),
        .in_tail(in_tail[4]),
        .out_valid(buffered_valid[4]),
        .out_ready(buffered_ready[4]),
        .out_data(buffered_data[4*DATA_WIDTH +: DATA_WIDTH]),
        .out_head(buffered_head[4]),
        .out_tail(buffered_tail[4]),
        .route_port(buffered_route[4*3 +: 3])
    );

    assign request_local = {
        buffered_valid[4] && (buffered_route[4*3 +: 3] == 3'd0),
        buffered_valid[3] && (buffered_route[3*3 +: 3] == 3'd0),
        buffered_valid[2] && (buffered_route[2*3 +: 3] == 3'd0),
        buffered_valid[1] && (buffered_route[1*3 +: 3] == 3'd0),
        buffered_valid[0] && (buffered_route[0*3 +: 3] == 3'd0)
    };

    assign request_north = {
        buffered_valid[4] && (buffered_route[4*3 +: 3] == 3'd1),
        buffered_valid[3] && (buffered_route[3*3 +: 3] == 3'd1),
        buffered_valid[2] && (buffered_route[2*3 +: 3] == 3'd1),
        buffered_valid[1] && (buffered_route[1*3 +: 3] == 3'd1),
        buffered_valid[0] && (buffered_route[0*3 +: 3] == 3'd1)
    };

    assign request_south = {
        buffered_valid[4] && (buffered_route[4*3 +: 3] == 3'd2),
        buffered_valid[3] && (buffered_route[3*3 +: 3] == 3'd2),
        buffered_valid[2] && (buffered_route[2*3 +: 3] == 3'd2),
        buffered_valid[1] && (buffered_route[1*3 +: 3] == 3'd2),
        buffered_valid[0] && (buffered_route[0*3 +: 3] == 3'd2)
    };

    assign request_east = {
        buffered_valid[4] && (buffered_route[4*3 +: 3] == 3'd3),
        buffered_valid[3] && (buffered_route[3*3 +: 3] == 3'd3),
        buffered_valid[2] && (buffered_route[2*3 +: 3] == 3'd3),
        buffered_valid[1] && (buffered_route[1*3 +: 3] == 3'd3),
        buffered_valid[0] && (buffered_route[0*3 +: 3] == 3'd3)
    };

    assign request_west = {
        buffered_valid[4] && (buffered_route[4*3 +: 3] == 3'd4),
        buffered_valid[3] && (buffered_route[3*3 +: 3] == 3'd4),
        buffered_valid[2] && (buffered_route[2*3 +: 3] == 3'd4),
        buffered_valid[1] && (buffered_route[1*3 +: 3] == 3'd4),
        buffered_valid[0] && (buffered_route[0*3 +: 3] == 3'd4)
    };

    output_control #(
        .N(5)
    ) u_output_local (
        .clk(clk),
        .rst(rst),
        .req(request_local),
        .in_tail(buffered_tail),
        .downstream_ready(output_buffer_ready[0]),
        .select(selection[0*5 +: 5]),
        .input_ready(ready_local),
        .out_valid(crossbar_valid[0])
    );

    output_control #(
        .N(5)
    ) u_output_north (
        .clk(clk),
        .rst(rst),
        .req(request_north),
        .in_tail(buffered_tail),
        .downstream_ready(output_buffer_ready[1]),
        .select(selection[1*5 +: 5]),
        .input_ready(ready_north),
        .out_valid(crossbar_valid[1])
    );

    output_control #(
        .N(5)
    ) u_output_south (
        .clk(clk),
        .rst(rst),
        .req(request_south),
        .in_tail(buffered_tail),
        .downstream_ready(output_buffer_ready[2]),
        .select(selection[2*5 +: 5]),
        .input_ready(ready_south),
        .out_valid(crossbar_valid[2])
    );

    output_control #(
        .N(5)
    ) u_output_east (
        .clk(clk),
        .rst(rst),
        .req(request_east),
        .in_tail(buffered_tail),
        .downstream_ready(output_buffer_ready[3]),
        .select(selection[3*5 +: 5]),
        .input_ready(ready_east),
        .out_valid(crossbar_valid[3])
    );

    output_control #(
        .N(5)
    ) u_output_west (
        .clk(clk),
        .rst(rst),
        .req(request_west),
        .in_tail(buffered_tail),
        .downstream_ready(output_buffer_ready[4]),
        .select(selection[4*5 +: 5]),
        .input_ready(ready_west),
        .out_valid(crossbar_valid[4])
    );

    assign buffered_ready[0] =
        ready_local[0]
        | ready_north[0]
        | ready_south[0]
        | ready_east[0]
        | ready_west[0];
    assign buffered_ready[1] =
        ready_local[1]
        | ready_north[1]
        | ready_south[1]
        | ready_east[1]
        | ready_west[1];
    assign buffered_ready[2] =
        ready_local[2]
        | ready_north[2]
        | ready_south[2]
        | ready_east[2]
        | ready_west[2];
    assign buffered_ready[3] =
        ready_local[3]
        | ready_north[3]
        | ready_south[3]
        | ready_east[3]
        | ready_west[3];
    assign buffered_ready[4] =
        ready_local[4]
        | ready_north[4]
        | ready_south[4]
        | ready_east[4]
        | ready_west[4];

    assign crossbar_in[0*FLIT_WIDTH +: FLIT_WIDTH] = {
        buffered_head[0],
        buffered_data[0*DATA_WIDTH +: DATA_WIDTH],
        buffered_tail[0]
    };
    assign crossbar_in[1*FLIT_WIDTH +: FLIT_WIDTH] = {
        buffered_head[1],
        buffered_data[1*DATA_WIDTH +: DATA_WIDTH],
        buffered_tail[1]
    };
    assign crossbar_in[2*FLIT_WIDTH +: FLIT_WIDTH] = {
        buffered_head[2],
        buffered_data[2*DATA_WIDTH +: DATA_WIDTH],
        buffered_tail[2]
    };
    assign crossbar_in[3*FLIT_WIDTH +: FLIT_WIDTH] = {
        buffered_head[3],
        buffered_data[3*DATA_WIDTH +: DATA_WIDTH],
        buffered_tail[3]
    };
    assign crossbar_in[4*FLIT_WIDTH +: FLIT_WIDTH] = {
        buffered_head[4],
        buffered_data[4*DATA_WIDTH +: DATA_WIDTH],
        buffered_tail[4]
    };

    crossbar #(
        .N(5),
        .FLIT_WIDTH(FLIT_WIDTH)
    ) u_crossbar (
        .in_flit(crossbar_in),
        .select(selection),
        .out_flit(crossbar_out)
    );

    assign {
        out_head[0],
        out_data[0*DATA_WIDTH +: DATA_WIDTH],
        out_tail[0]
    } = registered_out[0*FLIT_WIDTH +: FLIT_WIDTH];
    assign {
        out_head[1],
        out_data[1*DATA_WIDTH +: DATA_WIDTH],
        out_tail[1]
    } = registered_out[1*FLIT_WIDTH +: FLIT_WIDTH];
    assign {
        out_head[2],
        out_data[2*DATA_WIDTH +: DATA_WIDTH],
        out_tail[2]
    } = registered_out[2*FLIT_WIDTH +: FLIT_WIDTH];
    assign {
        out_head[3],
        out_data[3*DATA_WIDTH +: DATA_WIDTH],
        out_tail[3]
    } = registered_out[3*FLIT_WIDTH +: FLIT_WIDTH];
    assign {
        out_head[4],
        out_data[4*DATA_WIDTH +: DATA_WIDTH],
        out_tail[4]
    } = registered_out[4*FLIT_WIDTH +: FLIT_WIDTH];

    output_buffer #(
        .FLIT_WIDTH(FLIT_WIDTH)
    ) u_buffer_local (
        .clk(clk),
        .rst(rst),
        .in_valid(crossbar_valid[0]),
        .in_ready(output_buffer_ready[0]),
        .in_flit(crossbar_out[0*FLIT_WIDTH +: FLIT_WIDTH]),
        .out_valid(out_valid[0]),
        .out_ready(out_ready[0]),
        .out_flit(registered_out[0*FLIT_WIDTH +: FLIT_WIDTH])
    );

    output_buffer #(
        .FLIT_WIDTH(FLIT_WIDTH)
    ) u_buffer_north (
        .clk(clk),
        .rst(rst),
        .in_valid(crossbar_valid[1]),
        .in_ready(output_buffer_ready[1]),
        .in_flit(crossbar_out[1*FLIT_WIDTH +: FLIT_WIDTH]),
        .out_valid(out_valid[1]),
        .out_ready(out_ready[1]),
        .out_flit(registered_out[1*FLIT_WIDTH +: FLIT_WIDTH])
    );

    output_buffer #(
        .FLIT_WIDTH(FLIT_WIDTH)
    ) u_buffer_south (
        .clk(clk),
        .rst(rst),
        .in_valid(crossbar_valid[2]),
        .in_ready(output_buffer_ready[2]),
        .in_flit(crossbar_out[2*FLIT_WIDTH +: FLIT_WIDTH]),
        .out_valid(out_valid[2]),
        .out_ready(out_ready[2]),
        .out_flit(registered_out[2*FLIT_WIDTH +: FLIT_WIDTH])
    );

    output_buffer #(
        .FLIT_WIDTH(FLIT_WIDTH)
    ) u_buffer_east (
        .clk(clk),
        .rst(rst),
        .in_valid(crossbar_valid[3]),
        .in_ready(output_buffer_ready[3]),
        .in_flit(crossbar_out[3*FLIT_WIDTH +: FLIT_WIDTH]),
        .out_valid(out_valid[3]),
        .out_ready(out_ready[3]),
        .out_flit(registered_out[3*FLIT_WIDTH +: FLIT_WIDTH])
    );

    output_buffer #(
        .FLIT_WIDTH(FLIT_WIDTH)
    ) u_buffer_west (
        .clk(clk),
        .rst(rst),
        .in_valid(crossbar_valid[4]),
        .in_ready(output_buffer_ready[4]),
        .in_flit(crossbar_out[4*FLIT_WIDTH +: FLIT_WIDTH]),
        .out_valid(out_valid[4]),
        .out_ready(out_ready[4]),
        .out_flit(registered_out[4*FLIT_WIDTH +: FLIT_WIDTH])
    );

endmodule
