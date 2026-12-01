# EMNIST Models

This branch contains the selected EMNIST Balanced reference model and serves as the entry point for the model-development and implementation branches associated with the dissertation:

**Machine Learning on the Edge: Performance and Security Evaluation of Artificial Neural Network Implementations in Embedded Systems**

The EMNIST experiments extend the original MNIST handwritten-digit classification task to 47 classes representing handwritten digits and letters.

Multiple fully connected and convolutional neural network (CNN) architectures were evaluated before selecting a compact CNN for subsequent FPGA and Unity implementations.

**Status: Reference Model and ONNX Export Complete**

The selected PyTorch reference model has been developed and validated. The compact CNN has also been exported to ONNX and validated against the PyTorch reference model for subsequent Unity implementations on Windows PC and Meta Quest 3S.

Platform-specific implementations and experimental results are maintained in their respective branches.

---

## Repository Organization

The EMNIST model work is separated into three branches:

```text
EMNIST-Models
    ├── EMNIST-Models-Code
    └── EMNIST-Models-Data-and-Notebook
```

### `EMNIST-Models`

Entry point for the selected EMNIST model artifacts.

This branch preserves the trained reference model and its validated ONNX representation and provides navigation to the model-development code and experimental evidence.

### `EMNIST-Models-Code`

Contains the Python source used for:

- EMNIST dataset preparation and verification;
- fully connected network training;
- CNN model development;
- model training and validation;
- architecture comparisons;
- preliminary numerical-precision evaluation;
- ONNX export and validation; and
- Unity test-data preparation.

### `EMNIST-Models-Data-and-Notebook`

Contains the reproducibility notebook and supporting artifacts documenting:

- dataset verification;
- historical model-development experiments;
- training and validation results;
- classification accuracy;
- saved model checkpoints;
- confusion matrices;
- model comparisons;
- preliminary quantization results; and
- ONNX export and numerical validation.

---

# Selected EMNIST Model

The selected reference model is a compact CNN developed using the EMNIST Balanced dataset.

The model architecture is:

```text
28 × 28 × 1 Input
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
Global Average Pooling
    ↓
Dense 47
    ↓
argmax prediction
```

The network contains **26,351 trainable parameters**.

The validated reference-model results were:

```text
Validation accuracy:
87.10%

Test images:
18,800

Correct classifications:
16,327

Test accuracy:
86.85%
```

The compact architecture was selected to balance classification performance with model complexity and the resource limitations of the FPGA implementation.

A larger CNN achieved 89.47% test accuracy but was not selected as the primary hardware implementation model.

---

# Model Artifacts

The primary model artifacts are:

| Artifact | Purpose |
|---|---|
| `best_cnn_checkpoint_compact.pt` | Selected trained compact CNN checkpoint |
| `emnist_compact_cnn.onnx` | Validated ONNX representation for Unity inference |
| `training_summary_compact.json` | Training configuration and reference-model validation results |

The PyTorch checkpoint preserves the selected model's trained parameters and provides the starting point for subsequent implementation work.

The ONNX model preserves the compact CNN architecture and trained float32 parameters for execution through Unity Inference Engine.

Additional experimental checkpoints, ONNX validation results, and training data are maintained in `EMNIST-Models-Data-and-Notebook` rather than duplicated in this branch.

---

# FPGA Model Adaptation

The compact CNN was selected for implementation on the ZedBoard FPGA.

The adaptation workflow includes:

```text
Trained PyTorch Model
    ↓
Parameter Quantization
    ↓
Integer Arithmetic Reference
    ↓
Verilog CNN Implementation
    ↓
Simulation and Verification
    ↓
ZedBoard Implementation
```

The FPGA implementation uses the trained reference model as the starting point for hardware-specific parameter conversion and inference logic.

Integer arithmetic, parameter memory files, simulation results, Vivado projects, and hardware measurements are maintained in the corresponding FPGA implementation branches.

These materials are not duplicated in this model entry-point branch.

---

# Unity Model Adaptation

**Status: ONNX Export and Validation Complete**

The selected compact CNN was exported from `best_cnn_checkpoint_compact.pt` to `emnist_compact_cnn.onnx` without retraining or quantization.

The exported model uses:

- ONNX opset 13 and IR version 7;
- input tensor shape `[1, 1, 28, 28]`;
- output tensor shape `[1, 47]`; and
- Conv, Relu, MaxPool, GlobalAveragePool, Flatten, and Gemm operators.

The ONNX model was validated against the original PyTorch checkpoint using ONNX Runtime.

The complete 18,800-image EMNIST Balanced test set produced:

| Validation Measure | Result |
|---|---:|
| PyTorch correct classifications | 16,327 / 18,800 |
| ONNX Runtime correct classifications | 16,327 / 18,800 |
| Classification accuracy | 86.85% |
| Prediction agreement | 18,800 / 18,800 |
| Maximum absolute output-score difference | 0.00002288 |

The exported model provides the common floating-point CNN for Unity inference on Windows PC and Meta Quest 3S.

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
CPU and GPUCompute Evaluation
```

The ONNX export code is maintained in `EMNIST-Models-Code`, while the reproducibility notebook, validation CSV, and supporting screenshots are maintained in `EMNIST-Models-Data-and-Notebook`.

The Unity implementation branches document application integration, controlled classification accuracy, execution backends, and platform-specific performance measurements.

The ONNX model is used for Unity inference rather than the FPGA's separate integer arithmetic implementation.

---

# Dataset

The EMNIST Balanced dataset contains:

- 112,800 training images;
- 18,800 test images;
- 47 balanced classification categories; and
- 28 × 28 grayscale images.

Official dataset source:

https://www.nist.gov/itl/products-and-services/emnist-dataset

The dataset is not duplicated in this branch.

Dataset preparation, image orientation correction, and training procedures are documented in the model-development code and reproducibility notebook.

The Unity test-data preparation scripts preserve the official test-set ordering, correct the original IDX image orientation, and normalize the images before export.

---

# Current Repository Scope

This branch preserves the selected EMNIST reference model and its validated ONNX representation.

Completed model-development work includes:

- development and selection of the compact CNN;
- preservation of the trained PyTorch checkpoint;
- reference-model accuracy validation;
- ONNX export and numerical validation; and
- preparation of a common model for Unity inference.

FPGA and Unity implementations, deployment-specific measurements, and experimental analysis are maintained in their respective branches.

The primary Python training scripts, complete experimental results, and development notebooks remain in their corresponding model-development branches.

---

# Reproducibility Notes

The saved PyTorch checkpoint preserves the selected trained model rather than requiring a new training run.

Retraining may produce different weights or classification results depending on the training configuration and software environment.

The reference model's reported accuracy was obtained using the independent EMNIST Balanced test set.

The ONNX model was generated from the selected checkpoint and validated against the PyTorch reference. All 18,800 test-set predictions agreed, with only minor numerical differences in output scores.

The model-development notebook documents the original training and validation workflow, ONNX export procedure, and corresponding numerical validation.

Subsequent FPGA and Unity classification results are reported separately because numerical representations, execution environments, and evaluation conditions may differ.

---

# Dissertation Context

This branch supports the EMNIST model development and reference-model validation presented in the dissertation.

The selected model establishes the starting point for evaluating CNN inference across the FPGA, Windows PC, and Meta Quest 3S computational environments.

The repository preserves the trained model and implementation artifacts, while the dissertation provides the formal methodology, results, performance comparisons, security evaluation, and interpretation of deployment trade-offs.

See the master repository README for the complete branch organization and experimental context.
