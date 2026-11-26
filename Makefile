TARGET := iphone:clang:12.4:12.0
ARCHS := arm64

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = MarketHub

MarketHub_FILES := $(wildcard Sources/*.m)
MarketHub_CFLAGS := -fobjc-arc -Wall -Wextra -Wno-unused-parameter -Wno-deprecated-declarations \
                    -Wno-unused-function -Wno-sign-compare -Wno-unknown-warning-option \
                    -Wno-unused-variable -Wno-missing-braces -Wno-unused-but-set-variable
MarketHub_FRAMEWORKS := UIKit Foundation WebKit CoreImage CoreGraphics QuartzCore
MarketHub_INSTALL_PATH = /Applications
MarketHub_RESOURCE_DIRS = Resources
MarketHub_CODESIGN_FLAGS = -S

include $(THEOS_MAKE_PATH)/application.mk
