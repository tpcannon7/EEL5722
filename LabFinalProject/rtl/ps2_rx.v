// ps2_rx.v - PS/2 device-to-host receiver.
//
// A PS/2 frame is 11 bits, sent by the keyboard LSB first, each bit valid on
// the falling edge of the keyboard's clock (10 - 16.7 kHz):
//     start(0)  d0 d1 d2 d3 d4 d5 d6 d7  parity(odd)  stop(1)
//
// Both lines are asynchronous to the 100 MHz clock, so each one goes through
//   1. a two-flip-flop synchroniser (metastability)
//   2. a glitch filter: the filtered value changes only after the input has
//      been stable for 2**FILTER_BITS clocks (1.28 us by default)
// Data is sampled on the falling edge of the filtered clock.
//
// A frame with a wrong start, parity or stop bit is dropped (frame_err).
// If the clock stops in the middle of a frame for 2**TIMEOUT_BITS clocks
// (2.6 ms) the bit counter is cleared, so one lost edge cannot shift every
// later frame.
//
// *** TASK 3: the synchronisers, glitch filters and edge detector are
//     provided; you write the frame receiver at the end of the module.
`default_nettype none
module ps2_rx #(
    parameter FILTER_BITS  = 7,
    parameter TIMEOUT_BITS = 18
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       ps2_clk,
    input  wire       ps2_data,
    output reg  [7:0] code,
    output reg        valid,        // one clock: code holds a good byte
    output reg        frame_err     // one clock: a frame was dropped
);
    // synchronisers
    reg [1:0] c_meta, d_meta;
    always @(posedge clk) begin
        c_meta <= {c_meta[0], ps2_clk};
        d_meta <= {d_meta[0], ps2_data};
    end

    // glitch filters
    reg c_f, d_f;
    reg [FILTER_BITS-1:0] c_cnt, d_cnt;
    always @(posedge clk) begin
        if (rst) begin
            c_f <= 1'b1; d_f <= 1'b1;
            c_cnt <= {FILTER_BITS{1'b0}}; d_cnt <= {FILTER_BITS{1'b0}};
        end else begin
            if (c_meta[1] == c_f)
                c_cnt <= {FILTER_BITS{1'b0}};
            else begin
                c_cnt <= c_cnt + 1'b1;
                if (&c_cnt) c_f <= c_meta[1];
            end
            if (d_meta[1] == d_f)
                d_cnt <= {FILTER_BITS{1'b0}};
            else begin
                d_cnt <= d_cnt + 1'b1;
                if (&d_cnt) d_f <= d_meta[1];
            end
        end
    end

    reg c_prev;
    wire c_fall = c_prev & ~c_f;

    reg [3:0]  nbits;                   // bits received so far, 0..10
    reg [9:0]  sh;                      // the previous 10 bits, oldest in sh[0]
    reg [TIMEOUT_BITS-1:0] idle;        // clocks since the last falling edge

    // ---------------------------------------------------------------------
    // TASK 3 - insert the frame receiver here (see the handout, "PS/2
    // Receiver"). Every clock:
    //   * valid and frame_err default to 0 (they are one-clock pulses)
    //   * c_prev <= c_f
    //   * on c_fall: clear idle, shift d_f into sh from the top, and
    //       - if this is the 11th bit (nbits == 10): check start = 0,
    //         odd parity, stop = 1 on the frame {d_f, sh}; on success
    //         load code and pulse valid, otherwise pulse frame_err;
    //         set nbits back to 0
    //       - otherwise count nbits up
    //   * no edge but a frame in progress: count idle up; when it is all
    //     ones, set nbits to 0 and pulse frame_err (resynchronise)
    //   * rst (synchronous) clears c_prev to 1 and everything else to 0
    // The placeholder below only lets the project build; replace it.
    // ---------------------------------------------------------------------     
    always @(posedge clk) begin
        if (rst) begin
            c_prev <= 1'b1;
        end else begin
            c_prev <= c_f;
        end
    end
    
    wire parity;
    assign parity = (^sh[9:1] == 1'b1);
    
    always @(posedge clk) begin
        if (rst) begin
            nbits <= 0;
            sh <= 0;
            code <= 0;
            idle <= 0;
        end else if (c_fall) begin
            idle <= 0; // clear idle when we see falling edge
            if (nbits == 10) begin // end of frame
                nbits <= 0;
                if ((d_f == 1'b1) && (sh[0] == 1'b0) && parity) begin // check start/stop, parity
                    code <= sh[8:1];
                    valid <= 1'b1;
                end else begin // if invalid frame
                    frame_err <= 1'b1;
                end
            end else begin // shift in every cycle
                sh <= {d_f, sh[9:1]};
                nbits <= nbits + 1'b1;
            end
        end else begin
            if (nbits != 0) begin // timeout check
                if (idle == {TIMEOUT_BITS{1'b1}}) begin // check all 1's not 0's (bug before)
                    idle <= 0;
                    nbits <= 0;
                    sh <= 0;
                    code <= 0;
                    frame_err <= 1'b1;
                end else begin
                    idle <= idle + 1'b1;
                end
            end else begin // helps with the pulse of these signals
                frame_err <= 1'b0;
                valid <= 1'b0;
            end
        end
    end
    
    
    // ------------------------------------------------------ END TASK 3 ----
endmodule
`default_nettype wire
