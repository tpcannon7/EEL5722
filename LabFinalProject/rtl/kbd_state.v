// kbd_state.v - PS/2 scan code set 2 decoder that keeps one "is held" bit for
// each of the ten game keys. Several keys can be held at the same time; the
// module does not remember "the last key", it tracks every key separately.
//
//   make  code        : key went down      e.g. 1D          (W)
//   break code        : F0, then the code  e.g. F0 1D
//   extended make     : E0, then the code  e.g. E0 75       (Up arrow)
//   extended break    : E0 F0, then code   e.g. E0 F0 75
//   typematic repeat  : the make code again while held - harmless here
//
//   bit  button     key          code
//    0   P1_UP      W            1D
//    1   P1_DOWN    S            1B
//    2   P1_LEFT    A            1C
//    3   P1_RIGHT   D            23
//    4   P1_ACT     F            2B
//    5   P2_UP      Up arrow     E0 75
//    6   P2_DOWN    Down arrow   E0 72
//    7   P2_LEFT    Left arrow   E0 6B
//    8   P2_RIGHT   Right arrow  E0 74
//    9   P2_ACT     Enter        5A      (main Enter; keypad Enter is E0 5A)
//
// Arrows and Enter are accepted with or without E0: on the Basys3 the arrows
// were seen not to work when E0 was required (the USB-to-PS/2 bridge may drop
// it), so keypad 8/2/4/6 and keypad Enter also act as player 2's keys.
// W A S D F must arrive without E0. Codes that are not in the table only clear the prefix
// flags. AA (keyboard self-test passed, sent after power-up or re-plug)
// clears all keys, because any break codes were lost with the power.
//
// *** TASK 4: complete the decoder and the key-state register.
`default_nettype none
module kbd_state (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] code,
    input  wire       valid,
    output reg  [9:0] keys
);
    reg ext;        // E0 seen (the next code is an extended key)
    reg brk;        // F0 seen (the next code is a key release)

    reg [3:0] idx;  // which of the ten keys 'code' is (0..9)
    reg       hit;  // 1 if 'code' (with ext) is one of the ten game keys

    // ---------------------------------------------------------------------
    // TASK 4a - combinational decoder: from {ext, code} set hit and idx
    // using the table at the top of this file. Remember that the arrows
    // and Enter must be accepted with OR without the E0 prefix.
    // ---------------------------------------------------------------------

    localparam P1_UP = 8'h1D;
    localparam P1_DOWN = 8'h1B;
    localparam P1_LEFT = 8'h1C;
    localparam P1_RIGHT = 8'h23;
    localparam P1_ACT = 8'h2B;
    
    localparam P2_UP = 8'h75;
    localparam P2_DOWN = 8'h72;
    localparam P2_LEFT = 8'h6B;
    localparam P2_RIGHT = 8'h74;
    localparam P2_ACT = 8'h5A;
    
    localparam BRK = 8'hF0;
    localparam EXT = 8'hE0;
    localparam AA = 8'hAA;
    
    reg brk_fnd, ext_fnd, aa_fnd;
    
    always @(*) begin
        hit = 1'b1;
        idx = 4'b0;
        brk_fnd = 1'b0;
        ext_fnd = 1'b0;
        aa_fnd = 1'b0;
        
        casez ({ext, code}) // casez not case so can use dont cares (kept using 1'bx in case which doenst work)
            {1'b0, P1_UP}: idx = 4'd0;
            {1'b0, P1_DOWN}: idx = 4'd1;
            {1'b0, P1_LEFT}: idx = 4'd2;
            {1'b0, P1_RIGHT}: idx = 4'd3;
            {1'b0, P1_ACT}: idx = 4'd4;            
            {1'b?, P2_UP}: idx = 4'd5;
            {1'b?, P2_DOWN}: idx = 4'd6;
            {1'b?, P2_LEFT}: idx = 4'd7;
            {1'b?, P2_RIGHT}: idx = 4'd8;
            {1'b?, P2_ACT}: idx = 4'd9;
            {1'b?, BRK}: begin
                hit = 1'b0;
                brk_fnd = 1'b1;
            end
            {1'b?, EXT}: begin
                hit = 1'b0;
                ext_fnd = 1'b1;
            end
            {1'b?, AA}: begin
                hit = 1'b0;
                aa_fnd = 1'b1;
            end
            default: hit = 1'b0;
        endcase
    end
    // ----------------------------------------------------- END TASK 4a ----

    // ---------------------------------------------------------------------
    // TASK 4b - key-state register. Only act when valid is high:
    //   E0          -> remember ext
    //   F0          -> remember brk
    //   other code  -> if hit: keys[idx] becomes 1 for a make, 0 for a
    //                  break; else if it is AA with no prefix: clear all
    //                  keys; in every case clear ext and brk
    //   rst (synchronous) clears keys, ext and brk
    // The placeholder below only lets the project build; replace it.
    // ---------------------------------------------------------------------
    
    always @(posedge clk) begin
        if (rst) begin
            keys <= 0;
            ext <= 0;
            brk <= 0;
        end else if (valid) begin
            if ((ext == 1'b0) && (brk == 1'b0) && aa_fnd) begin
                keys <= 0;
                ext <= 0;
                brk <= 0;
            end else if (brk_fnd) begin
                brk <= 1'b1;
            end else if (ext_fnd) begin
                ext <= 1'b1;
            end else if (hit == 1'b1) begin
                keys[idx] <= ~brk;
                brk <= 0;
                ext <= 0;
            end else begin
                brk <= 0;
                ext <= 0;
            end
        end
    end
    
    // ----------------------------------------------------- END TASK 4b ----
endmodule
`default_nettype wire
