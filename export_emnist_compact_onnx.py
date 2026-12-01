"""Export the dissertation's trained EMNIST Balanced compact CNN for Unity.

Usage:
  python export_emnist_compact_onnx.py --checkpoint best_cnn_checkpoint_compact.pt
  python export_emnist_compact_onnx.py --checkpoint best_cnn_checkpoint_compact.pt \
      --dataset-dir path/to/emnist_idx_files --validate-count 100
  python export_emnist_compact_onnx.py --checkpoint best_cnn_checkpoint_compact.pt \
      --dataset-dir path/to/emnist_idx_files --validate-count 18800

Dependencies: torch, numpy, onnx, onnxruntime.
Dataset argument is optional; without it, deterministic synthetic inputs test the export.
"""
from __future__ import annotations
import argparse
import csv
import gzip
import struct
from pathlib import Path
import numpy as np
import torch
from torch import nn


class CompactCNN(nn.Module):
    # Exact architecture from train_emnist_compact_fpga_candidate.py
    def __init__(self):
        super().__init__()
        self.features = nn.Sequential(
            nn.Conv2d(1, 16, 3, padding=1), nn.ReLU(),
            nn.MaxPool2d(2),
            nn.Conv2d(16, 32, 3, padding=1), nn.ReLU(),
            nn.MaxPool2d(2),
            nn.Conv2d(32, 64, 3, padding=1), nn.ReLU(),
        )
        self.pool = nn.AdaptiveAvgPool2d(1)
        self.classifier = nn.Linear(64, 47)

    def forward(self, x):
        return self.classifier(torch.flatten(self.pool(self.features(x)), 1))


