# SVHN FPGA Local Classification — Code

This branch (`SVHN-FPGA-local-code`) contains the FPGA source code, trained model parameters, memory configurations, and controlled test data used for local Street View House Numbers (SVHN) classification as part of the dissertation:

**Machine Learning on the Edge: Performance and Security Evaluation of Artificial Neural Network Implementations in Embedded Systems**

The implementation integrates the selected spatial convolutional neural network (CNN) with the OV7670 camera system on the ZedBoard Rev E. It builds upon the camera subsystem developed during the MNIST experiments and the CNN hardware architecture established during the EMNIST experiments.

Unlike the previous grayscale implementations, SVHN requires three color channels and a 32 × 32 input representation. This branch includes live-camera classification, controlled accuracy testing, hardware latency and throughput measurement, and continuous inference for physical power measurement.

---

## Implementation Overview

The live classification pipeline is:

```
OV7670 Camera — RGB565
    ↓
Camera Configuration and Pixel Capture
    ↓
96 × 96 Region of Interest
    ↓
Coordinate Sampling and RGB Expansion
    ↓
32 × 32 × 3 Stored Image
    ├── VGA Thumbnail Display
    └── CNN Input Memory
            ↓
        Conv1 — ReLU — MaxPool1
            ↓
        Conv2 — ReLU — MaxPool2
            ↓
        Conv3 — ReLU
            ↓
        Regional Average Pooling
            ↓
        Fully Connected 10-Class Output
            ↓
        Predicted Digit
            ↓
        ZedBoard LEDs
```

Controlled benchmarking replaces camera-derived CNN inputs with locally stored SVHN test images while retaining the camera and VGA subsystems. All configurations perform inference locally in the programmable logic without requiring the Zynq processing system or cloud communication.

---

# Hardware and Development Environment

The implementation used:

- ZedBoard Rev E with Zynq-7000 XC7Z020 FPGA;
- OV7670 camera module;
- VGA display;
- Xilinx Vivado 2018.1;
- VHDL for camera control and top-level integration;
- Verilog for CNN processing modules; and
- memory initialization files containing quantized model parameters.

The design retains the established camera clock-generation components and uses a 25 MHz CNN inference clock.

---

# Repository Contents

## Top-Level Configurations

| **File** | **Purpose** |
| --- | --- |
| `svhn_camera_top.vhd` | Live-camera classification and baseline implementation |
| `svhn_accuracy_top.vhd` | Controlled classification of 100-image test batches |
| `svhn_speed_top.vhd` | Hardware cycle counting and Integrated Logic Analyzer (ILA) measurement |
| `svhn_cont_top.vhd` | Continuous controlled inference for physical power measurement |

Each file represents a separate implementation of the `ov7670_top` entity. Only the selected top-level version should be included in a Vivado project at one time. The CNN and trained parameters remain the same across configurations.

## Camera and Integration Sources

The modified camera components retain their original tutorial filenames.

| **File** | **Component** | **Purpose** |
| --- | --- | --- |
| `F6SJNRTILV7T642.vhd` | `ov7670_capture` | RGB565 pixel capture and coordinate generation |
| `FN0FBA2ILV7T649.vhd` | `vga` | VGA output and frame-buffer addressing |
| `FNTSDZZILV7T645.vhd` | `ov7670_registers` | OV7670 color-image configuration |

The camera controller, I2C sender, debounce logic, and clock generation are reused from the previous FPGA camera implementation. These unchanged dependencies must also be included when reconstructing the project.

## CNN Verilog Sources

**Complete network and first-layer integration**

```
svhn_complete_cnn_bram_top.v
svhn_conv1_bram_top.v
```

**Convolution controllers and arithmetic**

```
svhn_conv1_controller_sync.v
svhn_conv2_controller_sync.v
svhn_conv3_controller_sync.v
conv27_mac_q24.v
conv144_mac_q24.v
conv288_mac_q24.v
```

**Pooling and classification**

```
svhn_maxpool1_controller.v
svhn_maxpool2_controller.v
svhn_spatial_pool_controller.v
svhn_fc10_controller.v
```

The first convolution processes 27 input-weight terms per output position to accommodate the three input channels. The subsequent convolutions retain the 144-term and 288-term arithmetic modules used during EMNIST development. Arithmetic resources are reused across successive convolution operations.

---

