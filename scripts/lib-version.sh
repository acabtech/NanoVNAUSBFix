#!/usr/bin/env bash
#
# Single source of truth for the project release identity. Source this file;
# do not execute it. build.sh and verify.sh derive artifact names from here so
# a version bump propagates everywhere instead of drifting between scripts.
# shellcheck shell=bash

PROJECT_VERSION="1.3.1-omariglol"
# shellcheck disable=SC2034  # consumed by the scripts that source this file
OFFICIAL_ARTIFACT="NanoVNA-H-${PROJECT_VERSION}-USB-PCLK"
# shellcheck disable=SC2034
UNOFFICIAL_ARTIFACT="NanoVNA-H-${PROJECT_VERSION}"
