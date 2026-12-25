`timescale 1ns/1ps

module route_compute #(
    parameter X_WIDTH = 2,
    parameter Y_WIDTH = 2,
    parameter [X_WIDTH-1:0] ROUTER_X = 0,
    parameter [Y_WIDTH-1:0] ROUTER_Y = 0
) (
    input [X_WIDTH-1:0] dest_x,
    input [Y_WIDTH-1:0] dest_y,

    output reg [2:0] route_port
);

    localparam [2:0] PORT_LOCAL = 3'd0;
    localparam [2:0] PORT_NORTH = 3'd1;
    localparam [2:0] PORT_SOUTH = 3'd2;
    localparam [2:0] PORT_EAST = 3'd3;
    localparam [2:0] PORT_WEST = 3'd4;

always @(*) begin
    if (dest_x < ROUTER_X) begin
        route_port = PORT_WEST;
    end
    else if (dest_x > ROUTER_X) begin
        route_port = PORT_EAST;
    end //1
    else if (dest_y < ROUTER_Y) begin
        route_port = PORT_SOUTH;
    end
    else if (dest_y > ROUTER_Y) begin
        route_port = PORT_NORTH;
    end
    else begin
        route_port = PORT_LOCAL;
    end //2
end

endmodule

//NOTES :
//1 traverse X first, then traverse Y, hence X ports are given priority until they match.
//2 when both match, local destination port has been reached.