cmake_minimum_required(VERSION 3.16)
project(Qt6Rpi3DTest LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)

# ── MAVSDK source-build location ──────────────────────────────────────────────
# Covers both common layouts produced by cmake --build / cmake --install:
#   Layout A: MAVSDKConfig.cmake lives directly in the build dir
#   Layout B: cmake installed into build/install prefix → build/lib/cmake/MAVSDK/
set(MAVSDK_BUILD_ROOT "/home/ubuntu/MAVSDK/cpp/build")

list(APPEND CMAKE_PREFIX_PATH
    "${MAVSDK_BUILD_ROOT}/install"
)

# ── Qt ────────────────────────────────────────────────────────────────────────
find_package(Qt6 REQUIRED COMPONENTS
    Quick
    Qml
    3DCore
    3DRender
    3DInput
    3DLogic
    3DExtras
)

# ── MAVSDK ────────────────────────────────────────────────────────────────────
find_package(MAVSDK REQUIRED)
message(STATUS "MAVSDK found: ${MAVSDK_VERSION}")

qt_standard_project_setup()

# ── Runtime RPATH so executable finds libmavsdk.so without LD_LIBRARY_PATH ──
set(CMAKE_INSTALL_RPATH_USE_LINK_PATH TRUE)
set(CMAKE_BUILD_RPATH "${MAVSDK_BUILD_ROOT}/install/lib")

qt_add_executable(Qt6Rpi3DTest
    main.cpp
    mavlinkreceiver.h
    mavlinkreceiver.cpp
)

qt_add_qml_module(Qt6Rpi3DTest
    URI Qt3DTest
    VERSION 1.0
    QML_FILES main.qml
    SOURCES
        mavlinkreceiver.h
        mavlinkreceiver.cpp
)

target_link_libraries(Qt6Rpi3DTest PRIVATE
    Qt6::Quick
    Qt6::Qml
    Qt6::3DCore
    Qt6::3DRender
    Qt6::3DInput
    Qt6::3DLogic
    Qt6::3DExtras
    MAVSDK::mavsdk           # all plugins bundled in single .so for source builds
)