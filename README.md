# EMNIST Unity Cloud Code, Data and Notebook

This branch, **`emnist-unity-cloud-code-data-and-notebook`**, documents **EMNIST Balanced cloud-assisted Unity inference** on the Windows PC and Meta Quest 3S. Both clients use the already-deployed EMNIST Google Cloud Run service. The original MNIST Unity scene, interaction design, and benchmark procedures were reused, with changes for EMNIST's 47 output classes, dataset, and camera input orientation. Local CPU/GPUCompute work is maintained in the separate EMNIST local branches.

## Cloud service and protocol

- Service: `emnist-cloud-inference` (`us-east1`)
- Endpoint: `https://emnist-cloud-inference-221036165238.us-east1.run.app/predict`
- Request: HTTPS `POST /predict`, `Content-Type: application/octet-stream`, **784** already-oriented row-major `uint8` grayscale bytes for one 28 × 28 image.
- Server: converts values to `float32`, divides by **255.0**, reshapes to `[1, 1, 28, 28]`, and evaluates the compact **47-class** EMNIST CNN.
- Response: `{"prediction": N}` for integer classes **0–46**.

The service code and PyTorch checkpoint are maintained in the separate EMNIST Cloud Run branch; neither the service nor the model is redeployed by this Unity branch. The controlled test images were oriented once during export and **must not be transposed again**.

## Cloud-specific scripts

| Script | Purpose |
|---|---|
| [CloudEMNISTSingleTest.cs](CloudEMNISTSingleTest.cs) | Windows Unity single-image dataset validation against an expected label. |
| [CloudEMNISTBenchmark.cs](CloudEMNISTBenchmark.cs) | Windows Unity 1,000-image sequential cloud benchmark; response validation, failure counts, per-request timing, and CSV export. |
| [CloudCamerEMNISTInference.cs](CloudCamerEMNISTInference.cs) | Windows webcam cloud classification, frozen-camera and end-to-end latency, and live-camera throughput. The filename intentionally retains the supplied spelling. |
| [QuestCloudCameraEMNISTInference.cs](QuestCloudCameraEMNISTInference.cs) | Quest passthrough cloud classification and camera benchmarking, adapted from the MNIST Quest application. |

These are the changed scripts supplied for this branch; shared Unity scene elements, camera support, and other unchanged local EMNIST scripts are **not duplicated**. The Quest controlled benchmark evidence is included, but its original unchanged/shared benchmark component is not included among the four uploaded cloud-specific scripts.

## Notebook

**[EMNIST_Unity_Cloud_Implementation_and_Measurements.ipynb](EMNIST_Unity_Cloud_Implementation_and_Measurements.ipynb)** records the adaptation, Windows Editor/standalone and Quest tethered/untethered results, image evidence, Windows Task Manager readings, Quest OVR Metrics logs, and power observations. **Twenty-two evidence screenshots are linked as relative Markdown images** from the branch directory and display in GitHub and Jupyter. Python cells reproduce descriptive summaries from the archived CSV files in the same directory. The notebook does not perform live cloud requests.

## Results data

| Source | File |
|---|---|
| Windows controlled cloud benchmark — Editor | [CSV](cloud_emnist_1000_20261123_131438.csv) |
| Windows controlled cloud benchmark — Editor repeat | [CSV](cloud_emnist_1000_20261124_105010.csv) |
| Windows controlled cloud benchmark — standalone build | [CSV](cloud_emnist_1000_20261124_111106.csv) |
| Quest OVR Metrics — tethered | [CSV](emnistQuestCloudLogTethered.csv) |
| Quest OVR Metrics — untethered | [CSV](emnistQuestCloudLogUnTethered.csv) |

## Controlled cloud benchmark (formal standalone / untethered)

| Metric | Windows standalone | Quest 3S untethered |
|---|---:|---:|
| Correct / attempted | 876 / 1,000 | 876 / 1,000 |
| Accuracy | 87.60% | 87.60% |
| Failed requests | 0 | 0 |
| Mean round trip (ms) | 48.84 | 47.27 |
| Median round trip (ms) | 48.04 | 44.00 |
| P95 round trip (ms) | 57.07 | 61.88 |
| Throughput (requests/s) | 20.42 | 21.08 |

These are **client-measured HTTP round trips**, not isolated remote CNN inference times. Two warm-up requests precede the measured Windows benchmark. The 1,000-image cloud sample size matches the MNIST cloud procedure; it is separate from the 18,800-image reference/local accuracy evaluation.

## Cloud camera performance

| Metric | Windows standalone | Quest 3S untethered |
|---|---:|---:|
| Frozen-camera mean (ms; 100 runs) | 47.94 | 47.17 |
| End-to-end mean (ms; 100 runs) | 51.36 | 69.00 |
| Live-camera throughput (predictions/s) | 5.10 | 19.28 |
| Live-camera completed requests (≈10 s) | 51 | 193 |

The Windows implementation uses `WebCamTexture` and flips Y in the model input array. The Quest script uses Meta `PassthroughCameraAccess`; its supplied implementation also flips Y for the cloud tensor, while keeping display pixels in texture order. Both pipelines use a 0.5 grayscale threshold and an FPGA-inspired crop. A successful handwritten-camera prediction is **functional validation**, not a controlled accuracy measurement.

## Memory, device resources, and power

- **Windows standalone:** Task Manager captures of `MNISTUnity.exe` (the unchanged executable name) showed working sets approximately **540.88–557.70 MiB** across idle/camera workloads; the reported historical peak working set was **715.80 MiB**. These are discrete process snapshots, not continuous maxima of the individual camera benchmarks.
- **Windows power:** 45 ordered Kill A Watt observations ranged from **27.8–97.8 W** for the whole laptop, including startup and multiple workloads. The final high-power region (18 observations, associated with longer end-to-end/live-throughput testing) averaged **92.45 W**; precise per-test boundaries were not recorded. The readings must **not** be attributed to cloud-server power.
- **Quest untethered:** the OVR Metrics log contains **176 samples**; mean application PSS was **2,221.85 MB**, mean CPU/GPU utilization **29.85% / 76.64%**, mean frame rate **53.25 FPS** (72 Hz display), and battery declined **78% → 75%** during the recorded session. Raw `power_wattage` averaged **8,494.93**; a **candidate** mW-to-W interpretation gives **8.49 W**, pending confirmation of the exporter units. These figures describe the **whole recorded session**, not per-request model power.

Windows Task Manager working set and Quest OVR application PSS are different measures. Likewise, the external whole-laptop AC meter and Quest device-reported estimates are not directly comparable power boundaries. Quest tethered measurements are supporting development evidence; native **untethered** measurements are used for the formal Quest comparison.

## Screenshot evidence

The screenshot files are archived alongside the notebook and referenced by case-sensitive relative paths in the [notebook](EMNIST_Unity_Cloud_Implementation_and_Measurements.ipynb). They document Windows Editor and standalone validation, Windows memory captures, and Quest tethered/untethered camera and controlled benchmark results. The external Windows power video is referenced as an evidence source, but it is **not** included in the uploaded files.

## Related branches

- MNIST Unity PC/Quest branches — original scenes, XR setup, benchmark controls and methodology.
- EMNIST Unity local PC and local Quest branches — validated local model, shared application components and CPU/GPUCompute results.
- EMNIST Cloud Run branch — Python service, validated checkpoint and deployment instructions.

This branch preserves the division between **cloud-assisted client performance**, **local inference**, **whole-application resource utilization**, and **power measurement scope**.
