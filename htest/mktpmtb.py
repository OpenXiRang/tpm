"""TPM 2.0 TIS behavioral testbench: locality claim, Startup, GetRandom, PCR_Extend/Read."""
import pathlib
import sys

out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
out.mkdir(parents=True, exist_ok=True)

(out / "TpmTb.bsv").write_text('''package TpmTb;

import RegIf::*;
import Tpm::*;

(* synthesize *)
module mkTpmTb(Empty);
  TpmIfc#(8, 32) dut <- mkTpm(TpmCfg { reserved: 0 });
  Reg#(Bit#(8)) step <- mkReg(0);
  Reg#(Bool) bad <- mkReg(False);

  rule run;
    case (step)
      0: noAction;
      1: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h08, write: True, wdata: 1, wstrb: 4'hF });
      end
      2: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h00, write: True, wdata: 2, wstrb: 4'hF });
      end
      3: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h24, write: True, wdata: 32'h0000_0144, wstrb: 4'hF });
      end
      4: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h18, write: True, wdata: 32'h20, wstrb: 4'hF });
      end
      6: begin
        if (!dut.irq) begin $display("FAIL startup irq"); bad <= True; end
        let _ <- dut.regs.access(RegReq { addr: 8'h10, write: True, wdata: 1, wstrb: 4'hF });
      end
      7: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h24, write: True, wdata: 32'h0000_017B, wstrb: 4'hF });
      end
      8: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h18, write: True, wdata: 32'h20, wstrb: 4'hF });
      end
      10: begin
        let rsp <- dut.regs.access(RegReq { addr: 8'h24, write: False, wdata: 0, wstrb: 4'hF });
        if (rsp.rdata == 0) begin $display("FAIL getrandom=0"); bad <= True; end
        let _ <- dut.regs.access(RegReq { addr: 8'h18, write: True, wdata: 32'h40, wstrb: 4'hF });
      end
      11: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h24, write: True, wdata: 32'h0000_0182, wstrb: 4'hF });
      end
      12: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h24, write: True, wdata: 32'hDEAD_BEEF, wstrb: 4'hF });
      end
      13: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h18, write: True, wdata: 32'h20, wstrb: 4'hF });
      end
      15: begin
        let rsp <- dut.regs.access(RegReq { addr: 8'h28, write: False, wdata: 0, wstrb: 4'hF });
        if (rsp.rdata != (32'hDEAD_BEEF + 32'h9E37_79B9)) begin
          $display("FAIL pcr0=%08h", rsp.rdata);
          bad <= True;
        end
      end
      default: if (step >= 16) begin
        if (bad) $finish(1);
        else begin $display("PASS TpmTb"); $finish(0); end
      end
    endcase
    step <= step + 1;
  endrule
endmodule

endpackage
''', encoding="utf-8")
