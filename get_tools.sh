#!/usr/bin/env bash
set -eo pipefail # Exit with nonzero exit code if anything fails

BIN_DIR="${BIN_DIR:-/usr/local/bin}"
RUNNER_TEMP="${RUNNER_TEMP:-/tmp}"

RUNNER_MACHINE="$(uname -m)"
case "${RUNNER_MACHINE}" in
  x86_64)
    ARCH=amd64
    CONFTEST_ARCH=x86_64
    ;;
  aarch64|arm64)
    ARCH=arm64
    CONFTEST_ARCH=arm64
    ;;
  *)
    echo "Unsupported runner architecture: ${RUNNER_MACHINE}" >&2
    exit 1
    ;;
esac

# Set versions

CONFTEST_VERSION="${CONFTEST_VERSION:-0.36.0}"
TERRAFORM_VERSION="${TERRAFORM_VERSION:-1.14.3}"
TERRAGRUNT_VERSION="${TERRAGRUNT_VERSION:-0.98.0}"
TF_SUMMARIZE_VERSION="${TF_SUMMARIZE_VERSION:-0.2.3}"
TRUFFLEHOG_VERSION="${TRUFFLEHOG_VERSION:-3.90.12}"

# Optional checksums — if set, used directly to validate the downloaded file
# instead of fetching and parsing the published checksum file.

CONFTEST_CHECKSUM="${CONFTEST_CHECKSUM:-}"
TERRAFORM_CHECKSUM="${TERRAFORM_CHECKSUM:-}"
TERRAGRUNT_CHECKSUM="${TERRAGRUNT_CHECKSUM:-}"
TF_SUMMARIZE_CHECKSUM="${TF_SUMMARIZE_CHECKSUM:-}"
TRUFFLEHOG_CHECKSUM="${TRUFFLEHOG_CHECKSUM:-}"

wget() { command wget --no-verbose "$@"; }

verify_checksum() {
  local asset="$1" checksum="$2" manifest_url="$3"
  local manifest="${manifest_url##*/}"

  if [[ -n "${checksum}" ]]; then
    printf '%s  %s\n' "${checksum}" "${asset}" | sha256sum --check
  else
    wget "${manifest_url}"
    awk -v asset="${asset}" '$2 == asset || $2 == "*" asset' "${manifest}" | sha256sum --check
    rm "${manifest}"
  fi
}

cd "${RUNNER_TEMP}"

# Get conftest

if [[ "${CONFTEST_VERSION}" == "NONE" ]]; then
  echo "Skipping conftest (version set to NONE)"
else
  echo "Getting conftest ${CONFTEST_VERSION} ..."
  asset="conftest_${CONFTEST_VERSION}_Linux_${CONFTEST_ARCH}.tar.gz"
  release_url="https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}"
  wget "${release_url}/${asset}"
  verify_checksum "${asset}" "${CONFTEST_CHECKSUM}" "${release_url}/checksums.txt"
  tar -zxvf "${asset}" conftest
  chmod +x conftest
  mv conftest "${BIN_DIR}"
  rm "${asset}"
  echo "Done downloading conftest ${CONFTEST_VERSION}"
fi

# Get terraform

if [[ "${TERRAFORM_VERSION}" == "NONE" ]]; then
  echo "Skipping terraform (version set to NONE)"
else
  echo "Getting terraform ${TERRAFORM_VERSION} ..."
  asset="terraform_${TERRAFORM_VERSION}_linux_${ARCH}.zip"
  release_url="https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}"
  wget "${release_url}/${asset}"
  verify_checksum "${asset}" "${TERRAFORM_CHECKSUM}" "${release_url}/terraform_${TERRAFORM_VERSION}_SHA256SUMS"
  unzip "${asset}" terraform
  chmod +x terraform
  mv terraform "${BIN_DIR}"
  rm "${asset}"
  echo "Done downloading terraform ${TERRAFORM_VERSION}"
fi

# Get terragrunt

if [[ "${TERRAGRUNT_VERSION}" == "NONE" ]]; then
  echo "Skipping terragrunt (version set to NONE)"
else
  echo "Getting terragrunt ${TERRAGRUNT_VERSION} ..."
  asset="terragrunt_linux_${ARCH}"
  release_url="https://github.com/gruntwork-io/terragrunt/releases/download/v${TERRAGRUNT_VERSION}"
  wget "${release_url}/${asset}"
  verify_checksum "${asset}" "${TERRAGRUNT_CHECKSUM}" "${release_url}/SHA256SUMS"
  mv "${asset}" terragrunt
  chmod +x terragrunt
  mv terragrunt "${BIN_DIR}"
  echo "Done downloading terragrunt ${TERRAGRUNT_VERSION}"
fi

# Get tf-summarize

if [[ "${TF_SUMMARIZE_VERSION}" == "NONE" ]]; then
  echo "Skipping tf-summarize (version set to NONE)"
else
  echo "Getting tf-summarize ${TF_SUMMARIZE_VERSION} ..."
  asset="tf-summarize_linux_${ARCH}.zip"
  release_url="https://github.com/dineshba/tf-summarize/releases/download/v${TF_SUMMARIZE_VERSION}"
  wget "${release_url}/${asset}"
  verify_checksum "${asset}" "${TF_SUMMARIZE_CHECKSUM}" "${release_url}/tf-summarize_SHA256SUMS"
  unzip "${asset}" tf-summarize
  chmod +x tf-summarize
  mv tf-summarize "${BIN_DIR}"
  rm "${asset}"
  echo "Done downloading tf-summarize ${TF_SUMMARIZE_VERSION}"
fi

# Get trufflehog

if [[ "${TRUFFLEHOG_VERSION}" == "NONE" ]]; then
  echo "Skipping trufflehog (version set to NONE)"
else
  echo "Getting trufflehog ${TRUFFLEHOG_VERSION} ..."
  asset="trufflehog_${TRUFFLEHOG_VERSION}_linux_${ARCH}.tar.gz"
  release_url="https://github.com/trufflesecurity/trufflehog/releases/download/v${TRUFFLEHOG_VERSION}"
  wget "${release_url}/${asset}"
  verify_checksum "${asset}" "${TRUFFLEHOG_CHECKSUM}" "${release_url}/trufflehog_${TRUFFLEHOG_VERSION}_checksums.txt"
  tar -zxvf "${asset}" trufflehog
  chmod +x trufflehog
  mv trufflehog "${BIN_DIR}"
  rm "${asset}"
  echo "Done downloading trufflehog ${TRUFFLEHOG_VERSION}"
fi
