# EMNIST Unity Local PC Data and Notebook

This branch documents the **EMNIST Balanced local Windows Unity implementation and measurements**. It complements `EMNIST-Unity-Local-PC-Code`, which contains the eight EMNIST C# scripts and `emnist_compact_cnn.onnx`.

EMNIST reused the original MNIST Unity PC scene, camera interface, and benchmarking procedures. The scene and large 18,800-image `.bytes` test files are **not duplicated** in this branch; consult the MNIST local PC branches for shared Unity setup and the EMNIST model/data preparation record for the test-data export procedure.

## Notebook

**[EMNIST_Unity_Local_PC_Implementation_and_Measurements.ipynb](EMNIST_Unity_Local_PC_Implementation_and_Measurements.ipynb)** documents:

- EMNIST CNN input/output changes and the existing Unity scene reuse;
- dataset binary format and image orientation correction;
- single-image and full 18,800-image accuracy validation (16,327 correct; 86.85%);
- CPU and GPUCompute controlled latency and throughput;
- frozen-camera, end-to-end, and live-camera experiments;
- sustained inference, Windows Task Manager memory, and GPU-memory evidence;
- whole-system power measurements using the P4400 Kill A Watt;
- Editor-versus-standalone distinctions and repository evidence links.

## Standalone-build controlled CSVs

| Backend | Latency | Throughput |
|---|---|---|
| CPU | [Latency CSV](emnist_latency_CPU_20261123_094957.csv) | [Throughput CSV](emnist_throughput_CPU_20261123_094959.csv) |
| GPUCompute | [Latency CSV](emnist_latency_GPUCompute_20261120_103143.csv) | [Throughput CSV](emnist_throughput_GPUCompute_20261120_104530.csv) |

The verified Windows standalone-run figures are **0.202911 ms / 4,348.135 images/s (CPU)** and **0.327781 ms / 4,585.464 images/s (GPUCompute)**. Earlier CPU values of 0.144082 ms and 6,475.445 images/s belong to a separate run and should not be mixed into a single standalone comparison without confirming its execution context.

## Evidence included in the branch

The existing repository includes validation images (`emnist_unity_model_load.png`, `emnist_unity_single_test.png`, `emnist_unity_cpu_accuracy.png`, `emnist_unity_gpu_accuracy.png`), camera character examples, Editor/standalone benchmark screenshots, Task Manager memory observations, and photographs/videos of the application and power meter.

The notebook references these records by filename. Some names visible in repository screenshots may require case/spelling verification. Duplicate local copies of the same throughput CSV should not be counted as additional trials.

## Measurement scope

Controlled latency includes scheduling through synchronous output readback; controlled throughput additionally includes image decoding and tensor construction. Camera measurements are treated separately. The Task Manager figures describe application/process memory, and Kill A Watt readings describe **whole-PC AC consumption**, not isolated CNN energy. The standalone Unity build itself is not archived because of its size.

## Related branches

- `EMNIST-Unity-Local-PC-Code` — EMNIST scripts and ONNX model
- `MNIST-Unity-Local-PC-Code` — original Unity PC scene and common assets
- `MNIST-Unity-Local-PC-Data-And-Notebook` — detailed baseline setup and benchmark procedures
