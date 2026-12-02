# SVHN Models — Notebook and Data

This branch contains the reproducibility notebook, experimental results, saved model checkpoints, screenshots, and supporting data for the Street View House Numbers (SVHN) model-development experiments conducted as part of the dissertation:

**Machine Learning on the Edge: Performance and Security Evaluation of Artificial Neural Network Implementations in Embedded Systems**

The SVHN experiments extend the MNIST and EMNIST classification tasks to numeric digits extracted from natural RGB images. Three convolutional neural network (CNN) architectures were evaluated before selecting a spatial CNN for subsequent FPGA, Unity, and cloud-assisted implementations.

The corresponding Python source code is maintained in [`svhn-models-code`](../../tree/svhn-models-code).

---

## Repository Contents

The primary reproducibility document is:

[SVHN_Model_Development_Reproducibility_CNN.ipynb](SVHN_Model_Development_Reproducibility_CNN.ipynb)

The notebook documents dataset verification, training and validation partitions, candidate CNN experiments, architecture selection, official test-set validation, ONNX conversion, binary data preparation, and the transition to FPGA implementation. Its executable analysis cells use retained artifacts rather than retraining the models. All referenced files are stored at the branch root.

---

# SVHN Dataset

The experiments used the cropped-digit SVHN dataset, consisting of 73,257 training images and 26,032 official test images, with ten digit classes and 32 × 32 RGB images. The additional 531,131-image training partition was excluded.

Official dataset: https://ufldl.stanford.edu/housenumbers/

The original MATLAB dataset files are not included. The preparation procedure preserves spatial orientation and RGB channels, maps label 10 to 0, and normalizes pixels by 255 for floating-point inference.

## Dataset Verification

![Training image samples](train_samples.png)

![Test image samples](test_samples.png)

These images document verification of orientation, color representation, and label correspondence.

---

# Model Development

The three candidate architectures used identical stratified training and validation partitions (65,931 and 7,326 images, respectively) and 50 training epochs. Training used AdamW, cross-entropy loss, batch size 128, learning rate 0.001, weight decay 0.0001, seed 42, and training-only affine augmentation. The official test partition remained independent of model selection.

## Compact CNN

The compact CNN uses convolutional channel counts of 16, 32, and 64 followed by global average pooling.

Retained artifacts:

- `best_cnn_checkpoint_compact.pt`
- `history_compact.csv`
- `model_comparison_compact.csv`
- `split_indices_compact.npz`
- `training_config_compact.json`

![Compact CNN training](svhn_compact_training.png)

## Spatial CNN

The spatial CNN retains the compact convolutional configuration but uses regional average pooling before classification.

Retained artifacts:

- `best_cnn_checkpoint_spatial.pt`
- `history_spatial.csv`
- `model_comparison_spatial.csv`
- `split_indices_spatial.npz`
- `training_config_spatial.json`

![Spatial CNN training](svhn_spatial_training.png)

## Lightweight CNN

The lightweight CNN uses convolutional channel counts of 8, 16, and 32 followed by global average pooling.

Retained artifacts:

- `best_cnn_checkpoint_lightweight.pt`
- `history_lightweight.csv`
- `model_comparison_lw.csv`
- `split_indices_lw.npz`
- `training_config_lw.json`

![Lightweight CNN training](svhn_lightweight_training.png)

---

# Model Comparison and Selection

| Measurement | Lightweight | Compact | Spatial |
|---|---:|---:|---:|
| Trainable parameters | 6,362 | 24,234 | 26,154 |
| Convolutional and dense MACs | 811,328 | 2,802,304 | 2,804,224 |
| Training epochs | 50 | 50 | 50 |
| Best validation epoch | 50 | 49 | 47 |
| Best validation accuracy | 74.91% | 87.24% | 90.83% |
| Training duration (s) | 1,195.05 | 1,303.98 | 1,355.26 |

![Validation accuracy comparison](svhn_validation_accuracy.png)

![Validation loss comparison](svhn_validation_loss.png)

The spatial CNN was selected because it achieved the highest validation accuracy while maintaining a parameter count comparable to the selected EMNIST compact CNN. Compared with the compact SVHN CNN, it increased validation accuracy by 3.59 percentage points with 1,920 additional parameters and 1,920 additional MACs. The MAC counts exclude pooling, activation, and bias addition.

## Selected Spatial CNN

![Selected spatial CNN architecture](svhn_cnn_architecture.png)

The architecture contains three convolutional layers with 16, 32, and 64 output channels, maximum pooling after the first two convolutions, and regional average pooling after the third convolution. Regional pooling reduces each 8 × 8 feature map to 2 × 2 using a 4 × 4 kernel and stride four. The resulting 256 features feed a ten-output dense classification layer.

The model contains **26,154 trainable parameters**.

---

# Reference Model Validation

Only the selected spatial CNN was evaluated on the independent official test partition.

| Measurement | Complete test set | First 1,000 images |
|---|---:|---:|
| Images | 26,032 | 1,000 |
| Correct classifications | 23,751 | 906 |
| Incorrect classifications | 2,281 | 94 |
| Accuracy | 91.24% | 90.60% |

