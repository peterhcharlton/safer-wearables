# SAFER Wearables Data Annotation

## Planning

Planning for data annotation is documented in [annotation_planning.md](../planning/annotation_planning.md).

## Annotation Guidelines

### Intermittent ECG quality

We will use the python annotation tool here: [wristmonitorECG_annotator.py](../data_annotation/wristmonitorECG_annotator.py). This tool allows us to annotate periods of ECGs which are of low quality by holding shift, clicking, and dragging to select a region of the ECG. The tool will then save the annotation to a file in the same directory as the ECG.

To setup:
* You will need the dataset - see [here](../../../README.md#safer-wearables-dataset) for details.
* If you don't have one, install a code editor, e.g. VSCode.
* Follow the instructions for creating a virtual environment in the [Quick Start for Dataset Users](../../../README.md#quick-start-for-dataset-users) section of the main README.

To start annotating, run the following command from the repository root, replacing the example path with your dataset:
```bash
python3 src/safer_wearables/data_annotation/wristmonitorECG_annotator.py \
    --base-dir "/path/to/public_dataset/wristmonitorECG"
```

The script defaults to `--mode annotate` and `--subject all`. Annotation mode opens each ECG for annotation and skips records that already have both annotation files. Use `--mode review` to load and edit existing annotations, or `--mode stats` to print annotation statistics without opening plots. Set `--subject` to a subject folder name to process only that subject instead of all subject folders.

Examples, run from the repository root:
```bash
# Review existing annotations for all subjects
python3 src/safer_wearables/data_annotation/wristmonitorECG_annotator.py \
    --base-dir "/path/to/public_dataset/wristmonitorECG" \
    --mode review

# Print statistics for the dataset
python3 src/safer_wearables/data_annotation/wristmonitorECG_annotator.py \
    --base-dir "/path/to/public_dataset/wristmonitorECG" \
    --mode stats

# Annotate one subject (the default mode, shown explicitly)
python3 src/safer_wearables/data_annotation/wristmonitorECG_annotator.py \
    --base-dir "/path/to/public_dataset/wristmonitorECG" \
    --mode annotate \
    --subject sw_002
```

