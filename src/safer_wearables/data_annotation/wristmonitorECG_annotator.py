"""Annotate ECG files from a dataset directory.

Run from the repository root, replacing the example path with your dataset:
    python3 src/safer_wearables/data_annotation/wristmonitorECG_annotator.py \
        --base-dir "/path/to/public_dataset/wristmonitorECG"

Optional mode and subject examples:
    python3 src/safer_wearables/data_annotation/wristmonitorECG_annotator.py \
        --base-dir "/path/to/public_dataset/wristmonitorECG" --mode review
    python3 src/safer_wearables/data_annotation/wristmonitorECG_annotator.py \
        --base-dir "/path/to/public_dataset/wristmonitorECG" \
        --mode stats
"""

import argparse
from pathlib import Path
from matplotlib.patches import Patch, Polygon
import matplotlib.pyplot as plt
from matplotlib.transforms import blended_transform_factory
import numpy as np
import pandas as pd
import wfdb

ECG_FILE_PATTERN = "*_filt.hea"  # Pattern matching ECG header files within each subject folder
FILTER_BAND = "40"  # "40" for 0.67 - 40 Hz, "15" for 0.67 - 15 Hz
WINDOW_SEC = 10.0
MODE = "annotate"  # "annotate", "review", or "stats"
SUBJECT = "all"  # "all" or a specific subject subfolder name, e.g. "sw_001"


def span_vertices(start_x: float, end_x: float) -> np.ndarray:
    """Return 4 corner vertices (x in data coords, y in 0..1 axes fraction)."""
    lo, hi = sorted((float(start_x), float(end_x)))
    return np.array(
        [[lo, 0.0], [lo, 1.0], [hi, 1.0], [hi, 0.0]],
        dtype=np.float64,
    )


def snap_to_waveform(
    ax: plt.Axes,
    t: np.ndarray,
    sig: np.ndarray,
    event_x: float,
    event_y: float,
) -> float:
    """Return timestamp t[idx] of the sample nearest to cursor (event_x, event_y) in pixels."""
    x0, x1 = ax.get_xlim()
    margin = (x1 - x0) * 0.1
    mask = (t >= x0 - margin) & (t <= x1 + margin)
    indices = np.flatnonzero(mask)
    if indices.size == 0:
        indices = np.arange(len(t))

    pts_data = np.column_stack((t[indices], sig[indices]))
    pts_disp = ax.transData.transform(pts_data)
    dx = pts_disp[:, 0] - event_x
    dy = pts_disp[:, 1] - event_y
    best_local = int(np.argmin(dx * dx + dy * dy))
    return float(t[indices[best_local]])


def is_shift_held(event) -> bool:
    """Best-effort check across Matplotlib backends for Shift modifier."""
    key = (event.key or "").lower()
    if "shift" in key:
        return True
    modifiers = getattr(event, "modifiers", None) or ()
    return any("shift" in str(m).lower() for m in modifiers)


def load_existing_annotations(
    out_beats: Path,
    out_quality: Path,
    fs: float,
) -> tuple[list[float], list[tuple[float, float]]]:
    """Load saved beat timestamps and low-quality spans if available."""
    beat_times: list[float] = []
    if out_beats.exists():
        beats_df = pd.read_csv(out_beats)
        if "onset_s" in beats_df.columns and not beats_df.empty:
            beat_times = sorted(float(v) for v in beats_df["onset_s"].dropna().tolist())
        elif "sample" in beats_df.columns and not beats_df.empty:
            beat_times = sorted(
                float(s) / fs for s in beats_df["sample"].dropna().tolist()
            )

    low_q_spans: list[tuple[float, float]] = []
    if out_quality.exists():
        qual_df = pd.read_csv(out_quality)
        if not qual_df.empty:
            if "start_s" in qual_df.columns and "end_s" in qual_df.columns:
                for s_val, e_val in zip(qual_df["start_s"], qual_df["end_s"]):
                    if pd.notna(s_val) and pd.notna(e_val):
                        lo, hi = sorted((float(s_val), float(e_val)))
                        if hi > lo:
                            low_q_spans.append((lo, hi))
            elif "start_sample" in qual_df.columns and "end_sample" in qual_df.columns:
                for s_samp, e_samp in zip(
                    qual_df["start_sample"], qual_df["end_sample"]
                ):
                    if pd.notna(s_samp) and pd.notna(e_samp):
                        lo, hi = sorted((float(s_samp) / fs, float(e_samp) / fs))
                        if hi > lo:
                            low_q_spans.append((lo, hi))
            low_q_spans.sort(key=lambda pair: (pair[0], pair[1]))

    return beat_times, low_q_spans


