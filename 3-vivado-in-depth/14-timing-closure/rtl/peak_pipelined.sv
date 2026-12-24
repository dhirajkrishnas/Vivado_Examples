// Third attempt: the same tournament, with registers after every round. Each
// round now has a whole clock cycle to itself. A result takes three cycles longer
// to appear, but a new set of values can still start in every cycle.
module peak_pipelined (
    input  logic              clk,
    input  logic              in_valid,
    input  logic [15:0][11:0] values,
    output logic              out_valid,
    output logic [11:0]       peak,
    output logic [3:0]        position
);
    logic [30:0][11:0] value;                    // all of these are registers
    logic [30:0][3:0]  where;
    logic [4:0]        valid;                    // travels along with the data

    always_ff @(posedge clk) begin
        for (int i = 0; i < 16; i++) begin
            value[i] <= values[i];
            where[i] <= 4'(i);
        end
        for (int m = 0; m < 15; m++) begin
            if (value[2*m+1] > value[2*m]) begin
                value[16+m] <= value[2*m+1];
                where[16+m] <= where[2*m+1];
            end else begin
                value[16+m] <= value[2*m];
                where[16+m] <= where[2*m];
            end
        end
        valid <= {valid[3:0], in_valid};
    end

    assign out_valid = valid[4];
    assign peak      = value[30];
    assign position  = where[30];
endmodule
