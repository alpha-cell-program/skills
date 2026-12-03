---
name: cellmap-flow
description: "Run deep-learning models over large 3D volumetric datasets (OME-Zarr, N5, local or cloud) with live Neuroglancer preview, or blockwise at scale. Use whenever the task is to segment or run inference on a FIB-SEM, cryo-ET or other large image volume, to preview a model's predictions before committing compute, to compare several models on the same volume, or to run a DaCapo run or a BioImage Model Zoo model on real data. Triggers: cellmap-flow, cellmap_flow, run a model on a volume, segment FIB-SEM, OpenOrganelle, neuroglancer inference, blockwise inference, DaCapo run."
---

# CellMapFlow

Real-time and blockwise inference on large volumes. You point it at a dataset and a
model; it serves predictions that stream into Neuroglancer as you navigate, so you see
what a model does on your data in seconds instead of running a full pass first.

Repository: `janelia-cellmap/cellmap-flow`. Written by the CellMap team at Janelia.
The README still carries an "under construction" banner, so expect APIs to move.

## Install

```bash
pip install cellmap-flow                      # base
pip install cellmap-flow[dacapo]              # + DaCapo runs
pip install cellmap-flow[bioimageio]          # + BioImage Model Zoo models
pip install cellmap-flow[dacapo,bioimageio]   # both
```

TensorFlow models need TF installed separately, and conda is the suggested route
(`conda install tensorflow-gpu==2.16.1`).

## The three ways to supply a model

```bash
cellmap_flow script   -s model_spec.py -d DATA_PATH   # any PyTorch model
cellmap_flow dacapo   -r RUN_NAME -i ITERATION -d DATA_PATH
cellmap_flow bioimage -m MODEL_PATH -d DATA_PATH      # still in development upstream
```

`cellmap_flow list-models` prints the model configurations available in the install.

`DATA_PATH` points at a specific scale level inside a zarr or N5 container, not the
container root. The CellMap convention looks like:

```
/path/to/jrc_mus-cerebellum-1.zarr/recon-1/em/fibsem-uint8/s0
```

`s0` is full resolution; `s1`, `s2` … are downsampled. **Develop against a coarse level
first.** Running a model at `s0` over a whole volume is the expensive thing, and most
mistakes are visible at `s2`.

## The script contract — the part worth learning

`cellmap_flow script` loads a plain Python file and reads module-level names out of it.
This is the general escape hatch: any model you can load in PyTorch, you can serve.

Define these at module level:

| Name | Meaning |
|---|---|
| `model` | the PyTorch model, already loaded, `.eval()`, on the right device |
| `input_size` | voxel shape of the block fed to the model |
| `output_size` | voxel shape the model returns |
| `input_voxel_size` | physical voxel size of the input |
| `output_voxel_size` | physical voxel size of the output |
| `output_channels` | number of output channels |
| `process_chunk` | optional: `(ImageDataInterface, ROI) -> array`, for TensorFlow or custom processing |

Sizes are built with `funlib.geometry.Coordinate`, and the read/write shapes are voxel
counts multiplied by the voxel size:

```python
from funlib.geometry.coordinate import Coordinate
voxel_size  = (8, 8, 8)
read_shape  = Coordinate((178, 178, 178)) * Coordinate(voxel_size)
write_shape = Coordinate((56, 56, 56))  * Coordinate(voxel_size)
```

The gap between read and write shape is the halo the network needs for valid output.
Getting it wrong shows up as tiled seams in the prediction.

Record what each output channel means in a comment. The example ships with
`0:all_mem, 1:organelle, 2:mito, 3:er, 4:nucleus, 5:pm, 6:vs, 7:ld` and that mapping is
not recoverable from the weights.

## Several models at once

```bash
cellmap_flow_multiple \
  --script -s model_spec.py -n script_base \
  --dacapo -r RUN_NAME -i 700000 -n using_dacapo \
  -d DATA_PATH
```

Each `-n` names a layer in the viewer, so you compare models side by side on the same
data. This is the right tool for "which of these models actually works on my volume".

## Blockwise, for a full pass

Interactive serving is for looking. When you want the whole volume written out:

```bash
cellmap_flow_blockwise CONFIG.yaml [--client]
cellmap_flow_blockwise_multiple ...
cellmap_flow_yaml ...
```

`cellmap_flow_blockwise` takes a YAML config as its argument. Write the config from a
working interactive run rather than from scratch.

## Other entry points

| Command | Use |
|---|---|
| `cellmap_flow` | main CLI (script / dacapo / bioimage / run / list-models) |
| `cellmap_flow_server` | the inference server on its own |
| `cellmap_flow_view` | viewer only |
| `cellmap_flow_app` | dashboard |
| `cellmap_flow_yaml` | YAML-driven run |
| `cellmap_flow_blockwise` | full-volume blockwise pass |

There is also a generic form:

```bash
cellmap_flow run -m dacapo -d DATA_PATH -c run_name=myrun -c iteration=100
```

with `-q/--queue` (default `gpu_h100`) and `-P/--project` for the scheduler.

## Plugins

Custom input normalizers, post-processors and model configs can be registered so they
appear as first-class options:

```bash
cellmap_flow register my_plugin.py   # defines InputNormalizer / PostProcessor / ModelConfig subclasses
cellmap_flow list-plugins
cellmap_flow unregister my_plugin
```

Normalization is the most common silent failure. A model trained on `uint8` scaled to
`[0,1]` will produce confident nonsense on `float32` data in a different range, and
nothing errors. Check the normalizer before blaming the model.

## Know before you run it on a non-Janelia cluster

Job submission in this codebase goes through `bsub_utils` and the default queue is
`gpu_h100`, so **it assumes LSF**. On a SLURM system such as Berzelius, or on a single
workstation, the submission path will not work as written. Run the server directly on
the node you are already on, or wrap it in your own `sbatch`. Do not assume `-q` means
anything outside LSF.

## Typical sequence

1. Pick a coarse scale level of the volume.
2. Serve one model with `cellmap_flow script` and open the Neuroglancer link.
3. Navigate to a region you know the answer for. Does it look right?
4. Add competing models with `cellmap_flow_multiple` and compare on the same view.
5. Only then write a blockwise config and run the full pass.

## Related

- OpenOrganelle, the public CellMap data portal: https://openorganelle.janelia.org
- CellMap Segmentation Challenge, for benchmark crops and evaluation code:
  https://github.com/janelia-cellmap/cellmap-segmentation-challenge
- For BioImage Model Zoo models, see the `bioimage-model-zoo` skill.
