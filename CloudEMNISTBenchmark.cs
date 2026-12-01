using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using TMPro;
using UnityEngine;
using UnityEngine.Networking;

// EMNIST Balanced cloud-assisted Windows benchmark.
// Preserves the original MNIST procedure: sequential POST requests,
// float32 test images -> 784 uint8 pixels, round-trip measurements and CSV.
public class CloudEMNISTBenchmark : MonoBehaviour
{
    [Header("EMNIST Balanced Data (already oriented)")]
    public TextAsset imagesFile;
    public TextAsset labelsFile;

    [Header("UI")]
    public TMP_Text resultText;

    [Header("Cloud Run")]
    public string endpoint =
        "https://emnist-cloud-inference-221036165238.us-east1.run.app/predict";

    [Header("Benchmark Settings")]
    [Min(1)] public int testImageCount = 1000;
    [Min(0)] public int warmupRequests = 2;
    [Min(1)] public int requestTimeoutSeconds = 60;

    private const int PixelsPerImage = 784;
    private const int BytesPerFloat = 4;
    private const int ClassCount = 47;
    private bool running;

    [Serializable]
    private class PredictionResponse
    {
        public int prediction;
    }

    private class Trial
    {
        public int imageIndex;
        public int expected;
        public int predicted = -1;
        public double latencyMs;
        public long httpStatus;
        public string error = "";
        public bool success;
    }

    private void Start()
    {
        StartCoroutine(RunBenchmark());
    }

    public void StartBenchmark()
    {
        if (!running)
            StartCoroutine(RunBenchmark());
    }

