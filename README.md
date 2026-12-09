# SVHN FPGA Cloud Classification — Measurement Code

## Overview

This branch contains the modified Vivado and Xilinx SDK files used for **controlled SVHN cloud-assisted FPGA classification, continuous-inference power testing, and live camera classification** on the ZedBoard Rev. E.

The implementation builds upon the EMNIST cloud classification workflow, adapting it for the 10-class SVHN spatial CNN hosted on Google Cloud Run. Modifications accommodate the 32 × 32 RGB input representation, 3,072-byte image payload, and revised shared BRAM mailbox offsets.

Three configurations were developed: controlled accuracy, latency, and throughput measurements; continuous inference during power testing; and self-contained live camera classification for final hardware resource measurements.

## Implementation Files

| File | Description |
|---|---|
| `svhn_cloud_wrapper.bit` | FPGA bitstream for controlled classification measurements |
| `svhn_cloud_speed_top.vhd` | Top-level VHDL for the speed/accuracy configuration |
| `main_acc_svhn.c` | ARM application for controlled measurements |
| `tcp_client_acc_svhn.c` | Cloud communication and classification recording |
| `results_dump.c` | Retrieval of controlled measurement records |
| `results_dump.h` | Measurement retrieval header file |
| `svhn_cloud_cont_wrapper.bit` | FPGA bitstream for continuous inference |
| `svhn_cloud_cont_top.vhd` | Top-level VHDL for continuous operation |
| `main_svhn_cont.c` | ARM application for sustained power testing |
| `tcp_client_svhn_cont.c` | Cloud communication during continuous inference |
| `svhn_cloud_live_wrapper.bit` | FPGA bitstream for live camera classification |
| `svhn_cloud_live_top.vhd` | Top-level VHDL for self-contained live classification |
| `main_svhn_live.c` | ARM application for live camera classification |
| `tcp_client_live.c` | Cloud communication during live classification |

## Reused Components

The implementation reuses camera, memory, and supporting FPGA components from earlier projects. SVHN test-image COE files, expected-label packages, and memory generation scripts are maintained in the local SVHN FPGA measurement code branch and are not duplicated here.

The Vivado Zynq processing system, AXI interconnect, AXI BRAM Controller, and shared BRAM block design were adapted from the EMNIST cloud-assisted FPGA implementation. The shared mailbox was expanded to 8 KB to accommodate the larger SVHN image payload and measurement records.

## Experimental Configurations

- **Speed and Accuracy:** Processes stored batches of 100 SVHN test images and records classification results, request latency, throughput, and communication errors.
- **Continuous Inference:** Repeatedly classifies a stored 100-image batch without measurement recording or result dumping to establish a sustained workload for physical power testing.
- **Live Classification:** Removes the test-image ROM and benchmarking logic, supporting self-contained camera-to-cloud classification with VGA visualization and LED classification output. This configuration was used for final hardware resource measurements.

## Experimental Data

The corresponding SVHN cloud-assisted FPGA measurement data branch contains the controlled classification results, CSV datasets, Vivado reports, physical power observations, and functional validation evidence.

## Scope

This branch preserves the implementation-specific code and bitstreams for controlled SVHN cloud classification, continuous-inference power testing, and live camera classification. Google Cloud Run service deployment and experimental measurement data are documented in separate branches.
