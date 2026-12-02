import argparse,json,hashlib
from pathlib import Path
import numpy as np
import torch
import onnxruntime as ort
from svhn_data import load_split
from export_svhn_onnx import load_model,DEFAULT

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--checkpoint',default=DEFAULT)
    p.add_argument('--onnx',default='outputs_spatial/svhn_spatial_cnn.onnx')
    p.add_argument('--data-dir',default='data')
    p.add_argument('--reference',default='outputs_spatial/test_predictions_spatial.npz')
    a=p.parse_args()
    model=load_model(a.checkpoint)
    torch.set_num_threads(1)
    sess=ort.InferenceSession(a.onnx,providers=['CPUExecutionProvider'])
    inp=sess.get_inputs()[0]
    if inp.shape != [1,3,32,32] or inp.type != 'tensor(float)': raise ValueError('Unexpected ONNX input')
    x,y=load_split(a.data_dir,'test')
    ref=np.load(a.reference,allow_pickle=False)
    if not np.array_equal(ref['labels'],y): raise ValueError('Reference label ordering differs')
    pt=[]; ox=[]; maxdiff=0.; sumdiff=0.
    with torch.inference_mode():
        for i,img in enumerate(x):
            z=np.ascontiguousarray(img.transpose(2,0,1)[None],dtype=np.float32)/np.float32(255)
            u=model(torch.from_numpy(z)).numpy(); v=sess.run(None,{inp.name:z})[0]
            if u.shape!=(1,10) or v.shape!=(1,10) or not np.isfinite(u).all() or not np.isfinite(v).all(): raise ValueError('Invalid output')
            pt.append(int(u.argmax())); ox.append(int(v.argmax()))
            diff=np.abs(u-v); maxdiff=max(maxdiff,float(diff.max())); sumdiff+=float(diff.sum(dtype=np.float64))
            if (i+1)%5000==0: print(f'{i+1}/{len(y)}')
    pt=np.array(pt); ox=np.array(ox)
    result={'test_count':len(y),'pytorch_correct':int((pt==y).sum()),'onnx_correct':int((ox==y).sum()),'pytorch_accuracy':float((pt==y).mean()),'onnx_accuracy':float((ox==y).mean()),'prediction_matches':int((pt==ox).sum()),'original_reference_matches':int((pt==ref['predictions']).sum()),'onnx_reference_matches':int((ox==ref['predictions']).sum()),'max_absolute_logit_difference':maxdiff,'mean_absolute_logit_difference':sumdiff/(10*len(y)),'onnx_first_1000_correct':int((ox[:1000]==y[:1000]).sum()),'onnxruntime_version':ort.__version__,'torch_version':str(torch.__version__),'onnx_sha256':hashlib.sha256(Path(a.onnx).read_bytes()).hexdigest()}
    out=Path(a.onnx).parent
    (out/'onnx_validation_spatial.json').write_text(json.dumps(result,indent=2))
    np.savez(out/'onnx_predictions_spatial.npz',labels=y,pytorch_predictions=pt,onnx_predictions=ox)
    print(json.dumps(result,indent=2))
    if not np.array_equal(pt,ref['predictions']) or not np.array_equal(pt,ox): raise SystemExit('Prediction mismatch: review before deployment')
if __name__=='__main__': main()
