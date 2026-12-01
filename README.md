# EMNIST Balanced Unity Implementations — Windows PC and Meta Quest 3S

This branch provides an overview of the **EMNIST Balanced Unity experiments** conducted for *Machine Learning on the Edge: Performance and Security Evaluation of Artificial Neural Network Implementations in Embedded Systems*. The work evaluates local CPU and GPUCompute inference and cloud-assisted classification on a Windows PC and Meta Quest 3S. Implementation scripts, test evidence, and analysis notebooks are maintained in the corresponding EMNIST Unity branches rather than duplicated here.

The EMNIST work adapts the Unity scenes, camera interfaces, and benchmarking procedures developed for MNIST. The primary changes are the compact 47-class EMNIST Balanced convolutional neural network (CNN), its ONNX model, dataset preparation and orientation, and a separate EMNIST cloud inference service. The local PC implementation supplies shared EMNIST Unity scripts and model assets; the Quest and cloud branches document platform-specific adaptations.

## Implementation and evidence branches

| Branch | Contents |
|---|---|
| `EMNIST-Unity-Local-PC-Code` | Shared EMNIST Unity scripts and validated ONNX model used for local PC inference and reused by the Quest implementation. |
| `EMNIST-Unity-Local-PC-Data-And-Notebook` | Windows local CPU/GPUCompute experimental measurements, supporting evidence, and analysis notebook. |
| `emnist-unity-quest-local-code-data-and-notebook` | Quest-specific local camera scripts, CPU/GPUCompute camera measurements, device telemetry, and [implementation notebook](https://github.com/kjstacey/J00287507-Dissertation-AI-on-the-Edge/blob/emnist-unity-quest-local-code-data-and-notebook/EMNIST_Unity_Local_Quest_Implementation_and_Measurements.ipynb). |
| `emnist-unity-cloud-code-data-and-notebook` | Windows and Quest cloud client scripts, controlled cloud benchmarks, camera tests, power and resource evidence, and [implementation notebook](https://github.com/kjstacey/J00287507-Dissertation-AI-on-the-Edge/blob/emnist-unity-cloud-code-data-and-notebook/EMNIST_Unity_Cloud_Implementation_and_Measurements.ipynb). |

The original MNIST Unity implementation remains the reference for shared scene configuration and procedures. The EMNIST cloud-service implementation is documented separately from the Unity client code.

## Dataset and model

EMNIST Balanced contains **47 classes** of handwritten digits and letters. The evaluation uses 28 × 28 grayscale inputs and a compact CNN with three convolutional stages (16, 32, and 64 channels), global average pooling, and a 47-class output layer. The same validated model weights underpin the local and cloud-assisted comparisons, subject to their respective runtime and deployment formats.

The **18,800-image** official test set is used for reference/local model validation; the controlled cloud request benchmark uses the **first 1,000 test images**, consistent with the MNIST cloud benchmarking procedure. A successful camera demonstration is a functional test and is not a replacement for labeled-dataset accuracy testing.

## Local Unity execution

Local inference executes on the client device without sending images to the cloud service. The Windows implementation evaluates CPU and GPUCompute execution and provides the shared EMNIST model and scripts. The Quest 3S implementation reuses these assets with Meta XR passthrough camera integration and native headset execution.

The Quest local branch reports the following **untethered camera measurements**:

| Measurement | CPU | GPUCompute |
|---|---:|---:|
| Frozen-camera mean latency (ms) | 0.3800 | 1.3567 |
| End-to-end mean latency (ms) | 4.1000 | 4.7121 |
| Live throughput (predictions/s) | 38.50 | 39.29 |

These figures represent different timing boundaries: frozen-frame processing excludes camera acquisition, whereas end-to-end measurements include camera preprocessing. The full-dataset reference accuracy of **86.85%** is not an independently conducted Quest accuracy test. Refer to the local PC and Quest notebooks for their respective evidence and measurement conditions.

## Cloud-assisted Unity execution

Windows and Quest clients send a 28 × 28 grayscale image as **784 row-major `uint8` bytes** over HTTPS to the separate EMNIST Google Cloud Run `/predict` endpoint. The server normalizes the input by dividing by 255 and returns a class prediction (0–46). The clients measure end-to-end request round trips, which include network and service response time; these are **not** isolated cloud CNN inference timings.

### Controlled 1,000-image cloud benchmark

| Metric | Windows standalone | Quest 3S untethered |
|---|---:|---:|
| Correct / attempted | 876 / 1,000 | 876 / 1,000 |
| Accuracy | 87.60% | 87.60% |
| Failed requests | 0 | 0 |
| Mean HTTP round trip (ms) | 48.84 | 47.27 |
| P95 HTTP round trip (ms) | 57.07 | 61.88 |
| Throughput (requests/s) | 20.42 | 21.08 |

### Cloud camera measurements

| Metric | Windows standalone | Quest 3S untethered |
|---|---:|---:|
| Frozen-camera mean latency (ms) | 47.94 | 47.17 |
| End-to-end mean latency (ms) | 51.36 | 69.00 |
| Live-camera throughput (predictions/s) | 5.10 | 19.28 |

The formal comparisons use the Windows standalone executable and untethered Quest application. Editor and tethered measurements are retained in the cloud branch as supporting development evidence.

## Reproducibility and interpretation

The implementation notebooks document the experiment configurations, measured results, and supporting screenshots. **Screenshots are referenced by relative Markdown image paths** and are stored separately from notebook content; they are not embedded as base64 image data. CSV analysis cells operate on archived measurements and do not require live access to the cloud service. Code required to run the Unity clients is documented in the relevant implementation branch, along with the shared assets upon which it depends.

Performance measurements are interpreted within their collection boundaries. Windows process working-set snapshots and Quest application proportional set size (PSS) are different memory measures. Windows Kill A Watt measurements describe whole-laptop AC consumption, whereas Quest telemetry describes device-reported electrical and resource observations. Quest session telemetry also includes XR rendering and camera activity rather than isolated CNN or cloud-service utilization. Consequently, the reported memory and power values should not be treated as like-for-like measurements of model inference alone.

This overview is a navigation and summary document. The linked implementation branches and notebooks contain the detailed experimental procedures, evidence, limitations, and reproducible analysis.
