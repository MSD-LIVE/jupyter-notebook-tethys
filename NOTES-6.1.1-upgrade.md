# tethys notebook on the JupyterHub 6.1.1 base image

Base image (new): Python 3.13.18, numpy 2.5.4, pandas 3.1, xarray 2026.9, setuptools 84, requests 2.34.2, Ubuntu 26.04.

## Open issues

- [ ] **IMPORTANT** `gcamreader 1.4.0` pins `requests~=2.20.0`. It works with requests 2.34.2 in the tests, but this is a workaround that overrides the declared pin.  requests 2.20.1 / urllib3 1.24.3 would not the minimum version required to comply with security advisory expectation.
      (gcamreader 1.5.0 exists; its `pyproject.toml` says `requests>=2.31`, but tethys pins `gcamreader==1.4.0`). See changes done in Dockerfile as a workaround.
- [ ] tethys is installed unpinned from the `source-disagg` branch (`git clone --branch source-disagg`), so builds change when that branch changes.
- [ ] consider replacing use of 'pkg_resources' with 'importlib.metadata' so that setuptools can be upgraded to newer version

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

## eMudhra security advisory fix

With the last step above, requests is 2.34.2 and urllib3 2.8.0 (from the base's trust store, certifi 2026.10.23). Without it the image would have shipped requests 2.20.1 / urllib3 1.24.3, which are
older than the advisory's expectations and incompatible with the base. `pip check` still reports `gcamreader 1.4.0 has requirement requests~=2.20.0, but you have requests 2.34.2`; this is expected and gcamreader works at runtime.
