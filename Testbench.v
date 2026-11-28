`timescale 1ns / 1ps

module TB;

reg aclk;
reg aresetn;

// Write Address
reg [7:0] awaddr;
reg awvalid;
wire awready;

// Write Data
reg [31:0] wdata;
reg [3:0]  wstrb;
reg wvalid;
reg wlast;
wire wready;

// Write Response
wire [1:0] bresp;
wire bvalid;
reg  bready;

// Read Address
reg [7:0] araddr;
reg arvalid;
wire arready;

// Read Data
wire [31:0] rdata;
wire [1:0]  rresp;
wire rvalid;
wire rlast;
reg  rready;

// DUT
main dut (
    .aclk(aclk),
    .aresetn(aresetn),

    .awaddr(awaddr),
    .awvalid(awvalid),
    .awready(awready),

    .wdata(wdata),
    .wstrb(wstrb),
    .wvalid(wvalid),
    .wlast(wlast),
    .wready(wready),

    .bresp(bresp),
    .bvalid(bvalid),
    .bready(bready),

    .araddr(araddr),
    .arvalid(arvalid),
    .arready(arready),

    .rdata(rdata),
    .rresp(rresp),
    .rvalid(rvalid),
    .rlast(rlast),
    .rready(rready)
);

// Clock
always #5 aclk = ~aclk;

initial begin

    aclk    = 0;
    aresetn = 0;

    awaddr  = 0;
    awvalid = 0;

    wdata   = 0;
    wstrb   = 4'hF;
    wvalid  = 0;
    wlast   = 0;

    bready  = 0;

    araddr  = 0;
    arvalid = 0;

    rready  = 0;

    //--------------------
    // Reset
    //--------------------
    #20;
    aresetn = 1;

    //--------------------
    // WRITE BURST
    //--------------------

    @(posedge aclk);

    awaddr  <= 8'd16;
    awvalid <= 1'b1;

    @(posedge aclk);
    awvalid <= 1'b0;

    wait(wready);

    // Beat 0
    @(posedge aclk);
    wvalid <= 1'b1;
    wdata  <= 32'h11111111;
    wlast  <= 1'b0;

    // Beat 1
    @(posedge aclk);
    wdata <= 32'h22222222;

    // Beat 2
    @(posedge aclk);
    wdata <= 32'h33333333;

    // Beat 3
    @(posedge aclk);
    wdata <= 32'h44444444;
    wlast <= 1'b1;

    @(posedge aclk);
    wvalid <= 1'b0;
    wlast  <= 1'b0;

    //--------------------
    // WRITE RESPONSE
    //--------------------

    bready <= 1'b1;

    wait(bvalid);

    @(posedge aclk);
    bready <= 1'b0;

    $display("WRITE COMPLETE");

    //--------------------
    // READ BURST
    //--------------------

    @(posedge aclk);

    araddr  <= 8'd16;
    arvalid <= 1'b1;
    rready  <= 1'b1;

    @(posedge aclk);
    arvalid <= 1'b0;

    //--------------------
    // READ MONITOR
    //--------------------

    while(!rlast) begin

        @(posedge aclk);

        if(rvalid && rready) begin
            $display("TIME=%0t DATA=%h RLAST=%b",
                     $time,
                     rdata,
                     rlast);
        end
    end

    @(posedge aclk);

    $display("LAST DATA=%h", rdata);

    #20;
    $finish;

end

endmodule