# EMNIST Unity Quest Local Code, Data and Notebook

This branch documents the **EMNIST Balanced local Meta Quest 3S implementation and measurements**. Unlike the EMNIST Windows PC implementation, Quest-specific code and experimental evidence are combined in `emnist-unity-quest-local-code-data-and-notebook`.

The original MNIST Quest scene, Meta XR configuration and benchmarking procedures were reused, as were the shared EMNIST PC scripts and validated `emnist_compact_cnn.onnx` model. The scene, model and large 18,800-image test binaries are not duplicated here.

## Quest-specific code

- [QuestCameraEMNISTInference.cs](QuestCameraEMNISTInference.cs) — local CPU/GPUCompute passthrough-camera classification and benchmarks.
- [QuestCameraPreview.cs](QuestCameraPreview.cs) — Quest camera preview support.

## Notebook

**[EMNIST_Unity_Local_Quest_Implementation_and_Measurements.ipynb](EMNIST_Unity_Local_Quest_Implementation_and_Measurements.ipynb)** documents model and scene reuse, camera classification, frozen-camera and end-to-end latency, live throughput, sustained inference, application memory, CPU/GPU utilization, XR frame rate, and device power/battery observations. It includes relative links to the original screenshot evidence and optional Python cells for analyzing the telemetry CSVs.

## Device telemetry

| Backend | Tethered | Untethered |
|---|---|---|
| CPU | [CSV](emnistQuestLogCPUTethered.csv) | [CSV](emnistQuestLogCPUUntethered.csv) |
| GPUCompute | [CSV](emnistQuestLogGPUTethered.csv) | [CSV](emnistQuestLogGPUUntethered.csv) |

## Formal untethered camera results

| Metric | CPU | GPUCompute |
|---|---:|---:|
| Frozen mean latency (ms) | 0.3800 | 1.3567 |
| End-to-end mean latency (ms) | 4.1000 | 4.7121 |
| Live throughput (predictions/s) | 38.50 | 39.29 |

The results are previously consolidated screenshot-based measurements. Native untethered runs are the primary comparison; tethered evidence remains supplementary. The 86.85% full-dataset accuracy is the validated model/Windows reference, not an independently completed Quest accuracy experiment. Telemetry describes application and device behavior across recording sessions, not isolated CNN memory or power. No cloud results are included.

## Related implementations

- Original MNIST Quest code and measurements — shared Unity scene, Meta XR configuration and baseline procedures.
- `EMNIST-Unity-Local-PC-Code` — shared EMNIST scripts and ONNX model.
- `EMNIST-Unity-Local-PC-Data-And-Notebook` — Windows local experimental evidence.
