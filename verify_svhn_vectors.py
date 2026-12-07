"""Verify serialized vectors with independent scalar arithmetic; not RTL proof."""
import argparse,json,hashlib
from pathlib import Path

def verify(root,n):
    m=json.loads((root/f'vector_manifest_{n}.json').read_text()); p=root/f'vectors_{n}.mem'
    assert m['terms']==n and hashlib.sha256(p.read_bytes()).hexdigest()==m['vector_sha256']
    lines=p.read_text().splitlines(); assert len(lines)==(n+1)*len(m['cases'])
    for i,r in enumerate(m['cases']):
        b,mul,expected,q=map(int,lines[i*(n+1)].split()); terms=[tuple(map(int,l.split())) for l in lines[i*(n+1)+1:(i+1)*(n+1)]]
        assert [b,mul,expected,q]==[r[k] for k in ('bias','multiplier','expected_acc','expected_q')]
        assert terms==list(zip(r['pixels'],r['weights'])) and all(0<=x<=255 and -128<=w<=127 for x,w in terms)
        acc=b
        for x,w in terms: acc=min(2147483647,max(-2147483648,acc+x*w))
        # ReLU makes negative rounded values zero; positive half-up is ties-away.
        actual=max(0,min(255,(acc*mul+8388608)//16777216))
        assert (acc,actual)==(expected,q), (n,i)
    print(f'PASS: {len(m["cases"])} cases, {n} terms; software verification only')
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('--input-dir',type=Path,default=Path('svhn_arithmetic_vectors')); a=p.parse_args()
    for n in (9,27): verify(a.input_dir,n)