def merged_span_duration_s(spans: list[tuple[float, float]]) -> float:
    """Total union duration (in seconds) of intervals without double-counting overlaps."""
    if not spans:
        return 0.0
    ordered = sorted((min(s, e), max(s, e)) for s, e in spans if max(s, e) > min(s, e))
    if not ordered:
        return 0.0

    total = 0.0
    cur_start, cur_end = ordered[0]
    for nxt_start, nxt_end in ordered[1:]:
        if nxt_start <= cur_end:
            cur_end = max(cur_end, nxt_end)
        else:
            total += cur_end - cur_start
            cur_start, cur_end = nxt_start, nxt_end
    total += cur_end - cur_start
    return float(total)


def annotate_record(
    window_title: str,
    t: np.ndarray,
    sig: np.ndarray,
    fs: float,
    ch_label: str,
    unit: str,
    initial_beats: list[float] | None = None,
    initial_quality: list[tuple[float, float]] | None = None,
) -> tuple[list[float], list[tuple[float, float]], bool]:
    """Open interactive window for one record.

    Saves when the window closes or 'q'/'Esc' is pressed (if any annotations exist).
    Returns (beat_times, low_quality_spans, quit_requested).
    """
    beat_times: list[float] = list(initial_beats) if initial_beats else []
    low_q_spans: list[tuple[float, float]] = (
        list(initial_quality) if initial_quality else []
    )

    drag_mode: str | None = None  # "beat" or "quality" or None
    candidate_beat_t: float | None = None
    q_start_t: float | None = None
    q_curr_t: float | None = None
    quit_requested = False

    fig, ax = plt.subplots(figsize=(18, 6))
    if fig.canvas.manager is not None:
        fig.canvas.manager.set_window_title(window_title)

    span_transform = blended_transform_factory(ax.transData, ax.transAxes)

    ax.plot(t, sig, color="tab:blue", lw=1.0)
    (saved_markers,) = ax.plot([], [], "ro", markersize=5, label="Saved beats")
    (drag_marker,) = ax.plot(
        [],
        [],
        "o",
        color="orange",
        markersize=8,
        markeredgecolor="black",
        label="Dragging beat (snapped)",
    )

    quality_polys: list[Polygon] = []
    preview_poly = Polygon(
        span_vertices(0.0, 0.0),
        closed=True,
        facecolor="crimson",
        alpha=0.18,
        edgecolor="none",
        transform=span_transform,
        visible=False,
    )
    ax.add_patch(preview_poly)

    ax.set_xlim(0.0, min(WINDOW_SEC, float(t[-1])))
    ax.set_xlabel("Time (s)")
    ax.set_ylabel(f"{ch_label} ({unit})")
    ax.set_title(
        "Click-hold-drag-release: beat (snapped) | "
        "Shift+click-drag-release: low quality (exact x) | "
        "Right-click: remove quality/beat | Left/Right: scroll | "
        "Close window: save & next | Q: save & quit"
    )

    legend_handles = [
        plt.Line2D([], [], color="tab:blue", lw=1.0, label="ECG"),
        saved_markers,
        drag_marker,
        Patch(facecolor="crimson", alpha=0.35, label="Low quality"),
    ]
    ax.legend(handles=legend_handles, loc="upper right")

    def redraw() -> None:
        if beat_times:
            bt = np.array(beat_times, dtype=np.float64)
            saved_markers.set_data(bt, np.interp(bt, t, sig))
        else:
            saved_markers.set_data([], [])

        if candidate_beat_t is not None:
            drag_marker.set_data([candidate_beat_t], [np.interp(candidate_beat_t, t, sig)])
        else:
            drag_marker.set_data([], [])

        while len(quality_polys) > len(low_q_spans):
            quality_polys.pop().remove()

        while len(quality_polys) < len(low_q_spans):
            poly = Polygon(
                span_vertices(0.0, 0.0),
                closed=True,
                facecolor="crimson",
                alpha=0.25,
                edgecolor="none",
                transform=span_transform,
            )
            ax.add_patch(poly)
            quality_polys.append(poly)

        for poly, (s_t, e_t) in zip(quality_polys, low_q_spans):
            poly.set_xy(span_vertices(s_t, e_t))

        if drag_mode == "quality" and q_start_t is not None and q_curr_t is not None:
            preview_poly.set_xy(span_vertices(q_start_t, q_curr_t))
            preview_poly.set_visible(True)
        else:
            preview_poly.set_visible(False)

        fig.canvas.draw_idle()

    def on_press(event) -> None:
        nonlocal drag_mode, candidate_beat_t, q_start_t, q_curr_t
        if event.inaxes is not ax or event.x is None or event.y is None:
            return

        if event.button == 1:
            if is_shift_held(event):
                if event.xdata is None:
                    return
                x_exact = float(np.clip(event.xdata, float(t[0]), float(t[-1])))
                drag_mode = "quality"
                q_start_t = x_exact
                q_curr_t = x_exact
            else:
                drag_mode = "beat"
                candidate_beat_t = snap_to_waveform(
                    ax, t, sig, float(event.x), float(event.y)
                )
            redraw()

        elif event.button == 3 and event.xdata is not None:
            x = float(np.clip(event.xdata, float(t[0]), float(t[-1])))
            containing = [
                i for i, (s_t, e_t) in enumerate(low_q_spans) if s_t <= x <= e_t
            ]
            if containing:
                low_q_spans.pop(containing[-1])
                redraw()
            elif beat_times:
                idx = int(np.argmin(np.abs(np.array(beat_times) - x)))
                beat_times.pop(idx)
                redraw()

    def on_motion(event) -> None:
        nonlocal candidate_beat_t, q_curr_t
        if drag_mode is None or event.inaxes is not ax or event.x is None or event.y is None:
            return

        if drag_mode == "beat":
            candidate_beat_t = snap_to_waveform(ax, t, sig, float(event.x), float(event.y))
            redraw()
        elif drag_mode == "quality" and event.xdata is not None:
            q_curr_t = float(np.clip(event.xdata, float(t[0]), float(t[-1])))
            redraw()

    def on_release(event) -> None:
        nonlocal drag_mode, candidate_beat_t, q_start_t, q_curr_t
        if drag_mode is None or event.button != 1:
            return

        mode = drag_mode
        drag_mode = None

        if mode == "beat":
            if event.inaxes is ax and event.x is not None and event.y is not None:
                final_t = snap_to_waveform(ax, t, sig, float(event.x), float(event.y))
            elif candidate_beat_t is not None:
                final_t = candidate_beat_t
            else:
                candidate_beat_t = None
                redraw()
                return

            beat_times.append(final_t)
            beat_times.sort()
            candidate_beat_t = None
            redraw()

        elif mode == "quality":
            if event.inaxes is ax and event.xdata is not None:
                end_x = float(np.clip(event.xdata, float(t[0]), float(t[-1])))
            elif q_curr_t is not None:
                end_x = q_curr_t
            else:
                end_x = q_start_t

            if q_start_t is not None and end_x is not None:
                lo, hi = sorted((q_start_t, end_x))
                if hi > lo:
                    low_q_spans.append((lo, hi))
                    low_q_spans.sort(key=lambda pair: (pair[0], pair[1]))

            q_start_t = None
            q_curr_t = None
            redraw()

    def on_key(event) -> None:
        nonlocal quit_requested
        if event.key in ("q", "escape"):
            quit_requested = True
            plt.close(fig)
            return

        x0, x1 = ax.get_xlim()
        step = (x1 - x0) * 0.8
        if event.key == "right":
            new_x1 = min(float(t[-1]), x1 + step)
            ax.set_xlim(new_x1 - (x1 - x0), new_x1)
            fig.canvas.draw_idle()
        elif event.key == "left":
            new_x0 = max(float(t[0]), x0 - step)
            ax.set_xlim(new_x0, new_x0 + (x1 - x0))
            fig.canvas.draw_idle()

    fig.canvas.mpl_connect("button_press_event", on_press)
    fig.canvas.mpl_connect("motion_notify_event", on_motion)
    fig.canvas.mpl_connect("button_release_event", on_release)
    fig.canvas.mpl_connect("key_press_event", on_key)
    redraw()
    plt.tight_layout()
    plt.show()

    return beat_times, low_q_spans, quit_requested


