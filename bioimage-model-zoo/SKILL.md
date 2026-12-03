---
name: bioimage-model-zoo
description: "Find, inspect, test and run models from the BioImage Model Zoo (bioimage.io). Use when the task is to search for an existing bioimaging model rather than train one, to check whether a published model actually runs on your data, to compare several zoo models on the same crops, or to interpret a model's RDF descriptor. Triggers: bioimage.io, BioImage Model Zoo, bioimageio, find a segmentation model, pretrained microscopy model, model RDF, affable-shark."
---

# BioImage Model Zoo

A community repository of pretrained models for bioimage analysis. Its value is that
every entry carries a standardised descriptor (the RDF, `rdf.yaml`) giving inputs,
outputs, axes, preprocessing, weight formats and test tensors, so a model can be run
and validated without reading its paper.

Site: https://bioimage.io

## The collection API

The zoo is backed by Hypha. The collection's children are listable:

```
GET https://hypha.aicell.io/bioimage-io/artifacts/bioimage.io/children?pagination=true&limit=100
```

Returns JSON with `items[]`. Each item carries `id`, `type` (`model`, `dataset`,
`application`, `notebook`), `alias` (the human nickname, e.g. `affable-shark`),
`workspace`, `parent_id`, and a `manifest` with `name`, `description`, `authors`,
`cite`, `tags`, `attachments`.

This is the right way to enumerate the zoo programmatically. Pull the whole list once,
cache it as JSON, then filter locally on `tags` and `description` rather than hitting
the API per query.

Models are referenced by nickname (`affable-shark`) or by DOI. Nicknames are stable
and are what the website shows.

## The Python package

```bash
pip install bioimageio.core        # currently 0.11.0
```

`bioimageio.core` is the runtime: load a model from the zoo, validate it, run it.
`bioimageio.spec` underneath it parses and validates the RDF.

The two commands that matter:

```bash
bioimageio test    affable-shark      # does it load and reproduce its own test output?
bioimageio predict affable-shark --inputs my_image.tif --outputs out.tif
```

**Always run `test` first.** It checks the model against the test tensors shipped in
its own RDF. A model that fails its own test will fail on your data too, and this takes
seconds. Zoo entries vary a lot in maintenance quality.

In Python:

```python
from bioimageio.core import load_description, predict
model = load_description("affable-shark")
# inspect model.inputs[0].axes, .preprocessing, model.outputs[0].axes
```

Read `inputs[0].axes` and `preprocessing` before anything else. Axis order (`bczyx` vs
`byxc`) and the preprocessing spec are where silent wrongness lives: a model expecting
zero-mean-unit-variance per channel, fed raw `uint16`, returns a plausible-looking
wrong answer.

## Weight formats

An entry may ship `pytorch_state_dict`, `torchscript`, `onnx`, `tensorflow_saved_model`
or `keras_hdf5`, and not every entry ships every format. `torchscript` and `onnx` are
the portable ones; `pytorch_state_dict` needs the original architecture code, which the
RDF points at and which may or may not still install. If a model refuses to load, check
which weight formats it actually has before debugging further.

## Running zoo models on large volumes

`bioimageio predict` handles single images. For a large 3D volume with tiling,
halo handling and live preview, hand the model to CellMapFlow instead:

```bash
cellmap_flow bioimage -m MODEL -d /path/to.zarr/.../s0
```

See the `cellmap-flow` skill. Note that the `bioimage` path there is marked as still in
development upstream, so test on a small crop before trusting a full pass.

## Benchmarking several zoo models on your own data

The useful pattern, and the one worth automating:

1. Pull the collection list, filter by `tags` and modality to a shortlist.
2. `bioimageio test` each one, drop the failures. Expect to lose some.
3. Assemble a handful of crops from your own data with ground truth, or with a region
   you can judge by eye.
4. Run each surviving model on the same crops with the same preprocessing applied as
   the RDF specifies, not as you assume.
5. Score, and keep the table. Record model nickname, version or DOI, weight format
   used, and date, because zoo entries change.

Step 4 is where comparisons usually go wrong: applying one normalisation across models
that specify different preprocessing makes the comparison measure your normalisation
rather than the models.

## Honest limits

- Coverage is uneven. Nuclei and 2D cell segmentation are well served; specific
  organelles in 3D EM, much less so. If nothing in the zoo fits, that is a real finding,
  not a search failure.
- Many entries are 2D. A 2D model applied slice-by-slice to a volume gives
  discontinuities across z, which may or may not matter for the measurement.
- Training data provenance is in the RDF's `cite` and `training_data` fields when the
  author filled them in. A model trained on a different modality or voxel size than
  yours is the most common reason a well-maintained model still performs badly.
