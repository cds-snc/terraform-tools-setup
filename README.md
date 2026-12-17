# Terraform tools Setup GitHub Action

This repository contains a GitHub action that sets up all the tooling required for running Terraform in CDS CI/CD flows.

It currently downloads the following tool versions by default:

|Tool|Version|Input|Checksum input|
|---|---|---|---|
|[conftest](https://github.com/open-policy-agent/conftest)|0.36.0|conftest_version|conftest_checksum|
|[terraform](https://github.com/hashicorp/terraform)|1.14.3|terraform_version|terraform_checksum|
|[terragrunt](https://github.com/gruntwork-io/terragrunt)|0.98.0|terragrunt_version|terragrunt_checksum|
|[TF Summarize](https://github.com/dineshba/tf-summarize)|0.2.3|tf_summarize_version|tf_summarize_checksum|
|[TruffleHog](https://github.com/trufflesecurity/trufflehog)|3.90.12|trufflehog_version|trufflehog_checksum|

For these default versions, checksums are embedded in `get_tools.sh` and validated locally.

## Using the action

The action automatically selects Linux binaries for x86-64 (AMD64) or ARM64 runners.

To use the action you can invoke it in the following way:

```yaml
on: [push]

jobs:
  my_ci_flow:
    runs-on: ubuntu-latest
    steps:
      - name: Setup Terraform tools
        uses: cds-snc/terraform-tools-setup@v1
```

To skip installing a given tool, pass a version of `NONE`:

```yaml
      - name: Setup Terraform tools
        uses: cds-snc/terraform-tools-setup@v1
        with:
          trufflehog_version: NONE
```

When overriding a tool version, you must also provide the checksum for the selected release asset. This avoids trusting a checksum file fetched from the same origin at runtime. The example below uses AMD64 checksums.

```yaml
      - name: Setup Terraform tools
        uses: cds-snc/terraform-tools-setup@v1
        with:
          conftest_version: 0.36.0
          conftest_checksum: d98783276c4fd47c779a1ece4c0decba9ee6462687839d25389882a468c362cc
          terraform_version: 1.14.3
          terraform_checksum: 178b2a602251bb68b94732aceca2cc1023d87597cb83dba92cab31b6689edb4d
          tf_summarize_version: 0.2.3
          tf_summarize_checksum: c3dd0b0361e66914236c40d51960c45756564c351f42505720ea7682e917acca
          terragrunt_version: NONE
          trufflehog_version: NONE
```

For backward compatibility, environment variables (for example `CONFTEST_VERSION` and `CONFTEST_CHECKSUM`) are still honored.

## Updating versions and testing

To test the script on Linux, run `./test_script.sh`. CI runs it on both AMD64 and ARM64.

If you would like to update the default versions, you need to update the following lines in both `get_tools.sh` and `test_script.sh`

```sh
export CONFTEST_VERSION="0.36.0"
export TERRAFORM_VERSION="1.14.3"
export TERRAGRUNT_VERSION="0.98.0"
export TF_SUMMARIZE_VERSION="0.2.3"
export TRUFFLEHOG_VERSION="3.90.12"
```