---
name: huggingface
description: "Search, download and run models and datasets from the Hugging Face Hub, and manage the local cache and authentication. Use when the task needs a pretrained vision or foundation model (SAM, DINOv2, vision transformers, timm backbones), a public dataset, or when a download is failing on gating, cache or disk. Triggers: Hugging Face, huggingface, HF Hub, hf_hub_download, snapshot_download, transformers, from_pretrained, SAM, DINOv2, timm."
---

# Hugging Face Hub

The general-purpose model and dataset hub. Relevant to bioimaging mainly for
foundation models and backbones, not for ready-made organelle segmenters, which live at
bioimage.io instead (see the `bioimage-model-zoo` skill).

```bash
pip install huggingface_hub          # hub access only
pip install transformers timm        # loading models
pip install datasets                 # datasets
```

## Searching

```python
from huggingface_hub import HfApi
api = HfApi()
for m in api.list_models(search="segment anything", limit=20):
    print(m.id, m.downloads, m.tags)
api.list_datasets(search="cell microscopy", limit=20)
```

Sort by downloads and read the model card before committing. The hub has no quality
gate, so download count and whether the card documents training data are the available
signals.

## Downloading

```python
from huggingface_hub import hf_hub_download, snapshot_download
f    = hf_hub_download("facebook/sam-vit-base", "config.json")
repo = snapshot_download("facebook/dinov2-base")          # whole repo
snapshot_download("some/repo", allow_patterns=["*.safetensors", "*.json"])
```

```bash
hf download facebook/sam-vit-base
hf download some/dataset --repo-type dataset
```

Use `allow_patterns` by default. Repos routinely carry several copies of the same
weights in different formats, and a careless `snapshot_download` pulls all of them.

## Cache and disk

Everything lands in `~/.cache/huggingface` unless redirected:

```bash
export HF_HOME=/proj/alphacell/users/.../hf          # move the whole lot
export HF_HUB_CACHE=/scratch/hf-hub                  # just the model cache
export HF_HUB_OFFLINE=1                              # fail instead of fetching
```

**On a cluster, set `HF_HOME` to project storage before the first download.** Home
quotas are small and a few vision models fill them. `hf cache scan` shows what is there,
`hf cache delete` removes revisions.

`HF_HUB_OFFLINE=1` on compute nodes with no outbound network turns a silent hang into an
immediate error, which is what you want.

## Authentication

```bash
hf auth login            # stores a token at ~/.cache/huggingface/token
```

Needed for gated repos, private repos, and to avoid anonymous rate limits. A gated repo
also needs its terms accepted once in the browser under your own account; a token alone
does not open it. Pass tokens via the stored login or an environment variable, never
written into a script that will be committed.

## Loading

```python
from transformers import AutoModel, AutoImageProcessor
proc  = AutoImageProcessor.from_pretrained("facebook/dinov2-base")
model = AutoModel.from_pretrained("facebook/dinov2-base")

import timm
m = timm.create_model("convnext_tiny.fb_in22k", pretrained=True, num_classes=0)
```

`from_pretrained` downloads on first call and reads the cache after, so the same line
behaves differently on a login node and a compute node. Warm the cache deliberately
before submitting a job.

## What is actually useful here

- **SAM / SAM 2** (`facebook/sam-*`): promptable segmentation. Good for interactive
  annotation and for bootstrapping training labels. Not an organelle classifier: it
  gives you boundaries, not identities.
- **DINOv2** (`facebook/dinov2-*`): self-supervised features. Useful as an embedding for
  clustering or retrieval over image patches, which is a reasonable way to find
  "regions that look like this one" across a large dataset without any labels.
- **timm backbones**: encoders for your own segmentation heads. Pretraining is on
  natural images, so expect to fine-tune.
- **Cellpose and similar**, where mirrored to the hub, though the authors' own
  distribution channels are usually more current.

Nothing here is trained on EM or cryo-ET. Treat these as feature extractors and
annotation aids, not as drop-in replacements for a domain model.

## Datasets

```python
from datasets import load_dataset
ds = load_dataset("some/dataset", split="train", streaming=True)
```

Use `streaming=True` for anything large, so nothing is materialised to disk. The
`datasets` library is built around tabular and natural-image data, so large volumetric
imaging is usually better handled as zarr outside it.

## Common failures

| Symptom | Cause | Fix |
|---|---|---|
| 401 or 403 on download | gated or private repo | `hf auth login`, and accept the terms on the repo page |
| Disk fills up | default cache in `$HOME` | set `HF_HOME` to project storage |
| Hangs on a compute node | no outbound network | pre-download on a login node, set `HF_HUB_OFFLINE=1` |
| Downloads far more than expected | multiple weight formats in repo | `allow_patterns=["*.safetensors", "*.json"]` |
| Works locally, fails in a job | cache not shared between the two | point both at the same `HF_HOME` |
