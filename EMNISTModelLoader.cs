using Unity.InferenceEngine;
using UnityEngine;

public class EMNISTModelLoader : MonoBehaviour
{
    public ModelAsset modelAsset;

    private Model runtimeModel;
    private Worker worker;

    void Start()
    {
        runtimeModel = ModelLoader.Load(modelAsset);

        worker = new Worker(runtimeModel, BackendType.CPU);

        Debug.Log("EMNIST model loaded successfully using CPU backend.");
    }

    void OnDestroy()
    {
        worker?.Dispose();
    }
}