def get_subject_dirs(root: Path, subject: str) -> list[Path]:
    """Resolve subject folders under root based on SUBJECT setting."""
    if not root.exists():
        raise FileNotFoundError(f"Base directory does not exist: {root}")

    if subject == "all":
        dirs = [
            p
            for p in sorted(root.iterdir())
            if p.is_dir() and not p.name.startswith(".")
        ]
        if not dirs:
            raise FileNotFoundError(f"No subject subfolders found in {root}")
        return dirs

    target = root / subject
    if not target.is_dir():
        raise FileNotFoundError(f"Subject folder not found: {target}")
    return [target]


def print_stats(subject_dirs: list[Path]) -> None:
    """Compute and print annotation statistics without opening any plots."""
    total_ecg_files = 0
    ecgs_with_beats = 0
    beat_counts_per_annotated_ecg: list[tuple[str, int]] = []
    ecgs_with_low_quality = 0
    low_quality_pcts_all_ecgs: list[float] = []

    for subj_dir in subject_dirs:
        hea_files = sorted(subj_dir.glob(ECG_FILE_PATTERN))
        for hea_path in hea_files:
            total_ecg_files += 1
            record_path = hea_path.with_suffix("")
            out_beats = Path(f"{record_path}_beats.csv")
            out_quality = Path(f"{record_path}_quality_low.csv")

            header = wfdb.rdheader(str(record_path))
            fs = float(header.fs)
            n_samples = int(header.sig_len)
            duration_s = (n_samples / fs) if (fs > 0 and n_samples > 0) else 0.0

            beats, low_q_spans = load_existing_annotations(
                out_beats=out_beats,
                out_quality=out_quality,
                fs=fs,
            )

            n_beats = len(beats)
            if n_beats >= 1:
                ecgs_with_beats += 1
                beat_counts_per_annotated_ecg.append(
                    (f"{subj_dir.name}/{hea_path.name}", n_beats)
                )

            if len(low_q_spans) >= 1:
                ecgs_with_low_quality += 1

            if duration_s > 0.0:
                low_q_dur_s = merged_span_duration_s(low_q_spans)
                pct = (low_q_dur_s / duration_s) * 100.0
            else:
                pct = 0.0
            low_quality_pcts_all_ecgs.append(pct)

    counts_only = [cnt for _, cnt in beat_counts_per_annotated_ecg]
    mean_low_q_pct = (
        float(np.mean(low_quality_pcts_all_ecgs))
        if low_quality_pcts_all_ecgs
        else 0.0
    )

    print("=== ECG Annotation Stats ===")
    print(f"Total no of ECG files: {total_ecg_files}")
    print(f"No of ECGs annotated with one or more beats: {ecgs_with_beats}")
    if counts_only:
        print(
            "No of beat annotations per annotated ECG: "
            f"mean={np.mean(counts_only):.2f}, median={np.median(counts_only):.1f}, "
            f"min={np.min(counts_only)}, max={np.max(counts_only)}, total={np.sum(counts_only)}"
        )
        for label, cnt in beat_counts_per_annotated_ecg:
            print(f"  - {label}: {cnt}")
    else:
        print("No of beat annotations per annotated ECG: N/A (0 annotated ECGs)")
    print(
        f"No of ECGs with at least one low-quality annotation: {ecgs_with_low_quality}"
    )
    print(f"Mean percentage of ECG which is low quality: {mean_low_q_pct:.2f}%")


