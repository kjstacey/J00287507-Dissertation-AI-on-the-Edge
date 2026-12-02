from pathlib import Path
import numpy as np
from scipy.io import loadmat
from PIL import Image
from torch.utils.data import Dataset

EXPECTED = {'train':73257,'test':26032,'extra':531131}

def load_split(root, split):
    path = Path(root) / f'{split}_32x32.mat'
    if not path.is_file():
        raise FileNotFoundError(f'Missing {path}. Use the extracted cropped-digit MATLAB files.')
    raw = loadmat(path, variable_names=['X','y'])
    x,y = raw['X'],raw['y'].reshape(-1)
    if x.shape != (32,32,3,EXPECTED[split]) or x.dtype != np.uint8 or len(y) != EXPECTED[split]:
        raise ValueError(f'Unexpected dataset format: {x.shape}, {x.dtype}, labels={len(y)}')
    if not np.isin(y,np.arange(1,11)).all():
        raise ValueError('Unexpected original SVHN labels')
    return np.moveaxis(x,3,0), (y % 10).astype(np.int64)

class SVHNDataset(Dataset):
    def __init__(self,x,y,indices,transform):
        self.x,self.y,self.indices,self.transform = x,y,np.asarray(indices),transform
    def __len__(self): return len(self.indices)
    def __getitem__(self,i):
        j = self.indices[i]
        return self.transform(Image.fromarray(self.x[j])), int(self.y[j])
