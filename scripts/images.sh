#!/usr/bin/env bash
# Build and test the Linux golden images listed in images.json.
#
#   scripts/images.sh list                      every image as family:version
#   scripts/images.sh matrix                    the same list, as a GitHub Actions matrix
#   scripts/images.sh lifecycle                 fail if any version is out of support
#   scripts/images.sh build <family> <version>
#   scripts/images.sh test  <family> <version>
#   scripts/images.sh scan  <family> <version>
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
config="${root}/images.json"
warn_days=90

usage() {
  sed -n '2,/^set -/{/^set -/d;s/^# \{0,1\}//;p;}' "${BASH_SOURCE[0]}" >&2
  exit 2
}

require_image() {
  [[ $# -eq 2 ]] || usage
  jq -e --arg f "$1" --arg v "$2" '.[$f].versions[$v]' "${config}" >/dev/null || {
    echo "Unknown image $1:$2. Run 'scripts/images.sh list'." >&2
    exit 1
  }
}

lifecycle() {
  local today status=0 name until days
  today="${TODAY:-$(date -u +%F)}"
  while IFS=$'\t' read -r name until; do
    days=$((($(date -u -d "${until}" +%s) - $(date -u -d "${today}" +%s)) / 86400))
    if ((days < 0)); then
      echo "::error::${name} has been out of support since ${until}. Remove it from images.json."
      status=1
    elif ((days <= warn_days)); then
      echo "::warning::${name} goes out of support on ${until}, in ${days} days."
    else
      echo "OK: ${name} is supported until ${until}"
    fi
  done < <(jq -r 'to_entries[] | .key as $f | .value.versions | to_entries[] | "\($f):\(.key)\t\(.value.supportedUntil)"' "${config}")
  return "${status}"
}

build() {
  require_image "$@"
  local family="$1" version="$2" base digest
  base="$(jq -r --arg f "${family}" --arg v "${version}" '.[$f] | "\(.base):\($v)\(.suffix // "")"' "${config}")"
  docker pull --quiet "${base}" >/dev/null
  # Record exactly which base was used, so any image can be traced back to it.
  digest="$(docker image inspect --format '{{index .RepoDigests 0}}' "${base}")"
  echo "Building ${family}-golden:${version} from ${digest}"
  docker build \
    --build-arg "BASE_IMAGE=${digest}" \
    --label "org.opencontainers.image.title=${family} ${version} golden image" \
    --label "org.opencontainers.image.description=Patched ${family} ${version} base that runs as a non-root user" \
    --label "org.opencontainers.image.version=${version}" \
    --label "org.opencontainers.image.vendor=Derek Campbell" \
    --label "org.opencontainers.image.source=https://github.com/DevOpsDerek/golden-docker-images" \
    --label "org.opencontainers.image.revision=$(git -C "${root}" rev-parse HEAD)" \
    --label "org.opencontainers.image.base.name=${base}" \
    --label "org.opencontainers.image.base.digest=${digest#*@}" \
    --tag "${family}-golden:${version}" \
    "${root}/linux/${family}"
}

check() {
  local description="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    echo "OK: ${description}"
  else
    echo "FAIL: ${description}"
    failed=1
  fi
}

# Every check runs the way a hardened workload would: no root, no capabilities,
# and a read-only file system.
in_image() {
  docker run --rm --read-only --cap-drop ALL --security-opt no-new-privileges "${image}" sh -c "$1"
}

test_image() {
  require_image "$@"
  local family="$1" version="$2" failed=0 label
  image="${family}-golden:${version}"
  echo "Testing ${image}"

  check "starts with no root, no capabilities and a read-only file system" in_image true
  # shellcheck disable=SC2016 # expands inside the container
  check "runs as user 10001" in_image 'test "$(id -u)" = 10001'
  case "${family}" in
    debian) check "is Debian ${version}" in_image "grep -qx 'VERSION_CODENAME=${version}' /etc/os-release" ;;
    *) check "is ${family} ${version}" in_image "grep -Eq '^VERSION_ID=\"?${version//./\\.}([.\"]|\$)' /etc/os-release" ;;
  esac
  check "makes a trusted HTTPS request" in_image "curl -fsS --retry 5 --retry-connrefused -o /dev/null https://github.com"
  # shellcheck disable=SC2016 # expands inside the container
  check "has no package cache left" in_image 'for d in /var/cache/apk /var/lib/apt/lists /var/cache/dnf; do test ! -d "$d" || test -z "$(ls -A "$d")" || exit 1; done'
  for label in title description version vendor source revision base.name base.digest; do
    check "has label ${label}" test -n "$(docker image inspect --format "{{index .Config.Labels \"org.opencontainers.image.${label}\"}}" "${image}")"
  done
  return "${failed}"
}

scan() {
  require_image "$@"
  trivy image --exit-code 1 --severity CRITICAL,HIGH --ignore-unfixed "$1-golden:$2"
}

command="${1:-}"
[[ -n "${command}" ]] || usage
shift
case "${command}" in
  list) jq -r 'to_entries[] | .key as $f | .value.versions | keys_unsorted[] | "\($f):\(.)"' "${config}" ;;
  matrix) jq -c '{include: [to_entries[] | .key as $f | .value.versions | keys_unsorted[] | {family: $f, version: .}]}' "${config}" ;;
  lifecycle) lifecycle ;;
  build) build "$@" ;;
  test) test_image "$@" ;;
  scan) scan "$@" ;;
  *) usage ;;
esac