    private IEnumerator RunBenchmark()
    {
        if (running) yield break;
        running = true;

        if (imagesFile == null || labelsFile == null)
        {
            SetResult("ERROR: Assign both EMNIST images and labels TextAssets.");
            running = false;
            yield break;
        }
        if (string.IsNullOrWhiteSpace(endpoint))
        {
            SetResult("ERROR: Cloud Run endpoint is blank.");
            running = false;
            yield break;
        }

        byte[] images = imagesFile.bytes;
        byte[] labels = labelsFile.bytes;
        long requiredBytes = (long)testImageCount * PixelsPerImage * BytesPerFloat;
        if (images.Length < requiredBytes || labels.Length < testImageCount)
        {
            SetResult($"ERROR: Dataset has insufficient data for {testImageCount} images. " +
                $"Image bytes: {images.Length}, label bytes: {labels.Length}.");
            running = false;
            yield break;
        }

        // Warm-up uses the first test image, but does not enter measured results.
        byte[] warmupBody = EncodeImage(images, 0);
        SetResult($"EMNIST Cloud: warming up ({warmupRequests} requests)...");
        int warmupFailures = 0;
        for (int w = 0; w < warmupRequests; w++)
        {
            using (UnityWebRequest request = CreateRequest(warmupBody))
            {
                yield return request.SendWebRequest();
                int prediction;
                string error;
                if (!TryReadPrediction(request, out prediction, out error))
                {
                    warmupFailures++;
                    UnityEngine.Debug.LogWarning($"EMNIST warm-up {w + 1} failed: {error}");
                }
            }
        }

        var trials = new List<Trial>(testImageCount);
        var successfulLatencies = new List<double>(testImageCount);
        int correct = 0;
        int errors = 0;
        Stopwatch total = Stopwatch.StartNew();

        for (int i = 0; i < testImageCount; i++)
        {
            var trial = new Trial { imageIndex = i, expected = labels[i] };
            byte[] body = EncodeImage(images, i);
            using (UnityWebRequest request = CreateRequest(body))
            {
                Stopwatch timer = Stopwatch.StartNew();
                yield return request.SendWebRequest();
                timer.Stop();
                trial.latencyMs = timer.Elapsed.TotalMilliseconds;
                trial.httpStatus = request.responseCode;
                int prediction;
                string error;
                if (TryReadPrediction(request, out prediction, out error))
                {
                    trial.success = true;
                    trial.predicted = prediction;
                    successfulLatencies.Add(trial.latencyMs);
                    if (prediction == trial.expected) correct++;
                }
                else
                {
                    errors++;
                    trial.error = error;
                    UnityEngine.Debug.LogWarning($"EMNIST image {i}: {error}");
                }
            }
            trials.Add(trial);
            if (resultText != null && ((i + 1) % 10 == 0 || i == testImageCount - 1))
            {
                SetResult("EMNIST Cloud Benchmark\n" +
                    $"Image: {i + 1}/{testImageCount}\nCorrect: {correct}\n" +
                    $"Failed requests: {errors}\nLast round trip: {trial.latencyMs:F2} ms");
            }
        }
        total.Stop();
        double totalSeconds = total.Elapsed.TotalSeconds;
        int succeeded = successfulLatencies.Count;
        double accuracyAttempted = 100.0 * correct / testImageCount;
        double accuracyResponded = succeeded > 0 ? 100.0 * correct / succeeded : double.NaN;
        double throughputCompleted = totalSeconds > 0 ? succeeded / totalSeconds : 0;
        double throughputAttempted = totalSeconds > 0 ? testImageCount / totalSeconds : 0;

        successfulLatencies.Sort();
        double mean = double.NaN, median = double.NaN, p95 = double.NaN;
        double min = double.NaN, max = double.NaN, stddev = double.NaN;
        if (succeeded > 0)
        {
            double sum = 0;
            foreach (double value in successfulLatencies) sum += value;
            mean = sum / succeeded;
            median = succeeded % 2 == 0
                ? (successfulLatencies[succeeded / 2 - 1] + successfulLatencies[succeeded / 2]) / 2.0
                : successfulLatencies[succeeded / 2];
            p95 = successfulLatencies[Mathf.CeilToInt(succeeded * 0.95f) - 1];
            min = successfulLatencies[0];
            max = successfulLatencies[succeeded - 1];
            double squared = 0;
            foreach (double value in successfulLatencies)
                squared += (value - mean) * (value - mean);
            stddev = Math.Sqrt(squared / succeeded); // population standard deviation
        }

        string results =
            "EMNIST Balanced Cloud Benchmark\n" +
            $"Attempts: {testImageCount}\nSuccessful: {succeeded}\n" +
            $"Failed: {errors} (warm-up failures: {warmupFailures})\n" +
            $"Correct: {correct}\n" +
            $"Accuracy / attempted: {accuracyAttempted:F2}%\n" +
            $"Accuracy / successful: {accuracyResponded:F2}%\n\n" +
            $"Mean: {mean:F2} ms\nMedian: {median:F2} ms\n" +
            $"P95: {p95:F2} ms\nMin: {min:F2} ms\n" +
            $"Max: {max:F2} ms\nStd dev: {stddev:F2} ms\n\n" +
            $"Total measured time: {totalSeconds:F2} s\n" +
            $"Successful throughput: {throughputCompleted:F2} req/s\n" +
            $"Attempt rate: {throughputAttempted:F2} req/s";
        SetResult(results);
        UnityEngine.Debug.Log(results);

        try
        {
            SaveCsv(trials, warmupFailures, correct, errors, accuracyAttempted,
                accuracyResponded, mean, median, p95, min, max, stddev,
                totalSeconds, throughputCompleted, throughputAttempted);
        }
        catch (Exception exception)
        {
            UnityEngine.Debug.LogError("Unable to write EMNIST cloud CSV: " + exception);
        }
        running = false;
    }

    private byte[] EncodeImage(byte[] imageBytes, int imageIndex)
    {
        var body = new byte[PixelsPerImage];
        int offset = imageIndex * PixelsPerImage * BytesPerFloat;
        for (int pixel = 0; pixel < PixelsPerImage; pixel++)
        {
            float value = BitConverter.ToSingle(imageBytes, offset + pixel * BytesPerFloat);
            body[pixel] = (byte)Mathf.RoundToInt(Mathf.Clamp01(value) * 255f);
        }
        // EMNIST export is already upright: no transpose/flip here.
        return body;
    }

    private UnityWebRequest CreateRequest(byte[] body)
    {
        var request = new UnityWebRequest(endpoint, UnityWebRequest.kHttpVerbPOST);
        request.uploadHandler = new UploadHandlerRaw(body);
        request.downloadHandler = new DownloadHandlerBuffer();
        request.timeout = requestTimeoutSeconds;
        request.SetRequestHeader("Content-Type", "application/octet-stream");
        return request;
    }

