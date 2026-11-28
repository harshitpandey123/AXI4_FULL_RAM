`timescale 1ns / 1ps

module main #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 32
)(
    input  wire aclk,
    input  wire aresetn,

    // Write Address
    input  wire [ADDR_WIDTH-1:0] awaddr,
    input  wire awvalid,
    output reg  awready,

    // Write Data
    input  wire [DATA_WIDTH-1:0] wdata,
    input  wire [DATA_WIDTH/8-1:0] wstrb,
    input  wire wvalid,
    input  wire wlast,
    output reg  wready,

    // Write Response
    output reg [1:0] bresp,
    output reg bvalid,
    input  wire bready,

    // Read Address
    input  wire [ADDR_WIDTH-1:0] araddr,
    input  wire arvalid,
    output reg  arready,

    // Read Data
    output reg [DATA_WIDTH-1:0] rdata,
    output reg [1:0] rresp,
    output reg rvalid,
    output reg rlast,
    input  wire rready
);

localparam RESP_OKAY = 2'b00;
localparam MEM_DEPTH = (1 << (ADDR_WIDTH-2));

reg [DATA_WIDTH-1:0] mem [0:MEM_DEPTH-1];

integer i;
initial begin
    for(i=0;i<MEM_DEPTH;i=i+1)
        mem[i] = 0;
end

//--------------------------------------------------
// WRITE FSM
//--------------------------------------------------

localparam WR_IDLE = 2'd0;
localparam WR_DATA = 2'd1;
localparam WR_RESP = 2'd2;

reg [1:0] wr_state;

reg [ADDR_WIDTH-1:0] wr_addr;
reg [1:0] wr_count;

always @(posedge aclk) begin

    if(!aresetn) begin

        wr_state <= WR_IDLE;

        awready <= 1'b1;
        wready  <= 1'b0;

        bvalid <= 1'b0;
        bresp  <= RESP_OKAY;

        wr_addr  <= 0;
        wr_count <= 0;

    end
    else begin

        case(wr_state)

        //----------------------------------
        WR_IDLE:
        begin
            awready <= 1'b1;
            wready  <= 1'b0;

            if(awvalid && awready) begin

                wr_addr  <= awaddr;
                wr_count <= 0;

                awready <= 1'b0;
                wready  <= 1'b1;

                wr_state <= WR_DATA;
            end
        end

        //----------------------------------
        WR_DATA:
        begin

            if(wvalid && wready) begin

                if(wstrb[0])
                    mem[wr_addr>>2][7:0] <= wdata[7:0];

                if(wstrb[1])
                    mem[wr_addr>>2][15:8] <= wdata[15:8];

                if(wstrb[2])
                    mem[wr_addr>>2][23:16] <= wdata[23:16];

                if(wstrb[3])
                    mem[wr_addr>>2][31:24] <= wdata[31:24];

                wr_addr  <= wr_addr + 4;
                wr_count <= wr_count + 1;

                if(wlast || wr_count == 2'd3) begin

                    wready <= 1'b0;

                    bvalid <= 1'b1;
                    bresp  <= RESP_OKAY;

                    wr_state <= WR_RESP;
                end
            end
        end

        //----------------------------------
        WR_RESP:
        begin

            if(bvalid && bready) begin

                bvalid <= 1'b0;

                awready <= 1'b1;

                wr_state <= WR_IDLE;
            end
        end

        endcase
    end
end

//--------------------------------------------------
// READ FSM
//--------------------------------------------------

localparam RD_IDLE = 1'b0;
localparam RD_DATA = 1'b1;

reg rd_state;

reg [ADDR_WIDTH-1:0] rd_addr;
reg [1:0] rd_count;

always @(posedge aclk) begin

    if(!aresetn) begin

        rd_state <= RD_IDLE;

        arready <= 1'b1;

        rvalid <= 1'b0;
        rlast  <= 1'b0;
        rresp  <= RESP_OKAY;
        rdata  <= 0;

        rd_addr  <= 0;
        rd_count <= 0;

    end
    else begin

        case(rd_state)

        //----------------------------------
        RD_IDLE:
        begin

            arready <= 1'b1;
            rvalid  <= 1'b0;
            rlast   <= 1'b0;

            if(arvalid && arready) begin

                rd_addr  <= araddr;
                rd_count <= 0;

                rdata <= mem[araddr>>2];
                rresp <= RESP_OKAY;
                rvalid <= 1'b1;

                arready <= 1'b0;

                rd_state <= RD_DATA;
            end
        end

        //----------------------------------
        RD_DATA:
        begin

            if(rvalid && rready) begin

                if(rd_count == 2'd3) begin

                    rvalid <= 1'b0;
                    rlast  <= 1'b0;

                    arready <= 1'b1;

                    rd_state <= RD_IDLE;
                end
                else begin

                    rd_count <= rd_count + 1;

                    rd_addr <= rd_addr + 4;

                    rdata <= mem[(rd_addr + 4)>>2];

                    if(rd_count == 2'd2)
                        rlast <= 1'b1;
                end
            end
        end

        endcase
    end
end

endmodule