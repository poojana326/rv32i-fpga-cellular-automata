`timescale 1ns / 1ps

module SevenSegDecoder (
    input  logic        clk,
    input  logic [31:0] data,
    output logic [6:0]  seg,
    output logic [7:0]  an
);

    logic [12:0] counter;
    logic [2:0]  an_to_display;
    logic [3:0]  nibble_to_display;

    always_comb begin
        case (nibble_to_display)
            4'h0:    seg = 7'b1000000;
            4'h1:    seg = 7'b1111001;
            4'h2:    seg = 7'b0100100;
            4'h3:    seg = 7'b0110000;
            4'h4:    seg = 7'b0011001;
            4'h5:    seg = 7'b0010010;
            4'h6:    seg = 7'b0000010;
            4'h7:    seg = 7'b1111000;
            4'h8:    seg = 7'b0000000;
            4'h9:    seg = 7'b0010000;
            4'hA:    seg = 7'b0001000;
            4'hB:    seg = 7'b0000011;
            4'hC:    seg = 7'b1000110;
            4'hD:    seg = 7'b0100001;
            4'hE:    seg = 7'b0000110;
            4'hF:    seg = 7'b0001110;
            default: seg = 7'b1111111;
        endcase
    end

    initial begin
        counter       = '0;
        an_to_display = '0;
    end

    always_ff @(posedge clk) begin
        counter <= counter + 13'd1;
        if (counter == 13'd0) begin
            an_to_display <= an_to_display + 3'd1;
        end

        case (an_to_display)
            3'b000: begin nibble_to_display <= data[31:28]; an <= ~8'h80; end
            3'b001: begin nibble_to_display <= data[27:24]; an <= ~8'h40; end
            3'b010: begin nibble_to_display <= data[23:20]; an <= ~8'h20; end
            3'b011: begin nibble_to_display <= data[19:16]; an <= ~8'h10; end
            3'b100: begin nibble_to_display <= data[15:12]; an <= ~8'h08; end
            3'b101: begin nibble_to_display <= data[11:8];  an <= ~8'h04; end
            3'b110: begin nibble_to_display <= data[7:4];   an <= ~8'h02; end
            3'b111: begin nibble_to_display <= data[3:0];   an <= ~8'h01; end
            default: begin nibble_to_display <= 4'h0;       an <= 8'hFF;  end
        endcase
    end

endmodule
