// binary2bcd.v - algorithmic (shift-and-add-3, "double dabble") conversion of
// a 7-bit binary number 0..99 into two binary-coded decimal digits.
//
//   start  : sampled in IDLE; when high, 'in' is latched and a conversion
//            begins (holding start high converts continuously)
//   bcd1   : tens digit  } registered; they change only when a conversion
//   bcd0   : ones digit  } finishes, so they never show a half-done value
//   done   : one clock when bcd1 / bcd0 have just been updated
//   count, state : exposed for testbenches only
//
// A conversion must finish within 64 clocks of start (the scores are drawn
// on screen; they change during vertical blanking, which is far longer).
//
// *** TASK 8: complete this module. Keep the port list exactly as it is.
// Inputs above 99 are outside the specification (the tens digit would need
// more than 4 bits); the engine saturates every score at 99.
`default_nettype none
module binary2bcd (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [6:0] in,
    output reg  [3:0] bcd1,
    output reg  [3:0] bcd0,
    output reg        done,
    output wire [2:0] count,
    output wire [1:0] state
);
    // ---------------------------------------------------------------------
    // TASK 8 - design the converter here (see the handout, "Binary to BCD").
    // Requirements:
    //   * algorithmic: shift-and-add-3 ("double dabble"), one shift per
    //     state-machine step - NOT a lookup table or a / and % operator
    //   * a state machine with an idle state that waits for start
    //   * bcd1 / bcd0 are registers that change ONLY when a conversion has
    //     finished (they are drawn on the screen while you work)
    //   * done pulses for one clock when bcd1 / bcd0 have been updated
    //   * rst is synchronous and clears bcd1 / bcd0 to 0
    //   * count and state show your step counter and state register
    // Also write tb_binary2bcd.v (required, see the rubric).
    // The placeholder below only lets the project build; replace it.
    // ---------------------------------------------------------------------
    
    localparam [1:0] IDLE = 2'b00, ADD = 2'b01, SHIFT = 2'b10, DONE = 2'b11;
    
    reg [1:0] curr_st, next_st;
    
    reg [6:0] num_2_conv;
    reg [2:0] step_cnt;
    reg [3:0] tens, ones;
    wire conv_done;
    
    wire ones_more_than_5, tens_more_than_5;
    assign ones_more_than_5 = (ones >= 4'd5);
    assign tens_more_than_5 = (tens >= 4'd5);
    
    wire shift_done;
    assign shift_done = (step_cnt == 3'd6);
    
    always @(posedge clk) begin : curr_st_reg
        if (rst) begin
            curr_st <= IDLE;
        end else begin 
            curr_st <= next_st;
        end
    end
    
    always @(*) begin : next_st_comb
        next_st = curr_st;
        
        case(curr_st)
            IDLE: begin
                if (start) begin
                    next_st = ADD;
                end
            end
            ADD: begin
                next_st = SHIFT;
            end
            SHIFT: begin
                if (shift_done) begin
                    next_st = DONE;
                end else begin
                    next_st = ADD;
                end
            end
            DONE: next_st = IDLE;
        endcase
    end
    
    always @(posedge clk) begin : latch_in_reg
        if (rst) begin
            num_2_conv <= 0;
        end else if (start && curr_st == IDLE) begin
            num_2_conv <= in;
        end else if (curr_st == SHIFT) begin
            num_2_conv <= {num_2_conv[5:0], 1'b0};
        end
    end
    
    always @(posedge clk) begin
        if (rst) begin
            tens <= 0;
            ones <= 0;
            step_cnt <= 0;
        end else if (curr_st == SHIFT) begin
            step_cnt <= step_cnt + 1'b1;
            ones <= {ones[2:0], num_2_conv[6]}; // bit slice [2:0] to take bottom three bits and shift to left not [3:1]
            tens <= {tens[2:0], ones[3]};
        end else if (curr_st == ADD) begin
            if (ones_more_than_5) begin
                ones <= ones + 4'd3;
            end
            if (tens_more_than_5) begin
                tens <= tens + 4'd3;
            end
        end else if (curr_st == IDLE) begin
            step_cnt <= 0;
            tens <= 0;
            ones <= 0;
        end
    end
    
    always @(posedge clk) begin : bcd_out_reg
        if (rst) begin
            bcd0 <= 0;
            bcd1 <= 0;
            done <= 0;
        end else if (conv_done) begin
            done <= 1'b1;
            bcd1 <= tens;
            bcd0 <= ones;
        end else begin
            done <= 0;
        end
    end
    
    
    assign conv_done = (curr_st == DONE);

    assign count = step_cnt;
    assign state = curr_st;
    // ------------------------------------------------------ END TASK 8 ----
endmodule
`default_nettype wire
