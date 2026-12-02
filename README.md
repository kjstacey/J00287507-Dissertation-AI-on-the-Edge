# SVHN Models

This branch contains the selected Street View House Numbers (SVHN) reference model and serves as the entry point for the model-development and implementation branches associated with the dissertation:

**Machine Learning on the Edge: Performance and Security Evaluation of Artificial Neural Network Implementations in Embedded Systems**

The SVHN experiments extend the MNIST and EMNIST classification tasks from handwritten grayscale images to the classification of numeric digits extracted from natural RGB images.

Three convolutional neural network (CNN) architectures were evaluated before selecting a spatial CNN for subsequent FPGA, Unity, and cloud-assisted implementations.

**Status: Reference Model and ONNX Export Complete — FPGA Implementation Preparation Complete**

The selected PyTorch reference model has been developed and validated. The spatial CNN has also been exported to ONNX and validated against the PyTorch reference model for subsequent Unity implementations on Windows PC and Meta Quest 3S.

Software-based integer reference validation and preliminary FPGA arithmetic verification have been completed. FPGA hardware implementation and platform-specific deployment experiments represent subsequent experimental stages.

Platform-specific implementations and experimental results are maintained separately in their respective branches.

---

## Repository Organization

The SVHN model work is separated into three branches:

```text
svhn-models
    ├── svhn-models-code
    └── svhn-models-data-and-notebook
```

### `svhn-models`

Entry point for the selected SVHN model artifacts.

This branch preserves the trained reference model and its validated ONNX representation and provides navigation to the model-development code and experimental evidence.

### `svhn-models-code`

Contains the Python source used for:

- SVHN dataset preparation and verification;
- CNN architecture definitions;
- lightweight, compact, and spatial CNN training;
- model training and validation;
- architecture comparisons;
- official reference-model evaluation;
- ONNX export and validation; and
- binary test-data preparation.

### `svhn-models-data-and-notebook`

Contains the reproducibility notebook and supporting artifacts documenting:

- dataset verification;
- candidate CNN development experiments;
- training configurations and dataset partitions;
- training and validation results;
- classification accuracy;
- saved model checkpoints;
- confusion matrices;
- model comparisons;
- ONNX export and numerical validation;
- binary test-data specifications; and
- supporting experimental figures and screenshots.

---

# Selected SVHN Model

The selected reference model is a spatial CNN developed using the cropped-digit format of the SVHN dataset.

The model architecture is:

```text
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
Regional Average Pooling
    4 × 4 kernel, stride 4
    ↓
64 × 2 × 2 Feature Representation
    ↓
Flatten — 256 Features
    ↓
Dense 10
    ↓
argmax prediction
```

The network contains **26,154 trainable parameters** and requires **2,804,224 multiply-accumulate (MAC) operations per inference** across its convolutional and fully connected layers.

Unlike the selected EMNIST compact CNN, which uses global average pooling, the SVHN spatial CNN retains four regional averages from each final feature map.

This preserves limited spatial information while maintaining a parameter count comparable to the EMNIST reference model.

## Candidate Model Comparison

Three candidate CNN architectures were evaluated using identical training and validation partitions and consistent training conditions.

| Model | Trainable Parameters | MAC Operations | Best Validation Accuracy |
|---|---:|---:|---:|
| Lightweight CNN | 6,362 | 811,328 | 74.91% |
| Compact CNN | 24,234 | 2,802,304 | 87.24% |
| Spatial CNN | 26,154 | 2,804,224 | **90.83%** |

The spatial CNN was selected because it achieved the highest validation accuracy while introducing only a limited increase in computational complexity relative to the compact CNN.

Compared with the compact CNN, the spatial architecture improved validation accuracy by 3.59 percentage points while increasing the parameter count by approximately 7.92% and the number of convolutional and fully connected MAC operations by less than 0.07%.

The selected architecture also contains fewer trainable parameters than the EMNIST compact CNN, which contains 26,351 parameters.

The complete candidate architecture comparisons and training histories are maintained in `svhn-models-data-and-notebook`.

## Reference Model Validation

The selected spatial CNN checkpoint corresponds to epoch 47 of the 50-epoch training experiment.

The validated reference-model results were:

```text
Validation images:
7,326

Correct validation classifications:
6,654

Validation accuracy:
90.83%

Official test images:
26,032

Correct classifications:
23,751

Test accuracy:
91.24%
```

The official test partition remained independent of model training and architecture selection.

A controlled benchmarking subset consisting of the first 1,000 official test images produced:

```text
Controlled test images:
1,000

Correct classifications:
906

Classification accuracy:
90.60%
```

The complete official test partition and controlled benchmarking subset provide reference classifications for subsequent deployment experiments.

---

# Model Artifacts

The primary model artifacts are:

| Artifact | Purpose |
|---|---|
| `best_cnn_checkpoint_spatial.pt` | Selected trained spatial CNN checkpoint |
| `svhn_spatial_cnn.onnx` | Validated ONNX representation for floating-point inference |
| `training_config_spatial.json` | Selected CNN training configuration |
| `test_results_spatial.json` | Official reference-model classification results |
| `onnx_validation_spatial.json` | PyTorch and ONNX numerical validation results |

The PyTorch checkpoint preserves the selected model's trained parameters and provides the starting point for subsequent implementation work.

The ONNX model preserves the spatial CNN architecture and trained float32 parameters for execution through Unity Inference Engine and other compatible inference environments.

Additional experimental checkpoints, training histories, prediction arrays, confusion matrices, and supporting experimental evidence are maintained in `svhn-models-data-and-notebook` rather than duplicated in this branch.

---

# FPGA Model Adaptation

**Status: Integer Reference and Software-Based Verification Complete**

The spatial CNN was selected for subsequent implementation on the ZedBoard FPGA.

The adaptation workflow includes:

```text
Trained PyTorch Model
    ↓
Parameter Quantization
    ↓
Integer Arithmetic Reference
    ↓
Integer Reference Validation
    ↓
Arithmetic Verification Vectors
    ↓
FPGA Memory Initialization
    ↓
VHDL CNN Implementation
    ↓
Simulation and Verification
    ↓
ZedBoard Implementation
```

The FPGA implementation uses the trained reference model as the starting point for hardware-specific parameter conversion and inference logic.

The numerical representation retains the general approach established during the EMNIST FPGA experiments:

- unsigned eight-bit input values;
- signed eight-bit weights;
- signed 32-bit biases;
- signed 32-bit accumulator representation;
- unsigned eight-bit activation values;
- Q24 fixed-point requantization; and
- integer classification scores.

The SVHN adaptation additionally accommodates three input color channels and regional average pooling.

## Integer Reference Validation

The selected CNN was converted to an integer representation using calibration images drawn exclusively from the training partition.

The frozen quantized parameters were subsequently evaluated using the complete official test partition.

| Validation Measure | Floating Point | Integer Reference |
|---|---:|---:|
| Official test images | 26,032 | 26,032 |
| Correct classifications | 23,751 | 23,701 |
| Classification accuracy | 91.24% | 91.05% |
| First 1,000 correct classifications | 906 | 900 |
| Controlled subset accuracy | 90.60% | 90.00% |

Prediction agreement between the floating-point and integer reference models was:

- 25,512 of 26,032 predictions (98.0025%) across the complete official test partition; and
- 980 of 1,000 predictions (98.00%) across the controlled benchmarking subset.

Quantization reduced full-test classification accuracy by approximately 0.192 percentage points.

Software-based arithmetic verification and first-layer reference output generation were also completed before FPGA hardware implementation.

The integer reference implementation, quantized parameters, parameter memory files, arithmetic verification vectors, simulation results, Vivado projects, and hardware measurements are maintained separately from this model entry-point branch.

The reported integer reference results represent software-based inference and do not constitute measured FPGA classification accuracy or hardware performance.

---

# Unity Model Adaptation

**Status: ONNX Export and Validation Complete**

The selected spatial CNN was exported from `best_cnn_checkpoint_spatial.pt` to `svhn_spatial_cnn.onnx` without retraining or quantization.

The exported model uses:

- ONNX opset 13;
- input tensor shape `[1, 3, 32, 32]`;
- output tensor shape `[1, 10]`;
- float32 input and output values; and
- AveragePool, Conv, Flatten, Gemm, MaxPool, and Relu operators.

The ONNX model was validated against the original PyTorch checkpoint using ONNX Runtime.

The complete 26,032-image official SVHN test set produced:

| Validation Measure | Result |
|---|---:|
| PyTorch correct classifications | 23,751 / 26,032 |
| ONNX Runtime correct classifications | 23,751 / 26,032 |
| Classification accuracy | 91.24% |
| Prediction agreement | 26,032 / 26,032 (100%) |
| Maximum absolute output-score difference | 0.0000152587890625 |
| Mean absolute output-score difference | 0.000001078083939 |
| First 1,000 correct classifications | 906 / 1,000 |

The exported model provides the common floating-point CNN for subsequent Unity inference on Windows PC and Meta Quest 3S.

The implementation workflow is:

```text
Selected PyTorch CNN
    ↓
ONNX Model Export
    ↓
PyTorch / ONNX Runtime Validation
    ↓
Unity Inference Engine
    ↓
Windows PC / Meta Quest 3S
    ↓
Platform-Specific Inference Evaluation
```

The ONNX export and validation code is maintained in `svhn-models-code`, while the reproducibility notebook, prediction arrays, numerical validation results, and supporting screenshots are maintained in `svhn-models-data-and-notebook`.

The Unity implementation branches will document application integration, controlled classification accuracy, execution backends, and platform-specific performance measurements.

The ONNX model is intended for floating-point inference rather than the FPGA's separate integer arithmetic implementation.