Retained artifacts:

- `test_results_spatial.json`
- `test_predictions_spatial.npz`
- `svhn_test_confusion_matrix.csv`
- `svhn_test_confusion_matrix.png`

![Official test evaluation](svhn_test.png)

![Official test confusion matrix](svhn_test_confusion_matrix.png)

The confusion matrix uses actual classes as rows and predicted classes as columns. The notebook independently recalculates the matrix and per-class recall from the retained prediction archive.

---

# ONNX Export and Validation

The selected checkpoint was exported without retraining or quantization to `svhn_spatial_cnn.onnx`. The model uses opset 13, float32 input shape `[1, 3, 32, 32]`, and output shape `[1, 10]`. The recorded operators are AveragePool, Conv, Flatten, Gemm, MaxPool, and Relu.

![ONNX export](svhn_onnx_export.png)

| Validation measure | Result |
|---|---:|
| PyTorch correct classifications | 23,751 / 26,032 |
| ONNX Runtime correct classifications | 23,751 / 26,032 |
| Classification accuracy | 91.24% |
| Prediction agreement | 26,032 / 26,032 (100%) |
| Maximum absolute output-score difference | 1.525879 × 10⁻⁵ |
| Mean absolute output-score difference | 1.078084 × 10⁻⁶ |

![ONNX validation](svhn_onnx_validation.png)

Retained artifacts:

- `svhn_spatial_cnn.onnx`
- `onnx_validation_spatial.json`
- `onnx_predictions_spatial.npz`

The notebook verifies the recorded prediction agreement and model SHA-256 checksum. Numerical score differences are retained from the original validation report; the raw logits are not included.

---

# Binary Test Data Preparation

The common deployment data representation uses unsigned eight-bit RGB pixels, interleaved channel ordering, and row-major spatial ordering with the top row first. Each image contains 3,072 bytes. Floating-point inference converts HWC to CHW and divides by 255.

![Test-data export](svhn_onnx_testdata_export.png)

The retained `svhn_test_manifest.json` records the following generated files:

| Generated file (not included) | Bytes |
|---|---:|
| `svhn_full_images.bin` | 79,970,304 |
| `svhn_full_labels.bin` | 26,032 |
| `svhn_full_reference_predictions.bin` | 26,032 |
| `svhn_first1000_images.bin` | 3,072,000 |
| `svhn_first1000_labels.bin` | 1,000 |
| `svhn_first1000_reference_predictions.bin` | 1,000 |

Binary exports are intentionally omitted from this branch. They can be regenerated using the official dataset, retained reference predictions, and `export_svhn_test_data.py` in `svhn-models-code`. The manifest preserves expected sizes and SHA-256 checksums. The first 1,000 images preserve original test order and support ten distinct 100-image benchmark blocks.

---

# Transition to FPGA Implementation

The following historical screenshots document post-selection software integer validation and ROM preparation:

- [Initial integer reference validation](svhn_integer_reference_validation1.png)
- [Full integer reference validation](svhn_integer_reference_validation_full.png)
- [ROM generation](svhn_rom_generation.png)

These activities occurred after floating-point model selection. They do not represent RTL validation, FPGA classification accuracy, resource utilization, latency, or power measurements. Integer inference scripts, quantized parameters, arithmetic verification vectors, and detailed hardware preparation outputs belong to the FPGA implementation workflow.

---

# Reproducibility Notes

The notebook reads the retained CSV, JSON, and NPZ files directly and references figures through relative Markdown image links. It requires Python, NumPy, pandas, Matplotlib, and a Jupyter-compatible environment for recorded-results analysis. Retraining and inference reproduction additionally require the model-development source code, its dependencies, and the original dataset.

The saved checkpoints preserve the trained model instances used in the documented experiments. Historical paths inside training reports are retained unchanged even though this branch stores artifacts in a flat directory structure. Retraining may produce different numerical parameters depending on the software environment.

---

# Repository Scope

This branch contains dataset sample figures, candidate checkpoints, training histories, configurations, partition indices, model comparison results, reference predictions, confusion matrices, ONNX model and validation artifacts, the binary export manifest, historical screenshots, and the reproducibility notebook.

This branch does not contain the original dataset, exported binary data, primary model-training source code, hardware-specific integer parameters or test vectors, HDL source, Vivado projects, Unity application code, cloud service code, or platform performance measurements.

---

# Related Branches

- [`svhn-models-code`](../../tree/svhn-models-code) — Dataset preparation, model definitions, training, evaluation, ONNX export, and binary export source code.
- FPGA implementation branches — Integer arithmetic, parameter conversion, RTL development, simulation, and hardware validation.
- Unity implementation branches — Windows PC and Meta Quest 3S inference.
- Cloud-assisted implementation branches — Remote inference and communication evaluation.

See the master repository README for the complete branch organization.

---

# Dissertation Context

This branch supports the SVHN model-development methodology and reference-model validation presented in the dissertation. It preserves experimental evidence for model selection and subsequent deployment without conflating software reference results with platform-specific accuracy or performance measurements.
