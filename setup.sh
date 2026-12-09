#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Setup dependencies and compatibility checks for Motorola fogos (SM6375, Linux 6.1 inline).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOP_DIR="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
cd "${TOP_DIR}"

ORG_BASE="https://github.com/fogos-6-1-kernel"
SEDONA_BASE="https://github.com/Motorola-Sedona61"

clone_if_missing() {
    local repo_url=$1
    local branch=$2
    local target_dir=$3

    if [ -d "${target_dir}/.git" ] || [ -f "${target_dir}/.git" ]; then
        echo "[ok] ${target_dir} already exists"
        return 0
    fi

    if [ -d "${target_dir}" ] && [ -n "$(ls -A "${target_dir}" 2>/dev/null || true)" ]; then
        echo "[warn] ${target_dir} exists and is non-empty (skipping clone)"
        return 0
    fi

    echo "[clone] ${target_dir} <- ${repo_url} (${branch:-default})"
    mkdir -p "$(dirname "${target_dir}")"
    if [ -n "${branch}" ]; then
        git clone "${repo_url}" -b "${branch}" "${target_dir}"
    else
        git clone "${repo_url}" "${target_dir}"
    fi
    pull_lfs_if_present "${target_dir}"
}

ensure_override_repo() {
    local repo_url=$1
    local branch=$2
    local target_dir=$3

    if [ -d "${target_dir}" ] && git -C "${target_dir}" remote -v 2>/dev/null | grep -qiE "Motorola-Sedona61|fogos-6-1-kernel"; then
        echo "[ok] ${target_dir} already uses 6.1 source"
        return 0
    fi

    if [ -d "${target_dir}" ]; then
        echo "[replace] Replacing stock ${target_dir} with 6.1 repo..."
        rm -rf "${target_dir}"
    else
        echo "[clone] ${target_dir} <- ${repo_url} (${branch})"
    fi

    mkdir -p "$(dirname "${target_dir}")"
    git clone "${repo_url}" -b "${branch}" "${target_dir}"
}

pull_lfs_if_present() {
    local target_dir=$1
    if command -v git-lfs >/dev/null 2>&1 && [ -f "${target_dir}/.gitattributes" ] && grep -q "filter=lfs" "${target_dir}/.gitattributes"; then
        echo "[lfs] Fetching LFS objects in ${target_dir}"
        git -C "${target_dir}" lfs pull
    fi
}

echo "==> Setting up fogos (SM6375 6.1 inline) from ${TOP_DIR}"

# 1. Core device, common, vendor, hardware, and inline 6.1 kernel repositories
clone_if_missing "${ORG_BASE}/android_device_motorola_fogos.git" "lineage-24.0" "device/motorola/fogos"
clone_if_missing "${ORG_BASE}/android_device_motorola_sm6375-common.git" "lineage-24.0" "device/motorola/sm6375-common"
clone_if_missing "${ORG_BASE}/proprietary_vendor_motorola_fogos.git" "lineage-24.0" "vendor/motorola/fogos"
clone_if_missing "${ORG_BASE}/proprietary_vendor_motorola_sm6375-common.git" "lineage-24.0" "vendor/motorola/sm6375-common"
clone_if_missing "${ORG_BASE}/android_kernel_motorola_sm6375-6.1.git" "lineage-24.0" "kernel/motorola/sm6375-6.1"
clone_if_missing "${ORG_BASE}/android_hardware_motorola.git" "lineage-24.0-6.1" "hardware/motorola"
clone_if_missing "${ORG_BASE}/android_hardware_samsung_slsi_nfc.git" "lineage-24.0-6.1" "hardware/samsung_slsi/nfc"

# 2. Dolby Atmos HAL & FogosParts
clone_if_missing "${ORG_BASE}/hardware_dolby.git" "16" "hardware/dolby"
clone_if_missing "https://github.com/fogos-5-4/android_packages_apps_FogosParts.git" "main" "packages/apps/FogosParts"

