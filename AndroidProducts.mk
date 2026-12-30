# SPDX-License-Identifier: Apache-2.0

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/halcyon_fogos.mk \
    $(LOCAL_DIR)/lineage_fogos.mk \
    $(LOCAL_DIR)/custom_fogos.mk

COMMON_LUNCH_CHOICES := \
    halcyon_fogos-cp2a-userdebug \
    lineage_fogos-cp2a-userdebug \
    custom_fogos-cp4a-userdebug
