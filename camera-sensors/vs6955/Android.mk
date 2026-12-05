LOCAL_PATH := $(call my-dir)
include $(CLEAR_VARS)

ifeq ($(TALKMAN_CAMERA_FRONT_VS6955),true)
LOCAL_MODULE := libmmcamera_vs6955
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_SRC_FILES := sensor_lib_vs6955.c
LOCAL_CFLAGS := -std=gnu11 -Wall -Wextra -Werror -fvisibility=hidden
LOCAL_CFLAGS += -DTALKMAN_CAMERA_FRONT_VS6955
# Colour options, see README.md. Defaults: SW_ARC matrix, blue gain 1.35x,
# vendor imx179_liteon common chromatix (donor black level).
talkman_front_ccm := $(or $(strip $(TALKMAN_CAMERA_FRONT_CCM)),sw_arc)
talkman_front_ccm := $(patsubst sw_arc,swarc,$(patsubst hw_qc,hwqc,$(talkman_front_ccm)))
ifeq ($(filter imx179 swarc hwqc,$(talkman_front_ccm)),)
$(error TALKMAN_CAMERA_FRONT_CCM must be sw_arc, hw_qc or imx179, not $(TALKMAN_CAMERA_FRONT_CCM))
endif
LOCAL_CFLAGS += -DTALKMAN_FRONT_CCM_DEFAULT=\"$(talkman_front_ccm)\"
LOCAL_CFLAGS += -DTALKMAN_FRONT_BLUE_GAIN=$(or $(strip $(TALKMAN_CAMERA_FRONT_BLUE_GAIN)),0x0159)
LOCAL_CFLAGS += -DTALKMAN_FRONT_HAVE_COMMON=$(if $(strip $(TALKMAN_CAMERA_FRONT_BLACK)),1,0)
LOCAL_C_INCLUDES := $(LOCAL_PATH)/../imx230 $(TARGET_KERNEL_SOURCE)/include
ifeq ($(strip $(TALKMAN_CAMERA_FRONT_DCC)),)
$(error vs6955 requires TALKMAN_CAMERA_FRONT_DCC pointing to the pinned private 0A214000.dcc)
endif
talkman_front_header := $(call local-generated-sources-dir)/vs6955_registers.generated.h
LOCAL_GENERATED_SOURCES += $(talkman_front_header)
LOCAL_C_INCLUDES += $(dir $(talkman_front_header))
$(talkman_front_header): PRIVATE_DCC := $(TALKMAN_CAMERA_FRONT_DCC)
$(talkman_front_header): PRIVATE_GENERATOR := $(LOCAL_PATH)/generate-vs6955.py
$(talkman_front_header): $(TALKMAN_CAMERA_FRONT_DCC) $(LOCAL_PATH)/generate-vs6955.py
	python3 $(PRIVATE_GENERATOR) "$(PRIVATE_DCC)" "$@"
LOCAL_VENDOR_MODULE := true
LOCAL_32_BIT_ONLY := true
include $(BUILD_SHARED_LIBRARY)
endif
