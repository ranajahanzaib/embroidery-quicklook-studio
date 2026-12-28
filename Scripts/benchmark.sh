#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
HOOP_BENCHMARK=1 swift test "$@" -c release --package-path Packages/EmbroideryCore --filter decoderBenchmark
