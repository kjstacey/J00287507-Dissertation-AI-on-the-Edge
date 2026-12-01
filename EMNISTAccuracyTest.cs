using System;
using System.Collections;
using System.Diagnostics;
using TMPro;
using Unity.InferenceEngine;
using UnityEngine;

// Preserve existing MonoBehaviour and scene references.
public class EMNISTAccuracyTest : MonoBehaviour
{
    public ModelAsset modelAsset;
    public TextAsset imagesFile;
    public TextAsset labelsFile;

    [Header("Inference")]
    public BackendType backend = BackendType.CPU;

    [Header("Existing UI (optional)")]
    public TMP_Text resultText;

    private Model runtimeModel;
    private Worker worker;
    private const int ImageCount = 18800;
    private const int PixelsPerImage = 784;
    private const int ClassCount = 47;
    private const int BytesPerFloat = 4;

    private IEnumerator Start()
    {
        if (modelAsset == null || imagesFile == null || labelsFile == null)
        {
            UnityEngine.Debug.LogError("EMNIST accuracy: Assign modelAsset, imagesFile, and labelsFile in the Inspector.");
            yield break;
        }

        byte[] imageBytes = imagesFile.bytes;
        byte[] labelBytes = labelsFile.bytes;
        int expectedImageBytes = ImageCount * PixelsPerImage * BytesPerFloat;
        if (imageBytes.Length != expectedImageBytes || labelBytes.Length != ImageCount)
        {
            UnityEngine.Debug.LogError($"EMNIST accuracy: Wrong file sizes. Image bytes: " +
                           $"{imageBytes.Length} (expected {expectedImageBytes}); " +
                           $"label bytes: {labelBytes.Length} (expected {ImageCount}).");
            yield break;
        }
        for (int i = 0; i < labelBytes.Length; i++)
        {
            if (labelBytes[i] >= ClassCount)
            {
                UnityEngine.Debug.LogError($"EMNIST accuracy: Invalid label {labelBytes[i]} at index {i}.");
                yield break;
            }
        }

        runtimeModel = ModelLoader.Load(modelAsset);
        worker = new Worker(runtimeModel, backend);
        UnityEngine.Debug.Log($"EMNIST Balanced full test starting: {ImageCount} images, {backend}.");
        if (resultText != null)
            resultText.text = $"EMNIST {backend} accuracy: 0/{ImageCount}";

        int correct = 0;
        int invalidOutputs = 0;
        float[] inputData = new float[PixelsPerImage];
        // Coroutine yielding keeps Unity responsive; no inference latency is measured here.
        for (int imageIndex = 0; imageIndex < ImageCount; imageIndex++)
        {
            int byteOffset = imageIndex * PixelsPerImage * BytesPerFloat;
            for (int pixel = 0; pixel < PixelsPerImage; pixel++)
                inputData[pixel] = BitConverter.ToSingle(imageBytes, byteOffset + pixel * BytesPerFloat);

            using (Tensor<float> inputTensor = new Tensor<float>(
                new TensorShape(1, 1, 28, 28), inputData))
            {
                worker.Schedule(inputTensor);
                using (Tensor<float> outputTensor =
                    worker.PeekOutput().ReadbackAndClone() as Tensor<float>)
                {
                    if (outputTensor == null || outputTensor.count != ClassCount)
                    {
                        UnityEngine.Debug.LogError("EMNIST accuracy: Expected exactly 47 output scores.");
                        yield break;
                    }

                    int predictedClass = 0;
                    float bestScore = float.NegativeInfinity;
                    bool valid = true;
                    for (int c = 0; c < ClassCount; c++)
                    {
                        float score = outputTensor[c];
                        if (float.IsNaN(score) || float.IsInfinity(score))
                        {
                            valid = false;
                            break;
                        }
                        if (score > bestScore)
                        {
                            bestScore = score;
                            predictedClass = c;
                        }
                    }
                    if (!valid) invalidOutputs++;
                    else if (predictedClass == labelBytes[imageIndex]) correct++;
                }
            }

            if ((imageIndex + 1) % 100 == 0)
            {
                if (resultText != null)
                    resultText.text = $"EMNIST {backend} accuracy: {imageIndex + 1}/{ImageCount}";
                yield return null;
            }
        }

        float accuracy = correct * 100f / ImageCount;
        string results = $"EMNIST Balanced Windows {backend} Accuracy\n" +
                         $"Correct: {correct}/{ImageCount}\nAccuracy: {accuracy:F4}%\n" +
                         $"Nonfinite outputs: {invalidOutputs}\n" +
                         "PyTorch/ONNX reference: 16327/18800 (86.8457%)";
        UnityEngine.Debug.Log(results);
        if (resultText != null) resultText.text = results;
    }

    void OnDestroy()
    {
        worker?.Dispose();
    }
}
