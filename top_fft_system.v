`timescale 1ns / 1ps

module top_fft_system(
    input clk,
    input reset_n
);

    localparam INTERNAL_WIDTH = 16; 
    localparam INPUT_WIDTH = 32;

    localparam S_IDLE = 0;
    localparam S_READ_RAM = 1;
    localparam S_COMPUTE = 2;
    localparam S_DONE = 3;
    
    reg [2:0] state;
    reg [4:0] addr_ptr;
    reg start_fft;
    wire fft_done;
    
    wire [INPUT_WIDTH-1:0] ram_dout;
    
    reg signed [16*INTERNAL_WIDTH-1:0] fft_in_flat_r;
    reg signed [16*INTERNAL_WIDTH-1:0] fft_in_flat_i;
    wire signed [16*INTERNAL_WIDTH-1:0] fft_out_flat_r;
    wire signed [16*INTERNAL_WIDTH-1:0] fft_out_flat_i;

    reg bram_en;
    wire [3:0] bram_addr;
    assign bram_addr = addr_ptr[3:0];

    // =================================================================
    // 1. INFERRED MEMORY (Reading External File)
    // =================================================================
    reg [31:0] rom [0:15];
    reg [31:0] rom_out;
    
    initial begin
        // This command looks for "rom_init.mem" in the simulation directory.
        // We will ensure Vivado puts it there in Step 2.
        $readmemh("rom_init.mem", rom);
    end
    
    always @(posedge clk) begin
        if (bram_en)
            rom_out <= rom[bram_addr];
    end
    assign ram_dout = rom_out;

    // =================================================================
    // 2. STATE MACHINE
    // =================================================================
    function [3:0] bit_reverse(input [3:0] in);
        begin
            bit_reverse = {in[0], in[1], in[2], in[3]};
        end
    endfunction
    
    reg [3:0] rev_addr;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= S_IDLE;
            addr_ptr <= 0;
            bram_en <= 0;
            start_fft <= 0;
            fft_in_flat_r <= 0;
            fft_in_flat_i <= 0;
        end else begin
            case (state)
                S_IDLE: begin
                    addr_ptr <= 0;
                    bram_en <= 1;
                    state <= S_READ_RAM;
                end
                
                S_READ_RAM: begin
                    if (addr_ptr > 0 && addr_ptr <= 16) begin
                         rev_addr = bit_reverse(addr_ptr-1);
                         fft_in_flat_r[(rev_addr*INTERNAL_WIDTH) +: INTERNAL_WIDTH] <= ram_dout[31:16]; 
                         fft_in_flat_i[(rev_addr*INTERNAL_WIDTH) +: INTERNAL_WIDTH] <= ram_dout[15:0];
                    end
                    
                    if (addr_ptr == 17) begin
                        bram_en <= 0;
                        state <= S_COMPUTE;
                        start_fft <= 1;
                    end else begin
                        addr_ptr <= addr_ptr + 1;
                    end
                end
                
                S_COMPUTE: begin
                    start_fft <= 0;
                    if (fft_done) 
                        state <= S_DONE;
                end
                
                S_DONE: begin
                    state <= S_DONE;
                end
            endcase
        end
    end

    // =================================================================
    // 3. FFT CORE
    // =================================================================
    fft_16point_core #(.WIDTH(INTERNAL_WIDTH)) u_fft (
        .clk(clk),
        .rst(!reset_n),
        .start(start_fft),
        .flat_in_r(fft_in_flat_r),
        .flat_in_i(fft_in_flat_i),
        .done(fft_done),
        .flat_out_r(fft_out_flat_r),
        .flat_out_i(fft_out_flat_i)
    );

endmodule