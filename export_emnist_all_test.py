"""Export official EMNIST Balanced test set for the existing Unity TextAsset workflow.

Usage: python export_emnist_all_test.py --dataset-dir . --output-dir .
Outputs .bytes files (Unity imports .bytes as TextAsset):
  emnist_test_images.bytes  float32 little-endian, 18800 x 784, upright, values /255
  emnist_test_labels.bytes  uint8 class IDs, 18800 items in official test order
Do not transpose or divide by 255 again in Unity.
"""
import argparse
import gzip
import struct
from pathlib import Path
import numpy as np


def read_idx(path, images):
    with gzip.open(path, 'rb') as handle:
        if images:
            head = handle.read(16)
            if len(head) != 16:
                raise ValueError(f'Truncated IDX image header: {path}')
            magic, n, h, w = struct.unpack('>IIII', head)
            if (magic, h, w) != (2051, 28, 28):
                raise ValueError(f'Unexpected IDX image header: {(magic, n, h, w)}')
            data = np.frombuffer(handle.read(), dtype=np.uint8)
            if data.size != n * 784:
                raise ValueError('Truncated/oversized image payload')
            return data.reshape(n, 28, 28)
        head = handle.read(8)
        if len(head) != 8:
            raise ValueError(f'Truncated IDX label header: {path}')
        magic, n = struct.unpack('>II', head)
        if magic != 2049:
            raise ValueError(f'Unexpected IDX label magic: {magic}')
        data = np.frombuffer(handle.read(), dtype=np.uint8)
        if data.size != n:
            raise ValueError('Truncated/oversized label payload')
        return data


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--dataset-dir', type=Path, default=Path('.'))
    p.add_argument('--output-dir', type=Path, default=Path('.'))
    args = p.parse_args()
    images = read_idx(args.dataset_dir / 'emnist-balanced-test-images-idx3-ubyte.gz', True)
    labels = read_idx(args.dataset_dir / 'emnist-balanced-test-labels-idx1-ubyte.gz', False)
    if images.shape != (18800, 28, 28) or labels.shape != (18800,):
        raise ValueError(f'Unexpected test shapes: {images.shape}, {labels.shape}')
    if not np.array_equal(np.bincount(labels, minlength=47), np.full(47, 400)):
        raise ValueError('EMNIST Balanced official test class distribution mismatch')

    # Exactly one transpose, as in the original compact-CNN training code.
    normalized = (images.transpose(0, 2, 1).copy().astype(np.float32) / 255.0)
    flat = np.ascontiguousarray(normalized.reshape(18800, 784), dtype='<f4')
    args.output_dir.mkdir(parents=True, exist_ok=True)
    img_path = args.output_dir / 'emnist_test_images.bytes'
    lab_path = args.output_dir / 'emnist_test_labels.bytes'
    flat.tofile(img_path)
    labels.tofile(lab_path)

    # Re-read a sample to verify physical file layout and official ordering.
    with img_path.open('rb') as f:
        f.seek(700 * 784 * 4)
        check = np.frombuffer(f.read(784 * 4), dtype='<f4')
    assert np.array_equal(check, flat[700])
    assert img_path.stat().st_size == 18800 * 784 * 4
    assert lab_path.stat().st_size == 18800
    print(f'Images: {img_path} ({img_path.stat().st_size:,} bytes)')
    print(f'Labels: {lab_path} ({lab_path.stat().st_size:,} bytes)')
    print('Records: 18,800; pixels per record: 784; image tensor: [1,1,28,28]')
    print('Index 700 class:', int(labels[700]))
    print('Export preserves official test ordering; one transpose; float32 / 255.0.')


if __name__ == '__main__':
    main()
