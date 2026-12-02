# SVHN Models Code

This branch contains the Python source code used to prepare, train, validate, and compare convolutional neural network (CNN) models for the Street View House Numbers (SVHN) dataset as part of the dissertation:

**Machine Learning on the Edge: Performance and Security Evaluation of Artificial Neural Network Implementations in Embedded Systems**

The SVHN experiments extended the MNIST and EMNIST classification tasks from handwritten grayscale images to the classification of numeric digits extracted from natural RGB images.

The model-development process evaluated three CNN architectures before selecting a spatial CNN for subsequent FPGA and Unity implementations.

This branch contains the model-development and model-export code. Training outputs, experimental notebooks, accuracy results, exported model artifacts, and supporting data are maintained separately in the corresponding notebook and data branch.

---

## SVHN Dataset

The experiments used the cropped-digit format of the SVHN dataset, which contains:

- 73,257 training images;
- 26,032 test images;
- 531,131 additional training images;
- 10 numeric classification categories; and
- 32 × 32 RGB images.

The additional training partition was excluded from these experiments.

The official dataset is available at:

https://ufldl.stanford.edu/housenumbers/

The original dataset files are not included in this repository to avoid duplicating the original data.

The preparation scripts verify the dataset structure, preserve the original RGB channels and spatial orientation, and convert the original label value of ten to zero.

Unlike EMNIST, SVHN does not require spatial transposition to correct image orientation.

### SVHN Training Image Examples

![SVHN training image examples](train_samples.png)

### SVHN Test Image Examples

![SVHN test image examples](test_samples.png)

These figures were generated during dataset inspection to verify image orientation, color representation, and label correspondence.

---

# Model Development

The SVHN experiments evaluated three CNN architectures to examine the relationship between classification accuracy, computational complexity, and anticipated FPGA implementation requirements.

The model-development sequence included:

```text
SVHN Cropped-Digit Dataset
    ↓
Dataset Verification and Preparation
    ↓
Training and Validation Partitioning
    ↓
CNN Candidate Experiments
    ├── Lightweight CNN
    ├── Compact CNN
    └── Spatial CNN
    ↓
Architecture Comparison
    ↓
Model Selection
    ↓
Official Test-Set Validation
    ↓
ONNX Export and Validation
    ↓
FPGA and Unity Adaptation
```

## Dataset Preparation

The associated scripts include:

- `inspect_svhn.py` — Verifies dataset structure, image dimensions, RGB representation, and label correspondence.
- `svhn_data.py` — Loads and prepares the SVHN dataset for model development.

A stratified 90/10 division of the official training partition produced:

- 65,931 training images; and
- 7,326 validation images.

The division used a random seed of 42. The resulting indices were retained to ensure that all candidate architectures used identical training and validation partitions.

The official test set remained independent of model training and architecture selection.

Pixel values were normalized to the range 0–1 by dividing the original unsigned eight-bit values by 255.

## CNN Experiments

The associated scripts include:

- `svhn_models.py` — Defines the lightweight, compact, and spatial CNN architectures.
- `train_svhn.py` — Supports candidate model training, validation, checkpoint selection, and model comparison.
- `evaluate_svhn.py` — Evaluates the selected trained model using the official SVHN test partition.

Each candidate architecture uses three convolutional layers with ReLU activation, maximum pooling following the first two convolutional layers, average pooling, and a fully connected classification layer.

The architectures differ in their convolutional channel counts and the average pooling operation preceding classification.

### Candidate Architecture Comparison

| Characteristic | Lightweight CNN | Compact CNN | Spatial CNN |
|---|---:|---:|---:|
| Input dimensions | 3 × 32 × 32 | 3 × 32 × 32 | 3 × 32 × 32 |
| Conv1 channels | 8 | 16 | 16 |
| Conv2 channels | 16 | 32 | 32 |
| Conv3 channels | 32 | 64 | 64 |
| Average pooling output | 1 × 1 | 1 × 1 | 2 × 2 |
| Fully connected inputs | 32 | 64 | 256 |
| Output classes | 10 | 10 | 10 |
| Trainable parameters | 6,362 | 24,234 | 26,154 |
| MAC operations | 811,328 | 2,802,304 | 2,804,224 |

The MAC operation counts represent the convolutional and fully connected layers and exclude pooling, activation, and bias addition operations.

## Training Configuration

All three candidate architectures were trained using consistent experimental conditions.

| Configuration | Value |
|---|---|
| Training epochs | 50 |
| Batch size | 128 |
| Optimizer | AdamW |
| Loss function | Cross-entropy |
| Learning rate | 0.001 |
| Weight decay | 0.0001 |
| Random seed | 42 |
| Training device | CUDA |
| PyTorch version | 2.8.0+cu126 |

