"""Generate separate nine-term legacy stress and 27-term RGB convolution vectors."""
import argparse,json
from pathlib import Path
import numpy as np
from generate_svhn_conv1_reference import load_image, add_args
from evaluate_svhn_integer import load_frozen,sha

def acc_and_relu(inputs,weights,bias,mult):
    acc=int(bias)
    for x,w in zip(inputs,weights): acc=max(-2**31,min(2**31-1,acc+int(x)*int(w)))
    s=acc*int(mult); q=(abs(s)+(1<<23))>>24
    return acc,max(0,min(255,-q if s<0 else q))

def record(pixels,weights,bias,mult,**meta):
    a,q=acc_and_relu(pixels,weights,bias,mult)
    return dict(**meta,pixels=list(map(int,pixels)),weights=list(map(int,weights)),bias=int(bias),multiplier=int(mult),expected_acc=a,expected_q=q)

def generate(image,layer,out,index,label,parameter_sha):
    padded=np.pad(image.transpose(2,0,1),((0,0),(1,1),(1,1)))
    rgb=[]
    for c,y,x in [(0,0,0),(0,4,8),(1,8,13),(3,12,14),(8,18,7),(15,31,31)]:
        rgb.append(record(padded[:,y:y+3,x:x+3].ravel(),layer['w'][c].ravel(),layer['b'][c],layer['mult'],kind='dataset',channel=c,y=y,x=x))
    out.mkdir(parents=True,exist_ok=True)
    for n in (9,27):
        cases=[] if n==9 else rgb.copy()
        for b,m,p,w in [(0,1<<24,[255]*n,[127]*n),(0,1<<24,[255]*n,[-128]*n),(0,1<<23,[1]*n,[1]+[0]*(n-1)),(0,1<<23,[1]*n,[-1]+[0]*(n-1)),(2147483630,1<<24,[255]*n,[127]*n),(-2147483630,1<<24,[255]*n,[-128]*n),(100,1<<24,[0]*n,[0]*n)]:
            cases.append(record(p,w,b,m,kind='edge'))
        path=out/f'vectors_{n}.mem'
        # No header/comment: compatible with numeric-only reader convention.
        with path.open('w',encoding='ascii') as f:
            for r in cases:
                f.write(f"{r['bias']} {r['multiplier']} {r['expected_acc']} {r['expected_q']}\n")
                for x,w in zip(r['pixels'],r['weights']): f.write(f'{x} {w}\n')
        (out/f'vector_manifest_{n}.json').write_text(json.dumps(dict(terms=n,image_index=index,label=label,parameter_sha256=parameter_sha,term_order='input channel, kernel row, kernel column' if n==27 else 'legacy arithmetic stress',cases=cases,vector_sha256=sha(path)),indent=2))
        print(f'Generated {len(cases)} cases with {n} terms')

def main():
    p=argparse.ArgumentParser(description=__doc__); add_args(p); p.set_defaults(output_dir=Path('svhn_arithmetic_vectors')); a=p.parse_args()
    image,label=load_image(a.test_dir,a.image_index); generate(image,load_frozen(a.parameters)['conv1'],a.output_dir,a.image_index,label,sha(a.parameters))
if __name__=='__main__': main()
