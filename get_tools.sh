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

CONFTEST_DEFAULT_VERSION="0.36.0"
TERRAFORM_DEFAULT_VERSION="1.14.3"
TERRAGRUNT_DEFAULT_VERSION="0.98.0"
TF_SUMMARIZE_DEFAULT_VERSION="0.2.3"
TRUFFLEHOG_DEFAULT_VERSION="3.90.12"

CONFTEST_VERSION="${CONFTEST_VERSION:-${CONFTEST_DEFAULT_VERSION}}"
TERRAFORM_VERSION="${TERRAFORM_VERSION:-${TERRAFORM_DEFAULT_VERSION}}"
TERRAGRUNT_VERSION="${TERRAGRUNT_VERSION:-${TERRAGRUNT_DEFAULT_VERSION}}"
TF_SUMMARIZE_VERSION="${TF_SUMMARIZE_VERSION:-${TF_SUMMARIZE_DEFAULT_VERSION}}"
TRUFFLEHOG_VERSION="${TRUFFLEHOG_VERSION:-${TRUFFLEHOG_DEFAULT_VERSION}}"

# Optional checksums. If omitted for default versions, built-in checksums are
# used. For non-default versions, checksums must be provided by the caller.

CONFTEST_CHECKSUM="${CONFTEST_CHECKSUM:-}"
TERRAFORM_CHECKSUM="${TERRAFORM_CHECKSUM:-}"
TERRAGRUNT_CHECKSUM="${TERRAGRUNT_CHECKSUM:-}"
TF_SUMMARIZE_CHECKSUM="${TF_SUMMARIZE_CHECKSUM:-}"
TRUFFLEHOG_CHECKSUM="${TRUFFLEHOG_CHECKSUM:-}"

if [[ "${ARCH}" == "amd64" ]]; then
  CONFTEST_DEFAULT_CHECKSUM="d98783276c4fd47c779a1ece4c0decba9ee6462687839d25389882a468c362cc"
  TERRAFORM_DEFAULT_CHECKSUM="178b2a602251bb68b94732aceca2cc1023d87597cb83dba92cab31b6689edb4d"
  TERRAGRUNT_DEFAULT_CHECKSUM="68a9e029b438957c4164e505dfade123c67d6c3c3e11880bcadf3f2b33a8d865"
  TF_SUMMARIZE_DEFAULT_CHECKSUM="c3dd0b0361e66914236c40d51960c45756564c351f42505720ea7682e917acca"
  TRUFFLEHOG_DEFAULT_CHECKSUM="318fd1e8af68b54f4465437208582003a5948293ea401c5c67bb55f17e4e2102"
else
  CONFTEST_DEFAULT_CHECKSUM="582df5550c55f31c1b73c173f4126704862bc26380e709aa80fe5539a1cadabd"
  TERRAFORM_DEFAULT_CHECKSUM="fb5b004070e5e438214a74ddca321c22246f799e5cbe1ee9df582528e953f8cc"
  TERRAGRUNT_DEFAULT_CHECKSUM="3568940feeef791cf6302b2fe324de3562580e5a7dfbb260b2a8a9569225cb08"
  TF_SUMMARIZE_DEFAULT_CHECKSUM="b8f0bcdf3831fce65aaea469a8fb631cc647a45566587667fcbd4f41dcef3000"
  TRUFFLEHOG_DEFAULT_CHECKSUM="15078ea4a0b8ac7472a94fcad9d09ef1b2853130a153b74872d96e4c0d660386"
fi

[[ -z "${CONFTEST_CHECKSUM}" && "${CONFTEST_VERSION}" == "${CONFTEST_DEFAULT_VERSION}" ]] && CONFTEST_CHECKSUM="${CONFTEST_DEFAULT_CHECKSUM}"
[[ -z "${TERRAFORM_CHECKSUM}" && "${TERRAFORM_VERSION}" == "${TERRAFORM_DEFAULT_VERSION}" ]] && TERRAFORM_CHECKSUM="${TERRAFORM_DEFAULT_CHECKSUM}"
[[ -z "${TERRAGRUNT_CHECKSUM}" && "${TERRAGRUNT_VERSION}" == "${TERRAGRUNT_DEFAULT_VERSION}" ]] && TERRAGRUNT_CHECKSUM="${TERRAGRUNT_DEFAULT_CHECKSUM}"
[[ -z "${TF_SUMMARIZE_CHECKSUM}" && "${TF_SUMMARIZE_VERSION}" == "${TF_SUMMARIZE_DEFAULT_VERSION}" ]] && TF_SUMMARIZE_CHECKSUM="${TF_SUMMARIZE_DEFAULT_CHECKSUM}"
[[ -z "${TRUFFLEHOG_CHECKSUM}" && "${TRUFFLEHOG_VERSION}" == "${TRUFFLEHOG_DEFAULT_VERSION}" ]] && TRUFFLEHOG_CHECKSUM="${TRUFFLEHOG_DEFAULT_CHECKSUM}"

wget() { command wget --no-verbose "$@"; }

verify_checksum() {
  local tool="$1" asset="$2" checksum="$3"

  if [[ -n "${checksum}" ]]; then
    printf '%s  %s\n' "${checksum}" "${asset}" | sha256sum --check
  else
    echo "::error::Missing pinned checksum for ${tool}"
    echo "::error::Set ${tool}_CHECKSUM when using non-default ${tool}_VERSION"
    exit 1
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
  verify_checksum "CONFTEST" "${asset}" "${CONFTEST_CHECKSUM}"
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
  verify_checksum "TERRAFORM" "${asset}" "${TERRAFORM_CHECKSUM}"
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
  verify_checksum "TERRAGRUNT" "${asset}" "${TERRAGRUNT_CHECKSUM}"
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
  verify_checksum "TF_SUMMARIZE" "${asset}" "${TF_SUMMARIZE_CHECKSUM}"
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
  verify_checksum "TRUFFLEHOG" "${asset}" "${TRUFFLEHOG_CHECKSUM}"
  tar -zxvf "${asset}" trufflehog
  chmod +x trufflehog
  mv trufflehog "${BIN_DIR}"
  rm "${asset}"
  echo "Done downloading trufflehog ${TRUFFLEHOG_VERSION}"
fi