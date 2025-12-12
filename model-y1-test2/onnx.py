import mxnet as mx
from mxnet.contrib import onnx as onnx_mxnet

# Paths to your downloaded model
symbol_file = 'mobilefacenet-symbol.json'
params_file = 'mobilefacenet-0000.params'
onnx_file = 'mobilefacenet.onnx'

# Define input shape (batch, channels, height, width)
input_shape = (1, 3, 112, 112)

# Convert to ONNX
onnx_mxnet.export_model(symbol_file, params_file, [input_shape], np.float32, onnx_file)
print(f"ONNX model saved to {onnx_file}")