---

# Cloud-Assisted Model Adaptation

The selected spatial CNN and its standardized RGB input representation also support subsequent cloud-assisted inference experiments.

The cloud-assisted implementations will reuse the selected floating-point model without retraining.

The standardized binary input format provides a common representation for transferring SVHN images between client applications and a remote inference service.

Cloud service implementation, communication procedures, classification accuracy, latency, and other deployment-specific measurements are documented separately from model development.

---

# Dataset

The cropped-digit format of the SVHN dataset contains:

- 73,257 training images;
- 26,032 test images;
- 531,131 additional training images;
- 10 numeric classification categories; and
- 32 × 32 RGB images.

The additional training partition was excluded from these experiments.

Official dataset source:

https://ufldl.stanford.edu/housenumbers/

The original dataset is not duplicated in this branch.

A stratified 90/10 division of the official training partition produced 65,931 training images and 7,326 validation images.

Unlike EMNIST, SVHN does not require spatial transposition to correct image orientation.

Dataset preparation preserves the original RGB channels and spatial orientation and converts the original label value of ten to zero.

Floating-point model inputs are normalized to the range 0–1 by dividing the original unsigned eight-bit pixel values by 255.

Dataset preparation and training procedures are documented in the model-development code and reproducibility notebook.

## Deployment Test Data

The official SVHN test images were exported using a common binary representation to support subsequent FPGA, Unity, and cloud-assisted implementations.

The exported representation uses:

- 32 × 32 RGB images;
- unsigned eight-bit pixel values;
- interleaved RGB channel ordering;
- row-major pixel ordering;
- 3,072 bytes per image; and
- unsigned eight-bit classification labels.

The complete official test partition and a separate controlled subset consisting of the first 1,000 images were prepared.

The original dataset ordering is preserved in both exports.

The controlled subset is divided into ten blocks of 100 distinct images for subsequent FPGA benchmarking.

The exported binary image and label files are not duplicated in the repository because of their size.

The data-export script is maintained in `svhn-models-code`, and the corresponding `svhn_test_manifest.json`, which records the exported file specifications, sizes, and SHA-256 checksums, is maintained in `svhn-models-data-and-notebook`.

---

# Current Repository Scope

This branch preserves the selected SVHN reference model and its validated ONNX representation.

Completed model-development and preparation work includes:

- SVHN dataset preparation and verification;
- development and comparison of three CNN architectures;
- selection of the spatial CNN;
- preservation of the trained PyTorch checkpoint;
- reference-model classification accuracy validation;
- ONNX export and numerical validation;
- standardized binary test-data preparation;
- integer reference development and validation;
- frozen parameter quantization; and
- software-based arithmetic verification and Conv1 reference output generation.

FPGA hardware implementation, Unity integration, cloud-assisted implementations, deployment-specific measurements, and experimental analysis are maintained separately as the respective experiments are completed.

The primary Python training scripts, complete experimental results, and development notebook remain in their corresponding model-development branches.

---

# Reproducibility Notes

The saved PyTorch checkpoint preserves the selected trained model rather than requiring a new training run.

Retraining may produce different weights or classification results depending on the training configuration and software environment.

All three candidate CNN architectures were evaluated using identical training and validation partitions.

The reference model's reported classification accuracy was obtained using the independent official SVHN test partition after architecture selection.

The ONNX model was generated from the selected checkpoint and validated against the PyTorch reference. All 26,032 test-set predictions agreed, with only minor numerical differences in output scores.

The model-development notebook documents the original training and validation workflow, candidate architecture comparisons, ONNX export procedure, and corresponding numerical validation.

The original SVHN dataset must be obtained separately to reproduce model training or execute inference across the complete official test partition.

The exported binary test data can be regenerated using the retained model-development scripts and verified against the recorded SHA-256 checksums.

The floating-point and integer reference results represent separate numerical implementations of the same selected trained CNN.

Subsequent FPGA implementation fidelity will be evaluated against the integer software reference, while floating-point implementations can be evaluated against the PyTorch and ONNX reference predictions.

Classification accuracy and prediction agreement are evaluated separately because identical aggregate accuracy does not necessarily indicate identical individual classifications.

Subsequent FPGA, Unity, and cloud-assisted classification results are reported separately because numerical representations, execution environments, and evaluation conditions may differ.

---

# Dissertation Context

This branch supports the SVHN model development and reference-model validation presented in the dissertation.

The selected model establishes the starting point for evaluating CNN inference across FPGA, Windows PC, Meta Quest 3S, and cloud-assisted computational environments.

The SVHN experiments increase input dimensionality and image complexity relative to MNIST and EMNIST while maintaining a comparable model parameter count.

The repository preserves the trained model and implementation artifacts, while the dissertation provides the formal methodology, results, performance comparisons, security evaluation, and interpretation of deployment trade-offs.

See the master repository README for the complete branch organization and experimental context.
