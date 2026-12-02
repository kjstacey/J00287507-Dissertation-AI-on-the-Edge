import argparse
from pathlib import Path
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from svhn_data import load_split

if __name__ == '__main__':
    p=argparse.ArgumentParser(); p.add_argument('--data-dir',default='data'); p.add_argument('--output',default='outputs'); args=p.parse_args()
    out=Path(args.output); out.mkdir(parents=True,exist_ok=True)
    for split in ['train','test']:
        x,y=load_split(args.data_dir,split)
        print(f'{split}: {x.shape}, dtype={x.dtype}, label counts={np.bincount(y,minlength=10).tolist()}')
        fig,axes=plt.subplots(3,6,figsize=(10,5))
        for i,ax in enumerate(axes.flat):
            ax.imshow(x[i]); ax.set_title(str(y[i])); ax.axis('off')
        fig.tight_layout(); fig.savefig(out/f'{split}_samples.png',dpi=150); plt.close(fig)
        del x,y
