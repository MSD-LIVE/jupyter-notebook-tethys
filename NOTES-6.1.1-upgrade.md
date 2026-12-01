# tethys notebook on the JupyterHub 6.1.1 base image

Date: 2026-12-01. Branch `emudhra-ca-update-v2`. Base: `msdlive-platform` `jupyter/base-jupyter-notebook`
(see `NOTES-6.1.1-upgrade.md` there and in `jupyter-notebook-rgcam`). Only `Dockerfile` changed; the notebooks, `docker-compose.yml` and the workflow are untouched.

Base image (new): Python 3.13.18, numpy 2.5.4, pandas 3.1, xarray 2026.9, setuptools 84, requests 2.34.2, Ubuntu 26.04.

## What changed in `Dockerfile`

- `ARG BASE_TAG=latest` before `FROM` (same pattern as rgcam; the shared build workflow passes `dev` for dev builds).
- **Removed** the `gcamreader` git clone and the two `sed` lines that relaxed its `requests~=` pin. `gcamreader` now uses `pyproject.toml` (no `setup.py`), so the `sed` failed the build
  (`sed: can't read setup.py`). The tethys `source-disagg` branch now pins `gcamreader==1.4.0` itself, so pip installs it from PyPI together with tethys.
- **Removed** `pip install --force-reinstall "xarray>=2024.5.0"` and `numpy==1.26.4`. They were workarounds for the old base; the base's numpy 2.5 and xarray 2026.9 work with tethys
  (tethys needs `numpy>=1.22`, `xarray>=2022.09`).
- **Added** `pip install --upgrade --no-deps requests urllib3 idna charset-normalizer` after installing tethys. `gcamreader==1.4.0` requires `requests~=2.20.0`, so pip downgrades
  requests to 2.20.1, urllib3 to 1.24.3 and idna to 2.7 (2018 versions). That breaks `conda`, `jupyterlab-server` and `urllib3` itself (`No module named 'urllib3.packages.six.moves'`).
  The old Dockerfile avoided this by cloning gcamreader and relaxing the pin. The build fails if `requests`, `urllib3`, `gcamreader` or `tethys` cannot be imported afterwards.
- tethys itself pins `setuptools<81`, so setuptools ends up at 80.x (this keeps `pkg_resources` available).

## eMudhra

With the last step above, requests is 2.34.2 and urllib3 2.8.0 (from the base's trust store, certifi 2026.10.23). Without it the image would have shipped requests 2.20.1 / urllib3 1.24.3, which are
older than the advisory's expectations and incompatible with the base. `pip check` still reports `gcamreader 1.4.0 has requirement requests~=2.20.0, but you have requests 2.34.2`; this is expected and gcamreader works at runtime (see tests).

## Data path

Nothing to change: both notebooks already read `DATA_DIR` and copy the data to `~/.cache/tethys_data` when it is read-only (BaseX needs to write lock files). `docker-compose.yml` already sets `DATA_DIR=/home/jovyan/data`.
The tethys configs use paths relative to the config file's folder (`data/...`, `output/...`), so on AWS the config files (`config_example.yml`, `config_demeter.yml`, ...) are expected in the same folder as `data/`, i.e. the
root of the S3 data bucket. In this repo the four `config_*.yml` files are **untracked** in the repo root and not in `data/`; to run locally with `DATA_DIR=/home/jovyan/data` they have to be copied into `data/` (or the data folder mounted as a parent).

## Open issues

- [ ] `gcamreader 1.4.0` pins `requests~=2.20.0`. It works with requests 2.34.2 in the tests, but this is a workaround that overrides the declared pin. Ask the gcamreader/tethys authors to relax it
      (gcamreader 1.5.0 exists; its `pyproject.toml` says `requests>=2.31`, but tethys pins `gcamreader==1.4.0`).
- [ ] tethys is installed unpinned from the `source-disagg` branch (`git clone --branch source-disagg`), so builds change when that branch changes.
- [ ] `data/database_GCAM-USA` is empty in the dev data downloaded from S3, so `config_GCAM-USA.yml` (not used by either notebook) was not run.
- [ ] The four `config_*.yml` files in the repo root are untracked and not committed (see Data path); decide whether they belong in git or only in the S3 bucket.
- [ ] Not tested on AWS. Notebooks were run headless locally with the data (plus the config files) mounted read-only at `/data` and `DATA_DIR=/data`, like AWS; the notebook copies it to a writable cache.
