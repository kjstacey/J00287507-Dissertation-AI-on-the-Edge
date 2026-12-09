# SVHN FPGA Classification

## Overview

This branch serves as the entry point for the local and cloud-assisted Street View House Numbers (SVHN) FPGA implementations developed as part of the dissertation:

**Machine Learning on the Edge: Performance and Security Evaluation of Artificial Neural Network Implementations in Embedded Systems**

The SVHN implementation extends the MNIST and EMNIST FPGA workflows to color-image classification using the ZedBoard Rev. E and OV7670 camera.

Two execution environments were evaluated:

- **Local FPGA inference:** CNN execution entirely within the programmable logic.
- **Cloud-assisted FPGA inference:** FPGA image acquisition and preprocessing with remote CNN execution through Google Cloud Run.

Both implementations support controlled classification, performance measurements, continuous inference for physical power testing, and live camera classification.

## Model Architecture

The selected SVHN spatial CNN uses the following architecture:

```
32 × 32 × 3 RGB Input
    ↓
Conv 3 × 3 — 16 channels — ReLU
    ↓
Max Pool 2 × 2
    ↓
Conv 3 × 3 — 32 channels — ReLU
    ↓
Max Pool 2 × 2
    ↓
Conv 3 × 3 — 64 channels — ReLU
    ↓
Regional Average Pooling — 4 × 4
    ↓
Flatten — 256 features
    ↓
Dense 10
    ↓
argmax prediction
```

The selected model contains **26,154 trainable parameters** and requires 2,804,224 multiply-accumulate operations per image.

Model training, architecture selection, ONNX export, software reference validation, and quantization preparation are documented in the separate SVHN model branches:

- [`svhn-models`](../svhn-models)
- [`svhn-models-code`](../svhn-models-code)
- [`svhn-models-data-and-notebook`](../svhn-models-data-and-notebook)

## Hardware and Development Environment

The FPGA implementations used:

- ZedBoard Rev. E with Xilinx Zynq-7020;
- OV7670 camera;
- VGA display;
- Vivado 2018.1;
- Xilinx SDK 2018.1 for cloud-assisted inference;
- VHDL for camera control and hardware integration;
- Verilog for local CNN execution; and
- a 25 MHz primary inference and control clock.

The cloud-assisted implementation additionally uses the Zynq ARM processing system, Ethernet connectivity, lwIP RAW API, Mbed TLS, and Google Cloud Run.

## Image Acquisition and Preprocessing

Both FPGA implementations retain the same color-image acquisition and preprocessing procedures.

A centered 96 × 96 region of the 160 × 120 camera frame is sampled at three-pixel intervals to generate a 32 × 32 image. RGB565 camera values are expanded into eight-bit red, green, and blue components.

Each prepared image contains 3,072 bytes in row-major, interleaved RGB order. Grayscale conversion and binary thresholding are not applied.

The live frame buffer and stored thumbnail support VGA visualization, while the onboard LEDs display classification results and implementation status.

---

## Local FPGA Implementation

The local implementation executes the quantized SVHN spatial CNN entirely within the FPGA programmable logic.

```
OV7670 Camera
    ↓
RGB Image Preprocessing
    ↓
CNN Input Memory
    ↓
Local CNN Execution
    ↓
Classification
    ↓
ZedBoard LEDs
```

The implementation adapts the CNN hardware architecture established during the EMNIST experiments to support three input channels, regional average pooling, and ten output classifications.

### Implementation and Experimental Evidence

#### [`SVHN-FPGA-local-code`](../SVHN-FPGA-local-code)

Contains the local FPGA source code and supporting implementation files, including:

- camera acquisition and VGA integration;
- CNN Verilog modules;
- quantized model parameter files;
- arithmetic and RTL verification files;
- live-camera classification;
- controlled accuracy testing;
- hardware latency and throughput measurement;
- continuous inference for physical power testing; and
- controlled test-image ROM generation and expected-label files.

The four top-level configurations preserve the same CNN architecture and trained parameters while supporting different experimental procedures.

### Local FPGA Results

| Measurement | Result |
|---|---|
| Distinct controlled test images | 1,000 |
| Correct classifications | 900 |
| Classification accuracy | 90.00% |
| CNN execution latency | 232.459 ms |
| Complete last-image latency | 232.951 ms |
| Effective throughput | 4.293 classifications/s |
| Slice LUTs | 2,623 |
| Slice registers | 778 |
| BRAM tiles | 31 |
| DSP slices | 12 |
| Continuous inference power, USB disconnected | 2.7–2.9 W |
| Vivado estimated on-chip power | 0.242 W |

Functional validation included handwritten and printed SVHN digits. All ten selected printed digit samples were correctly classified after adjustments to positioning and lighting.

---

## Cloud-Assisted FPGA Implementation

The cloud-assisted implementation retains FPGA-based camera acquisition and preprocessing while transferring CNN execution to the SVHN Google Cloud Run inference service.

