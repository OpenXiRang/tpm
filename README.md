# tpm

TPM 2.0 TIS MMIO controller (`tpm-tis`) with locality arbitration, command FIFO, `TPM2_Startup`, `TPM2_GetRandom`, and `TPM2_PCR_Extend`/`Read`.

## Registers

| Offset | Name | Description |
| :---: | :---: | :---: |
| 0x00 | `access` | Locality request/active/seize register |
| 0x08 | `int_enable` | Interrupt enable |
| 0x10 | `int_status` | Interrupt status (W1C) |
| 0x18 | `sts` | `TPM_STS` (`commandReady`, `tpmGo`, `dataAvail`) |
| 0x24 | `data_fifo` | Command/response word FIFO |
| 0x28 | `pcr0` | Active PCR0 digest accumulator |
| 0x2C | `did_vid` | Device/Vendor ID (`0x104A_1014`) |

