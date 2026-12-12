module tb_vending_machine;

    // Testbench signals
    reg        clk;
    reg        rst_n;
    reg  [7:0] coin_in;
    reg        coin_valid;
    reg  [3:0] item_sel;
    reg        buy_btn;
    reg        cancel_btn;

    wire [9:0]  dispense_en;
    wire [15:0] change_out;
    wire        change_valid;
    wire [15:0] current_bal;
    wire        err_insuff_funds;
    wire        err_out_of_stock;

    // Instantiate DUT
    vending_machine dut (
        .clk              (clk),
        .rst_n            (rst_n),
        .coin_in          (coin_in),
        .coin_valid       (coin_valid),
        .item_sel         (item_sel),
        .buy_btn          (buy_btn),
        .cancel_btn       (cancel_btn),
        .dispense_en      (dispense_en),
        .change_out       (change_out),
        .change_valid     (change_valid),
        .current_bal      (current_bal),
        .err_insuff_funds (err_insuff_funds),
        .err_out_of_stock (err_out_of_stock)
    );

    // 100 MHz clock (10 ns period)
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Helper task: insert a coin/note for 1 clock cycle
    task insert_coin(input [7:0] amt);
        begin
            @(negedge clk);
            coin_in    = amt;
            coin_valid = 1'b1;
            @(posedge clk);
            @(negedge clk);
            coin_in    = 8'd0;
            coin_valid = 1'b0;
        end
    endtask

    // Helper task: pulse buy_btn for a selected item
    task press_buy(input [3:0] sel);
        begin
            @(negedge clk);
            item_sel = sel;
            buy_btn  = 1'b1;
            @(posedge clk);
            @(negedge clk);
            buy_btn  = 1'b0;
        end
    endtask

    // Helper task: pulse cancel_btn
    task press_cancel;
        begin
            @(negedge clk);
            cancel_btn = 1'b1;
            @(posedge clk);
            @(negedge clk);
            cancel_btn = 1'b0;
        end
    endtask

    // Dump VCD for GTKWave
    initial begin
        $dumpfile("vending_machine.vcd");
        $dumpvars(0, tb_vending_machine);
    end

    // Stimulus sequence
    initial begin
        // Initialize inputs
        rst_n      = 1'b0;
        coin_in    = 8'd0;
        coin_valid = 1'b0;
        item_sel   = 4'd0;
        buy_btn    = 1'b0;
        cancel_btn = 1'b0;

        // Monitor key signals in console
        $monitor("t=%0t | rst_n=%b state=%0d bal=%0d sel=%0d buy=%b cancel=%b | disp=%b chg=%0d (vld=%b) err_f=%b err_s=%b",
                 $time, rst_n, dut.state, current_bal, item_sel, buy_btn, cancel_btn,
                 dispense_en, change_out, change_valid, err_insuff_funds, err_out_of_stock);

        // 1. Reset check
        #12;
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        // 2. Exact balance purchase: Item 2 costs INR 20
        $display("\n--- Test 1: Exact purchase (Item 2, price 20) ---");
        insert_coin(8'd20);
        press_buy(4'd2);
        repeat (4) @(posedge clk);

        // 3. Overpayment + change return: Insert 20 + 20 = 40, Item 4 costs INR 30 -> expect 10 change
        $display("\n--- Test 2: Purchase with change (Item 4, price 30, paid 40) ---");
        insert_coin(8'd20);
        insert_coin(8'd20);
        press_buy(4'd4);
        repeat (5) @(posedge clk);

        // 4. Insufficient funds then top-up: Insert 10, try Item 3 (price 25), then add 20
        $display("\n--- Test 3: Insufficient funds recovery (Item 3, price 25) ---");
        insert_coin(8'd10);
        press_buy(4'd3);
        repeat (3) @(posedge clk);
        insert_coin(8'd20); // Balance becomes 30, clears err_insuff_funds
        press_buy(4'd3);
        repeat (5) @(posedge clk);

        // 5. Cancel transaction and refund: Insert 20 + 5 = 25, cancel
        $display("\n--- Test 4: Cancel and refund (25 inserted) ---");
        insert_coin(8'd20);
        insert_coin(8'd5);
        press_cancel();
        repeat (4) @(posedge clk);

        // 6. Out of stock test: Item 0 starts with 10 units; buy 10 times, then try 11th time
        $display("\n--- Test 5: Deplete Item 0 stock and test out-of-stock error ---");
        repeat (10) begin
            insert_coin(8'd10);
            press_buy(4'd0);
            repeat (4) @(posedge clk);
        end

        // 11th attempt when item_stock[0] == 0
        insert_coin(8'd10);
        press_buy(4'd0);
        repeat (3) @(posedge clk);

        // Cancel remaining INR 10 balance cleanly
        press_cancel();
        repeat (4) @(posedge clk);

        $display("\n--- Simulation Complete ---");
        $finish;
    end

endmodule