LOCAL_PATH := $(call my-dir)
include $(CLEAR_VARS)
LOCAL_MODULE := libmmcamera_imx230
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_SRC_FILES := sensor_lib_imx230.c
LOCAL_CFLAGS := -std=gnu11 -Wall -Wextra -Werror -fvisibility=hidden
LOCAL_C_INCLUDES := $(TARGET_KERNEL_SOURCE)/include
talkman_sensor_profile := $(or $(TALKMAN_CAMERA_SENSOR_PROFILE),smia9)
ifeq ($(talkman_sensor_profile),nubia24)
ifeq ($(strip $(TALKMAN_CAMERA_NUBIA_SENSOR_BLOB)),)
$(error nubia24 requires TALKMAN_CAMERA_NUBIA_SENSOR_BLOB pointing to the pinned private reference)
endif
LOCAL_CFLAGS += -DTALKMAN_CAMERA_NUBIA24
talkman_sensor_header := $(call local-generated-sources-dir)/nubia24_registers.generated.h
LOCAL_GENERATED_SOURCES += $(talkman_sensor_header)
LOCAL_C_INCLUDES += $(dir $(talkman_sensor_header))
$(talkman_sensor_header): PRIVATE_BLOB := $(TALKMAN_CAMERA_NUBIA_SENSOR_BLOB)
$(talkman_sensor_header): PRIVATE_GENERATOR := $(LOCAL_PATH)/generate-nubia24.py
$(talkman_sensor_header): $(TALKMAN_CAMERA_NUBIA_SENSOR_BLOB) $(LOCAL_PATH)/generate-nubia24.py \
        $(LOCAL_PATH)/inspect-nubia-registers.py $(LOCAL_PATH)/smia_registers.h
	python3 $(PRIVATE_GENERATOR) "$(PRIVATE_BLOB)" "$@"
else ifeq ($(talkman_sensor_profile),lumia20)
ifeq ($(strip $(TALKMAN_CAMERA_LUMIA20_DCC)),)
$(error lumia20 requires TALKMAN_CAMERA_LUMIA20_DCC pointing to the pinned private 0AEACA05.dcc)
endif
LOCAL_CFLAGS += -DTALKMAN_CAMERA_LUMIA20
talkman_sensor_header := $(call local-generated-sources-dir)/lumia20_registers.generated.h
LOCAL_GENERATED_SOURCES += $(talkman_sensor_header)
LOCAL_C_INCLUDES += $(dir $(talkman_sensor_header))
$(talkman_sensor_header): PRIVATE_DCC := $(TALKMAN_CAMERA_LUMIA20_DCC)
$(talkman_sensor_header): PRIVATE_GENERATOR := $(LOCAL_PATH)/generate-lumia20.py
$(talkman_sensor_header): $(TALKMAN_CAMERA_LUMIA20_DCC) $(LOCAL_PATH)/generate-lumia20.py
	python3 $(PRIVATE_GENERATOR) "$(PRIVATE_DCC)" "$@"
# Opt-in second mode: 2672x1872 2x2-binned at 30 fps (LUMIA20-BINNED.md).
ifeq ($(TALKMAN_CAMERA_LUMIA20_BINNED),true)
LOCAL_CFLAGS += -DTALKMAN_CAMERA_LUMIA20_BINNED
endif
else ifneq ($(talkman_sensor_profile),smia9)
$(error Unsupported TALKMAN_CAMERA_SENSOR_PROFILE=$(talkman_sensor_profile))
endif
ifeq ($(TALKMAN_CAMERA_LUMIA20_BINNED),true)
ifneq ($(talkman_sensor_profile),lumia20)
$(error TALKMAN_CAMERA_LUMIA20_BINNED=true requires TALKMAN_CAMERA_SENSOR_PROFILE=lumia20)
endif
endif
ifeq ($(TALKMAN_CAMERA_AF),true)
# The default name pairs with camera-sensors/rear-tuning (libactuator_talkman);
# TALKMAN_CAMERA_AF_NAME=carrera selects the older camera-sensors/carrera-af.
LOCAL_CFLAGS += -DTALKMAN_CAMERA_AF \
    -DTALKMAN_CAMERA_AF_NAME=\"$(or $(TALKMAN_CAMERA_AF_NAME),talkman)\"
endif
ifeq ($(TALKMAN_CAMERA_FLASH),true)
# Rear flash (camera-sensors/hill-flash); needs a kernel whose qcom,camera@0
# has qcom,led-flash-src, otherwise the daemon sees no flash and ignores it.
LOCAL_CFLAGS += -DTALKMAN_CAMERA_FLASH \
    -DTALKMAN_CAMERA_FLASH_NAME=\"$(or $(TALKMAN_CAMERA_FLASH_NAME),hill)\"
endif
LOCAL_VENDOR_MODULE := true
LOCAL_32_BIT_ONLY := true
include $(BUILD_SHARED_LIBRARY)
