`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Create Date: 11/26/2025 12:15:32 PM
// Designer Name: Jayaseela pandian A
// Module Name: updown_counter_8bit
// Project Name: 8 bit p down counter
// Target Devices: Time based Devices
// Additional Comments: It was used in many kind of daily uses things like washing machine etc 
// 
//////////////////////////////////////////////////////////////////////////////////


module updown_counter_8bit(
    input  logic        clk,       
    input  logic        rst_n,    
    input  logic        enable,    // when 1, counter updates; when 0, holds
    input  logic        dir,       // direction:1=up,0=down
    input  logic        wrap_en,   // wrap-around when at boundary (1 = wrap, 0 = saturate)
    input  logic        load,      // synchronous load (highest priority after reset)
    input  logic [7:0]  load_val,  // value to load when load==1
    output logic [7:0]  count      
    );
    // priority: reset -> load -> enable -> hold
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= 8'h00;
        end else begin
            if (load) begin
                count <= load_val;
            end else if (enable) begin
                if (dir) begin // count up in this 
                    if (count == 8'hFF) begin
                        if (wrap_en) count <= 8'h00;
                        else          count <= 8'hFF; // saturate
                    end else begin
                        count <= count + 1;
                    end
                end else begin // count down in this
                    if (count == 8'h00) begin
                        if (wrap_en) count <= 8'hFF;
                        else          count <= 8'h00; // saturate
                    end else begin
                        count <= count - 1;
                    end
                end
            end else begin
                count <= count; // hold the process
            end
        end
    end
endmodule
