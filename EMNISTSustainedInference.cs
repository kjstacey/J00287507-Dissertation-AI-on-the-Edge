using System;
using System.Collections;
using TMPro;
using Unity.InferenceEngine;
using UnityEngine;

// Keep the class and file name unchanged so existing Unity scene references remain intact.
public class EMNISTSustainedInference : MonoBehaviour
{
    public ModelAsset modelAsset;
    public TextAsset imagesFile;

    [Header("Inference backend")]
    public BackendType backend = BackendType.CPU;

    [Header("Status UI (optional)")]
    public TMP_Text statusText;

    private Model runtimeModel;
    private Worker worker;

    private const int PixelsPerImage = 784;
    private const int BytesPerFloat = 4;
    private const int ImageCount = 18800;

    private bool isRunning = false;
    private Coroutine sustainedCoroutine;
    private bool isReady = false;

    private byte[] imageBytes;
    private float[] inputData;

    void Start()
    {
        if (modelAsset == null || imagesFile == null)
        {
            UnityEngine.Debug.LogError("EMNIST sustained inference: assign Model Asset and Images File in the Inspector.");
            if (statusText != null) statusText.text = "EMNIST sustained inference: missing assets";
            return;
        }

        imageBytes = imagesFile.bytes;
        long expectedBytes = (long)ImageCount * PixelsPerImage * BytesPerFloat;
        if (imageBytes == null || imageBytes.LongLength != expectedBytes)
        {
            UnityEngine.Debug.LogError(
                $"EMNIST sustained inference: expected {expectedBytes} image bytes, " +
                $"found {(imageBytes == null ? 0 : imageBytes.LongLength)}. " +
                "Use the full 18,800-image normalized float32 EMNIST dataset.");
            if (statusText != null) statusText.text = "EMNIST sustained inference: invalid dataset";
            return;
        }

        runtimeModel = ModelLoader.Load(modelAsset);
        worker = new Worker(runtimeModel, backend);
        inputData = new float[PixelsPerImage];
        isReady = true;

        if (statusText != null)
            statusText.text += $"EMNIST sustained {backend}: Ready\n\n";

        UnityEngine.Debug.Log($"EMNIST sustained {backend} inference ready ({ImageCount} images).");
        //ToggleSustainedInference();
    }

    // Keep the existing Unity button's OnClick binding unchanged.
    public void ToggleSustainedInference()
    {
        if (!isRunning) StartSustainedInference();
        else StopSustainedInference();
    }

    public void StartSustainedInference()
    {
        if (!isReady || isRunning) return;

        isRunning = true;
        sustainedCoroutine = StartCoroutine(RunSustainedInference());

        if (statusText != null)
            statusText.text = $"EMNIST sustained {backend}: RUNNING";

        UnityEngine.Debug.Log($"EMNIST sustained {backend} inference started.");
    }

    public void StopSustainedInference()
    {
        if (!isRunning) return;

        isRunning = false;
        if (statusText != null)
            statusText.text = $"EMNIST sustained {backend}: Stopping...";

        UnityEngine.Debug.Log($"EMNIST sustained {backend} inference stop requested.");
    }

    IEnumerator RunSustainedInference()
    {
        double startTime = Time.realtimeSinceStartupAsDouble;
        int inferenceCount = 0;

        while (isRunning)
        {
            int imageIndex = inferenceCount % ImageCount;
            int byteOffset = imageIndex * PixelsPerImage * BytesPerFloat;

            for (int pixel = 0; pixel < PixelsPerImage; pixel++)
            {
                inputData[pixel] = BitConverter.ToSingle(
                    imageBytes,
                    byteOffset + pixel * BytesPerFloat);
            }

            // EMNIST CNN accepts NCHW [1, 1, 28, 28], not flat [1, 784].
            using Tensor<float> inputTensor = new Tensor<float>(
                new TensorShape(1, 1, 28, 28), inputData);

            worker.Schedule(inputTensor);

            // Preserve the original MNIST synchronous completion/readback method.
            using Tensor<float> outputTensor =
                worker.PeekOutput().ReadbackAndClone() as Tensor<float>;

            inferenceCount++;

            // Preserve the MNIST cadence to keep Unity responsive.
            if (inferenceCount % 100 == 0)
            {
                double elapsed = Time.realtimeSinceStartupAsDouble - startTime;
                if (statusText != null)
                {
                    statusText.text =
                        $"EMNIST sustained {backend}: RUNNING\n" +
                        $"Inferences: {inferenceCount}\n" +
                        $"Elapsed: {elapsed:F1} s";
                }
                yield return null;
            }
        }

        double totalElapsed = Time.realtimeSinceStartupAsDouble - startTime;
        double throughput = totalElapsed > 0 ? inferenceCount / totalElapsed : 0.0;

        string results =
            $"EMNIST sustained {backend}: STOPPED\n" +
            $"Inferences: {inferenceCount}\n" +
            $"Elapsed: {totalElapsed:F2} s\n" +
            $"Rate: {throughput:F2} img/s";

        if (statusText != null) statusText.text = results + "\n\n";
        UnityEngine.Debug.Log(results);
        sustainedCoroutine = null;
    }

    void OnDestroy()
    {
        if (sustainedCoroutine != null) StopCoroutine(sustainedCoroutine);
        worker?.Dispose();
    }
}
