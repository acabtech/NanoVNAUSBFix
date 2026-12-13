#!/usr/bin/env bash
#
# Single source of truth for the pinned upstream release. Source this file; do
# not execute it. build.sh and fetch-upstream.sh both read the pin from here so
# a bump cannot update one script and leave the other on a stale tree.
# shellcheck shell=bash
# The consumers source this file; the assignments look unused to shellcheck.
# shellcheck disable=SC2034

UPSTREAM_VERSION="1.2.50"
UPSTREAM_TAG="1.2.50"
UPSTREAM_COMMIT="816495ebc8ca022149787ec2f9e058d6ce3bcb3b"
UPSTREAM_URL="https://github.com/hugen79/NanoVNA-H/archive/refs/tags/${UPSTREAM_TAG}.tar.gz"
UPSTREAM_SHA256="3db755b50c84e9c426957882ea9c0c5506febc1310c179a680a1fef9918389ee"
