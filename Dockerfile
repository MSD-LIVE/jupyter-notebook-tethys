# BASE_TAG: 'latest' for main builds, 'dev' for dev builds (passed by the shared build workflow)
ARG BASE_TAG=latest
FROM ghcr.io/msd-live/jupyter/datascience-notebook:${BASE_TAG} as builder

FROM builder AS tethys
# tethys (source-disagg branch) installs its own dependencies, including gcamreader==1.4.0 from PyPI. The old Dockerfile cloned
# gcamreader and relaxed its requests pin, and pinned numpy==1.26.4 / xarray, all workarounds for the previous base image.
RUN git clone --branch source-disagg https://github.com/JGCRI/tethys.git /usr/local/tethys
RUN pip3 install -e /usr/local/tethys
# gcamreader 1.4.0 (pinned by tethys) requires requests~=2.20.1, so pip downgrades requests/urllib3/idna to 2018 versions, which breaks
# conda, jupyterlab-server and urllib3 itself ("No module named urllib3.packages.six.moves"). Put current versions back; gcamreader works with them.
RUN pip3 install --upgrade --no-deps requests urllib3 idna charset-normalizer && python -c "import requests, urllib3, gcamreader, tethys"
RUN apt-get -y update && apt-get install -y openjdk-11-jdk-headless openjdk-11-jre-headless
COPY notebooks /home/jovyan/notebooks
