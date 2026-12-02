import argparse
from pathlib import Path
import torch
import onnx
from svhn_models import SVHNCNN

DEFAULT = 'outputs_spatial/best_cnn_checkpoint_spatial.pt'
def load_model(path):
    # Allow only the known version metadata class in the trusted training checkpoint.
    with torch.serialization.safe_globals([torch.torch_version.TorchVersion]):
        ckpt = torch.load(path, map_location='cpu', weights_only=True)
    if ckpt['model_name'] != 'spatial':
        raise ValueError('Expected the selected spatial CNN checkpoint')
    model = SVHNCNN('spatial')
    model.load_state_dict(ckpt['model_state_dict'], strict=True)
    return model.eval()

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--checkpoint',default=DEFAULT)
    p.add_argument('--onnx',default='outputs_spatial/svhn_spatial_cnn.onnx')
    a=p.parse_args()
    model=load_model(a.checkpoint)
    Path(a.onnx).parent.mkdir(parents=True,exist_ok=True)
    torch.onnx.export(model,torch.zeros(1,3,32,32),a.onnx,input_names=['input'],output_names=['logits'],opset_version=13,dynamo=False)
    graph=onnx.load(a.onnx)
    onnx.checker.check_model(graph)
    print(f'Exported and checked: {a.onnx}')
    print('Input: float32 [1,3,32,32]; output: float32 [1,10]; opset 13')
    print('Operators:', sorted({n.op_type for n in graph.graph.node}))
if __name__=='__main__': main()
