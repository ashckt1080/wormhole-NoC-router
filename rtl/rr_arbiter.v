module rr_arbiter #(
    parameter N = 5
) (
    input clk,
    input rst,
    input advance,
    input [N-1:0] req,
    output [N-1:0] grant
);

    reg [N-1:0] mask;
    wire [N-1:0] masked_req;
    wire [N-1:0] masked_grant;
    wire [N-1:0] raw_grant;

    assign masked_req = mask & req;
    assign masked_grant = masked_req & (~masked_req + 1'b1); //1
    assign raw_grant = req & (~req + 1'b1); //2
    assign grant = (|masked_req) ? masked_grant : raw_grant;

    always @ (posedge clk) begin 
        if(rst) begin 
            mask <= {N{1'b1}};        
        end
        else if (advance & |grant) begin
            mask <= ~((grant - 1'b1) | grant); //3
        end
    end

endmodule

//NOTES :
//1 find eligible winner.
//2 find non eligible winner incase none are eligible.
//3 update mask when advance is high and someone has been granted, else idle.