```
OV7670 Camera
    ↓
RGB Image Preprocessing
    ↓
Shared BRAM Mailbox
    ↓
Zynq ARM Processing System
    ↓
HTTPS / TLS Communication
    ↓
Google Cloud Run — SVHN CNN
    ↓
Returned Classification
    ↓
Shared BRAM Mailbox
    ↓
ZedBoard LEDs
```

The implementation adapts the EMNIST FPGA-to-cloud communication architecture for the larger SVHN RGB input representation. An 8 KB shared BRAM mailbox transfers prepared images and classification results between the programmable logic and ARM processing system.

Three configurations were developed:

- **Speed and Accuracy:** Controlled classification of stored SVHN images with request latency and throughput measurements.
- **Continuous Power:** Repeated cloud-assisted classification without measurement recording or result dumping.
- **Live Classification:** Self-contained camera-to-cloud classification without the test-image ROM or benchmarking logic.

### Implementation Code

#### [`svhn-fpga-cloud-measurements-code`](../svhn-fpga-cloud-measurements-code)

Contains the implementation-specific files for all three cloud-assisted configurations, including:

- FPGA bitstreams;
- top-level VHDL files;
- ARM application source files;
- TCP/TLS communication source files; and
- controlled measurement retrieval code.

The shared BRAM architecture and supporting Zynq hardware configuration were adapted from the EMNIST cloud implementation. SVHN test-image COE files, expected-label packages, and generation scripts are reused from the local FPGA implementation rather than duplicated.

### Measurement Notebook and Data

#### [`svhn-fpga-cloud-measurement-data-and-notebook`](../svhn-fpga-cloud-measurement-data-and-notebook)

Contains the experimental evidence and reproducibility notebook for the cloud-assisted FPGA implementation.

The branch includes:

- formal run summaries;
- consolidated batch results;
- validation and startup observations;
- reconstructed classification records;
- physical power measurement data;
- live-configuration Vivado reports;
- Google Cloud Run deployment and validation screenshots;
- controlled classification photographs and videos;
- physical power measurement photographs and videos; and
- live camera functional validation evidence.

The [measurement notebook](../svhn-fpga-cloud-measurement-data-and-notebook/SVHN_FPGA_Cloud_Classification_Measurement.ipynb) documents the experimental procedures, retained measurements, calculated results, and measurement limitations.

### Cloud-Assisted FPGA Results

| Measurement | Result |
|---|---|
| Distinct controlled test images | 1,000 |
| Correct classifications | 906 |
| Classification accuracy | 90.60% |
| Accepted formal runs | 30 |
| Formal classification requests | 3,000 |
| Communication errors during accepted runs | 0 |
| Mean request latency | 64.366 ms |
| Mean complete processing time | 65.050 ms |
| Effective throughput | 15.373 classifications/s |
| Slice LUTs | 2,528 |
| Slice registers | 2,308 |
| BRAM tiles | 11 |
| DSP slices | 0 |
| Programmed idle power, USB disconnected | 2.5–2.7 W |
| Continuous inference power, USB disconnected | 4.2–4.4 W |
| Vivado estimated on-chip power | 1.823 W |

Live camera functional validation included successful classification of an SVHN sample representing the digit 2 and a handwritten digit 5.

---

## Controlled Test Data

Both FPGA implementations use the first 1,000 images of the official SVHN test partition, divided into ten consecutive batches of 100 images.

The shared test-image ROM initialization files, expected-label packages, reference predictions, and generation scripts are maintained with the local FPGA implementation.

The floating-point and integer software reference results are documented in the SVHN model-development branches.

## Measurement Boundaries

The experimental configurations distinguish:

- controlled dataset accuracy from camera-based functional validation;
- local CNN execution latency from cloud request-response latency;
- individual classification latency from complete batch throughput;
- baseline live hardware resource utilization from benchmarking configurations;
- physical system power from Vivado estimated on-chip power; and
- embedded-system energy consumption from remote cloud infrastructure energy.

The cloud-assisted measurements exclude initial DNS resolution, TCP connection establishment, and TLS negotiation from the formal request latency measurements. Startup-sensitive validation observations are documented separately.

## Repository Organization

```
svhn-models
    ├── svhn-models-code
    └── svhn-models-data-and-notebook

svhn-fpga
    ├── SVHN-FPGA-local-code
    ├── svhn-fpga-cloud-measurements-code
    └── svhn-fpga-cloud-measurement-data-and-notebook
```

Shared camera components and supporting hardware infrastructure are referenced from the preceding FPGA implementations. Google Cloud Run service deployment files are maintained separately from the FPGA client implementation.

## Scope

The SVHN local and cloud-assisted FPGA implementations and their corresponding accuracy, latency, throughput, hardware resource utilization, physical power, and live functional validation experiments are complete.

This branch provides navigation to the implementation-specific code and experimental evidence without duplicating model artifacts, shared hardware components, or measurement data.

The dissertation provides the formal methodology, experimental results, measurement limitations, and discussion of deployment trade-offs.
