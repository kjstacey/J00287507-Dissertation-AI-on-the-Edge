using System;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using UnityEngine;
using Unity.InferenceEngine;

// Keep this class name to preserve existing Unity scene component references.
public class EMNISTMemoryTest : MonoBehaviour
{
    public ModelAsset modelAsset;
    public TextAsset imagesFile;
    public BackendType backend = BackendType.CPU;

    private Model runtimeModel;
    private Worker worker;

    void Start()
    {
        const int pixelsPerImage = 784;
        const int warmupRuns = 50;
        const int measuredRuns = 1000;

        if (modelAsset == null || imagesFile == null)
        {
            UnityEngine.Debug.LogError("EMNIST memory test: assign Model Asset and Images File in the Inspector.");
            return;
        }

        byte[] imageBytes = imagesFile.bytes;
        if (imageBytes.Length < pixelsPerImage * sizeof(float))
        {
            UnityEngine.Debug.LogError("EMNIST memory test: images file does not contain one complete float32 image.");
            return;
        }

        float[] inputData = new float[pixelsPerImage];
        for (int pixel = 0; pixel < pixelsPerImage; pixel++)
        {
            inputData[pixel] = BitConverter.ToSingle(imageBytes, pixel * sizeof(float));
        }

        Process process = Process.GetCurrentProcess();

        // Baseline: after Unity has started, before model and worker creation.
        process.Refresh();
        long baselineWorkingSet = process.WorkingSet64;
        long baselinePrivate = process.PrivateMemorySize64;

        // Model loaded: includes Unity runtime/worker allocations, not model-only memory.
        runtimeModel = ModelLoader.Load(modelAsset);
        worker = new Worker(runtimeModel, backend);
        process.Refresh();
        long modelLoadedWorkingSet = process.WorkingSet64;
        long modelLoadedPrivate = process.PrivateMemorySize64;

        // Warm-up: same as original MNIST memory measurement.
        for (int i = 0; i < warmupRuns; i++)
        {
            using Tensor<float> inputTensor = new Tensor<float>(
                new TensorShape(1, 1, 28, 28), inputData);
            worker.Schedule(inputTensor);
            using Tensor<float> outputTensor =
                worker.PeekOutput().ReadbackAndClone() as Tensor<float>;
        }

        process.Refresh();
        long peakWorkingSet = process.WorkingSet64;
        long peakPrivate = process.PrivateMemorySize64;

        // Repeated inference: sample working set/private memory after every inference.
        for (int i = 0; i < measuredRuns; i++)
        {
            using Tensor<float> inputTensor = new Tensor<float>(
                new TensorShape(1, 1, 28, 28), inputData);
            worker.Schedule(inputTensor);
            using Tensor<float> outputTensor =
                worker.PeekOutput().ReadbackAndClone() as Tensor<float>;

            process.Refresh();
            if (process.WorkingSet64 > peakWorkingSet)
                peakWorkingSet = process.WorkingSet64;
            if (process.PrivateMemorySize64 > peakPrivate)
                peakPrivate = process.PrivateMemorySize64;
        }

        string timestamp = DateTime.Now.ToString("yyyyMMdd_HHmmss");
        string fileName = $"emnist_memory_{backend}_{timestamp}.csv";
        string filePath = Path.Combine(UnityEngine.Application.persistentDataPath, fileName);

        using (StreamWriter writer = new StreamWriter(filePath))
        {
            writer.WriteLine("EMNIST Balanced Memory Benchmark");
            writer.WriteLine($"Backend,{backend}");
            writer.WriteLine("Platform,Windows Standalone");
            writer.WriteLine($"Warmup Runs,{warmupRuns}");
            writer.WriteLine($"Measured Runs,{measuredRuns}");
            writer.WriteLine();
            writer.WriteLine("Metric,Bytes,MB");
            WriteRow(writer, "Baseline Working Set", baselineWorkingSet);
            WriteRow(writer, "Model Loaded Working Set", modelLoadedWorkingSet);
            WriteRow(writer, "Peak Working Set", peakWorkingSet);
            WriteRow(writer, "Baseline Private Memory", baselinePrivate);
            WriteRow(writer, "Model Loaded Private Memory", modelLoadedPrivate);
            WriteRow(writer, "Peak Private Memory", peakPrivate);
            writer.WriteLine();
            WriteRow(writer, "Model Increment Working Set", modelLoadedWorkingSet - baselineWorkingSet);
            WriteRow(writer, "Peak Increment Working Set", peakWorkingSet - baselineWorkingSet);
            WriteRow(writer, "Model Increment Private Memory", modelLoadedPrivate - baselinePrivate);
            WriteRow(writer, "Peak Increment Private Memory", peakPrivate - baselinePrivate);
        }

        UnityEngine.Debug.Log($"EMNIST memory benchmark completed ({backend}). CSV saved to: {filePath}");
    }

    void WriteRow(StreamWriter writer, string metric, long bytes)
    {
        double mb = bytes / (1024.0 * 1024.0);
        writer.WriteLine($"{metric},{bytes},{mb.ToString("F3", CultureInfo.InvariantCulture)}");
    }

    void OnDestroy()
    {
        worker?.Dispose();
    }
}
