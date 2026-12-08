package Tpm;

import RegIf::*;
import TpmRegs::*;

typedef struct {
  Bit#(1) reserved;
} TpmCfg;

interface TpmIfc#(numeric type aw, numeric type dw);
  interface RegIf#(aw, dw) regs;
  (* always_ready *) method Bool irq;
endinterface

module mkTpm#(TpmCfg cfg)(TpmIfc#(aw, dw))
    provisos (Mul#(TDiv#(dw, 8), 8, dw), Add#(_a, 8, aw), Add#(_w0, 1, dw), Add#(_w1, 32, dw));

  TpmRegsIfc#(aw, dw) r <- mkTpmRegs;

  Reg#(Bool)     locActiveR <- mkReg(False);
  Reg#(Bool)     startedR   <- mkReg(False);
  Reg#(Bool)     dataAvailR <- mkReg(False);
  Reg#(Bool)     irqPendR   <- mkReg(False);
  Reg#(Bit#(32)) cmdWord0R  <- mkReg(0);
  Reg#(Bit#(32)) cmdArgR    <- mkReg(0);
  Reg#(Bit#(2))  cmdCntR    <- mkReg(0);
  Reg#(Bit#(32)) rspWordR   <- mkReg(0);
  Reg#(Bit#(32)) pcr0R      <- mkReg(0);
  Reg#(Bit#(32)) lfsrR      <- mkReg(32'hACE1_2026);

  rule drive_id;
    r.arch_id_in(32'h0600_0047);
    r.cap_in(32'h0000_000F);
    r.version_in(32'h0002_0000);
    r.did_vid_in(32'h104A_1014);
    r.pcr0_in(pcr0R);
    r.access_in({ 24'h0, 1'b1, 1'b0, (locActiveR ? 1'b1 : 1'b0), 5'h0 });
    r.sts_in({ 24'h0, 1'b1, 1'b1, 1'b0, (dataAvailR ? 1'b1 : 1'b0), 4'h0 });
    r.int_status_in(irqPendR ? 32'h1 : 32'h0);
    r.data_fifo_in(rspWordR);
  endrule

  rule tick_lfsr;
    lfsrR <= { lfsrR[30:0], lfsrR[31] ^ lfsrR[21] ^ lfsrR[1] ^ lfsrR[0] };
  endrule

  interface RegIf regs;
    method ActionValue#(RegRsp#(dw)) access(RegReq#(aw, dw) req);
      Bit#(8) a = truncate(req.addr);
      if (req.write) begin
        Bit#(32) v = truncate(req.wdata);
        if (a == 8'h00) begin
          if (v[1] == 1'b1) locActiveR <= True;
          else if (v[5] == 1'b1) locActiveR <= False;
        end else if (a == 8'h10) begin
          if (v[0] == 1'b1) irqPendR <= False;
        end else if (a == 8'h24 && locActiveR) begin
          if (cmdCntR == 0) cmdWord0R <= v;
          else cmdArgR <= v;
          cmdCntR <= cmdCntR + 1;
        end else if (a == 8'h18 && locActiveR) begin
          if (v[6] == 1'b1) begin
            cmdCntR    <= 0;
            dataAvailR <= False;
          end else if (v[5] == 1'b1) begin
            case (cmdWord0R[15:0])
              16'h0144: begin startedR <= True; rspWordR <= 32'h0000_0000; end
              16'h017B: begin rspWordR <= startedR ? lfsrR : 32'h0000_0100; end
              16'h0182: begin
                Bit#(32) nextPcr = (pcr0R ^ cmdArgR) + 32'h9E37_79B9;
                pcr0R <= nextPcr;
                rspWordR <= nextPcr;
              end
              16'h017E: begin rspWordR <= pcr0R; end
              default:  begin rspWordR <= 32'h0000_0143; end
            endcase
            cmdCntR    <= 0;
            dataAvailR <= True;
            irqPendR   <= True;
          end
        end
      end
      let rsp <- r.regs.access(req);
      return rsp;
    endmethod
  endinterface

  method Bool irq = irqPendR && (r.int_enable_en == 1'b1);
endmodule

endpackage
