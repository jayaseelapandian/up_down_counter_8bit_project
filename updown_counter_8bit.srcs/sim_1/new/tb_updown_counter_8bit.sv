`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Create Date: 11/26/2025 12:44:09 PM
// Module Name: tb_updown_counter_8bit
//////////////////////////////////////////////////////////////////////////////////


module tb_updown_counter_8bit;

    // signals
    logic clk;
    logic rst_n;
    logic enable;
    logic dir;
    logic wrap_en;
    logic load;
    logic [7:0] load_val;
    logic [7:0] count;

    // instantiate DUT
    updown_counter_8bit dut (
        .clk(clk), .rst_n(rst_n),
        .enable(enable), .dir(dir),
        .wrap_en(wrap_en),
        .load(load), .load_val(load_val),
        .count(count)
    );

    // clock
    initial clk = 0;
    always #5 clk = ~clk; // 10 ns period

    // waveform dump
    initial begin
        $dumpfile("updown_counter_wave.vcd");
        $dumpvars(0, tb_updown_counter_8bit);
    end

    // reference counter
    logic [7:0] ref_count;
    function logic [7:0] ref_next (input logic [7:0] cur,
                                   input logic en, input logic d,
                                   input logic w, input logic ld,
                                   input logic [7:0] lval);
        logic [7:0] tmp;
        if (ld) tmp = lval;
        else if (!en) tmp = cur;
        else if (d) begin
            if (cur == 8'hFF) tmp = w ? 8'h00 : 8'hFF;
            else tmp = cur + 1;
        end else begin
            if (cur == 8'h00) tmp = w ? 8'hFF : 8'h00;
            else tmp = cur - 1;
        end
        return tmp;
    endfunction

    integer i;
    integer errors = 0;
    integer tests = 0;

    initial begin
        // init
        enable = 0; dir = 1; wrap_en = 0; load = 0; load_val = 8'h00;
        rst_n = 1; #1;
        // apply reset synchronously (we use synchronous reset)
        rst_n = 0; @(posedge clk);
        rst_n = 1; @(posedge clk);

        ref_count = 8'h00;

        // simple directed tests
        load_val = 8'hAA; load = 1; enable = 0; @(posedge clk);
        ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val); tests++; if (count !== ref_count) errors++;
        load = 0;

        // small random tests
        for (i = 0; i < 200; i = i + 1) begin
            enable   = $urandom_range(0,1);
            dir      = $urandom_range(0,1);
            wrap_en  = $urandom_range(0,1);
            if ($urandom_range(0,99) < 5) begin
                load = 1;
                load_val = $urandom_range(0,255);
            end else begin
                load = 0;
            end
            @(posedge clk);
            ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val);
            tests = tests + 1;
            if (count !== ref_count) begin
                $display("ERROR @%0t: DUT=%0h EXP=%0h en=%b dir=%b wrap=%b load=%b lval=%0h", $time, count, ref_count, enable, dir, wrap_en, load, load_val);
                errors = errors + 1;
            end
        end

        $display("TESTS=%0d ERRORS=%0d", tests, errors);
        #10 $finish;
    end

endmodule