# Model Architecture

The implemented model is the spatial CNN selected during SVHN model development.

```
32 × 32 × 3 Input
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
Regional Average Pooling (4 × 4)
    ↓
64 × 2 × 2 Feature Representation
    ↓
Flatten — 256 values
    ↓
Dense 10
    ↓
argmax prediction
```

The trained model contains **26,154 trainable parameters** and requires 2,804,224 multiply-accumulate operations per image under the model operation-count convention.

The floating-point reference model achieved **91.24% classification accuracy** on the complete 26,032-image SVHN test set. The quantized integer reference achieved **91.05%** on the same test set.

These results represent software reference-model accuracy rather than physical camera-based FPGA accuracy. The training scripts, trained model, and integer reference materials are maintained with the SVHN model-development experiments.

---

# Model Parameter Files

The CNN uses memory initialization files containing the quantized model parameters.

| **File** | **Purpose** |
| --- | --- |
| `svhn_conv1_weights.mem` | First convolution weights |
| `svhn_conv1_bias.mem` | First convolution biases |
| `svhn_conv1_multiplier.mem` | First convolution scaling multiplier |
| `svhn_conv2_weights.mem` | Second convolution weights |
| `svhn_conv2_bias.mem` | Second convolution biases |
| `svhn_conv3_weights.mem` | Third convolution weights |
| `svhn_conv3_bias.mem` | Third convolution biases |
| `svhn_fc_weights.mem` | Fully connected weights |
| `svhn_fc_bias.mem` | Fully connected biases |

The implementation uses unsigned eight-bit inputs and activations, signed eight-bit weights, signed 32-bit biases and accumulators, and layer-specific Q24 scaling. The second and third convolution scaling multipliers are defined in the RTL. Regional average pooling preserves a 2 × 2 spatial representation for each of the 64 output channels before classification.

The `svhn_conv1_image.mem` and expected-output memory files support standalone CNN verification. Camera and controlled-test configurations populate writable CNN input memory with the selected image data.

---

# Camera Image Preparation

A centered 96 × 96 region of the 160 × 120 camera frame is sampled at three-pixel intervals horizontally and vertically to produce a 32 × 32 image.

The OV7670 supplies RGB565 pixel values. The red, green, and blue components are expanded to eight-bit values for CNN input. Unlike MNIST and EMNIST, grayscale conversion and binary thresholding are not applied.

Each image contains 3,072 bytes in row-major order with interleaved RGB channels (height-width-channel order). The live frame buffer and stored thumbnail provide VGA visualization of the camera input.

## Camera Controls and Classification Output

| **Control** | **Function** |
| --- | --- |
| Capture button | Freezes a complete sampled image and initiates inference; subsequent activation releases the capture |
| Stored-view switch OFF | Displays the live camera image |
| Stored-view switch ON | Displays the stored thumbnail |
| LEDs 0–3 | Predicted digit in binary |
| LEDs 4–5 | Unused for the predicted digit |
| LED 6 | CNN inference completion |
| LED 7 | CNN overflow diagnostic |

These controls describe the live-camera configuration. The controlled benchmarking top levels repurpose the switch and classification LEDs as described below.

---

# Controlled Accuracy Testing

The controlled configuration uses the first 1,000 SVHN test images, divided into ten consecutive batches of 100 images. Each batch requires 307,200 bytes of initialized ROM storage.

| **File** | **Purpose** |
| --- | --- |
| `svhn_first1000_images.bin` | Original RGB test-image bytes |
| `svhn_first1000_labels.bin` | Expected dataset labels |
| `svhn_first1000_reference_predictions.bin` | Floating-point reference predictions |
| `svhn_first1000_integer_predictions.bin` | Quantized integer reference predictions |
| `memGenTestSVHNMultiImage.py` | Generates batch ROM data and corresponding label package |
| `svhn_test_rom_pkg.vhd` | Expected labels and integer predictions for the selected batch |
| `svhn_test_pixels_0000.coe` through `svhn_test_pixels_0900.coe` | Ten test-image ROM initialization files |
| `svhn_test_labels_0000.csv` through `svhn_test_labels_0900.csv` | Corresponding batch reference data |

The Python script generates the selected batch and updates the VHDL package. For example, from the directory containing the binary files:

