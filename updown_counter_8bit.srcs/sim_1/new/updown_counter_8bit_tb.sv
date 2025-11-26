`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Create Date: 11/26/2025 12:43:07 PM
// Module Name: updown_counter_8bit_tb
//////////////////////////////////////////////////////////////////////////////////

module updown_counter_8bit_tb;

    localparam int WIDTH = 8;
    logic clk;
    logic rst_n;
    logic enable;
    logic dir;
    logic wrap_en;
    logic load;
    logic [7:0] load_val;
    logic [7:0] count; 

    updown_counter_8bit dut (
        .clk(clk),
        .rst_n(rst_n),
        .enable(enable),
        .dir(dir),
        .wrap_en(wrap_en),
        .load(load),
        .load_val(load_val),
        .count(count)
    );

    initial clk = 0;
    always #5 clk = ~clk;
    initial begin
        $dumpfile("updown_counter_wave.vcd");
        $dumpvars(0, tb_updown_counter_8bit);
    end
    logic [7:0] ref_count;

    function automatic logic [7:0] ref_next (
        input logic [7:0] current,
        input logic enable_i,
        input logic dir_i,
        input logic wrap_en_i,
        input logic load_i,
        input logic [7:0] load_val_i
    );
        logic [7:0] tmp;
        if (load_i) begin
            tmp = load_val_i;
        end else if (!enable_i) begin
            tmp = current; // hold
        end else begin
            if (dir_i) begin // up
                if (current == 8'hFF) tmp = wrap_en_i ? 8'h00 : 8'hFF;
                else tmp = current + 1;
            end else begin // down
                if (current == 8'h00) tmp = wrap_en_i ? 8'hFF : 8'h00;
                else tmp = current - 1;
            end
        end
        return tmp;
    endfunction
    // Testing variables
    integer i;
    integer tests;
    integer errors;
    bit seen [0:255];
    integer seen_count;
    task automatic check();
        logic [7:0] expected;
        expected = ref_count;
        tests = tests + 1;
        if (count !== expected) begin
            $display("ERROR @%0t: DUT count=%0h expected=%0h | enable=%b dir=%b wrap=%b load=%b load_val=%0h",
                     $time, count, expected, enable, dir, wrap_en, load, load_val);
            errors = errors + 1;
        end else begin
            if (tests <= 20) $display("OK @%0t: count=%0h (expected=%0h) | en=%b dir=%b wrap=%b load=%b",
                                     $time, count, expected, enable, dir, wrap_en, load);
        end
    endtask

    // Reset and simulation flow
    initial begin
        tests = 0;
        errors = 0;
        seen_count = 0;
        for (i = 0; i < 256; i = i + 1) seen[i] = 0;
        // Initialize signals
        enable = 0; dir = 1; wrap_en = 0; load = 0; load_val = 8'h00;
        rst_n = 1;
        #1;
        // apply reset 
        rst_n = 0;
        #20;
        rst_n = 1;
        ref_count = 8'h00;

        load_val = 8'hAA; load = 1; enable = 0; dir = 1; wrap_en = 0;
        @(posedge clk);
        ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val);
        check();
        load = 0; #1;
        //Saturation (count up, wrap disabled)
        load_val = 8'hFE; load = 1; @(posedge clk);
        ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val);
        check();
        load = 0;
        // enable counting up, wrap disabled
        enable = 1; dir = 1; wrap_en = 0;
        @(posedge clk); ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val); check(); // FE->FF
        @(posedge clk); ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val); check(); // FF->FF (saturate)

        //Wrap test (count up)
        load_val = 8'hFE; load = 1; @(posedge clk);
        ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val);
        check();
        load = 0;
        wrap_en = 1; dir = 1; enable = 1;
        @(posedge clk); ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val); check(); // FE->FF
        @(posedge clk); ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val); check(); // FF->00

        //Count down saturation/wrap
        load_val = 8'h01; load = 1; @(posedge clk);
        ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val);
        check();
        load = 0;
        dir = 0; wrap_en = 0; enable = 1; // count down, no wrap
        @(posedge clk); ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val); check(); 
        @(posedge clk); ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val); check(); 
        // Now enable wrap and go down:
        wrap_en = 1;
        @(posedge clk); ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val); check(); 
        for (i = 0; i < 64; i = i + 1) begin
            // randomly pick inputs
            enable = $urandom_range(0,1);
            dir    = $urandom_range(0,1);
            wrap_en= $urandom_range(0,1);
            if ($urandom_range(0,99) < 8) begin
                //load a random value
                load = 1;
                load_val = $urandom_range(0,255);
            end else begin
                load = 0;
            end
            @(posedge clk);
            ref_count = ref_next(ref_count, enable, dir, wrap_en, load, load_val);
            check();
            // mark seen
            if (!seen[count]) begin seen[count] = 1; seen_count = seen_count + 1; end
        end
        // Long randomized run
        for (i = 0; i < 2000; i = i + 1) begin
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
            check();
            if (!seen[count]) begin seen[count] = 1; seen_count = seen_count + 1; end
        end
        $display("==================================================");
        $display("TOTAL TESTS  : %0d", tests);
        $display("TOTAL ERRORS : %0d", errors);
        $display("DISTINCT COUNTS OBSERVED : %0d / 256", seen_count);
        if (errors == 0) $display("RESULT: ALL TESTS PASSED");
        else $display("RESULT: SOME TESTS FAILED");
        $display("==================================================");

        #50 $finish;
    end

endmodule