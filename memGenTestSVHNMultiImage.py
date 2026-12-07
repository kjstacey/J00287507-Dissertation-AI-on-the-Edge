"""Generate one or all 100-image SVHN batches from frozen binary data."""
import argparse, csv, hashlib
from pathlib import Path

INTEGER_SHA='44d42aee644d25740ead3aed6c9d307b2892195d059393de886feae1473fc881'
HASHES={
    'images':'7abb1fb2bf692f02068b63572afd17402cac73c01b07942dc55230d56d8bfcca',
    'labels':'53553518c9d3b2191f3f5a3102e940c46c2f38a87f20d7b36b9c3471006624df',
    'reference_predictions':'e8dea403c412f8b73e183418b33005c7f1f7d9903d5825a9a315fbfc312c468f',
}
def main():
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument('--test-dir',type=Path,required=True)
    a.add_argument('--integer-predictions',type=Path,required=True)
    a.add_argument('--output-dir',type=Path,required=True)
    a.add_argument('--start-index',type=int,choices=range(0,1000,100),default=0)
    args=a.parse_args()
    v={k:(args.test_dir/f'svhn_first1000_{k}.bin').read_bytes() for k in HASHES}
    for k,expected in HASHES.items():
        if hashlib.sha256(v[k]).hexdigest()!=expected: raise ValueError(f'{k}: incorrect checksum')
    x,y,f=(v[k] for k in ('images','labels','reference_predictions'))
    q=args.integer_predictions.read_bytes()
    if len(q)!=1000 or max(q)>9 or sum(a==b for a,b in zip(q,y))!=900 or sum(a==b for a,b in zip(q,f))!=980:
        raise ValueError('Unexpected frozen integer reference; do not substitute floating-point predictions')
    if hashlib.sha256(q).hexdigest()!=INTEGER_SHA: raise ValueError('Integer reference checksum mismatch')
    start=args.start_index; end=start+100
    b=args.output_dir; b.mkdir(parents=True,exist_ok=True)
    data=x[start*3072:end*3072]
    coe=b/f'svhn_test_pixels_{start:04d}.coe'
    coe.write_text('memory_initialization_radix=16;\nmemory_initialization_vector=\n'+',\n'.join(f'{n:02X}' for n in data)+';\n',encoding='ascii')
    def entries(values):
        return ',\n'.join(f'        {i} => "{v:04b}"' for i,v in enumerate(values))
    pkg=b/'svhn_test_rom_pkg.vhd'
    pkg.write_text('library IEEE;\nuse IEEE.STD_LOGIC_1164.ALL;\n\npackage svhn_test_rom_pkg is\n'
        '    constant SVHN_TEST_COUNT : integer := 100;\n'
        '    constant SVHN_BYTES_PER_IMAGE : integer := 3072;\n'
        '    type svhn_label_type is array (0 to SVHN_TEST_COUNT-1) of std_logic_vector(3 downto 0);\n'
        '    constant SVHN_LABEL_ROM : svhn_label_type := (\n'+entries(y[start:end])+'\n    );\n'
        '    constant SVHN_INTEGER_ROM : svhn_label_type := (\n'+entries(q[start:end])+'\n    );\n'
        'end package svhn_test_rom_pkg;\n',encoding='ascii')
    with (b/f'svhn_test_labels_{start:04d}.csv').open('w',newline='') as h:
        w=csv.writer(h); w.writerow(['batch_position','test_index','label','float_prediction','integer_prediction']); w.writerows((i-start,i,y[i],f[i],q[i]) for i in range(start,end))
    print(f'{start:04d}: {len(data)} bytes, expected {sum(y[i]==q[i] for i in range(start,end))}/100 correct')
    print(coe, pkg, sep='\n')
if __name__=='__main__': main()
