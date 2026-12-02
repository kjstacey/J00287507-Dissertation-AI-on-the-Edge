import argparse,json,hashlib
from pathlib import Path
import numpy as np
from svhn_data import load_split

def main():
    p=argparse.ArgumentParser(); p.add_argument('--data-dir',default='data'); p.add_argument('--output',default='outputs_spatial/test_data'); p.add_argument('--reference',default='outputs_spatial/test_predictions_spatial.npz'); a=p.parse_args()
    x,y=load_split(a.data_dir,'test'); ref=np.load(a.reference,allow_pickle=False)
    if not np.array_equal(y,ref['labels']): raise ValueError('Reference labels differ')
    out=Path(a.output); out.mkdir(parents=True,exist_ok=True)
    manifest={'layout':'NHWC, row-major, RGB interleaved, top row first','image_shape':[32,32,3],'bytes_per_image':3072,'image_dtype':'uint8','label_dtype':'uint8','normalization':'divide by 255 then HWC to CHW for reference model','files':{}}
    for suffix,n in [('full',len(y)),('first1000',1000)]:
        for name,arr in [('images',x[:n]),('labels',y[:n]),('reference_predictions',ref['predictions'][:n])]:
            path=out/f'svhn_{suffix}_{name}.bin'; data=np.ascontiguousarray(arr,dtype=np.uint8).tobytes(); path.write_bytes(data)
            manifest['files'][path.name]={'count':n,'bytes':len(data),'sha256':hashlib.sha256(data).hexdigest()}
    (out/'svhn_test_manifest.json').write_text(json.dumps(manifest,indent=2)); print(json.dumps(manifest,indent=2))
if __name__=='__main__': main()
