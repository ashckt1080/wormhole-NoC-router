`timescale 1ns/1ps

module sync_fifo #(
    parameter WIDTH = 32,
    parameter DEPTH = 4
) (
    input wire clk,
    input wire  rst,

    input wire wr_en,
    input wire [WIDTH-1:0] wr_data,

    input wire rd_en,
    output wire [WIDTH-1:0] rd_data,

    output wire full,
    output wire empty
);

    localparam PTR_WIDTH = (DEPTH > 1) ? $clog2(DEPTH) : 1;
    localparam COUNT_WIDTH = $clog2(DEPTH + 1); //1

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
        if (rst) begin
            write_ptr <= 0;
            read_ptr <= 0;
            count <= 0;
        end 
        
        else begin
            if (write_accept) begin
                mem[write_ptr] <= wr_data;

                if (write_ptr == DEPTH - 1) begin
                    write_ptr <= 0;
                end
                else begin
                    write_ptr <= write_ptr + 1'b1;
                end
            end

            if (read_accept) begin
                if (read_ptr == DEPTH - 1) begin
                    read_ptr <= 0;
                end
                else begin
                    read_ptr <= read_ptr + 1'b1;
                end
            end

            case ({write_accept, read_accept})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: count <= count; //2
            endcase
        end
    end

endmodule

// NOTES : 
//1 COUNT must span 0 to DEPTH thus needs DEPTH + 1 values.
//2 when both write and read occur simultaneously, leave count unchanged.