Training augmentation included:

- rotations of up to eight degrees;
- horizontal and vertical translations of up to eight percent of the image dimensions; and
- scaling factors between 0.95 and 1.05.

Augmentation was applied only to the training partition. Validation and test images retained their original appearance.

Training and validation accuracy and loss were recorded after each epoch. The checkpoint associated with the highest validation accuracy was retained for each candidate.

## Candidate Training Results

| Measurement | Lightweight CNN | Compact CNN | Spatial CNN |
|---|---:|---:|---:|
| Training epochs | 50 | 50 | 50 |
| Best validation epoch | 50 | 49 | 47 |
| Best validation accuracy | 74.91% | 87.24% | 90.83% |
| Training duration (s) | 1,195.05 | 1,303.98 | 1,355.26 |

The spatial CNN achieved the highest validation accuracy while maintaining a parameter count comparable to the selected EMNIST CNN.

The spatial architecture was selected for subsequent deployment experiments.

---

# Selected Spatial CNN

The selected architecture uses three convolutional layers with 16, 32, and 64 output channels, respectively, followed by regional average pooling and a ten-class fully connected output layer.

Unlike the EMNIST compact CNN, which uses global average pooling, the SVHN spatial CNN retains four regional averages from each final feature map.

![Selected SVHN spatial CNN architecture](svhn_cnn_architecture.png)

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

## Selected Architecture Specifications

Output dimensions are represented in channel-first order.

| Layer | Output Dimensions | Trainable Parameters |
|---|---|---:|
| Input | 3 × 32 × 32 | 0 |
| Conv1 and ReLU | 16 × 32 × 32 | 448 |
| MaxPool1 | 16 × 16 × 16 | 0 |
| Conv2 and ReLU | 32 × 16 × 16 | 4,640 |
| MaxPool2 | 32 × 8 × 8 | 0 |
| Conv3 and ReLU | 64 × 8 × 8 | 18,496 |
| Regional average pooling | 64 × 2 × 2 | 0 |
| Flatten | 256 | 0 |
| Fully connected | 10 | 2,570 |
| **Total** | | **26,154** |

The selected model contains **26,154 trainable parameters** and requires **2,804,224 MAC operations per inference**.

The regional average pooling operation divides each 8 × 8 feature map into four nonoverlapping 4 × 4 regions.

This preserves limited spatial information without introducing additional convolutional layers.

Compared with the compact CNN, the spatial CNN achieved an improvement of 3.59 percentage points in validation accuracy while increasing:

- trainable parameters by approximately 7.92%; and
- convolutional and fully connected MAC operations by less than 0.07%.

The selected model also maintains a parameter count comparable to the EMNIST compact CNN, which contains 26,351 trainable parameters.

## Reference Model Validation

The selected checkpoint, `best_cnn_checkpoint_spatial.pt`, corresponds to epoch 47 of the spatial CNN training experiment.

The reference model produced:

```text
Validation classifications:
6,654 / 7,326

Validation accuracy:
90.83%

Official test classifications:
23,751 / 26,032

Official test accuracy:
91.24%

First 1,000 test classifications:
906 / 1,000

Controlled subset accuracy:
90.60%
```

The complete official test partition was evaluated following architecture selection.

Individual predictions and corresponding ground-truth labels were retained to support subsequent comparisons of classification accuracy and implementation fidelity.

The selected trained model provides the floating-point reference for the subsequent FPGA and Unity adaptations.

---

# ONNX Export and Deployment Test Data Preparation

The selected spatial CNN was exported to ONNX for subsequent execution through Unity Inference Engine on Windows PC and Meta Quest 3S and for cloud-assisted inference.

The export uses the trained `best_cnn_checkpoint_spatial.pt` checkpoint without retraining or quantization.

The associated scripts include:

- `export_svhn_onnx.py` — Exports the selected spatial CNN to ONNX.
- `validate_svhn_onnx.py` — Validates the exported model against the PyTorch reference model.
- `export_svhn_test_data.py` — Exports the official test dataset and controlled benchmarking subset into binary image, label, and reference prediction files.

## ONNX Model Export

The exported model, `svhn_spatial_cnn.onnx`, preserves the selected spatial CNN architecture and float32 parameters.

The ONNX model uses:

- operator set version 13;
- input tensor shape `[1, 3, 32, 32]`;
- output tensor shape `[1, 10]`;
- channel-first RGB input ordering; and
- floating-point classification scores.

Input pixels are normalized to the range 0–1 before inference.

## ONNX Model Validation

Validation using the complete official SVHN test partition produced:

```text
PyTorch correct classifications:
23,751 / 26,032

ONNX Runtime correct classifications:
23,751 / 26,032

PyTorch accuracy:
91.2377%

ONNX Runtime accuracy:
91.2377%

Prediction agreement:
26,032 / 26,032 (100%)

Maximum absolute output-score difference:
0.0000152587890625

Mean absolute output-score difference:
0.000001078083939
```

The small numerical differences between the floating-point classification scores did not alter the predicted classification of any test image.

The ONNX model, validation results, prediction arrays, and reproducibility notebook are maintained in the corresponding notebook and data branch.

## Binary Test Data Export

The test-data export script preserves the original image orientation, RGB channels, official test-set ordering, and class labels.

Unlike the EMNIST Unity-specific float32 test-data representation, the SVHN binary export retains the original unsigned eight-bit RGB pixel values.

This provides a common input representation for subsequent FPGA, Unity, and cloud-assisted implementations.

Each image contains:

```text
32 × 32 × 3 = 3,072 bytes
```

The complete official test partition contains 26,032 images.

A separate controlled benchmarking subset contains the first 1,000 images in their original dataset order.

The exported files include:

| File | Records | Size (bytes) |
|---|---:|---:|
| `svhn_full_images.bin` | 26,032 | 79,970,304 |
| `svhn_full_labels.bin` | 26,032 | 26,032 |
| `svhn_full_reference_predictions.bin` | 26,032 | 26,032 |
| `svhn_first1000_images.bin` | 1,000 | 3,072,000 |
| `svhn_first1000_labels.bin` | 1,000 | 1,000 |
| `svhn_first1000_reference_predictions.bin` | 1,000 | 1,000 |

### Binary Data Format

| Property | Specification |
|---|---|
| Image dimensions | 32 × 32 |
| Color channels | RGB |
| Pixel representation | uint8 |
| Pixel range | 0–255 |
| Image layout | NHWC |
| Pixel ordering | Row-major, top row first |
| Channel ordering | Interleaved RGB |
| Bytes per image | 3,072 |
| Label representation | uint8 |
| Class range | 0–9 |

The image bytes are organized as:

```text
R0 G0 B0 R1 G1 B1 R2 G2 B2 ...
```

The floating-point reference model requires conversion from interleaved RGB ordering to channel-first ordering and normalization by 255.

No spatial rotation, flipping, transposition, or grayscale conversion is required.

The export script also generates `svhn_test_manifest.json`, which records image dimensions, data ordering, file sizes, record counts, and SHA-256 checksums.

The exported binary files and manifest are maintained separately from the model-development source code.

---

# Software Environment

Model development used Python and supporting numerical and machine learning libraries.

Primary dependencies include:

- Python;
- NumPy;
- SciPy;
- PyTorch;
- Torchvision;
- Scikit-learn;
- Matplotlib; and
- Pillow.

ONNX export and numerical validation additionally require ONNX and ONNX Runtime.

The software environment is documented in:

- `requirementsFPGA.txt` — Software dependencies associated with model development and FPGA preparation.
- `requirementsOnnx.txt` — Software dependencies associated with ONNX export and validation.

The model-development environment used Python 3.12 and PyTorch 2.8.0 with CUDA 12.6 support.

CUDA acceleration was used during candidate model training. CPU-based inference was used for the floating-point reference and ONNX validation procedures.

---

# Reproducing Model Development

The original SVHN dataset files must be obtained separately and placed in the expected data directory.

```text
data/
├── train_32x32.mat
└── test_32x32.mat
```

The additional SVHN training partition is not required.

## Dataset Verification

```bash
python inspect_svhn.py
```

## Compact CNN Training

```bash
python train_svhn.py --models compact --epochs 50
```

## Spatial CNN Training

```bash
python train_svhn.py --models spatial --epochs 50 --output outputs_spatial
```

## Lightweight CNN Training

```bash
python train_svhn.py --models lightweight --epochs 50 --output outputs_lightweight
```

Separate output directories preserve the training configuration, dataset indices, checkpoints, learning histories, and model comparison results for each experiment.

## Selected Model Evaluation

```bash
python evaluate_svhn.py --checkpoint outputs_spatial/best_cnn_checkpoint_spatial.pt
```

## ONNX Export

```bash
python export_svhn_onnx.py
```

## ONNX Validation

```bash
python validate_svhn_onnx.py
```

## Binary Test Data Export

```bash
python export_svhn_test_data.py
```

The ONNX export and validation scripts require the selected trained spatial CNN checkpoint.

The test-data export procedure requires the official SVHN test partition and the corresponding reference predictions.

---

# Model Artifacts and Experimental Data

This code branch does not duplicate the complete training output directories.

The corresponding notebook and data branch preserves the model-development artifacts, including:

