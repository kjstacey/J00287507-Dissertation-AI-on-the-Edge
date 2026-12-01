"""Export an official EMNIST Balanced test image to the existing Unity single-test text format.

Example:
    python export_emnist_single_test.py --dataset-dir . --index 700

Requires: numpy and the two official EMNIST Balanced test IDX gzip files.
Output is already upright and normalized to [0,1]. DO NOT transpose again in Unity.
"""
import argparse
from pathlib import Path
import gzip
import struct
import numpy as np


def read_idx(path, images):
    with gzip.open(path, 'rb') as f:
        if images:
            magic, count, rows, cols = struct.unpack('>IIII', f.read(16))
            if (magic, rows, cols) != (2051, 28, 28):
                raise ValueError('Unexpected EMNIST image header')
            arr = np.frombuffer(f.read(), dtype=np.uint8)
            if arr.size != count * 784:
                raise ValueError('Unexpected EMNIST image payload length')
            return arr.reshape(count, 28, 28).transpose(0, 2, 1).copy()
        magic, count = struct.unpack('>II', f.read(8))
        if magic != 2049:
            raise ValueError('Unexpected EMNIST label header')
        arr = np.frombuffer(f.read(), dtype=np.uint8).copy()
        if len(arr) != count:
            raise ValueError('Unexpected EMNIST label payload length')
        return arr


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--dataset-dir', type=Path, default=Path('.'))
    parser.add_argument('--index', type=int, default=700)
    parser.add_argument('--output', type=Path, default=None)
    args = parser.parse_args()
    images = read_idx(args.dataset_dir / 'emnist-balanced-test-images-idx3-ubyte.gz', True)
    labels = read_idx(args.dataset_dir / 'emnist-balanced-test-labels-idx1-ubyte.gz', False)
    if images.shape != (18800, 28, 28) or labels.shape != (18800,):
        raise ValueError('Expected complete EMNIST Balanced official test set')
    if not 0 <= args.index < len(labels):
        raise ValueError('Official test index must be between 0 and 18799')
    output = args.output or Path(f'emnist_test_{args.index:04d}.txt')
    pixels = images[args.index].reshape(784).astype(np.float32) / 255.0
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open('w', encoding='utf-8', newline='\n') as f:
        f.write(str(int(labels[args.index])) + '\n')
        f.write(','.join(format(float(pixel), '.9g') for pixel in pixels) + '\n')
    print(f'Created: {output} | Official test index: {args.index} | '
          f'Expected class: {int(labels[args.index])} | Pixels: 784')


if __name__ == '__main__':
    main()
