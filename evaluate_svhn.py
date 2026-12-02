import argparse, json
from pathlib import Path
import numpy as np
import torch
from torch.utils.data import DataLoader
from torchvision.transforms import ToTensor
from svhn_data import load_split,SVHNDataset
from svhn_models import SVHNCNN

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--data-dir',default='data'); p.add_argument('--checkpoint',required=True); p.add_argument('--batch-size',type=int,default=128); args=p.parse_args()
    ckpt=torch.load(args.checkpoint,map_location='cpu',weights_only=False); model=SVHNCNN(ckpt['model_name']); model.load_state_dict(ckpt['model_state_dict']); model.eval()
    x,y=load_split(args.data_dir,'test'); loader=DataLoader(SVHNDataset(x,y,np.arange(len(y)),ToTensor()),batch_size=args.batch_size)
    preds=[]
    with torch.inference_mode():
        for images,_ in loader: preds.extend(model(images).argmax(1).tolist())
    preds=np.asarray(preds); correct=int((preds==y).sum()); result={'model':ckpt['model_name'],'checkpoint':str(args.checkpoint),'test_count':len(y),'correct':correct,'accuracy':correct/len(y),'first_1000_correct':int((preds[:1000]==y[:1000]).sum())}
    out=Path(args.checkpoint).parent; stem=ckpt['model_name']; (out/f'test_results_{stem}.json').write_text(json.dumps(result,indent=2)); np.savez(out/f'test_predictions_{stem}.npz',labels=y,predictions=preds); print(json.dumps(result,indent=2))
