import torch
from torch import nn

CONFIGS = {'lightweight': (8,16,32,1), 'compact': (16,32,64,1), 'spatial': (16,32,64,2)}

class SVHNCNN(nn.Module):
    def __init__(self, name='compact'):
        super().__init__()
        a,b,c,p = CONFIGS[name]
        self.conv1 = nn.Conv2d(3,a,3,padding=1)
        self.conv2 = nn.Conv2d(a,b,3,padding=1)
        self.conv3 = nn.Conv2d(b,c,3,padding=1)
        self.pool = nn.MaxPool2d(2)
        self.avg = nn.AvgPool2d(8//p)
        self.fc = nn.Linear(c*p*p,10)
    def forward(self,x):
        x = self.pool(torch.relu(self.conv1(x)))
        x = self.pool(torch.relu(self.conv2(x)))
        x = self.avg(torch.relu(self.conv3(x)))
        return self.fc(torch.flatten(x,1))

def complexity(name):
    a,b,c,p = CONFIGS[name]
    model = SVHNCNN(name)
    params = sum(t.numel() for t in model.parameters())
    macs = 32**2*3*a*9 + 16**2*a*b*9 + 8**2*b*c*9 + c*p*p*10
    return params, macs
