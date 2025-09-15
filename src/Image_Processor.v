module Image_Processor(
    input clk,
    input rst,
    input ready,
    input [31:0] datain,
    output [18:0] addr_out,
    output reg [31:0] dataout,
    output reg en,
    output reg done,
    output reg [3:0] wrt 
);

parameter RESET = 4'd0, IDLE = 4'd1, INPUT = 4'd2, INPUT_RESET = 4'd3, CAL = 4'd4, RESET_CNT = 4'd5, 
          READ = 4'd6, CORRECTION = 4'd7, CORR_RESET = 4'd8, DONE = 4'd15;
          
reg [3:0] state;
reg [3:0] next_state;

reg [29:0] r_total; //ceil(log2(307200*15)) = 29
reg [29:0] g_total; //ceil(log2(307200*15)) = 29
reg [29:0] b_total; //ceil(log2(307200*15)) = 29
reg [16:0] cnt; //ceil(log2(307200)) = 17

reg [12:0] m_r; //(30bit) / 17bit = 13bit 
reg [17:0] d_r; //gain
reg [12:0] m_g; //(24bit + 1bit(round)) / 19bit = 6bit 
reg [17:0] d_g;
reg [12:0] m_b; //(24bit + 1bit(round)) / 19bit = 6bit 
reg [17:0] d_b;

wire [12:0] m_r_wire, m_g_wire, m_b_wire;
assign m_r_wire = r_total / 2073600;
assign m_g_wire = g_total / 2073600;
assign m_b_wire = b_total / 2073600;

wire [7:0] r_ch;
wire [7:0] g_ch;
wire [7:0] b_ch;

wire [7:0] r_out;
wire [7:0] g_out;
wire [7:0] b_out;

wire [25:0] r;
wire [7:0] g;
wire [25:0] b;
assign r = r_ch * d_r;
assign g = g_ch;
assign b = b_ch * d_b;
wire [20:0] r_2;
wire [20:0] b_2;
assign r_2 = r >> 5;
assign b_2 = b >> 5;

assign r_ch = datain[23:16];
assign g_ch = datain[15:8];
assign b_ch = datain[7:0];
assign r_out = (r_2 > 20'd255) ? 8'd255 : r_2[7:0];
assign g_out = (g > 8'd255) ? 8'd255 : g;
assign b_out = (b_2 > 20'd255) ? 8'd255 : b_2[7:0];

reg [1:0] count; 
reg [4:0] chunk;
reg check_ready;
reg remember;

always @(posedge clk) begin //state
    if(rst)begin
        state <= RESET;
    end else begin
        state <= next_state;
    end
end

always @(*) begin //next_state
    case(state)
        RESET:
        begin
            if(ready==1 && check_ready==0)
            begin
                next_state = INPUT;
            end
            else
            begin
                next_state = RESET;
            end
        end
        INPUT:
        begin
            if(cnt == 103679)
            begin
                next_state = INPUT_RESET;
            end
            else next_state = INPUT;
        end
        INPUT_RESET:
        begin
            if(chunk >= 5'd19)
            begin
                next_state = CAL;
            end
            else
            begin
                next_state = RESET;
            end
        end
        CAL:begin
            if(cnt == 9) next_state = RESET_CNT; //RESET_CNT
            else next_state = CAL;
        end
        RESET_CNT: next_state = READ;
        READ:
        begin
            if(ready==1 && check_ready==0)
            begin
                next_state = CORRECTION;
            end
            else
            begin
                next_state = READ;
            end
        end
        CORRECTION:begin
            if(cnt == 103680) next_state = CORR_RESET;
            else next_state = READ;
        end
        CORR_RESET:
        begin
            if(chunk >= 5'd19)
            begin
                next_state = DONE;
            end
            else
            begin
                next_state = RESET_CNT;
            end
        end
        DONE: next_state = DONE;
        default: next_state = IDLE;
    endcase
end

always @(posedge clk) begin //rgb_total
    if(rst)begin
        r_total <= 0;
        g_total <= 0;
        b_total <= 0;
    end else begin
        if(state == INPUT)begin
            r_total <= r_total + r_ch;
            g_total <= g_total + g_ch;
            b_total <= b_total + b_ch;
        end
    end
end

always @(posedge clk) begin //m_r m_g m_b m_ave
    if(rst)begin
        m_r <= 0;
        m_g <= 0;
        m_b <= 0;
    end else begin
        if(state == CAL)begin
            case(cnt)
                0: m_r <= m_r_wire == 0 ? 1 : m_r_wire;
                1: m_g <= m_g_wire == 0 ? 1 : m_g_wire;
                2: m_b <= m_b_wire == 0 ? 1 : m_b_wire;
                3: d_r <= m_g;
                4: d_r <= d_r << 5;
                5: d_r <= d_r / m_r;
                6: d_g <= 1; // if(d_r > 20) d_r <= 20; 
                7: d_b <= m_g;
                8: d_b <= d_b << 5;
                9: d_b <= d_b / m_b;
            endcase
        end
    end
end

always @(posedge clk) begin//new
    if(rst)begin
        wrt <= 0;
        en <= 1;
        count<= 0;
    end else begin
        if(state == CORRECTION)begin
            if(count == 0)begin
                count <= count + 1;
            end else if(count == 1)begin
                count <= count + 1;
                dataout <= {r_out, g_out, b_out};
            end else if(count == 2)begin
                count <= count + 1;
                wrt <= 15;
            end else begin
                count <= 0;
                wrt <= 0;
            end
        end
        else
        begin
            wrt <= 0;
        end
    end
end

always @(posedge clk) begin//new
    if(rst)begin
        chunk <= 0;
        remember <= 0;
    end else begin
        if(state == RESET && remember== 0)
        begin
            chunk <= 0;
            remember = 1;
        end
        else if(state == INPUT_RESET)
        begin
            chunk <= chunk + 1;
        end
        else if(state == CAL && remember== 1)
        begin
            chunk <= 0;
            remember <= 0;
        end
        else if(state == CORR_RESET)
        begin
            chunk <= chunk + 1;
        end
        else
        begin
            chunk <= chunk;
        end
    end
end

always @(posedge clk) begin//new
    if(rst)begin
        done <= 0;
        check_ready<=0;
    end else begin
        if(state == INPUT_RESET)
        begin
            done <= 1;
            check_ready <= 1;
        end
        else if(state == CORR_RESET)
        begin
            done <= 1;
            check_ready <= 1;
        end
        
        if(ready==0 && check_ready==1)
        begin
            check_ready <= 0;
            done <= 0;
        end
    end
end

always @(posedge clk) begin //cnt
    if(rst)begin
        cnt <= 0;
    end else begin
        case(state)
            INPUT: cnt <= cnt + 1;
            INPUT_RESET: cnt <= 0;
            CAL: cnt <= cnt + 1;
            RESET_CNT: cnt <= 0;
            CORRECTION:
            begin
                if(count == 3)begin
                    cnt <= cnt + 1;
                end else begin
                    cnt <= cnt;
                end
            end
        endcase
    end
end

assign addr_out = {cnt, 2'b00}; //addr_out

endmodule