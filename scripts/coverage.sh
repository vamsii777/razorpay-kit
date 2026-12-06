#!/bin/sh
# Runs tests with code coverage, prints an llvm-cov report (ignoring .build and Tests),
# exports lcov.info, and writes a per-module Markdown summary to $GITHUB_STEP_SUMMARY when set.
# Usage: scripts/coverage.sh [lcov-output-path]
set -eu
cd "$(dirname "$0")/.."

LCOV_OUT="${1:-lcov.info}"
IGNORE_REGEX='\.build|Tests'

swift test --enable-code-coverage

BIN_PATH=$(swift build --show-bin-path)
PROFDATA="$BIN_PATH/codecov/default.profdata"

if [ ! -f "$PROFDATA" ]; then
  PROFDATA=$(find "$BIN_PATH" .build -name "default.profdata" 2>/dev/null | head -n 1 || true)
fi

if [ -z "$PROFDATA" ] || [ ! -f "$PROFDATA" ]; then
  echo "error: could not find default.profdata under $BIN_PATH or .build" >&2
  exit 1
fi

# Locate test binary (macOS .xctest bundle, Linux .xctest/.swift-testing, or Swift Build *PackageTests*)
TEST_BIN=""
for candidate in "$BIN_PATH"/*.xctest "$BIN_PATH"/*.swift-testing "$BIN_PATH"/*PackageTests*; do
  [ -e "$candidate" ] || continue
  if [ -d "$candidate" ]; then
    name=$(basename "$candidate" .xctest)
    if [ -f "$candidate/Contents/MacOS/$name" ]; then
      TEST_BIN="$candidate/Contents/MacOS/$name"
      break
    fi
  elif [ -f "$candidate" ] && [ -x "$candidate" ]; then
    TEST_BIN="$candidate"
    break
  fi
done

if [ -z "$TEST_BIN" ]; then
  TEST_BIN=$(find "$BIN_PATH" .build -type f \( -name "*.xctest" -o -name "*.swift-testing" -o -name "*PackageTests*" -o -name "*KitTests*" \) ! -name "*.a" ! -name "*.o" ! -name "*.so" ! -name "*.dylib" -perm -111 2>/dev/null | head -n 1 || true)
fi

# Resolve llvm-cov (Linux: llvm-cov in PATH; macOS: xcrun llvm-cov or PATH)
LLVM_COV=""
if command -v llvm-cov >/dev/null 2>&1; then
  LLVM_COV="llvm-cov"
elif command -v xcrun >/dev/null 2>&1; then
  LLVM_COV="xcrun llvm-cov"
fi

if [ -n "$TEST_BIN" ] && [ -f "$TEST_BIN" ] && [ -n "$LLVM_COV" ]; then
  REPORT=$($LLVM_COV report "$TEST_BIN" \
    -instr-profile="$PROFDATA" \
    -ignore-filename-regex="$IGNORE_REGEX")

  printf '%s\n' "$REPORT"

  $LLVM_COV export -format=lcov "$TEST_BIN" \
    -instr-profile="$PROFDATA" \
    -ignore-filename-regex="$IGNORE_REGEX" > "$LCOV_OUT"
else
  CODECOV_JSON=$(swift test --show-codecov-path 2>/dev/null || true)
  if [ -z "$CODECOV_JSON" ] || [ ! -f "$CODECOV_JSON" ]; then
    echo "error: could not find test binary under $BIN_PATH or codecov JSON" >&2
    exit 1
  fi
  python3 - "$CODECOV_JSON" "$LCOV_OUT" <<'PY'
import json, re, sys
with open(sys.argv[1]) as f:
    data = json.load(f)
ignore = re.compile(r'\.build|Tests')
with open(sys.argv[2], 'w') as out:
    for entry in data.get('data', []):
        for file_obj in entry.get('files', []):
            fn = file_obj.get('filename', '')
            if ignore.search(fn):
                continue
            lines = file_obj.get('summary', {}).get('lines', {})
            out.write(f"SF:{fn}\nLF:{lines.get('count', 0)}\nLH:{lines.get('covered', 0)}\nend_of_record\n")
PY
fi

echo "Exported LCOV report to $LCOV_OUT"

# Build per-module Markdown summary from lcov.info
SUMMARY=$(awk '
  /^SF:/ {
    file = substr($0, 4)
    mod = "Other"
    if (match(file, /Sources\/[^\/]+/)) {
      mod = substr(file, RSTART + 8, RLENGTH - 8)
    }
    mods[mod] = 1
  }
  /^LF:/ { lf[mod] += substr($0, 4) + 0; total_lf += substr($0, 4) + 0 }
  /^LH:/ { lh[mod] += substr($0, 4) + 0; total_lh += substr($0, 4) + 0 }
  END {
    print "### Code Coverage by Module"
    print ""
    print "| Module | Lines Hit | Lines Found | Coverage |"
    print "| --- | ---: | ---: | ---: |"
    for (m in mods) {
      pct = (lf[m] > 0) ? (lh[m] * 100.0 / lf[m]) : 0.0
      printf "| `%s` | %d | %d | %.2f%% |\n", m, lh[m] + 0, lf[m] + 0, pct
    }
    total_pct = (total_lf > 0) ? (total_lh * 100.0 / total_lf) : 0.0
    printf "| **Total** | **%d** | **%d** | **%.2f%%** |\n", total_lh + 0, total_lf + 0, total_pct
  }
' "$LCOV_OUT" | awk '
  NR <= 4 { print; next }
  /^\| \*\*Total\*\*/ { total = $0; next }
  { lines[n++] = $0 }
  END {
    # Simple bubble sort for POSIX awk portability
    for (i = 0; i < n; i++) {
      for (j = i + 1; j < n; j++) {
        if (lines[i] > lines[j]) {
          tmp = lines[i]; lines[i] = lines[j]; lines[j] = tmp
        }
      }
      print lines[i]
    }
    if (total != "") print total
  }
')

printf '\n%s\n' "$SUMMARY"

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  printf '%s\n' "$SUMMARY" >> "$GITHUB_STEP_SUMMARY"
fi