- training and validation histories;
- candidate model checkpoints;
- training configurations;
- training and validation partition indices;
- model comparison results;
- official test classification results;
- individual reference predictions;
- the selected spatial CNN ONNX model;
- ONNX Runtime validation results;
- binary test-data specifications and manifests;
- supporting experimental figures and screenshots; and
- reproducibility notebooks.

The selected spatial CNN checkpoint is retained with the model artifacts so that subsequent platform implementations can use the same trained parameters.

The original SVHN dataset is obtained separately from the official dataset source.

---

# Subsequent Implementation

The selected spatial CNN serves as the reference model for the FPGA, Unity, and cloud-assisted experiments.

## FPGA Implementation

The FPGA implementation adapts the selected spatial CNN to the ZedBoard's programmable logic.

The hardware-specific workflow includes:

```text
Trained Spatial CNN
    ↓
Weight and Bias Quantization
    ↓
Integer Arithmetic Reference
    ↓
Integer Reference Validation
    ↓
Arithmetic Verification Vectors
    ↓
FPGA Memory Initialization
    ↓
HDL CNN Implementation
    ↓
Vivado Simulation
    ↓
Synthesis and Implementation
    ↓
ZedBoard Validation
```

The integer reference retains the general numerical representation established during the EMNIST FPGA experiments, including signed eight-bit weights, unsigned eight-bit activations, signed 32-bit accumulator arithmetic, and Q24 requantization.

The integer reference implementation, converted parameters, arithmetic verification vectors, HDL source, Vivado configuration, and hardware verification materials are maintained separately from this model-development branch.

Software-based integer validation and arithmetic verification do not constitute completed FPGA inference or hardware performance measurements.

## Unity Implementation

The Unity implementation will use the exported ONNX model for local inference on Windows PC and Meta Quest 3S through Unity Inference Engine.

The platform-specific implementation branches will document Unity integration, controlled classification accuracy, CPU and GPU inference where applicable, and platform-specific performance evaluation.

The Unity implementations will reuse the selected spatial CNN without retraining.

The ONNX conversion and test-data export scripts in this branch support reproducibility of the Unity experiments.

## Cloud-Assisted Implementation

The selected floating-point model and standardized binary RGB input representation also support subsequent cloud-assisted inference experiments.

The cloud-assisted implementation will preserve the established SVHN input preprocessing and classification ordering.

Cloud service implementation, communication procedures, and performance measurements are documented separately from model development.

---

# Reproducibility Notes

The scripts preserve the development progression from dataset preparation through CNN candidate evaluation and selection of the spatial CNN.

All three CNN candidates use identical training and validation partitions to support consistent architecture comparison.

The official test partition remains independent of architecture selection.

The ONNX export uses the selected trained checkpoint and provides numerical comparison against the PyTorch reference model.

The binary test-data export preserves the official dataset ordering, original spatial orientation, and RGB representation.

The first 1,000 official test images provide a consistent controlled benchmarking subset. Subsequent FPGA benchmarking divides this subset into ten blocks of 100 distinct images.

Model accuracy and implementation fidelity are evaluated separately. Matching aggregate classification accuracy does not necessarily establish identical individual predictions.

Model training, floating-point validation, ONNX conversion, integer reference development, and hardware adaptation represent separate experimental stages.

The experimental notebook and data branch provides the corresponding model-development results and supporting evidence.

---

# Repository Scope

This branch contains:

- SVHN dataset preparation and verification code;
- CNN architecture definitions;
- CNN training and validation scripts;
- model comparison procedures;
- official reference model evaluation code;
- ONNX model export and validation code;
- full and controlled-subset binary test-data export code;
- supporting software dependency files;
- SVHN training and test sample figures; and
- the selected spatial CNN architecture figure.

This branch does not contain:

- original SVHN dataset files;
- complete training output directories;
- trained model checkpoints;
- exported ONNX model artifacts and validation results;
- complete binary test datasets;
- hardware-specific integer inference implementations;
- quantized FPGA model parameters;
- FPGA arithmetic verification vectors;
- FPGA HDL source;
- Vivado project files;
- Unity application code;
- cloud service implementation code; or
- experimental measurement notebooks.

These materials are maintained separately in their respective repository branches as the experimental implementations are completed.

---

# Dissertation Context

This branch supports the SVHN model development, validation, and model preparation described in the dissertation methodology and results chapters.

The repository preserves the source code used to evaluate the candidate CNN architectures, select the spatial CNN, validate the floating-point reference model, and prepare the selected model for subsequent deployment.

The dissertation provides the formal discussion of model selection, classification accuracy, computational requirements, numerical representation, implementation differences, and cross-platform performance comparisons.

See the master repository README for the complete branch organization and experimental context.
