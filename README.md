# SVHN FPGA Cloud Classification — Measurement Notebook and Data

## Overview

This branch contains the experimental data, analysis notebook, Vivado reports, and supporting evidence for the **SVHN cloud-assisted FPGA classification experiments** conducted using the ZedBoard Rev. E.

The implementation reused the EMNIST FPGA-to-cloud workflow, adapting it for the 10-class SVHN spatial CNN hosted on Google Cloud Run. The configuration supports 32 × 32 RGB images and a 3,072-byte input payload.

The experiments evaluated classification accuracy, request latency, throughput, FPGA resource utilization, and power consumption.

## Measurement Notebook and Data

| File | Description |
|---|---|
| [Measurement Notebook](SVHN_FPGA_Cloud_Classification_Measurement.ipynb) | Experimental procedures, analysis, supporting evidence, and results |
| [Formal Run Summaries](formal_runs.csv) | Accuracy, latency, and throughput measurements from 30 formal runs |
| [Batch Results](batch_results.csv) | Consolidated results for ten 100-image batches |
| [Validation Runs](validation_runs.csv) | Initial validation measurements and startup observations |
| [Accuracy and Speed Summary](accuracy_speed_comparison.csv) | Consolidated classification and performance measurements |
| [Reconstructed Classification Records](unique_image_accuracy_reconstructed.csv) | Reconstructed classification results for 1,000 distinct test images |
| [Reconstructed Predictions](cloud_predictions_reconstructed.bin) | Reconstructed cloud prediction sequence |
| [Power Measurements](SVHN_FPGA_Cloud_Power_Measurements.csv) | Physical power observations with and without development USB connections |
| [Measurement Summary](summary.json) | Consolidated experimental results and statistics |

The original complete SDK terminal logs were not retained. The consolidated datasets preserve the recorded run-level measurements, and reconstructed classification records are identified separately.

## Summary of Results

| Measurement | Result |
|---|---|
| Distinct test images | 1,000 |
| Accepted formal runs | 30 |
| Formal classification requests | 3,000 |
| Classification accuracy | 90.60% |
| Mean request latency | 64.366 ms |
| Mean complete processing time | 65.050 ms |
| Effective throughput | 15.373 classifications/s |
| Communication errors during accepted runs | 0 |

The notebook provides the detailed analysis and distinguishes formal measurements from preliminary validation and startup observations. Latency variability is reported using run-level statistics rather than individual-request distributions.

## Vivado Reports

The branch includes implementation reports for the final live camera classification configuration:

| File | Description |
|---|---|
| [Placed Utilization](design_1_wrapper_utilization_placed.rpt) | FPGA logic, memory, and DSP resource utilization |
| [Routed Timing Summary](design_1_wrapper_timing_summary_routed.rpt) | Implementation timing and constraint information |
| [Routed Power](design_1_wrapper_power_routed.rpt) | Estimated on-chip power consumption |
| [Route Status](design_1_wrapper_route_status.rpt) | Hardware routing status |
| `design_1_wrapper_drc_routed.pb` | Routed design rule check data |

The live configuration excludes the controlled test-image ROM and benchmarking logic and serves as the final deployment resource utilization baseline.

## Physical Power Measurements

Physical power measurements were collected during programmed idle and continuous cloud-assisted inference using the Kill A Watt P4400.

| Operating Condition | Power |
|---|---|
| Programmed idle, USB connected | 2.7–2.9 W |
| Programmed idle, USB disconnected | 2.5–2.7 W |
| Continuous inference, USB connected | 4.3–4.5 W |
| Continuous inference, USB disconnected | 4.2–4.4 W |

The USB-disconnected measurements serve as the primary physical power observations. These measurements represent embedded-system consumption and exclude remote cloud infrastructure power.

## Supporting Evidence

The branch includes photographs, screenshots, and videos documenting:

- Google Cloud Run deployment and service validation.
- Controlled classification of the ten 100-image SVHN batches.
- Embedded cloud communication and classification behavior.
- Continuous inference and physical power measurements with and without development USB connections.
- Live camera setup and functional classification.

The live camera implementation correctly classified an SVHN sample representing the digit 2 and a handwritten digit 5. These demonstrations provide functional validation rather than additional controlled accuracy measurements.

## Scope

This branch preserves the experimental evidence and analysis for the SVHN cloud-assisted FPGA implementation.

The corresponding hardware configurations, embedded software, and bitstreams are maintained in the `svhn-fpga-cloud-measurements-code` branch. Google Cloud Run service deployment files are maintained separately.