    private static bool TryReadPrediction(UnityWebRequest request, out int prediction, out string error)
    {
        prediction = -1;
        error = "";
        if (request.result != UnityWebRequest.Result.Success)
        {
            error = $"HTTP {request.responseCode}: {request.error}";
            return false;
        }
        try
        {
            string json = request.downloadHandler.text;
            // JsonUtility defaults missing integer fields to 0, so check the key first.
            if (string.IsNullOrEmpty(json) || !json.Contains("\"prediction\""))
            {
                error = "Response missing prediction field: " + json;
                return false;
            }
            PredictionResponse response = JsonUtility.FromJson<PredictionResponse>(json);
            if (response == null || response.prediction < 0 || response.prediction >= ClassCount)
            {
                error = "Invalid EMNIST prediction: " + json;
                return false;
            }
            prediction = response.prediction;
            return true;
        }
        catch (Exception exception)
        {
            error = "JSON parse error: " + exception.Message;
            return false;
        }
    }

    private void SaveCsv(List<Trial> trials, int warmupFailures, int correct, int errors,
        double accuracyAttempted, double accuracyResponded, double mean, double median,
        double p95, double min, double max, double stddev, double totalSeconds,
        double throughputCompleted, double throughputAttempted)
    {
        string filename = $"cloud_emnist_{testImageCount}_{DateTime.Now:yyyyMMdd_HHmmss}.csv";
        string path = Path.Combine(UnityEngine.Application.persistentDataPath, filename);
        using (var writer = new StreamWriter(path))
        {
            writer.WriteLine("EMNIST Balanced Cloud Benchmark");
            writer.WriteLine("Endpoint," + endpoint);
            writer.WriteLine("Input,784 uint8 bytes already oriented; server divides by 255");
            writer.WriteLine("Measurement,Sequential HTTP round trips; no warm-up or CSV time included");
            writer.WriteLine($"Warmup Requests,{warmupRequests}");
            writer.WriteLine($"Warmup Failures,{warmupFailures}");
            writer.WriteLine($"Attempts,{testImageCount}");
            writer.WriteLine($"Successful,{trials.Count - errors}");
            writer.WriteLine($"Failed,{errors}");
            writer.WriteLine($"Correct,{correct}");
            WriteMetric(writer, "Accuracy / Attempted (%)", accuracyAttempted);
            WriteMetric(writer, "Accuracy / Successful (%)", accuracyResponded);
            WriteMetric(writer, "Mean Latency ms", mean);
            WriteMetric(writer, "Median Latency ms", median);
            WriteMetric(writer, "P95 Latency ms", p95);
            WriteMetric(writer, "Min Latency ms", min);
            WriteMetric(writer, "Max Latency ms", max);
            WriteMetric(writer, "Std Dev Latency ms", stddev);
            WriteMetric(writer, "Total Measured Seconds", totalSeconds);
            WriteMetric(writer, "Successful Throughput req/sec", throughputCompleted);
            WriteMetric(writer, "Attempt Rate req/sec", throughputAttempted);
            writer.WriteLine();
            writer.WriteLine("Image,Expected,Predicted,Success,HTTP_Status,RoundTrip_ms,Error");
            foreach (Trial trial in trials)
            {
                string safeError = "\"" + trial.error.Replace("\"", "\"\"").Replace("\r", " ").Replace("\n", " ") + "\"";
                writer.WriteLine($"{trial.imageIndex},{trial.expected},{trial.predicted}," +
                    $"{trial.success},{trial.httpStatus}," +
                    trial.latencyMs.ToString("F6", CultureInfo.InvariantCulture) + "," + safeError);
            }
        }
        UnityEngine.Debug.Log("EMNIST cloud benchmark CSV saved to: " + path);
    }

    private static void WriteMetric(StreamWriter writer, string label, double value)
    {
        writer.WriteLine(label + "," + value.ToString("F6", CultureInfo.InvariantCulture));
    }

    private void SetResult(string text)
    {
        if (resultText != null) resultText.text = text;
    }
}
