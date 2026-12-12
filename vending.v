module vending_machine (
    input  wire        clk,
    input  wire        rst_n,          // Active-low asynchronous reset
    input  wire [7:0]  coin_in,        // Coin/note value in INR (e.g., 1, 2, 5, 10, 20)
    input  wire        coin_valid,     // High for 1 clock cycle when valid INR is inserted
    input  wire [3:0]  item_sel,       // Product selection (0 to 9)
    input  wire        buy_btn,        // Pulse to initiate purchase
    input  wire        cancel_btn,     // Pulse to cancel transaction and refund INR
    
    output reg  [9:0]  dispense_en,    // One-hot motor control for 10 products
    output reg  [15:0] change_out,     // Change amount to return in INR
    output reg         change_valid,   // High for 1 clock cycle when change is ready
    output reg  [15:0] current_bal,    // Current inserted balance in INR (for display)
    output reg         err_insuff_funds,
    output reg         err_out_of_stock
);

    // FSM States
    localparam IDLE          = 3'd0;
    localparam ACCUMULATE    = 3'd1;
    localparam CHECK_ITEM    = 3'd2;
    localparam DISPENSE      = 3'd3;
    localparam RETURN_CHANGE = 3'd4;

    reg [2:0] state, next_state;

    // Product Prices (in INR) and Stock Arrays (10 items)
    reg [15:0] item_price [0:9];
    reg [3:0]  item_stock [0:9];

    integer i;
    initial begin
        item_price[0] = 16'd10;   // ₹10
        item_price[1] = 16'd15;   // ₹15
        item_price[2] = 16'd20;   // ₹20
        item_price[3] = 16'd25;   // ₹25
        item_price[4] = 16'd30;   // ₹30
        item_price[5] = 16'd40;   // ₹40
        item_price[6] = 16'd50;   // ₹50
        item_price[7] = 16'd60;   // ₹60
        item_price[8] = 16'd80;   // ₹80
        item_price[9] = 16'd100;  // ₹100

        for (i = 0; i < 10; i = i + 1) begin
            item_stock[i] = 4'd10; // 10 units per slot initially
        end
    end

    // State Register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Next-State Logic
    always @(*) begin
        next_state = state;
        case (state)
            IDLE: begin
                if (coin_valid && (coin_in > 8'd0))
                    next_state = ACCUMULATE;
            end

            ACCUMULATE: begin
                if (cancel_btn)
                    next_state = RETURN_CHANGE;
                else if (buy_btn && (item_sel < 4'd10))
                    next_state = CHECK_ITEM;
            end

            CHECK_ITEM: begin
                if (item_stock[item_sel] == 4'd0)
                    next_state = ACCUMULATE;
                else if (current_bal < item_price[item_sel])
                    next_state = ACCUMULATE;
                else
                    next_state = DISPENSE;
            end

            DISPENSE: begin
                next_state = RETURN_CHANGE;
            end

            RETURN_CHANGE: begin
                next_state = IDLE;
            end

            default: next_state = IDLE;
        endcase
    end

    // Datapath & Output Logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_bal      <= 16'd0;
            dispense_en      <= 10'd0;
            change_out       <= 16'd0;
            change_valid     <= 1'b0;
            err_insuff_funds <= 1'b0;
            err_out_of_stock <= 1'b0;
        end else begin
            dispense_en  <= 10'd0;
            change_valid <= 1'b0;

            case (state)
                IDLE: begin
                    current_bal <= 16'd0;
                    change_out  <= 16'd0;
                    if (coin_valid && (coin_in > 8'd0)) begin
                        current_bal      <= {8'd0, coin_in};
                        err_insuff_funds <= 1'b0;
                        err_out_of_stock <= 1'b0;
                    end
                end

                ACCUMULATE: begin
                    if (coin_valid && (coin_in > 8'd0)) begin
                        current_bal      <= current_bal + {8'd0, coin_in};
                        err_insuff_funds <= 1'b0;
                        err_out_of_stock <= 1'b0;
                    end
                end

                CHECK_ITEM: begin
                    if (item_stock[item_sel] == 4'd0) begin
                        err_out_of_stock <= 1'b1;
                    end else if (current_bal < item_price[item_sel]) begin
                        err_insuff_funds <= 1'b1;
                    end
                end

                DISPENSE: begin
                    dispense_en[item_sel] <= 1'b1;
                    item_stock[item_sel]  <= item_stock[item_sel] - 4'd1;
                    current_bal           <= current_bal - item_price[item_sel];
                end

                RETURN_CHANGE: begin
                    if (current_bal > 16'd0) begin
                        change_out   <= current_bal;
                        change_valid <= 1'b1;
                        current_bal  <= 16'd0;
                    end
                end
            endcase
        end
    end

endmodule