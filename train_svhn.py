import argparse, csv, json, random, time
from pathlib import Path
import numpy as np
import torch
from torch import nn
from torch.utils.data import DataLoader
from torchvision import transforms
from sklearn.model_selection import train_test_split
from svhn_data import load_split, SVHNDataset
from svhn_models import SVHNCNN, CONFIGS, complexity

def seed_all(seed):
    random.seed(seed); np.random.seed(seed); torch.manual_seed(seed)
    torch.cuda.manual_seed_all(seed)
    torch.backends.cudnn.benchmark=False
    torch.backends.cudnn.deterministic=True

def run_epoch(model,loader,device,optimizer=None):
    model.train(optimizer is not None)
    loss_fn=nn.CrossEntropyLoss(); total=correct=0; loss_sum=0.
    with torch.set_grad_enabled(optimizer is not None):
        for x,y in loader:
            x,y=x.to(device),y.to(device)
            if optimizer is not None: optimizer.zero_grad(set_to_none=True)
            logits=model(x); loss=loss_fn(logits,y)
            if optimizer is not None: loss.backward(); optimizer.step()
            total+=y.numel(); correct+=(logits.argmax(1)==y).sum().item(); loss_sum+=loss.item()*y.numel()
    return loss_sum/total,correct/total

def main():
    p=argparse.ArgumentParser(); p.add_argument('--data-dir',default='data'); p.add_argument('--output',default='outputs'); p.add_argument('--models',nargs='+',choices=list(CONFIGS),default=list(CONFIGS)); p.add_argument('--epochs',type=int,default=50); p.add_argument('--batch-size',type=int,default=128); p.add_argument('--lr',type=float,default=.001); p.add_argument('--weight-decay',type=float,default=.0001); p.add_argument('--seed',type=int,default=42); p.add_argument('--workers',type=int,default=0); args=p.parse_args()
    if args.epochs<1 or args.batch_size<1: p.error('epochs and batch size must be positive')
    out=Path(args.output); out.mkdir(parents=True,exist_ok=True)
    device=torch.device('cuda' if torch.cuda.is_available() else 'cpu'); print('Device:',device,flush=True)
    x,y=load_split(args.data_dir,'train')
    tr,va=train_test_split(np.arange(len(y)),test_size=.1,random_state=args.seed,stratify=y)
    np.savez(out/'split_indices.npz',train=tr,validation=va)
    print(f'Training: {len(tr)}; validation: {len(va)}',flush=True)
    train_tf=transforms.Compose([transforms.RandomAffine(degrees=8,translate=(.08,.08),scale=(.95,1.05),interpolation=transforms.InterpolationMode.BILINEAR),transforms.ToTensor()])
    val_tf=transforms.ToTensor()
    config={**vars(args),'device':str(device),'torch_version':torch.__version__,'training_count':len(tr),'validation_count':len(va),'augmentation':'RandomAffine ±8 degrees, 8% translation, scale 0.95–1.05','normalization':'uint8 / 255; RGB CHW','extra_split':False}
    (out/'training_config.json').write_text(json.dumps(config,indent=2))
    summary=[]
    for name in args.models:
        seed_all(args.seed)
        model=SVHNCNN(name).to(device); params,macs=complexity(name)
        train_loader=DataLoader(SVHNDataset(x,y,tr,train_tf),batch_size=args.batch_size,shuffle=True,num_workers=args.workers,generator=torch.Generator().manual_seed(args.seed),pin_memory=device.type=='cuda')
        val_loader=DataLoader(SVHNDataset(x,y,va,val_tf),batch_size=args.batch_size,num_workers=args.workers,pin_memory=device.type=='cuda')
        opt=torch.optim.AdamW(model.parameters(),lr=args.lr,weight_decay=args.weight_decay)
        best=-1.; start=time.perf_counter()
        checkpoint=out/f'best_cnn_checkpoint_{name}.pt'
        with (out/f'history_{name}.csv').open('w',newline='') as f:
            writer=csv.writer(f); writer.writerow(['epoch','train_loss','train_accuracy','validation_loss','validation_accuracy'])
            for epoch in range(1,args.epochs+1):
                tl,ta=run_epoch(model,train_loader,device,opt); vl,acc=run_epoch(model,val_loader,device)
                writer.writerow([epoch,tl,ta,vl,acc]); f.flush()
                print(f'{name} {epoch:03}/{args.epochs}: train={ta:.2%} val={acc:.2%} val_loss={vl:.4f}',flush=True)
                if acc>best:
                    best,best_epoch=acc,epoch
                    torch.save({'model_name':name,'model_state_dict':model.state_dict(),'epoch':epoch,'validation_accuracy':acc,'config':config},checkpoint)
        summary.append([name,params,macs,best_epoch,best,time.perf_counter()-start,str(checkpoint)])
        with (out/'model_comparison.csv').open('w',newline='') as f:
            writer=csv.writer(f); writer.writerow(['model','parameters','macs','best_epoch','validation_accuracy','training_seconds','checkpoint']); writer.writerows(summary)
    print('Model comparison saved; official test set was not used for training or selection.')

if __name__=='__main__': main()
