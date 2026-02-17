cmake_minimum_required(VERSION 3.16)
project(Qt6Rpi3DTest LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)

find_package(Qt6 REQUIRED COMPONENTS
    Quick Qml 3DCore 3DRender 3DInput 3DLogic 3DExtras
)

qt_standard_project_setup()

qt_add_executable(Qt6Rpi3DTest main.cpp)

qt_add_qml_module(Qt6Rpi3DTest
    URI App          # ← changed from Qt6Rpi3DTest to App
    VERSION 1.0
    QML_FILES main.qml
)

target_link_libraries(Qt6Rpi3DTest PRIVATE
    Qt6::Quick
    Qt6::Qml
    Qt6::3DCore
    Qt6::3DRender
    Qt6::3DInput
    Qt6::3DLogic
    Qt6::3DExtras
)