#!/usr/bin/env bash
# Dr. Nam H. Le. drnamlabs.com, bunnyquant.com
# Download the Home Credit Default Risk data from Kaggle (not redistributed here).
# Needs: pip install kaggle, an API token in ~/.kaggle/kaggle.json, and the competition rules accepted at
# https://www.kaggle.com/competitions/home-credit-default-risk/rules
set -euo pipefail
mkdir -p data/raw
kaggle competitions download -c home-credit-default-risk -p data/raw
unzip -o -q data/raw/home-credit-default-risk.zip -d data/raw && rm data/raw/home-credit-default-risk.zip
ls -lh data/raw
