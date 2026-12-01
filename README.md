# EMNIST Balanced — Unity Local PC Code

This branch contains the C# scripts and ONNX model used for **local EMNIST Balanced inference on the Windows PC** in the *Machine Learning on the Edge* dissertation experiments.

The implementation reuses the existing MNIST Unity project and **the same Windows scene**. The MNIST inference components were replaced with the corresponding EMNIST scripts; a separate Unity project or scene is not maintained in this branch. The original project and scene setup are documented in `MNIST-Unity-Local-PC-Code`.

## Model and environment

- Unity Editor: **6000.3.22f1**
- Unity Inference Engine: **2.6.1**
- Model asset: `emnist_compact_cnn.onnx`
- Input tensor: **`[1, 1, 28, 28]`**, grayscale, normalized to 0–1
- Output: **47 class scores** (EMNIST Balanced class indices 0–46)
- Model parameters: **26,351**
- Execution backends: **CPU** and **GPUCompute**

The ONNX model was exported from the trained compact CNN and validated against PyTorch/ONNX Runtime. Reference test-set accuracy was **16,327 / 18,800 (86.85%)**. The Windows Unity CPU and GPUCompute accuracy tests reproduced that result.

## Included source files

| Script | Role |
| --- | --- |
| `EMNISTModelLoader.cs` | Basic model-loading check using the CPU backend |
| `EMNISTSingleTest.cs` | Tests one 28×28 image supplied as a two-line text asset (expected class index, then 784 comma-separated pixel values) |
| `EMNISTAccuracyTest.cs` | Measures accuracy over the complete 18,800-image official test set |
| `EMNISTLatencyTest.cs` | Measures 1,000 inference latencies following 50 warm-up runs; exports a CSV |
| `EMNISTThroughputTest.cs` | Processes 10,000 dataset images following 50 warm-up runs; exports a CSV |
| `EMNISTMemoryTest.cs` | Attempts Windows process working-set/private-memory measurements during repeated inference; exports a CSV |
| `EMNISTSustainedInference.cs` | Button-controlled continuous classification workload for observing runtime resource use |
| `CameraEMNISTInference.cs` | Windows webcam preprocessing, frozen-image classification, frozen-camera and end-to-end benchmarks, and live-camera throughput |

The scripts preserve the existing Unity scene bindings where practical. Several scripts expose an Inspector-selectable `BackendType` field for switching between CPU and GPUCompute. `EMNISTModelLoader.cs` and `EMNISTSingleTest.cs` explicitly create CPU workers in the included versions.

## Test-data files (not included)

The complete Unity-compatible EMNIST Balanced test binaries are **not committed to this code branch because of their size**:

```text
emnist_test_images.bytes
emnist_test_labels.bytes
```

The image file contains **18,800 × 784 float32** pixel values (58,956,800 bytes, approximately 56.23 MiB), normalized to 0–1 and stored in row-major order. The label file contains **18,800 uint8 class indices** (18,800 bytes). The official EMNIST image-orientation correction was performed **once during dataset export**; do not apply another flip in the controlled dataset tests.

To reproduce dataset-based runs, obtain or regenerate these exact Unity-format binaries using the dataset-preparation workflow documented with the EMNIST model/data materials, then import both into the existing Unity project as `TextAsset` resources. Assign the model, image, and label assets in each script's Inspector fields as required. `EMNISTSingleTest.cs` instead requires its own two-line text `TextAsset` (`testDataFile`); it does not consume the full-dataset binary directly.

## Running the implementation

1. Open the existing Windows Unity project and **reuse the MNIST PC scene**. Keep the existing camera and UI configuration.
2. Import `emnist_compact_cnn.onnx` and the C# scripts. Assign the ONNX `ModelAsset` to the active EMNIST component.
3. For dataset-based tests, import the two EMNIST `.bytes` files described above and assign their `TextAsset` Inspector fields. For single-image testing, assign its separate text file.
4. Use the existing scene objects and buttons, replacing or activating the appropriate EMNIST component for the desired test. Avoid simultaneously running unrelated benchmarks.
5. Select `BackendType.CPU` or `BackendType.GPUCompute` on components that expose a `backend` field, and run the test in the Editor or Windows standalone build as appropriate.

The accuracy test validates all 18,800 images. The latency test uses the first official test image; throughput includes dataset decoding, tensor creation, scheduling, and synchronous output readback. The camera script uses `WebCamTexture`, the existing FPGA-inspired sampling region, grayscale threshold 0.5, and a **vertical flip when constructing the CNN input tensor**. This camera flip is separate from the one-time orientation correction applied to the official test-data export.

The sustained-inference script starts and stops using its public methods (`ToggleSustainedInference`, `StartSustainedInference`, and `StopSustainedInference`), retaining the existing button workflow.

## Measurements and related branches

This is a **code and implementation-assets branch**, not the archive of experiment results. Measurement notebooks, raw CSVs, screenshots, Windows Task Manager observations, whole-system power records, and supporting experimental evidence belong in the corresponding **`EMNIST-Unity-Local-PC-Data-And-Notebook`** branch.

The memory-test script is retained as implementation history, but Windows process-memory API readings were not considered reliable for the final working-set observations; Windows Task Manager was used for those measurements. Whole-system power measurements likewise describe the system, not just CNN inference.

Related material:

- `MNIST-Unity-Local-PC-Code` — shared Unity project/scene, original setup, and baseline scripts.
- `MNIST-Unity-Local-PC-Data-And-Notebook` — original setup and benchmark methodology.
- EMNIST model-development and dataset-preparation materials — trained checkpoint, ONNX validation, and test-data export.
- `EMNIST-Unity-Local-PC-Data-And-Notebook` — EMNIST PC measurements and evidence.

The EMNIST implementation follows the established MNIST experimental procedure, with changes limited to the CNN model, tensor shape, 47-class output handling, dataset, and necessary camera-orientation correction.
