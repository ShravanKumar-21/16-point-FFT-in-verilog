`timescale 1ns / 1ps

module fft_tb;

    reg clk;
    reg reset_n;
    
    // Instantiate Top Level
    top_fft_system uut (
        .clk(clk),
        .reset_n(reset_n)
    );
    
    // Clock Generation (100 MHz)
    always #5 clk = ~clk; 
    
    // Variables for parsing output
    integer k;
    reg signed [15:0] real_part;
    reg signed [15:0] imag_part;

    initial begin
        clk = 0;
        reset_n = 0;
        
        $display("==================================================");
        $display("Starting 16-bit FFT Simulation");
        $display("Input: Unit Impulse (Magn 100 at Index 0)");
        $display("==================================================");
        
        #100;
        reset_n = 1; // Release reset
        
        // Wait for Done signal
        wait(uut.state == 3); 
        
        #50; // Wait a few cycles for stability
        
        $display("FFT Complete. Decoding Output...");
        $display("--------------------------------------------------");
        $display("Index |  Real  |  Imag  | Complex Format");
        $display("--------------------------------------------------");

        // Loop through 16 points
        // Note: The flat bus is packed [LSB=Index0 ... MSB=Index15] if defined logically,
        // BUT Verilog loops usually match array indexing. 
        // Our core packs: flat_out[(k*WIDTH) +: WIDTH]. 
        // So k=0 is at bits [15:0].
        
        for (k=0; k<16; k=k+1) begin
            real_part = uut.fft_out_flat_r[(k*16) +: 16];
            imag_part = uut.fft_out_flat_i[(k*16) +: 16];
            
            // Display formatted string
            if (imag_part >= 0)
                $display("  %2d  |  %4d  |  %4d  | %d + j%d", k, real_part, imag_part, real_part, imag_part);
            else
                $display("  %2d  |  %4d  |  %4d  | %d - j%d", k, real_part, imag_part, real_part, -imag_part);
        end
        $display("--------------------------------------------------");
        
        $finish;
    end

endmodule