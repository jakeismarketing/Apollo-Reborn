#!/bin/sh
set -eu

# Build the sidebar picks store as a macOS Foundation executable and run it.
# It is compiled from a copy beside the stubs, so its quoted imports of
# ApolloCommon.h and ApolloAccountCredentials.h find those first.
test_repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_build_dir=$(mktemp -d "${TMPDIR:-/tmp}/apollo-duo-rail-store.XXXXXX")
trap 'rm -rf -- "$test_build_dir"' EXIT HUP INT TERM

cp -R "$test_repo_root/tests/stubs/duo_feed_rail_store/." "$test_build_dir/"
cp "$test_repo_root/src/ApolloDuoFeedRailMultiStore.m" "$test_build_dir/"

xcrun --sdk macosx clang -fobjc-arc -fblocks -Wall -Wextra -Werror \
    -Wno-unused-const-variable -framework Foundation \
    -I "$test_build_dir" -I "$test_repo_root/src" \
    "$test_build_dir/ApolloDuoFeedRailMultiStore.m" \
    "$test_repo_root/tests/duo_feed_rail_store_tests.m" \
    -o "$test_build_dir/duo_feed_rail_store_tests"

"$test_build_dir/duo_feed_rail_store_tests"