```bash
python memGenTestSVHNMultiImage.py --test-dir . --integer-predictions svhn_first1000_integer_predictions.bin --output-dir . --start-index 900
```

Update the `blk_mem_gen_1` initialization file and the VHDL package together before rebuilding the design. The COE file and package must correspond to the same batch. The start indices are 0, 100, 200, ..., 900.

The FPGA supplies each stored image to the CNN and compares the predicted digit with its expected label and integer reference prediction. The test switch initiates a batch, LEDs 0–6 display the correct classification count, and LED 7 indicates completion. Holding the capture button after completion displays the integer prediction agreement count instead.

| **Reference or Implementation** | **Correct Classifications** | **Accuracy** |
| --- | ---: | ---: |
| Floating-point software | 906/1,000 | 90.60% |
| Quantized integer software | 900/1,000 | 90.00% |
| Physical FPGA | 900/1,000 | 90.00% |

All ten FPGA batch counts matched the integer reference. Individual prediction agreement was independently recorded for all 100 images in the final batch; matching aggregate counts alone does not establish individual agreement for the remaining batches.

---

# Hardware Latency and Throughput

The speed configuration retains the controlled 100-image workload and adds hardware cycle counters accessible through Vivado's ILA. The final batch (images 900–999) was used for the physical timing measurement.

The ILA uses the 25 MHz inference clock. The completion trigger is `test_complete_flag == 1`. The timing counters should be displayed using unsigned decimal radix.

| **Signal** | **Purpose** |
| --- | --- |
| `last_cnn_cycles` | CNN execution interval |
| `last_image_cycles` | Complete image-loading and inference interval |
| `total_batch_cycles` | Total execution interval for 100 images |
| `dbg_correct_count` | Correct classifications |
| `dbg_agreement_count` | Integer reference prediction agreement |

| **Measurement** | **Result** |
| --- | ---: |
| CNN execution cycles | 5,811,475 |
| CNN execution latency | 232.459 ms |
| Last-image cycles | 5,823,765 |
| Last-image latency | 232.951 ms |
| Total batch cycles | 582,376,599 |
| Total batch duration | 23.295064 s |
| Effective throughput | 4.293 classifications/s |

The physical timing measurements exclude camera acquisition and preprocessing. The speed configuration performs one batch per activation rather than continuously repeating the workload.

---

# Continuous Inference and Power Measurement

The continuous configuration adapts the controlled accuracy implementation to repeatedly classify the selected 100-image batch while the test switch remains HIGH. The last completed classification count remains available on the LEDs during subsequent batches. Switching LOW allows the current batch to finish before returning to idle operation.

Unlike the speed configuration, this implementation does not incorporate ILA instrumentation or hardware timing counters. The final 100-image batch was used to maintain a comparable input workload for timing and power measurements.

Physical power measurements were obtained using the Kill A Watt P4400 at the AC supply to the FPGA system.

| **Operating Condition** | **Observed Power** |
| --- | ---: |
| Continuous inference, USB connected | 3.0–3.3 W |
| Continuous inference, USB disconnected | 2.7–2.9 W |

The USB-disconnected measurements represent the primary physical power comparison. Idle consumption was observed to be consistent with the previous FPGA experiments and was not separately recorded for SVHN. The measurements represent system-level consumption rather than isolated CNN power.

---

# Vivado Configuration

The project uses the following memory IP configurations:

| **IP** | **Configuration** |
| --- | --- |
| `blk_mem_gen_0.xci` | Live frame buffer: 12-bit data, 19,200 locations, simple dual-port RAM |
| `blk_mem_gen_1.xci` | Controlled test-image ROM: 8-bit data, 307,200 locations, single-port ROM |

The live-camera configuration does not require the controlled test-image ROM. The stored color thumbnail uses memory inferred from the VHDL implementation.

The final ZedBoard constraints file (original tutorial filename `F5QMAYQILV7T6TF.xdc`) is required when reconstructing the design. Use the updated version containing the system and camera clock constraints, camera pixel-clock routing override, and I/O standards appropriate for the board's 2.5 V VADJ setting.

The synthesis top is:

```
ov7670_top
```

To reconstruct the design, include the selected top-level VHDL file, modified and reused camera sources, complete CNN Verilog hierarchy, model parameter files, applicable memory IP configurations, and final hardware constraints. For controlled testing, include the corresponding VHDL label package and ROM initialization file. Configure the ILA only for the speed implementation.