# 3. Linux 6.1 QCOM HAL trees (userspace HALs, cannot be inlined in kernel)
clone_if_missing "${SEDONA_BASE}/android_hardware_qcom_audio.git" "lineage-24.0-6.1" "hardware/qcom-caf/fogos-legacy-audio"
clone_if_missing "${SEDONA_BASE}/android_hardware_qcom_display.git" "lineage-24.0-6.1" "hardware/qcom-caf/sm6375-6.1/display"
clone_if_missing "${SEDONA_BASE}/android_hardware_qcom_audio_ar.git" "lineage-24.0-6.1" "hardware/qcom-caf/sm6375-6.1/audio/primary-hal"
clone_if_missing "${SEDONA_BASE}/android_vendor_qcom_opensource_arpal_lx.git" "lineage-24.0-6.1" "hardware/qcom-caf/sm6375-6.1/audio/pal"
clone_if_missing "${SEDONA_BASE}/android_vendor_qcom_opensource_agm.git" "lineage-24.0-6.1" "hardware/qcom-caf/sm6375-6.1/audio/agm"
clone_if_missing "${SEDONA_BASE}/android_vendor_qcom_opensource_audioreach_graphservices.git" "lineage-24.0-6.1" "hardware/qcom-caf/sm6375-6.1/audio/graphservices"
clone_if_missing "${SEDONA_BASE}/android_vendor_qcom_opensource_data_ipa_cfg_mgr.git" "lineage-24.0-6.1" "hardware/qcom-caf/sm6375-6.1/data-ipa-cfg-mgr"
clone_if_missing "${SEDONA_BASE}/android_vendor_qcom_opensource_dataipa.git" "lineage-24.0-6.1" "hardware/qcom-caf/sm6375-6.1/dataipa"

# 4. QCOM 6.1 overrides replacing stock ROM trees when still upstream
ensure_override_repo "${SEDONA_BASE}/android_hardware_qcom_common.git" "lineage-24.0-6.1" "hardware/qcom-caf/common"
ensure_override_repo "${SEDONA_BASE}/android_hardware_qcom_bootctrl.git" "lineage-24.0-6.1" "hardware/qcom-caf/bootctrl"
ensure_override_repo "${SEDONA_BASE}/android_hardware_qcom_thermal.git" "lineage-24.0-6.1" "hardware/qcom-caf/thermal"
ensure_override_repo "${SEDONA_BASE}/android_vendor_qcom_opensource_healthd-ext.git" "lineage-24.0-6.1" "vendor/qcom/opensource/healthd-ext"

# Ensure qcom-caf/common linkfiles exist
mkdir -p hardware/qcom device/qcom/sepolicy_vndr hardware/qcom-caf/sm6375-6.1
[ -e hardware/qcom/Android.mk ] || ln -sfn ../qcom-caf/common/os_pickup_aosp.mk hardware/qcom/Android.mk
[ -e device/qcom/sepolicy_vndr/SEPolicy.mk ] || ln -sfn ../../../hardware/qcom-caf/common/os_pickup_sepolicy_vndr.mk device/qcom/sepolicy_vndr/SEPolicy.mk
[ -e hardware/qcom-caf/sm6375-6.1/Android.bp ] || ln -sfn ../common/os_pickup_qssi.bp hardware/qcom-caf/sm6375-6.1/Android.bp

# 5. ROM compatibility auto-checks
HEALTH_VINTF="vendor/qcom/opensource/healthd-ext/aidl/android.hardware.health-service.qti.xml"
HEALTH_API_DIR="hardware/interfaces/health/aidl/aidl_api/android.hardware.health"
if [ -f "${HEALTH_VINTF}" ] && [ -d "${HEALTH_API_DIR}" ] && [ ! -d "${HEALTH_API_DIR}/5" ] && [ -d "${HEALTH_API_DIR}/4" ]; then
    if grep -q "<version>5</version>" "${HEALTH_VINTF}"; then
        echo "[patch] Downgrading ${HEALTH_VINTF} from health AIDL v5 to v4 (Android 16)"
        sed -i 's|<version>5</version>|<version>4</version>|g' "${HEALTH_VINTF}"
    fi
fi

SEPOLICY_PICKUP="hardware/qcom-caf/common/os_pickup_sepolicy_vndr.mk"
if [ -f "${SEPOLICY_PICKUP}" ] && [ ! -f "device/lineage/sepolicy/qcom/sepolicy.mk" ]; then
    ROM_SEPOLICY="$(find device -maxdepth 4 -path 'device/*/sepolicy/qcom/sepolicy.mk' 2>/dev/null | head -n 1 || true)"
    if [ -n "${ROM_SEPOLICY}" ] && grep -q "device/lineage/sepolicy/qcom/sepolicy.mk" "${SEPOLICY_PICKUP}"; then
        echo "[patch] Updating ${SEPOLICY_PICKUP} sepolicy include -> ${ROM_SEPOLICY}"
        sed -i "s|device/lineage/sepolicy/qcom/sepolicy.mk|${ROM_SEPOLICY}|g" "${SEPOLICY_PICKUP}"
    fi
fi

if [ ! -f "vendor/lineage/config/common_full_phone.mk" ]; then
    echo "[note] Non-Lineage ROM detected (vendor/lineage absent). Ensure a <rom>_fogos.mk target is registered in device/motorola/fogos/AndroidProducts.mk."
fi

echo "==> Setup complete."
