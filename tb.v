`define PERIOD   10
`define img_zise 307200
`define MAXCYCLE 12000000

module tb;

reg clk,rst;
wire [18:0] addr_out;
reg [11:0] datain;
wire [11:0] dataout;
wire wrt;

reg [31:0] out_cnt = 0;

reg [15:0] img_mem [0:`img_zise - 1];
reg [11:0] output_mem [0:`img_zise - 1];

image_process u_image_process(
    .clk(clk),
    .rst(rst),
    .datain(datain), //640 * 480
    .addr_out(addr_out),
    .dataout(dataout),
//    .d_r(), 
//    .d_g(),
//    .d_b(),
    .en(),
    .wrt(wrt)
);


always #(`PERIOD / 2.0)clk = ~clk;

initial begin
  $display("********************************");
  $display("**      Simulation Start      **");
  $display("********************************");
end 

initial begin
  $readmemh({"00363.dat"}, img_mem);
end

initial begin
  clk    = 0;
  rst    = 1;
  repeat(3)@(posedge clk)rst = 1;
  rst = 0;
end

integer file,i;
initial begin

end

//reg [11:0]datain_delay;
always @(negedge clk) begin
    datain <= img_mem[addr_out];
    // datain <= datain_delay;
    if(wrt)begin
        output_mem[addr_out] <= dataout;
        if(addr_out == 307199)begin // note 307199
            file = $fopen("output_363.hex", "w");
            for (i = 0; i < 307199; i = i + 1) begin
                $fdisplay(file, "%h", output_mem[i]);
            end
            $fdisplay(file, "%h", dataout);
            
            $fclose(file);
            $finish;
        end
    end
end

initial begin
  #(`MAXCYCLE * `PERIOD);
  $display("*************************************");
  $display("                                     ");
  $display(" OOPS, simulation can not finish...  ");
  $display("                                     ");
  $display("*************************************");
  $finish;
end
 
endmodule
