using System;
using System.Collections;
using System.Diagnostics;
using TMPro;
using UnityEngine;
using UnityEngine.Networking;

// EMNIST Balanced cloud-assisted single-image validation.
// The Cloud Run service must accept 784 uint8 grayscale pixels and
// return JSON containing a prediction field with a value in [0, 46].
public class CloudEMNISTSingleTest : MonoBehaviour
{
    [Header("EMNIST Balanced Data (float32 images, uint8 labels)")]
    public TextAsset imagesFile;
    public TextAsset labelsFile;

    [Header("UI")]
    public TMP_Text resultText;

    [Header("EMNIST Cloud Run")]
    [Tooltip("Provide the deployed EMNIST service URL including /predict. Do not use the MNIST service URL.")]
    public string endpoint =
        "https://emnist-cloud-inference-221036165238.us-east1.run.app/predict";

    [Header("Validation")]
    [Min(0)] public int imageIndex = 0;

    private const int PixelsPerImage = 28 * 28;
    private const int BytesPerFloat = 4;
    private const int ClassCount = 47;

    [Serializable]
    private class PredictionResponse
    {
        public int prediction;
    }

    private void Start()
    {
        StartCoroutine(TestSelectedImage());
    }

    public void RunSingleTest()
    {
        StartCoroutine(TestSelectedImage());
    }

    private IEnumerator TestSelectedImage()
    {
        if (string.IsNullOrWhiteSpace(endpoint) ||
            !Uri.TryCreate(endpoint, UriKind.Absolute, out Uri serviceUri) ||
            serviceUri.Scheme != Uri.UriSchemeHttps)
        {
            SetResult("ERROR: Assign the EMNIST Cloud Run HTTPS /predict endpoint in the Inspector.");
            yield break;
        }

        if (imagesFile == null || labelsFile == null)
        {
            SetResult("ERROR: Assign both EMNIST image and label .bytes assets.");
            yield break;
        }

        byte[] sourceBytes = imagesFile.bytes;
        byte[] labels = labelsFile.bytes;
        int requiredBytes = (imageIndex + 1) * PixelsPerImage * BytesPerFloat;

        if (imageIndex < 0 || imageIndex >= labels.Length ||
            requiredBytes > sourceBytes.Length)
        {
            SetResult("ERROR: Selected image index is outside the supplied dataset.");
            yield break;
        }

        // Same wire format as the existing MNIST cloud client:
        // float32 [0, 1] -> uint8 [0, 255], 784 pixels, row-major.
        // The EMNIST server must divide by 255 and reshape to [1, 1, 28, 28].
        // The official EMNIST dataset was transposed during export;
        // do NOT flip it again here.
        byte[] imageBody = new byte[PixelsPerImage];
        int offset = imageIndex * PixelsPerImage * BytesPerFloat;

        for (int pixel = 0; pixel < PixelsPerImage; pixel++)
        {
            float value = BitConverter.ToSingle(sourceBytes, offset + pixel * BytesPerFloat);
            imageBody[pixel] = (byte)Mathf.RoundToInt(Mathf.Clamp01(value) * 255f);
        }

        int expected = labels[imageIndex];
        SetResult($"Testing EMNIST cloud image {imageIndex}... ");

        using (UnityWebRequest request = new UnityWebRequest(endpoint, UnityWebRequest.kHttpVerbPOST))
        {
            request.uploadHandler = new UploadHandlerRaw(imageBody);
            request.downloadHandler = new DownloadHandlerBuffer();
            request.SetRequestHeader("Content-Type", "application/octet-stream");
            request.timeout = 60;

            Stopwatch stopwatch = Stopwatch.StartNew();
            yield return request.SendWebRequest();
            stopwatch.Stop();

            double roundTripMs = stopwatch.Elapsed.TotalMilliseconds;
            if (request.result != UnityWebRequest.Result.Success)
            {
                string error = $"EMNIST Cloud Request Failed\nHTTP: {request.responseCode}\n" +
                               $"Error: {request.error}\nResponse: {request.downloadHandler.text}\n" +
                               $"Round Trip: {roundTripMs:F2} ms";
                SetResult(error);
                UnityEngine.Debug.LogError(error);
                yield break;
            }

            string responseJson = request.downloadHandler.text;
            if (string.IsNullOrWhiteSpace(responseJson) || !responseJson.Contains("\"prediction\""))
            {
                SetResult("ERROR: Cloud response does not contain a prediction field.\n" + responseJson);
                yield break;
            }

            PredictionResponse response;
            try
            {
                response = JsonUtility.FromJson<PredictionResponse>(responseJson);
            }
            catch (Exception ex)
            {
                SetResult("ERROR: Invalid JSON response: " + ex.Message + "\n" + responseJson);
                yield break;
            }

            if (response == null || response.prediction < 0 || response.prediction >= ClassCount)
            {
                SetResult("ERROR: Invalid EMNIST class prediction.\n" + responseJson);
                yield break;
            }

            string result = "EMNIST Balanced Cloud Single Test\n" +
                            $"Image index: {imageIndex}\n" +
                            $"Expected class: {expected}\n" +
                            $"Predicted class: {response.prediction}\n" +
                            $"Correct: {response.prediction == expected}\n" +
                            $"HTTP: {request.responseCode}\n" +
                            $"Round Trip: {roundTripMs:F2} ms";
            SetResult(result);
            UnityEngine.Debug.Log(result);
            UnityEngine.Debug.Log("Raw EMNIST cloud response: " + responseJson);
        }
    }

    private void SetResult(string message)
    {
        if (resultText != null) resultText.text = message;
        UnityEngine.Debug.Log(message);
    }
}
