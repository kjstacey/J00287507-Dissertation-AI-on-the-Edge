# SVHN cloud-assisted FPGA: accuracy and performance results

Measurement archive prepared 2026-12-09 from the UART output and retained run summaries in the experiment conversation, plus the supplied frozen SVHN manifest, label archive, and local FPGA baseline notes. The experimental unit is one image request; 1,000 unique images were tested three times in 10 batches of 100. Execution order was descending batch start (900 to 0).

## Files

- `formal_runs.csv`: all 30 formal run summaries, in execution order. Latencies and durations are in microseconds, throughput in images/s. Blank TLS/IP fields mean unavailable in the retained summary, not absent TLS. Source column identifies direct logs versus earlier summaries.
- `batch_results.csv`: aggregate speed and accuracy for all ten batches, including local and floating-point accuracy counts.
- `validation_runs.csv`: ten preliminary validation summaries; separate from the formal workload. Batch 0400 was a warm validation after an unsuccessful TCP connection (reported error 13). Batch 0900 validation used debug output; others did not. Mean excluding first uses the UART-reported rounded mean.
- `accuracy_speed_comparison.csv`: concise local, reference and cloud comparison.
- `summary.json`: overall statistics, comparison ratios, provenance and limitations.
- `unique_image_accuracy_reconstructed.csv` and `cloud_predictions_reconstructed.bin`: one prediction per image reconstructed from reported misclassification positions/classes and verified frozen ground-truth labels. SHA-256 of reconstructed vector: `e8dea403c412f8b73e183418b33005c7f1f7d9903d5825a9a315fbfc312c468f`. Frozen reference prediction hash: `e8dea403c412f8b73e183418b33005c7f1f7d9903d5825a9a315fbfc312c468f`. Hash match: **True**. This verifies the reconstructed vector against the manifest, not an independent audit of every raw UART row or proof that all repetitions were identical.

## Results

Formal: 3,000 successful requests, 2,718 correct, 282 incorrect, 90.6% accuracy, zero workload communication errors. Mean request latency 64.366 ms; total duration 195.151201 s; effective throughput 15.373 images/s. All successful outliers retained. The sample SD in the summary is across 30 run means, not individual request latencies.

## Limitations and measurement protocol

- This archive preserves all reported run-level results, not all 3,000 individual latency measurements. Per-request median, P95, P99 and SD cannot be recovered from summaries alone. Earlier run summaries were transcribed from retained conversation context, not re-audited against original raw logs.
- Formal statistics exclude the ten preliminary validations and the failed preliminary TCP attempt. The earlier development-stage mailbox data abort was resolved before formal measurement and is not counted here.
- Startup-sensitive first-request delays are consistent with cold starts but not independently verified against Cloud Run server logs. TLS 1.2 RSA/ECDSA authentication and endpoint IP varied. Certificate verification and secure entropy were disabled for these development measurements.
- Mean request latency is the equal-weight mean of 30 UART-reported integer-microsecond run means (each run has 100 requests); throughput is total requests divided by sum of run durations. Elapsed time per image excludes connection establishment before the timed workload. Local CNN latency and cloud request latency have different boundaries. Local baseline values come from the supplied prior experiment notes; local throughput is approximate.
- Reconstructed predictions are derived evidence, not original per-request UART records. Do not represent them as raw logs.
