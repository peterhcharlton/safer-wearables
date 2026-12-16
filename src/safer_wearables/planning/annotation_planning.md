# Planning Dataset Annotation

This document outlines the planning for annotating the SAFER Wearables dataset.

## Overview

The dataset contains data collected using:
- A wristmonitor: intermittent 30-second ECGs, continuous accel, continuous PPG
- A chest-patch: continuous ECG, continuous accel
- A wristband: heart rate
Of these, the wristmonitor data, and in particular, the intermittent ECGs, are the least common data type, and therefore represent probably the most valuable individual contribution of the dataset.

Here are potential annotations that could be made:

| Annotation Type | Time required | Expertise required | Need for time-aligned ECGs | Novelty for dataset paper | Relevance to acceptability paper | Score |
|---|---|---|---|---|---|---|
| Intermittent ECG quality | **Low** (3) | **Low** (3) | **No** (3) | Medium (2) | **High** (3) | 14 |
| Intermittent ECG beats | Medium (2) | Medium (2) | Yes (1) | Medium (2) | Low (1) | 8 |
| Intermittent ECG AF status | Medium (2) | High (1) | Yes (1) | **High** (3) | Low (1) | 8 |
| Continuous PPG quality | High (1) | **Low** (3) | **No** (3) | Low (1) | **High** (3) | 11 |
| Continuous ECG AF status | High (1) | High (1) | **No** (3) | Medium (2) | Low (1) | 8 |

Therefore, I suggest that we tackle annotations in the following order, stopping after each step to assess whether we want to go any further:
1. Intermittent ECG quality
2. Continuous PPG quality

Later, if we are able to time-align ECGs, we could also consider annotating:
3. Intermittent ECG beats
4. Intermittent ECG AF status

## Step 1: Annotate Intermittent ECG Quality

We have a python annotation tool here: [wristmonitorECG_annotator.py](../data_annotation/wristmonitorECG_annotator.py). This tool allows us to annotate periods of ECGs which are of low quality. We need to define what constitutes low quality, e.g.

_Periods in which individual heart beats cannot be confidently discerned._



There are 4,275 intermittent ECGs.
