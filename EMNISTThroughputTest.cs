using System;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using TMPro;
using Unity.InferenceEngine;
using UnityEngine;
using static System.Net.Mime.MediaTypeNames;

// Retain this MonoBehaviour name to preserve the existing Unity scene component.
public class EMNISTThroughputTest : MonoBehaviour
{
    public ModelAsset modelAsset;
    public TextAsset imagesFile;

    [Header("Windows inference settings")]
    public BackendType backend = BackendType.CPU;

    [Header("Optional result display")]
    public TMP_Text resultText;

    private Model runtimeModel;
    private Worker worker;

    private const int PixelsPerImage = 784;
    private const int BytesPerFloat = 4;
    private const int OfficialImageCount = 18800;
    private const int WarmupRuns = 50;
    private const int MeasuredRuns = 10000;

    void Start()
    {
        if (modelAsset == null || imagesFile == null)
        {
            UnityEngine.Debug.LogError("EMNIST throughput: assign Model Asset and Images File in the Inspector.");
            return;
        }

        byte[] imageBytes = imagesFile.bytes;
        int expectedImageBytes = OfficialImageCount * PixelsPerImage * BytesPerFloat;
        if (imageBytes.Length != expectedImageBytes)
        {
            string errorMessage =
                $"EMNIST throughput: unexpected image file size. " +
                $"Expected {expectedImageBytes} bytes (18,800 float32 images), found {imageBytes.Length}.";
            UnityEngine.Debug.LogError(errorMessage);
            if (resultText != null) resultText.text = errorMessage;
            return;
        }

        runtimeModel = ModelLoader.Load(modelAsset);
        worker = new Worker(runtimeModel, backend);

        if (resultText != null)
            resultText.text = $"EMNIST Windows {backend} throughput running...";

        float[] inputData = new float[PixelsPerImage];

        // Warm-up: same dataset ordering and synchronous output readback as MNIST.
        for (int i = 0; i < WarmupRuns; i++)
        {
            FillInput(imageBytes, i % OfficialImageCount, inputData);
            using Tensor<float> inputTensor =
                new Tensor<float>(new TensorShape(1, 1, 28, 28), inputData);
            worker.Schedule(inputTensor);
            using Tensor<float> outputTensor =
                worker.PeekOutput().ReadbackAndClone() as Tensor<float>;
        }

        // Keep the original MNIST throughput timing boundary: dataset decoding,
        // tensor creation, scheduling and synchronous readback are all included.
        Stopwatch stopwatch = Stopwatch.StartNew();
        for (int i = 0; i < MeasuredRuns; i++)
        {
            FillInput(imageBytes, i % OfficialImageCount, inputData);
            using Tensor<float> inputTensor =
                new Tensor<float>(new TensorShape(1, 1, 28, 28), inputData);
            worker.Schedule(inputTensor);
            using Tensor<float> outputTensor =
                worker.PeekOutput().ReadbackAndClone() as Tensor<float>;
        }
        stopwatch.Stop();

        double elapsedSeconds = stopwatch.Elapsed.TotalSeconds;
        double throughput = MeasuredRuns / elapsedSeconds;
        double averageMs = elapsedSeconds * 1000.0 / MeasuredRuns;

        string timestamp = DateTime.Now.ToString("yyyyMMdd_HHmmss");
        string fileName = $"emnist_throughput_{backend}_{timestamp}.csv";
        string filePath = Path.Combine(UnityEngine.Application.persistentDataPath, fileName);
        using (StreamWriter writer = new StreamWriter(filePath))
        {
            writer.WriteLine("EMNIST Balanced Throughput Benchmark");
            writer.WriteLine("Platform,Windows PC");
            writer.WriteLine($"Backend,{backend}");
            writer.WriteLine($"Dataset Images,{OfficialImageCount}");
            writer.WriteLine($"Warmup Runs,{WarmupRuns}");
            writer.WriteLine($"Measured Runs,{MeasuredRuns}");
            writer.WriteLine();
            writer.WriteLine("Metric,Value");
            writer.WriteLine($"Elapsed Seconds,{elapsedSeconds.ToString("F6", CultureInfo.InvariantCulture)}");
            writer.WriteLine($"Throughput Images/sec,{throughput.ToString("F3", CultureInfo.InvariantCulture)}");
            writer.WriteLine($"Average Time Per Inference ms,{averageMs.ToString("F6", CultureInfo.InvariantCulture)}");
        }

        string results =
            $"EMNIST Windows {backend} Throughput\n" +
            $"Runs: {MeasuredRuns}\n" +
            $"Elapsed: {elapsedSeconds:F6} s\n" +
            $"Throughput: {throughput:F3} img/s\n" +
            $"Average: {averageMs:F6} ms/image";

        UnityEngine.Debug.Log(results);
        UnityEngine.Debug.Log("CSV saved to: " + filePath);
        if (resultText != null) resultText.text = results;
    }

    private static void FillInput(byte[] imageBytes, int imageIndex, float[] inputData)
    {
        int byteOffset = imageIndex * PixelsPerImage * BytesPerFloat;
        for (int pixel = 0; pixel < PixelsPerImage; pixel++)
            inputData[pixel] = BitConverter.ToSingle(imageBytes, byteOffset + pixel * BytesPerFloat);
    }

    void OnDestroy()
    {
        worker?.Dispose();
    }
}
