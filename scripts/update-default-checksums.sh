#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
GET_TOOLS_FILE="${REPO_ROOT}/get_tools.sh"
TEST_SCRIPT_FILE="${REPO_ROOT}/test_script.sh"

sha256_file() {
  local file="$1"

  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "${file}" | awk '{print $1}'
  else
    shasum -a 256 "${file}" | awk '{print $1}'
  fi
}

extract_var() {
  local var_name="$1"

  sed -n "s/^${var_name}=\"\([^\"]*\)\"/\1/p" "${GET_TOOLS_FILE}" | head -n 1
}

extract_default_version() {
  local tool="$1"
  local version=""

  # Preferred format from PR1: TOOL_DEFAULT_VERSION="x.y.z"
  version="$(extract_var "${tool}_DEFAULT_VERSION")"
  if [[ -n "${version}" ]]; then
    printf '%s\n' "${version}"
    return 0
  fi

  # Backward-compatible format: TOOL_VERSION="${TOOL_VERSION:-x.y.z}"
  version="$(sed -n "s/^${tool}_VERSION=\"\\${${tool}_VERSION:-\([^\"]*\)}\"/\1/p" "${GET_TOOLS_FILE}" | head -n 1)"
  if [[ -n "${version}" ]]; then
    printf '%s\n' "${version}"
    return 0
  fi

  echo "Could not determine default version for ${tool} from ${GET_TOOLS_FILE}" >&2
  exit 1
}

download_checksum() {
  local url="$1"
  local file_name="$2"
  local target_file="${TMP_DIR}/${file_name}"

  curl -fsSL "${url}" -o "${target_file}"
  sha256_file "${target_file}"
}

CONFTEST_VERSION="$(extract_default_version CONFTEST)"
TERRAFORM_VERSION="$(extract_default_version TERRAFORM)"
TERRAGRUNT_VERSION="$(extract_default_version TERRAGRUNT)"
TF_SUMMARIZE_VERSION="$(extract_default_version TF_SUMMARIZE)"
TRUFFLEHOG_VERSION="$(extract_default_version TRUFFLEHOG)"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

CONFTEST_DEFAULT_CHECKSUM_AMD64="$(download_checksum "https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}/conftest_${CONFTEST_VERSION}_Linux_x86_64.tar.gz" "conftest_${CONFTEST_VERSION}_Linux_x86_64.tar.gz")"
TERRAFORM_DEFAULT_CHECKSUM_AMD64="$(download_checksum "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip" "terraform_${TERRAFORM_VERSION}_linux_amd64.zip")"
TERRAGRUNT_DEFAULT_CHECKSUM_AMD64="$(download_checksum "https://github.com/gruntwork-io/terragrunt/releases/download/v${TERRAGRUNT_VERSION}/terragrunt_linux_amd64" "terragrunt_linux_amd64")"
TF_SUMMARIZE_DEFAULT_CHECKSUM_AMD64="$(download_checksum "https://github.com/dineshba/tf-summarize/releases/download/v${TF_SUMMARIZE_VERSION}/tf-summarize_linux_amd64.zip" "tf-summarize_linux_amd64.zip")"
TRUFFLEHOG_DEFAULT_CHECKSUM_AMD64="$(download_checksum "https://github.com/trufflesecurity/trufflehog/releases/download/v${TRUFFLEHOG_VERSION}/trufflehog_${TRUFFLEHOG_VERSION}_linux_amd64.tar.gz" "trufflehog_${TRUFFLEHOG_VERSION}_linux_amd64.tar.gz")"

CONFTEST_DEFAULT_CHECKSUM_ARM64="$(download_checksum "https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}/conftest_${CONFTEST_VERSION}_Linux_arm64.tar.gz" "conftest_${CONFTEST_VERSION}_Linux_arm64.tar.gz")"
TERRAFORM_DEFAULT_CHECKSUM_ARM64="$(download_checksum "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_arm64.zip" "terraform_${TERRAFORM_VERSION}_linux_arm64.zip")"
TERRAGRUNT_DEFAULT_CHECKSUM_ARM64="$(download_checksum "https://github.com/gruntwork-io/terragrunt/releases/download/v${TERRAGRUNT_VERSION}/terragrunt_linux_arm64" "terragrunt_linux_arm64")"
TF_SUMMARIZE_DEFAULT_CHECKSUM_ARM64="$(download_checksum "https://github.com/dineshba/tf-summarize/releases/download/v${TF_SUMMARIZE_VERSION}/tf-summarize_linux_arm64.zip" "tf-summarize_linux_arm64.zip")"
TRUFFLEHOG_DEFAULT_CHECKSUM_ARM64="$(download_checksum "https://github.com/trufflesecurity/trufflehog/releases/download/v${TRUFFLEHOG_VERSION}/trufflehog_${TRUFFLEHOG_VERSION}_linux_arm64.tar.gz" "trufflehog_${TRUFFLEHOG_VERSION}_linux_arm64.tar.gz")"