def main() -> None:
    parser = argparse.ArgumentParser(description="Annotate ECG files in a dataset.")
    parser.add_argument(
        "--base-dir",
        type=Path,
        required=True,
        help="Dataset directory containing subject subfolders.",
    )
    parser.add_argument(
        "--mode",
        choices=("annotate", "review", "stats"),
        default=MODE,
        help="Operation to perform (default: %(default)s).",
    )
    parser.add_argument(
        "--subject",
        default=SUBJECT,
        help="Subject subfolder to process, or 'all' (default: %(default)s).",
    )
    args = parser.parse_args()

    subject_dirs = get_subject_dirs(args.base_dir, args.subject)

    if args.mode == "stats":
        print_stats(subject_dirs)
        return

    quit_requested = False

    for subj_dir in subject_dirs:
        hea_files = sorted(subj_dir.glob(ECG_FILE_PATTERN))
        if not hea_files:
            print(
                f"No {ECG_FILE_PATTERN} files found in {subj_dir.name}, skipping."
            )
            continue

        for hea_path in hea_files:
            record_path = hea_path.with_suffix("")
            out_beats = Path(f"{record_path}_beats.csv")
            out_quality = Path(f"{record_path}_quality_low.csv")

            if args.mode == "annotate" and out_beats.exists() and out_quality.exists():
                print(
                    f"Skipping {subj_dir.name}/{hea_path.name} (already annotated)"
                )
                continue

            rec = wfdb.rdrecord(str(record_path))
            ch_idx = next(
                i for i, name in enumerate(rec.sig_name) if FILTER_BAND in name
            )
            fs = float(rec.fs)
            sig = np.asarray(rec.p_signal[:, ch_idx], dtype=np.float64)
            t = np.arange(len(sig)) / fs
            unit = rec.units[ch_idx] or ""

            if args.mode == "review":
                init_beats, init_quality = load_existing_annotations(
                    out_beats=out_beats,
                    out_quality=out_quality,
                    fs=fs,
                )
            else:
                init_beats, init_quality = [], []

            beat_times, low_q_spans, quit_requested = annotate_record(
                window_title=f"{subj_dir.name}/{hea_path.name}",
                t=t,
                sig=sig,
                fs=fs,
                ch_label=rec.sig_name[ch_idx],
                unit=unit,
                initial_beats=init_beats,
                initial_quality=init_quality,
            )

            if beat_times or low_q_spans:
                beats_df = pd.DataFrame({
                    "onset_s": beat_times,
                    "sample": (
                        np.round(np.array(beat_times) * fs).astype(int)
                        if beat_times
                        else []
                    ),
                })
                beats_df.to_csv(out_beats, index=False)

                if low_q_spans:
                    starts = np.array([s for s, _ in low_q_spans], dtype=np.float64)
                    ends = np.array([e for _, e in low_q_spans], dtype=np.float64)
                    qual_df = pd.DataFrame({
                        "start_s": starts,
                        "end_s": ends,
                        "duration_s": ends - starts,
                        "start_sample": np.round(starts * fs).astype(int),
                        "end_sample": np.round(ends * fs).astype(int),
                    })
                else:
                    qual_df = pd.DataFrame(
                        columns=[
                            "start_s",
                            "end_s",
                            "duration_s",
                            "start_sample",
                            "end_sample",
                        ]
                    )
                qual_df.to_csv(out_quality, index=False)

                print(
                    f"[{subj_dir.name}] Saved {len(beats_df)} beats -> {out_beats.name} "
                    f"and {len(qual_df)} low-quality spans -> {out_quality.name}"
                )
            else:
                print(
                    f"[{subj_dir.name}] No annotations for {hea_path.name}; skipping save."
                )

            if quit_requested:
                print("Quit requested. Exiting annotation loop.")
                break

        if quit_requested:
            break


if __name__ == "__main__":
    main()