---

# RTL and Functional Validation

The standalone SVHN CNN was verified before integrating camera-derived input. Development included arithmetic verification, first convolution verification, and complete CNN simulation against intermediate values generated by the integer software reference.

The branch includes the complete CNN testbench and supporting reference files:

```
tb_svhn_complete_cnn_bram_top.v
tb_svhn_complete_cnn_bram_top.tcl
generate_svhn_conv1_reference.py
generate_svhn_vectors.py
verify_svhn_vectors.py
```

The expected-output memory files document the reference values used to verify convolution, pooling, and classification behavior. Regenerating all arithmetic vectors or reference outputs requires the corresponding integer-reference scripts and frozen quantized parameters from the model-development materials. Earlier standalone testbenches are not required for reconstructing the local deployment.

Live-camera functional validation included a handwritten digit 5 and printed SVHN samples representing all ten digit classes. All ten printed samples were correctly classified after adjustments to positioning and lighting. Color reproduction differences and boundary artifacts were also observed during camera testing.

These observations establish functional operation of the RGB camera-to-CNN pipeline rather than controlled camera accuracy or complete color fidelity.

---

# Hardware Resource Utilization

The baseline routed live-camera implementation used the following programmable-logic resources:

| **Resource** | **Used** | **Available** | **Utilization** |
| --- | ---: | ---: | ---: |
| Slice LUTs | 2,623 | 53,200 | 4.93% |
| Slice registers | 778 | 106,400 | 0.73% |
| BRAM tiles | 31 | 140 | 22.14% |
| DSP slices | 12 | 220 | 5.45% |

The design satisfied the applied timing constraints, with setup slack of 6.066 ns and hold slack of 0.056 ns. External camera interface timing remained incompletely constrained.

Vivado estimated total on-chip power at 0.242 W with low confidence. This estimate is separate from the physical AC power observations. The baseline resource measurements exclude the additional controlled test ROM and speed instrumentation.

---

# Relationship to Previous Implementations

The implementation reuses the camera subsystem from MNIST and the CNN arithmetic architecture from EMNIST. The principal changes were:

- supporting RGB565 acquisition and 32 × 32 × 3 CNN input;
- replacing thresholding with RGB component expansion;
- expanding first-layer convolution arithmetic and feature-map memory addressing;
- replacing global average pooling with regional average pooling;
- supporting ten digit classifications; and
- expanding controlled image storage and adapting the accuracy, speed, and continuous inference configurations.

The existing camera configuration interface, VGA visualization, capture controls, and 25 MHz CNN inference clock were retained where applicable.

---

# Reproducibility Notes

The branch preserves the final local FPGA source configurations and the controlled SVHN test inputs. The trained parameters correspond to the selected spatial CNN and its integer reference implementation.

Only one top-level configuration should be compiled at a time. Keep the test-image COE file and generated VHDL package synchronized, and retain the original memory initialization filenames referenced by the RTL.

The camera-derived RGB values originate from RGB565 expansion and therefore do not have the same native color precision as the original SVHN dataset images. Camera-based results are affected by acquisition conditions and are distinct from controlled dataset accuracy.

Hardware timing, resource utilization, estimated on-chip power, and physical system power represent different measurement conditions. The ILA-instrumented speed configuration is not the configuration used for the primary physical power measurements.

Generated Vivado caches, intermediate prototype modules, duplicate IP netlists, and earlier diagnostic configurations are not required to reconstruct the working implementations.

---

# Related Branches

The SVHN model-development branches contain the selected trained model, Python training and evaluation scripts, quantization materials, and model-selection evidence. The preceding EMNIST FPGA implementation provides the unchanged camera infrastructure and the basis for the CNN arithmetic architecture.

This branch, `SVHN-FPGA-local-code`, consolidates the source code for the four local SVHN FPGA experimental configurations. Supporting implementation reports, simulation logs, ILA captures, and physical measurement observations complement these sources as experimental evidence.

---

# Dissertation Context

This branch supports the SVHN local FPGA methodology and experimental results described in the dissertation. The implementation demonstrates that the selected spatial CNN can execute locally on the ZedBoard using both camera-derived RGB images and controlled SVHN dataset inputs.

The dissertation provides the formal methodology, results, experimental limitations, and interpretation of the hardware implementation across the evaluated computational environments.
