`timescale 1ns/1ps

module sync_fifo #(
    parameter WIDTH = 32,
    parameter DEPTH = 4
) (
    input clk,
    input rst,
    input wr_en,
    input [WIDTH-1:0] wr_data,
    input rd_en,
    output [WIDTH-1:0] rd_data,
    output full,
    output empty
);

    localparam PTR_WIDTH = (DEPTH > 1) ? $clog2(DEPTH) : 1;
    localparam COUNT_WIDTH = $clog2(DEPTH + 1);

    reg [PTR_WIDTH-1:0] write_ptr;
    reg [PTR_WIDTH-1:0] read_ptr;
    reg [COUNT_WIDTH-1:0] count;
    reg [WIDTH-1:0] mem [0:DEPTH-1];

    wire write_accept;
    wire read_accept;

    assign full = (count == DEPTH);
    assign empty = (count == 0);
    assign write_accept = wr_en && !full;
    assign read_accept = rd_en && !empty;
    assign rd_data = mem[read_ptr];

    always @(posedge clk) begin
        if(rst) begin
            write_ptr <= 0;
            read_ptr <= 0;
            count <= 0;
        end
        else begin
            if(write_accept) begin
                mem[write_ptr] <= wr_data;
                if(write_ptr == DEPTH - 1)
                    write_ptr <= 0;
                else
                    write_ptr <= write_ptr + 1'b1;
            end
            if(read_accept) begin
                if(read_ptr == DEPTH - 1)
                    read_ptr <= 0;
                else
                    read_ptr <= read_ptr + 1'b1;
            end
            case({write_accept, read_accept})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: count <= count;
            endcase
        end
    end

endmodule