def read_emnist_idx(path: Path, images: bool) -> np.ndarray:
    with gzip.open(path, 'rb') as stream:
        header = stream.read(16 if images else 8)
        expected = struct.unpack('>IIII' if images else '>II', header)
        raw = np.frombuffer(stream.read(), dtype=np.uint8)
    if images:
        magic, count, rows, cols = expected
        if (magic, rows, cols) != (2051, 28, 28) or raw.size != count * 784:
            raise ValueError(f'Invalid EMNIST images file: {path}')
        # Official raw EMNIST IDX orientation -> upright; exactly one transpose.
        return raw.reshape(count, 28, 28).transpose(0, 2, 1).copy()
    magic, count = expected
    if magic != 2049 or raw.size != count:
        raise ValueError(f'Invalid EMNIST labels file: {path}')
    return raw.copy()


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--checkpoint', type=Path, required=True)
    p.add_argument('--output', type=Path, default=Path('emnist_compact_cnn.onnx'))
    p.add_argument('--dataset-dir', type=Path, default=None)
    p.add_argument('--validate-count', type=int, default=100)
    p.add_argument('--report', type=Path, default=Path('emnist_onnx_validation.csv'))
    args = p.parse_args()

    checkpoint = torch.load(args.checkpoint, map_location='cpu', weights_only=True)
    if checkpoint.get('architecture') != 'CompactCNN-16-32-64-GAP-47':
        raise ValueError('Unexpected architecture metadata')
    if checkpoint.get('preprocessing') != 'transpose raw IDX; divide by 255.0':
        raise ValueError('Unexpected checkpoint preprocessing metadata')
    model = CompactCNN().eval()
    model.load_state_dict(checkpoint['model_state_dict'], strict=True)
    assert sum(t.numel() for t in model.parameters()) == 26351

    import onnx
    import onnxruntime as ort

    # A fixed batch dimension of 1 follows the existing MNIST Unity artifact.
    example = torch.zeros(1, 1, 28, 28, dtype=torch.float32)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    torch.onnx.export(
        model, example, str(args.output),
        input_names=['input'], output_names=['output'],
        opset_version=13, do_constant_folding=True,
        dynamo=False,  # select established TorchScript exporter explicitly
    )
    graph = onnx.load(str(args.output))
    onnx.checker.check_model(graph)
    ops = sorted(set(node.op_type for node in graph.graph.node))
    print('ONNX exported:', args.output)
    print('ONNX opset:', [(v.domain, v.version) for v in graph.opset_import])
    print('ONNX IR version:', graph.ir_version)
    print('ONNX operators:', ops)
    print('ONNX graph input:', graph.graph.input[0].name)
    print('ONNX graph output:', graph.graph.output[0].name)
    if any(op not in {'Conv', 'Relu', 'MaxPool', 'GlobalAveragePool', 'Flatten', 'Gemm', 'AveragePool', 'ReduceMean', 'Reshape'} for op in ops):
        raise RuntimeError(f'Unexpected ONNX operators: {ops}; inspect model before importing into Unity')

    session = ort.InferenceSession(str(args.output), providers=['CPUExecutionProvider'])
    in_meta = session.get_inputs()[0]
    out_meta = session.get_outputs()[0]
    if in_meta.shape != [1, 1, 28, 28] or out_meta.shape != [1, 47]:
        raise RuntimeError(f'Unexpected ONNX dimensions: {in_meta.shape} -> {out_meta.shape}')
    if in_meta.type != 'tensor(float)' or out_meta.type != 'tensor(float)':
        raise RuntimeError('Expected float32 input and output')

    if args.dataset_dir is not None:
        images = read_emnist_idx(args.dataset_dir / 'emnist-balanced-test-images-idx3-ubyte.gz', True)
        labels = read_emnist_idx(args.dataset_dir / 'emnist-balanced-test-labels-idx1-ubyte.gz', False)
        if images.shape != (18800, 28, 28) or labels.shape != (18800,):
            raise ValueError('Expected full official 18,800-image EMNIST Balanced test split')
        if not np.array_equal(np.bincount(labels, minlength=47), np.full(47, 400)):
            raise ValueError('Unexpected EMNIST Balanced test class counts')
        if not 1 <= args.validate_count <= 18800:
            raise ValueError('--validate-count must be in 1..18800')
        x = images[:args.validate_count, None].astype(np.float32) / 255.0
        y = labels[:args.validate_count]
    else:
        rng = np.random.default_rng(2026)
        # Synthetic pixel values mimic normalized uint8 inputs, not real labels.
        x = rng.integers(0, 256, size=(10, 1, 28, 28), dtype=np.uint8).astype(np.float32) / 255.0
        y = None
        print('No official IDX files supplied: checking numerical parity on synthetic inputs only.')

    rows = []
    pytorch_correct = onnx_correct = matches = 0
    maximum_abs_difference = 0.0
    with torch.inference_mode():
        for index in range(len(x)):
            one = x[index:index+1]
            torch_scores = model(torch.from_numpy(one)).cpu().numpy()[0]
            ort_scores = session.run([out_meta.name], {in_meta.name: one})[0][0]
            max_abs_difference = float(np.max(np.abs(torch_scores - ort_scores)))
            maximum_abs_difference = max(maximum_abs_difference, max_abs_difference)
            pt_prediction = int(torch_scores.argmax())
            ort_prediction = int(ort_scores.argmax())
            matches += (pt_prediction == ort_prediction)
            if y is not None:
                pytorch_correct += (pt_prediction == int(y[index]))
                onnx_correct += (ort_prediction == int(y[index]))
            rows.append([index, '' if y is None else int(y[index]), pt_prediction,
                         ort_prediction, int(pt_prediction == ort_prediction), max_abs_difference])

    args.report.parent.mkdir(parents=True, exist_ok=True)
    with args.report.open('w', newline='', encoding='utf-8') as stream:
        writer = csv.writer(stream)
        writer.writerow(['official_test_index', 'expected_class', 'pytorch_class',
                         'onnx_class', 'predictions_match', 'max_abs_score_difference'])
        writer.writerows(rows)
    print(f'Prediction agreement: {matches}/{len(rows)}')
    print(f'Max absolute output-score difference: {maximum_abs_difference:.9g}')
    if y is not None:
        print(f'PyTorch accuracy: {pytorch_correct}/{len(rows)}')
        print(f'ONNX accuracy:    {onnx_correct}/{len(rows)}')
        if len(rows) == 18800:
            print('Expected full-set reference: 16327/18800')
    print('Validation report:', args.report)
    if matches != len(rows):
        raise RuntimeError('PyTorch/ONNX prediction disagreement: investigate before Unity integration')
    if maximum_abs_difference > 1e-3:
        raise RuntimeError('PyTorch/ONNX score differences exceed initial 1e-3 diagnostic tolerance')
    if y is not None and len(rows) == 18800 and pytorch_correct != 16327:
        raise RuntimeError('Full-set PyTorch accuracy does not reproduce the documented reference')
    print('Export and selected numerical checks passed. Unity CPU/GPU validation remains necessary.')


if __name__ == '__main__':
    main()
