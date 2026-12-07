"""Generate frozen Conv1 ROMs and reference outputs from official benchmark RGB bytes."""
import argparse, hashlib, json
from pathlib import Path
import numpy as np
from evaluate_svhn_integer import load_frozen, sha
from svhn_integer_reference import conv_int, requant_relu, as_chw

def load_image(test_dir, index):
    if not 0 <= index < 1000: raise ValueError('Index must be 0..999')
    manifest=json.loads((test_dir/'svhn_test_manifest.json').read_text())
    if manifest['layout'] != 'NHWC, row-major, RGB interleaved, top row first' or manifest['image_shape'] != [32,32,3]: raise ValueError('Unexpected image layout')
    arrays=[]
    for suffix,size in [('images',3072000),('labels',1000)]:
        name=f'svhn_first1000_{suffix}.bin'; p=test_dir/name
        if p.stat().st_size != size or sha(p)!=manifest['files'][name]['sha256']: raise ValueError(f'Integrity failure: {name}')
        arrays.append(np.fromfile(p,dtype=np.uint8))
    if np.any(arrays[1]>9): raise ValueError('Invalid labels')
    return arrays[0].reshape(1000,32,32,3)[index], int(arrays[1][index])

def write_hex(path, values, bits):
    mask=(1<<bits)-1
    path.write_text(''.join(f'{int(v)&mask:0{bits//4}x}\n' for v in np.asarray(values).ravel()),encoding='ascii')

def generate(image,label,index,layer,out,parameter_sha):
    x=as_chw(image[None]).astype(np.int64)
    acc=conv_int(x,layer)[0]; q=requant_relu(acc,layer)
    # Independent scalar convolution checks, including corners and all RGB channels.
    padded=np.pad(x[0],((0,0),(1,1),(1,1)))
    for c,y,z in [(0,0,0),(1,4,8),(8,15,16),(15,31,31)]:
        a=int(layer['b'][c])+sum(int(padded[i,y+ky,z+kx])*int(layer['w'][c,i,ky,kx]) for i in range(3) for ky in range(3) for kx in range(3))
        assert a==int(acc[c,y,z])
        assert max(0,min(255,(a*int(layer['mult'])+(1<<23))>>24))==int(q[c,y,z])
    out.mkdir(parents=True,exist_ok=True)
    for name,values,bits in [('image.mem',image,8),('weights.mem',layer['w'],8),('bias.mem',layer['b'],32),('multiplier.mem',[layer['mult']],32),('expected_acc.mem',acc,32),('expected.mem',q,8)]: write_hex(out/name,values,bits)
    m=dict(image_index=index,label=label,parameter_sha256=parameter_sha,input_shape=[32,32,3],input_order='HWC RGB interleaved',weight_shape=list(layer['w'].shape),weight_order='OIHW',output_shape=list(q.shape),output_order='CHW',multiplier_q24=int(layer['mult']),output_sum=int(q.sum()),output_min=int(q.min()),output_max=int(q.max()),at_255=int((q==255).sum()),files={p.name:{'words':len(p.read_text().splitlines()),'sha256':sha(p)} for p in sorted(out.glob('*.mem'))})
    (out/'manifest.json').write_text(json.dumps(m,indent=2)); print(json.dumps(m,indent=2))

def add_args(p):
    p.add_argument('--parameters',type=Path,default=Path('svhn_integer_reference_full/quantized_parameters.npz'))
    p.add_argument('--test-dir',type=Path,required=True)
    p.add_argument('--image-index',type=int,default=0)
    p.add_argument('--output-dir',type=Path,default=Path('svhn_conv1_rom'))

def main():
    p=argparse.ArgumentParser(description=__doc__); add_args(p); a=p.parse_args()
    layer=load_frozen(a.parameters)['conv1']; image,label=load_image(a.test_dir,a.image_index)
    generate(image,label,a.image_index,layer,a.output_dir,sha(a.parameters))
if __name__=='__main__': main()