awk \
  -v conftest_amd64="${CONFTEST_DEFAULT_CHECKSUM_AMD64}" \
  -v terraform_amd64="${TERRAFORM_DEFAULT_CHECKSUM_AMD64}" \
  -v terragrunt_amd64="${TERRAGRUNT_DEFAULT_CHECKSUM_AMD64}" \
  -v tf_summarize_amd64="${TF_SUMMARIZE_DEFAULT_CHECKSUM_AMD64}" \
  -v trufflehog_amd64="${TRUFFLEHOG_DEFAULT_CHECKSUM_AMD64}" \
  -v conftest_arm64="${CONFTEST_DEFAULT_CHECKSUM_ARM64}" \
  -v terraform_arm64="${TERRAFORM_DEFAULT_CHECKSUM_ARM64}" \
  -v terragrunt_arm64="${TERRAGRUNT_DEFAULT_CHECKSUM_ARM64}" \
  -v tf_summarize_arm64="${TF_SUMMARIZE_DEFAULT_CHECKSUM_ARM64}" \
  -v trufflehog_arm64="${TRUFFLEHOG_DEFAULT_CHECKSUM_ARM64}" '
  {
    if ($0 ~ /if \[\[ "\$\{ARCH\}" == "amd64" \]\]/) {
      arch_block = "amd64"
    } else if ($0 ~ /^else$/ && arch_block == "amd64") {
      arch_block = "arm64"
    } else if ($0 ~ /^fi$/ && arch_block != "") {
      arch_block = ""
    }

    if (arch_block == "amd64") {
      sub(/CONFTEST_DEFAULT_CHECKSUM="[^"]+"/, "CONFTEST_DEFAULT_CHECKSUM=\"" conftest_amd64 "\"")
      sub(/TERRAFORM_DEFAULT_CHECKSUM="[^"]+"/, "TERRAFORM_DEFAULT_CHECKSUM=\"" terraform_amd64 "\"")
      sub(/TERRAGRUNT_DEFAULT_CHECKSUM="[^"]+"/, "TERRAGRUNT_DEFAULT_CHECKSUM=\"" terragrunt_amd64 "\"")
      sub(/TF_SUMMARIZE_DEFAULT_CHECKSUM="[^"]+"/, "TF_SUMMARIZE_DEFAULT_CHECKSUM=\"" tf_summarize_amd64 "\"")
      sub(/TRUFFLEHOG_DEFAULT_CHECKSUM="[^"]+"/, "TRUFFLEHOG_DEFAULT_CHECKSUM=\"" trufflehog_amd64 "\"")
    }

    if (arch_block == "arm64") {
      sub(/CONFTEST_DEFAULT_CHECKSUM="[^"]+"/, "CONFTEST_DEFAULT_CHECKSUM=\"" conftest_arm64 "\"")
      sub(/TERRAFORM_DEFAULT_CHECKSUM="[^"]+"/, "TERRAFORM_DEFAULT_CHECKSUM=\"" terraform_arm64 "\"")
      sub(/TERRAGRUNT_DEFAULT_CHECKSUM="[^"]+"/, "TERRAGRUNT_DEFAULT_CHECKSUM=\"" terragrunt_arm64 "\"")
      sub(/TF_SUMMARIZE_DEFAULT_CHECKSUM="[^"]+"/, "TF_SUMMARIZE_DEFAULT_CHECKSUM=\"" tf_summarize_arm64 "\"")
      sub(/TRUFFLEHOG_DEFAULT_CHECKSUM="[^"]+"/, "TRUFFLEHOG_DEFAULT_CHECKSUM=\"" trufflehog_arm64 "\"")
    }

    print
  }
' "${GET_TOOLS_FILE}" > "${GET_TOOLS_FILE}.tmp"
mv "${GET_TOOLS_FILE}.tmp" "${GET_TOOLS_FILE}"
chmod +x "${GET_TOOLS_FILE}"

awk \
  -v trufflehog_amd64="${TRUFFLEHOG_DEFAULT_CHECKSUM_AMD64}" \
  -v trufflehog_arm64="${TRUFFLEHOG_DEFAULT_CHECKSUM_ARM64}" '
  {
    if ($0 ~ /x86_64\) export TRUFFLEHOG_CHECKSUM=/) {
      sub(/TRUFFLEHOG_CHECKSUM="[^"]+"/, "TRUFFLEHOG_CHECKSUM=\"" trufflehog_amd64 "\"")
    }

    if ($0 ~ /aarch64\|arm64\) export TRUFFLEHOG_CHECKSUM=/) {
      sub(/TRUFFLEHOG_CHECKSUM="[^"]+"/, "TRUFFLEHOG_CHECKSUM=\"" trufflehog_arm64 "\"")
    }

    print
  }
' "${TEST_SCRIPT_FILE}" > "${TEST_SCRIPT_FILE}.tmp"
mv "${TEST_SCRIPT_FILE}.tmp" "${TEST_SCRIPT_FILE}"
chmod +x "${TEST_SCRIPT_FILE}"

echo "Updated default checksums in get_tools.sh and test_script.sh"
