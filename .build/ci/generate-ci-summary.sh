#!/bin/sh -e
# Licensed to the Apache Software Foundation (ASF) under one
# or more contributor license agreements.  See the NOTICE file
# distributed with this work for additional information
# regarding copyright ownership.  The ASF licenses this file
# to you under the Apache License, Version 2.0 (the
# "License"); you may not use this file except in compliance
# with the License.  You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

#
# Creates ci_summary.html
# This expects a folder hierarchy that separates test types/targets.
#  For example:
#    build/test/output/test
#    build/test/output/jvm-dtest
#    build/test/output/dtest
#
# The ci_summary.html file, along with the results_details.tar.xz,
#  are the sharable artefacts used to satisfy pre-commit CI from a private CI.
#

# variables, with defaults
[ "x${CASSANDRA_DIR}" != "x" ] || CASSANDRA_DIR="$(readlink -f "$(dirname -- "$0")/../..")"
[ "x${DIST_DIR}" != "x" ] || DIST_DIR="${CASSANDRA_DIR}/build"

# pre-conditions
command -v ant >/dev/null 2>&1 || { echo >&2 "ant needs to be installed"; exit 1; }
[ -d "${CASSANDRA_DIR}" ] || { echo >&2 "Directory ${CASSANDRA_DIR} must exist"; exit 1; }
[ -f "${CASSANDRA_DIR}/build.xml" ] || { echo >&2 "${CASSANDRA_DIR}/build.xml must exist"; exit 1; }
[ -d "${DIST_DIR}" ] || { mkdir -p "${DIST_DIR}" ; }

value_or_fallback()
{
    value="$1"
    fallback="$2"

    if [ -n "${value}" ]; then
        printf '%s' "${value}"
    else
        printf '%s' "${fallback}"
    fi
}

sha="$(git -C "${CASSANDRA_DIR}" rev-parse HEAD 2>/dev/null || true)"
[ -n "${sha}" ] || sha="git revision unavailable"

repo="$(git -C "${CASSANDRA_DIR}" remote get-url origin 2>/dev/null || true)"
[ -n "${repo}" ] || repo="origin remote not configured"

branch="$(git -C "${CASSANDRA_DIR}" symbolic-ref --quiet --short HEAD 2>/dev/null || true)"
[ -n "${branch}" ] || branch="$(git -C "${CASSANDRA_DIR}" branch --show-current 2>/dev/null || true)"
[ -n "${branch}" ] || branch="$(git -C "${CASSANDRA_DIR}" rev-parse --short HEAD 2>/dev/null || true)"
[ -n "${branch}" ] || branch="branch unavailable"

build_tag="$(value_or_fallback "${BUILD_TAG}" "local build")"
repository="$(value_or_fallback "${REPOSITORY}" "not provided")"
branch_parameter="$(value_or_fallback "${BRANCH}" "not provided")"
profile="$(value_or_fallback "${PROFILE}" "not provided")"
profile_custom_regexp="$(value_or_fallback "${PROFILE_CUSTOM_REGEXP}" "not provided")"
architecture="$(value_or_fallback "${ARCHITECTURE}" "not provided")"
jdk="$(value_or_fallback "${JDK}" "not provided")"
dtest_repository="$(value_or_fallback "${DTEST_REPOSITORY}" "not provided")"
dtest_branch="$(value_or_fallback "${DTEST_BRANCH}" "not provided")"

build_date="$(date 2>/dev/null || true)"
[ -n "${build_date}" ] || build_date="date unavailable"

parser_input="${DIST_DIR}/test/output"
xml_probe=""
if [ -d "${parser_input}" ]; then
    xml_probe="$(find "${parser_input}" -type f -name '*.xml' -print -quit 2>/dev/null || true)"
fi

parser_note="JUnit XML results are appended below when available."
if [ -z "${xml_probe}" ]; then
    parser_note="No JUnit XML files were found under ${parser_input}; test summary details were not appended."
fi

# generate CI summary file
cd "${DIST_DIR}/"

cat >"${DIST_DIR}/ci_summary.html" <<EOL
<html>
<head></head>
<body>
<h1>CI Summary ${build_tag}</h1>
<h2>Build State</h2>
<ul>
  <li>sha: ${sha}</li>
  <li>repo: ${repo}</li>
  <li>branch: ${branch}</li>
  <li>date: ${build_date}</li>
</ul>
<h2>Build Parameters</h2>
<ul>
  <li>repository: ${repository}</li>
  <li>branch: ${branch_parameter}</li>
  <li>profile: ${profile}</li>
  <li>profile_custom_regexp: ${profile_custom_regexp}</li>
  <li>architecture: ${architecture}</li>
  <li>jdk: ${jdk}</li>
  <li>dtest_repository: ${dtest_repository}</li>
  <li>dtest_branch: ${dtest_branch}</li>
</ul>
<h2>Test Results</h2>
<p>${parser_note}</p>
</body>
</html>
EOL

if [ -n "${xml_probe}" ]; then
    "${CASSANDRA_DIR}/.build/ci/ci_parser.py" --mute --input "${parser_input}" --output "${DIST_DIR}/ci_summary.html"
fi

exit 0
